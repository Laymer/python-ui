-- Component "buffReminder": when a buff of the player's own class and specialization is missing or about
-- to run out, its icon fades in at the top of the screen for a few seconds, in the colors of the theme.
--
-- In combat the game does not let addons read buffs, so it looks outside of combat only. Whenever a buff
-- cannot be read, it says nothing instead of guessing.
local _, ns = ...
local L, Skin, Aura = ns.L, ns.Skin, ns.Aura

local HOLD, AGAIN = 10, 90      -- seconds on the screen, seconds until the same reminder returns
local LOOK = 30                 -- seconds between looks without any event: weapons have none
local SETTLE = 0.6              -- buffs often change several at once
local SOON, LONG = 120, 600     -- a buff of at least LONG seconds is due when SOON are left
local ICON, GAP, MOST = 34, 14, 3
local SLOTS = { main = 16, off = 17 }

local Reminder = {
    id = "buffReminder",
    title = "Buff Reminder",
    defaults = { enabled = true, scale = 1, height = 120, resting = false, stay = false, motion = true },
    options = {
        { key = "height", label = "Distance from the top of the screen", type = "slider", min = 20, max = 400, step = 10 },
        { key = "stay", label = "Stay until the buff is back", type = "toggle" },
        { key = "resting", label = "Also in cities and inns", type = "toggle" },
        { key = "motion", label = "Moving smoke and light", type = "toggle" },
    },
}
ns.BuffReminder = Reminder

local db, theme, class, key
local enabled = false
local root, events
local ticket = 0          -- a new look makes the planned one void
local shownKey, shownAt   -- the reminder on the screen or the last one

local function yes(value)
    return ns:Readable(value) and value and true or false
end

local function ask(fn, ...)
    return fn ~= nil and yes(fn(...))
end

---------------------------------------------------------------------------
-- What is missing
---------------------------------------------------------------------------

local function known(spells)
    for _, id in ipairs(spells) do
        if ask(C_SpellBook and C_SpellBook.IsSpellKnown, id) or ask(IsPlayerSpell, id) then return id end
    end
end

local function nameOf(id)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    return ns:Readable(name) and name or nil
end

-- { name -> seconds left }, nil if the game hides any of them
local function readBuffs()
    local list = {}
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    for i = 1, 60 do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
        if not ns:Readable(aura) then return end
        if not aura then break end
        local name, ends, lasts = aura.name, aura.expirationTime, aura.duration
        if not (ns:Readable(name) and ns:Readable(ends) and ns:Readable(lasts)) then return end
        if name then
            local left = type(lasts) == "number" and lasts >= LONG and type(ends) == "number" and ends > 0 and ends - GetTime()
            list[name] = math.max(list[name] or 0, left or math.huge)
        end
    end
    return list
end

-- nil: no weapon in that hand or nothing to read, otherwise whether something is on it
local function coated(slot)
    local item = GetInventoryItemID("player", SLOTS[slot])
    if not (ns:Readable(item) and item) then return end
    if not (C_Item and C_Item.GetItemInfoInstant) then return end
    local kind, sort = select(6, C_Item.GetItemInfoInstant(item))
    if kind ~= 2 or sort == 20 then return end -- a shield, a book or a fishing pole
    if C_Item.GetWeaponEnchantInfo and Enum and Enum.WeaponSlot then
        local list = C_Item.GetWeaponEnchantInfo(slot == "main" and Enum.WeaponSlot.MainHand or Enum.WeaponSlot.OffHand)
        if not ns:Readable(list) or type(list) ~= "table" then return end
        local permanent = Enum.ItemEnchantType and Enum.ItemEnchantType.Permanent
        for _, enchant in pairs(list) do
            if not (ns:Readable(enchant.hasEnchant) and ns:Readable(enchant.enchantType)) then return end
            if enchant.hasEnchant and enchant.enchantType ~= permanent then return true end
        end
        return false
    elseif GetWeaponEnchantInfo then
        local main, _, _, _, off = GetWeaponEnchantInfo()
        local has = slot == "main" and main or slot == "off" and off
        if not ns:Readable(has) then return end
        return has and true or false
    end
end

-- nil: covered or nothing to say, otherwise "missing" or "soon"
local function state(rule, spell, buffs)
    if rule.weapon then return coated(rule.weapon) == false and "missing" or nil end
    local left = buffs[nameOf(spell) or false]
    for _, list in ipairs({ rule.spells, rule.auras or {} }) do
        for _, id in ipairs(list) do
            local other = buffs[nameOf(id) or false]
            if other and other > (left or -1) then left = other end
        end
    end
    if not left then return "missing" end
    return left < SOON and "soon" or nil
end

-- { { spell =, name =, soon = }, ... }, nil if the game does not tell
function Reminder:Missing()
    local lines = ns.Buffs[class]
    local buffs = lines and readBuffs()
    if not buffs then return end
    local together = ask(IsInGroup) or ask(IsInInstance)
    local list = {}
    for _, rules in ipairs({ lines[key] or lines.DEFAULT or {}, lines.all or {} }) do
        for _, rule in ipairs(rules) do
            local spell = (together or not rule.group) and known(rule.spells)
            local name = spell and (rule.label == "poison" and L.buffPoison or nameOf(spell))
            local now = name and state(rule, spell, buffs)
            if now then
                if rule.weapon then name = (rule.weapon == "main" and L.buffMain or L.buffOff):format(name) end
                list[#list + 1] = { spell = spell, name = name, soon = now == "soon" }
            end
        end
    end
    return list
end

local function quiet()
    return InCombatLockdown() or ask(UnitIsDeadOrGhost, "player") or ask(IsMounted) or ask(UnitOnTaxi, "player")
        or ask(UnitInVehicle, "player") or (not db.resting and ask(IsResting))
end

---------------------------------------------------------------------------
-- The reminder
---------------------------------------------------------------------------

local function fade(from, to, seconds)
    local group = root:CreateAnimationGroup()
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(from)
    alpha:SetToAlpha(to)
    alpha:SetDuration(seconds)
    alpha:SetSmoothing("IN_OUT")
    group:SetToFinalAlpha(true)
    return group
end

local function create()
    root = CreateFrame("Frame", nil, UIParent)
    root:EnableMouse(false)
    root:SetFrameStrata("MEDIUM")
    root:SetSize(320, ICON + 30)
    root:Hide()
    root.icons = {}
    for i = 1, MOST do
        local part = {}
        local function picture(layer, level, size)
            local texture = root:CreateTexture(nil, layer, nil, level)
            texture:SetSize(size, size)
            part[#part + 1] = texture
            return texture
        end
        part.halo = picture("BACKGROUND", 0, ICON * 2.5)
        part.halo:SetTexture(Aura.MEDIA .. "Halo.tga")
        part.halo:SetBlendMode("ADD")
        part.pulse = Aura.Pulse(part.halo)
        part.smoke = picture("BACKGROUND", 1, ICON * 2)
        part.turn = Aura.Turn(part.smoke, 40)
        part.icon = picture("ARTWORK", 0, ICON)
        part.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        part.border = picture("OVERLAY", 0, ICON * 128 / 104)
        root.icons[i] = part
    end
    root.text = root:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    root.text:SetPoint("TOP", root, "TOP", 0, -ICON - 12)
    root.come, root.go = fade(0, 1, 0.9), fade(1, 0, 1.4)
    root.go:SetScript("OnFinished", function() root:Hide() end)
end

local function place()
    root:SetScale(db.scale)
    root:ClearAllPoints()
    root:SetPoint("TOP", UIParent, "TOP", 0, -db.height / db.scale)
end

local function paint()
    local r, g, b = Skin.Color(theme, "glow")
    local style = Skin.Style(theme)
    root.text:SetTextColor(r, g, b)
    for _, part in ipairs(root.icons) do
        part.halo:SetVertexColor(r, g, b)
        Aura.SetPulse(part.pulse, Skin.Light(0.25), Skin.Light(0.6), math.max(1.6, style.seconds))
        Aura.Play(part.pulse, db.motion)
        local smoke = Skin.Texture(theme, "minimapSmoke")
        part.smoke:SetTexture(smoke)
        part.smoke:SetAlpha(smoke and 0.55 * style.smoke or 0)
        part.smoke:SetBlendMode(style.add and "ADD" or "BLEND")
        Aura.Play(part.turn, db.motion)
        part.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
    end
end

function Reminder:Hide(slowly)
    if not root or not root:IsShown() then return end
    root.come:Stop()
    if not slowly then
        root.go:Stop()
        root:Hide()
    elseif not root.go:IsPlaying() then
        root.go:Play()
    end
end

function Reminder:Show(list)
    local count, names, soon = math.min(#list, MOST), {}, true
    for i, part in ipairs(root.icons) do
        local item = i <= count and list[i]
        for _, texture in ipairs(part) do
            texture:SetShown(item and true or false)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", root, "TOP", (i - (count + 1) / 2) * (ICON + GAP), -ICON / 2)
        end
        if item then
            names[i], soon = item.name, soon and item.soon
            part.icon:SetTexture(C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(item.spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end
    root.text:SetText((soon and L.buffSoon or L.buffMissing):format(table.concat(names, ", ")))
    root.go:Stop()
    if not root:IsShown() then
        root:SetAlpha(0)
        root:Show()
        root.come:Play()
    else
        root:SetAlpha(1)
    end
end

function Reminder:Look(again)
    ticket = ticket + 1
    if not enabled or not root then return end
    if quiet() then
        shownKey = shownKey and "" -- the next look may tell it again
        self:Hide()
    else
        local list = self:Missing()
        local parts = {}
        for i, item in ipairs(list or {}) do parts[i] = item.name .. (item.soon and "+" or "") end
        local now, id = GetTime(), table.concat(parts, "|")
        if id == "" then
            shownKey = nil
            self:Hide(true)
        elseif again or id ~= shownKey or now - shownAt >= AGAIN then
            shownKey, shownAt = id, now
            self:Show(list)
        elseif now - shownAt >= HOLD - 0.1 and not db.stay then
            self:Hide(true)
        end
    end
    if InCombatLockdown() then return end -- the end of the fight looks again
    self:Later(root:IsShown() and not db.stay and shownAt and math.max(1, shownAt + HOLD - GetTime()) or LOOK)
end

function Reminder:Later(seconds, again)
    ticket = ticket + 1
    local mine = ticket
    C_Timer.After(seconds, function()
        if mine == ticket then self:Look(again) end
    end)
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function onEvent(_, event)
    if not enabled then return end
    if event == "PLAYER_REGEN_DISABLED" then
        ticket = ticket + 1
        Reminder:Hide()
    elseif event == "PLAYER_ENTERING_WORLD" then
        Reminder:Later(4)
    elseif not InCombatLockdown() then
        Reminder:Later(SETTLE, event == "READY_CHECK")
    end
end

local function layout()
    if enabled and not root then
        create()
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", onEvent)
        for event in ([[PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED PLAYER_ENTERING_WORLD READY_CHECK SPELLS_CHANGED
            PLAYER_ALIVE PLAYER_UNGHOST PLAYER_UPDATE_RESTING PLAYER_MOUNT_DISPLAY_CHANGED GROUP_ROSTER_UPDATE]]):gmatch("%S+") do
            pcall(events.RegisterEvent, events, event)
        end
        for _, event in ipairs({ "UNIT_AURA", "UNIT_INVENTORY_CHANGED" }) do
            pcall(events.RegisterUnitEvent, events, event, "player")
        end
    end
    if not root then return end
    if not enabled then
        ticket = ticket + 1
        return Reminder:Hide()
    end
    place()
    if theme then paint() end
    Reminder:Later(shownAt and SETTLE or 4)
end

function Reminder:OnInitialize(savedOptions)
    db = savedOptions
end

function Reminder:SetScale()
    ns:RunOutOfCombat("buffReminder.layout", layout)
end

function Reminder:SetEnabled(isEnabled)
    enabled = isEnabled and true or false
    ns:RunOutOfCombat("buffReminder.layout", layout)
end

function Reminder:ApplyTheme(newTheme, newClass, newKey)
    theme, class, key = newTheme, newClass, newKey
    ns:RunOutOfCombat("buffReminder.layout", layout)
end

ns.Components:Register(Reminder)
