-- Component "buffReminder": when a buff of the player's own class and specialization is missing or about
-- to run out, its icon fades in at the top of the screen for a few seconds, in the colors of the theme.
-- The same for the members of the party, with their names, if the class has a buff for others.
--
-- In combat the game does not let addons read buffs, so it looks outside of combat only. A buff that cannot be
-- read may be the one in question: then it says nothing, unless the game tells that this one is never hidden.
local _, ns = ...
local L, Skin, Aura = ns.L, ns.Skin, ns.Aura

local HOLD, AGAIN = 10, 90      -- seconds on the screen, seconds until the same reminder returns
local IN_TOWN = 300             -- the same in cities and inns
local WATCH = 5                 -- seconds between looks while it waits for a buff: poisons may come without an event
local LOOK = 30                 -- seconds between looks without any event: weapons have none
local SETTLE = 0.6              -- buffs often change several at once
local SOON, LONG = 120, 600     -- a buff of at least LONG seconds is due when SOON are left
local ICON, GAP, MOST = 34, 14, 3 -- MOST: of the own buffs and of those for the party
local SURE = 2                  -- seconds a buff of a member must be missing: the game tells them a moment late
local CROWD = 3                 -- more names than this become a number
local SLOTS = { main = 16, off = 17 }

local Reminder = {
    id = "buffReminder",
    title = "Buff Reminder",
    defaults = { enabled = true, scale = 1, height = 120, party = true, raid = true, cities = true, hold = true, motion = true },
    options = {
        { key = "height", label = "Distance from the top of the screen", type = "slider", min = 20, max = 400, step = 10 },
        { key = "party", label = "Also when party members need my buffs", type = "toggle",
            tooltip = "For priests, mages, druids and paladins. Names the members nearby who miss a buff that you can cast on them." },
        { key = "raid", label = "Also when raid members need my buffs", type = "toggle",
            tooltip = "The same for the whole raid. When many miss a buff, it shows how many instead of their names." },
        { key = "hold", label = "Stay until my own buff is back", type = "toggle",
            tooltip = "Off: it leaves after ten seconds and returns after a while. In cities and inns it always does so." },
        { key = "cities", label = "Also in cities and inns", type = "toggle" },
        { key = "motion", label = "Moving smoke and light", type = "toggle" },
    },
}
ns.BuffReminder = Reminder

local db, theme, class, key
local enabled = false
local root, events
local ticket = 0          -- a new look makes the planned one void
local shownKey, shownAt   -- the own buffs of the last reminder, and when
local shownAll            -- everything it said
local told = {}           -- member and buff -> when it was said
local since = {}          -- member and buff -> when it was seen missing first
local urgent = false      -- a ready check: tell everything again
local begin, planned = 0, false -- no look for the party before that time, one is on its way

local function yes(value)
    return ns:Readable(value) and value and true or false
end

local function ask(fn, ...)
    return fn ~= nil and yes(fn(...))
end

---------------------------------------------------------------------------
-- What is missing
---------------------------------------------------------------------------

local function nameOf(id)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    return ns:Readable(name) and name or nil
end

local function has(id)
    return ask(C_SpellBook and C_SpellBook.IsSpellKnown, id) or ask(IsPlayerSpell, id)
        or ask(C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook, id)
end

local function known(spells)
    for _, id in ipairs(spells) do
        if has(id) then return id end
    end
    -- A rank that is not in our lists: asked by name, the game answers with the rank of the player.
    local asked = {}
    for _, id in ipairs(spells) do
        local name = nameOf(id)
        if name and not asked[name] then
            asked[name] = true
            local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
            local rank = ns:Readable(info) and type(info) == "table" and info.spellID
            if ns:Readable(rank) and type(rank) == "number" and has(rank) then return rank end
        end
    end
end

local function grown(level)
    local own = level and UnitLevel and UnitLevel("player")
    return own and ns:Readable(own) and own >= level or false
end

-- In battlegrounds and arenas the game may refuse the question itself, with an error, also outside of combat.
local REFUSED = "refused"
local refused = false -- since the last look

-- { name -> seconds left }, and whether the game hides one or more of them, or REFUSED: then nothing is known.
-- nil: nothing to read at all
local function readBuffs(unit)
    local list = {}
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    local hidden = ask(C_Secrets and C_Secrets.ShouldAurasBeSecret)
    for i = 1, 60 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok then
            refused = true
            return list, REFUSED
        end
        local open = ns:Readable(aura)
        if open and not aura then break end
        local name, ends, lasts
        if open then name, ends, lasts = aura.name, aura.expirationTime, aura.duration end
        if not (open and ns:Readable(name)) then
            hidden = true
        elseif name then
            local left = ns:Readable(ends) and ns:Readable(lasts)
                and type(lasts) == "number" and lasts >= LONG and type(ends) == "number" and ends > 0 and ends - GetTime()
            list[name] = math.max(list[name] or 0, left or math.huge)
        end
    end
    return list, hidden
end

-- Whether none of these can be among the hidden buffs
local function neverHidden(rule)
    local secret = C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
    if not secret then return false end
    for _, list in ipairs({ rule.spells, rule.auras or {} }) do
        for _, id in ipairs(list) do
            local is = nameOf(id) and secret(id)
            if not ns:Readable(is) or is then return false end
        end
    end
    return true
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
local function state(rule, spell, buffs, hidden)
    if rule.weapon then return coated(rule.weapon) == false and "missing" or nil end
    local left = buffs[nameOf(spell) or false]
    for _, list in ipairs({ rule.spells, rule.auras or {} }) do
        for _, id in ipairs(list) do
            local other = buffs[nameOf(id) or false]
            if other and other > (left or -1) then left = other end
        end
    end
    if not left then return (not hidden or hidden ~= REFUSED and neverHidden(rule)) and "missing" or nil end
    return left < SOON and "soon" or nil
end

-- { { spell =, name =, soon = }, ... }, nil if the game does not tell
function Reminder:Missing()
    local lines = ns.Buffs[class]
    if not lines then return end
    local buffs, hidden = readBuffs("player")
    if not buffs then buffs, hidden = {}, true end -- weapons can be read all the same
    local together = ask(IsInGroup) or ask(IsInInstance)
    local list = {}
    for _, rules in ipairs({ lines[key] or lines.DEFAULT or {}, lines.all or {} }) do
        for _, rule in ipairs(rules) do
            local spell = (together or not rule.group) and (known(rule.spells) or grown(rule.level) and rule.spells[1])
            local name = spell and (rule.label == "poison" and L.buffPoison or nameOf(spell))
            local now = name and state(rule, spell, buffs, hidden)
            if now then
                if rule.weapon then name = (rule.weapon == "main" and L.buffMain or L.buffOff):format(name) end
                list[#list + 1] = { spell = spell, name = name, soon = now == "soon", brief = rule.brief }
            end
        end
    end
    return list
end

---------------------------------------------------------------------------
-- What the party is missing
---------------------------------------------------------------------------

local NO_MANA = { WARRIOR = true, ROGUE = true }
local MELEE = { WARRIOR = true, ROGUE = true, FERAL = true, ENHANCEMENT = true, RETRIBUTION = true }

-- Somebody who can be buffed right now: there, alive and close enough for the game to know the buffs
local function nearby(unit)
    return ask(UnitExists, unit) and ask(UnitIsPlayer, unit) and ask(UnitIsConnected, unit) and ask(UnitIsVisible, unit)
        and not ask(UnitIsDeadOrGhost, unit) and ask(UnitCanAssist, "player", unit)
end

local function tooFar(spell, unit)
    if not (C_Spell and C_Spell.IsSpellInRange) then return false end
    local near = C_Spell.IsSpellInRange(spell, unit)
    return ns:Readable(near) and near == false -- nil: the game cannot tell
end

-- "tank", "melee" or "caster"
local function partOf(unit, token)
    local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
    local spec = ns.Inspect and ns.Inspect:Spec(unit)
    if ns:Readable(role) and role == "TANK" or spec == "PROTECTION" then return "tank" end
    return (MELEE[token] or MELEE[spec or false]) and "melee" or "caster"
end

local function called(unit, token)
    local name = UnitName(unit)
    if not (ns:Readable(name) and type(name) == "string") then return end
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if not color then return name end
    return ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name)
end

-- { { spell =, name =, soon =, who = { names }, marks = { } }, ... }, and whether a member has to be looked at again.
-- at once: also what was not missing a moment ago
function Reminder:Party(now, atOnce)
    local raid = ask(IsInRaid)
    local rules, list, byName, seen, unsure = db[raid and "raid" or "party"] and ns.PartyBuffs[class], {}, {}, {}, false
    local best = {} -- the rank to cast is the same for everybody
    if rules and not refused and ask(IsInGroup) then
        for index = 1, raid and 40 or 4 do
            local unit = (raid and "raid" or "party") .. index
            local buffs, hidden
            if not refused and nearby(unit) and not (raid and ask(UnitIsUnit, unit, "player")) then buffs, hidden = readBuffs(unit) end
            if hidden then buffs = nil end
            local _, token = UnitClass(unit)
            local guid, who = UnitGUID(unit), buffs and ns:Readable(token) and token and called(unit, token)
            if who and ns:Readable(guid) and guid then
                local part = partOf(unit, token)
                for number, rule in ipairs(rules) do
                    local wanted = rule.only == nil or rule.only == part or rule.only == "mana" and not NO_MANA[token]
                    local spells = rule.spells or rule[part]
                    if wanted and best[spells] == nil then best[spells] = known(spells) or false end
                    local spell = wanted and best[spells]
                    local name = spell and not tooFar(spell, unit) and nameOf(spell)
                    local is = name and state({ spells = spells, auras = rule.auras }, spell, buffs)
                    if is then
                        local mark = guid .. number .. (is == "soon" and "+" or "")
                        seen[mark] = since[mark] or now
                        if not atOnce and now - seen[mark] < SURE then
                            unsure = true
                        else
                            local same = byName[name .. is]
                            if not same then
                                same = { spell = spell, name = name, soon = is == "soon", who = {}, marks = {} }
                                byName[name .. is], list[#list + 1] = same, same
                            end
                            same.who[#same.who + 1], same.marks[#same.marks + 1] = who, mark
                        end
                    end
                end
            end
        end
    end
    since = seen
    return list, unsure
end

local function quiet()
    return InCombatLockdown() or ask(UnitIsDeadOrGhost, "player") or ask(IsMounted) or ask(UnitOnTaxi, "player")
        or ask(UnitInVehicle, "player") or (not db.cities and ask(IsResting))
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
    for i = 1, MOST * 2 do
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

function Reminder:Show(own, party)
    local list, lines, names, soon = {}, {}, {}, true
    for i = 1, math.min(#own, MOST) do list[i] = own[i] end
    for i = 1, math.min(#party, MOST) do list[#list + 1] = party[i] end
    local count = #list
    for i, part in ipairs(root.icons) do
        local item = i <= count and list[i]
        for _, texture in ipairs(part) do
            texture:SetShown(item and true or false)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", root, "TOP", (i - (count + 1) / 2) * (ICON + GAP), -ICON / 2)
        end
        if item then
            if item.who then
                lines[#lines + 1] = (item.soon and L.buffPartySoon or L.buffParty):format(
                    #item.who > CROWD and L.buffMany:format(#item.who) or table.concat(item.who, ", "), item.name)
            else
                names[i], soon = item.name, soon and item.soon
            end
            part.icon:SetTexture(C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(item.spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end
    if names[1] then table.insert(lines, 1, ((soon and L.buffSoon or L.buffMissing):format(table.concat(names, ", ")))) end
    root.text:SetText(table.concat(lines, "\n"))
    root.go:Stop()
    if not root:IsShown() then
        root:SetAlpha(0)
        root:Show()
        root.come:Play()
    else
        root:SetAlpha(1)
    end
end

function Reminder:Look()
    ticket = ticket + 1
    if not enabled or not root then return end
    local unsure
    local stay = false -- until the own buff is back
    local again = urgent
    urgent, refused = false, false
    if quiet() then
        shownKey, told = shownKey and "", {} -- the next look may tell it again
        self:Hide()
    else
        local list, parts, now, party = self:Missing() or {}, {}, GetTime()
        party, unsure = self:Party(now, again)
        for i, item in ipairs(list) do parts[i] = item.name .. (item.soon and "+" or "") end
        local id, all, news = table.concat(parts, "|"), parts, false
        local town = ask(IsResting)
        local every = town and IN_TOWN or AGAIN
        for _, item in ipairs(list) do stay = stay or db.hold and not town and not item.brief end
        for _, item in ipairs(party) do
            for _, mark in ipairs(item.marks) do
                all[#all + 1] = mark
                news = news or not told[mark] or now - told[mark] >= every
            end
        end
        all = table.concat(all, "|")
        if all == "" then
            shownKey = nil
            self:Hide(true)
        elseif again or news or id ~= "" and (id ~= shownKey or now - shownAt >= every
            or stay and (not root:IsShown() or root.go:IsPlaying())) then
            shownKey, shownAt, shownAll = id, now, all
            for _, item in ipairs(party) do
                for _, mark in ipairs(item.marks) do told[mark] = now end
            end
            self:Show(list, party)
        elseif now - shownAt >= HOLD - 0.1 and not stay then
            self:Hide(true)
        elseif all ~= shownAll and root:IsShown() and not root.go:IsPlaying() then
            shownKey, shownAll = id, all -- somebody got a buff: the others stay
            self:Show(list, party)
        end
    end
    if InCombatLockdown() then return end -- the end of the fight looks again
    local wait = LOOK
    if root:IsShown() then wait = stay and WATCH or shownAt and math.max(1, shownAt + HOLD - GetTime()) or LOOK end
    self:Later(unsure and math.min(wait, SURE) or wait)
end

function Reminder:Later(seconds)
    ticket = ticket + 1
    local mine = ticket
    C_Timer.After(seconds, function()
        if mine ~= ticket then return end
        -- An error must not end the reminder until the next login.
        if not ns:Try("buffReminder", self.Look, self) and mine + 1 >= ticket then self:Later(LOOK) end
    end)
end

-- Members change their buffs all the time. One look after the first change, however many follow.
local function lookAtParty()
    if planned or not (enabled and ns.PartyBuffs[class]) or InCombatLockdown() then return end
    local raid = ask(IsInRaid)
    if not db[raid and "raid" or "party"] then return end
    planned = true
    local _, place = IsInInstance()
    local wait = not raid and 1 or place == "pvp" and 10 or 3 -- a raid has ten times as many buffs to read
    C_Timer.After(wait, function()
        planned = false
        if not InCombatLockdown() and GetTime() >= begin then Reminder:Look() end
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
        begin = GetTime() + 4
        Reminder:Later(4)
    elseif not InCombatLockdown() then
        urgent = urgent or event == "READY_CHECK"
        Reminder:Later(SETTLE)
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
        for index = 1, 44 do
            local unit = index <= 4 and "party" .. index or "raid" .. index - 4
            local member = CreateFrame("Frame")
            member:SetScript("OnEvent", lookAtParty)
            for _, event in ipairs({ "UNIT_AURA", "UNIT_IN_RANGE_UPDATE", "UNIT_CONNECTION" }) do
                pcall(member.RegisterUnitEvent, member, event, unit)
            end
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
