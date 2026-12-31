-- Component "raidCheck": before the pull, who is missing which buff, who is dead and who is gone. It opens with a ready
-- check, with its button on the bar for the raid leader, and with /pythonui raidcheck. The game hides the buffs of
-- others in a fight, so it closes there.
local _, ns = ...
local L, Panel = ns.L, ns.RaidPanel

local ROW, LINE, ICON, NAMES = 30, 17, 20, 4
local STAY = 10 -- seconds after a ready check
local ORANGE = { 1, 0.63, 0.27 }
local NO_MANA = { WARRIOR = true, ROGUE = true }

local Check = {
    id = "raidCheck", title = "Raid Check",
    defaults = { enabled = true, scale = 1, locked = false, auto = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "auto", label = "Open with every ready check", tooltip = "It closes by itself a moment later. You can also open it with /pythonui raidcheck." },
    },
}
ns.RaidCheck = Check

local SAMPLE = {
    rows = { { 1, 3, { "Sella", "Orik", "Liora" } }, { 2, 0, {} }, { 3, 1, { "Mirel" } }, { 6, 6, {} } },
    count = 25, dead = 1, gone = 1, far = 0,
}

function Check:Wanted() return self.open and Panel.Yes(IsInGroup) and not InCombatLockdown() end

function Check:Build()
    self.rows = {}
    for i = 1, #ns.RaidBuffs do
        local row = CreateFrame("Frame", nil, self.body)
        row:SetSize(self.content, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(ICON, ICON)
        row.icon:SetPoint("LEFT", 0, 0)
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.value = Panel.Text(row, "GameFontHighlightSmall", "RIGHT")
        row.name = Panel.Text(row, "GameFontHighlightSmall", "LEFT")
        row.who = Panel.Text(row, "GameFontHighlightSmall", "LEFT")
        row.who:SetPoint("BOTTOMLEFT", ICON + 7, 3)
        row.who:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.who:SetTextColor(unpack(Panel.GRAY))
        self.rows[i] = row
    end
    self.left, self.right = Panel.Text(self.body, "GameFontNormalSmall", "LEFT"), Panel.Text(self.body, "GameFontHighlightSmall", "RIGHT")
    self.far = Panel.Text(self.body, "GameFontHighlightSmall", "LEFT")
    self.far:SetTextColor(unpack(Panel.GRAY))
    self.right:SetTextColor(unpack(Panel.RED))
end

local function has(rule, buffs)
    for _, list in ipairs({ rule.spells, rule.auras or {} }) do
        for _, id in ipairs(list) do
            local name = ns.BuffReminder.Name(id)
            if name and buffs[name] then return true end
        end
    end
    return false
end

-- { rows = { { rule, missing, names }, ... }, count, dead, gone, far }. missing nil: nobody's buffs can be read
function Check:Look()
    local result = { rows = {}, count = 0, dead = 0, gone = 0, far = 0 }
    local members, there = {}, {}
    for _, unit in ipairs(Panel.Units()) do
        local class = Panel.Class(unit)
        result.count = result.count + 1
        there[class or false] = true
        if ns.Read(UnitIsConnected, unit) == false then
            result.gone = result.gone + 1
        elseif Panel.Yes(UnitIsDeadOrGhost, unit) then
            result.dead = result.dead + 1
        else
            local buffs, hidden
            if unit == "player" or Panel.Yes(UnitIsVisible, unit) then buffs, hidden = ns.BuffReminder.Read(unit) end
            if buffs and not hidden then
                members[#members + 1] = { class = class, buffs = buffs, name = ns.Skin.Named(unit, class) }
            else
                result.far = result.far + 1
            end
        end
    end
    for i, rule in ipairs(ns.RaidBuffs) do
        if not rule.class or there[rule.class] then
            local missing, names, covered = 0, {}, false
            for _, member in ipairs(members) do
                if has(rule, member.buffs) then
                    covered = true
                elseif not (rule.mana and NO_MANA[member.class or false]) then
                    missing = missing + 1
                    names[#names + 1] = member.name
                end
            end
            if covered or not rule.rare then result.rows[#result.rows + 1] = { i, #members > 0 and missing or nil, names } end
        end
    end
    return result
end

function Check:Fill()
    local found = self.example and SAMPLE or self:Look()
    self.name:SetText(L.raidCheck)
    for i, row in ipairs(self.rows) do
        local item = found.rows[i]
        row:SetShown(item ~= nil)
        if item then
            local rule, missing, names = ns.RaidBuffs[item[1]], item[2], item[3]
            local spell = rule.spells[1]
            local listed = #names > 0 and #names <= NAMES
            row.icon:SetTexture(rule.icon or ns.Read(C_Spell and C_Spell.GetSpellTexture, spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(rule.label == "blessing" and L.raidBlessing or rule.label == "food" and L.raidFood or ns.BuffReminder.Name(spell) or "?")
            row.value:SetText(not missing and L.raidUnknown or missing == 0 and L.raidAll or L.raidMissing:format(missing))
            row.value:SetTextColor(unpack(not missing and Panel.GRAY or missing == 0 and Panel.GREEN or ORANGE))
            row.value:ClearAllPoints()
            row.value:SetPoint("RIGHT", 0, listed and 6 or 0)
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", ICON + 7, listed and 6 or 0)
            row.name:SetPoint("RIGHT", row.value, "LEFT", -6, 0)
            row.who:SetText(listed and table.concat(names, ", ") or "")
        end
    end
    local y = #found.rows * ROW + 5
    local ready, all
    if self.example then ready, all = 23, 25 elseif ns.ReadyCount and self.checking then ready, all = ns.ReadyCount() end
    self.left:SetText(ready and L.readyCount:format(ready, all) or L.raidPlayers:format(found.count))
    local lost = {}
    if found.dead > 0 then lost[1] = L.raidDeadCount:format(found.dead) end
    if found.gone > 0 then lost[#lost + 1] = L.raidGoneCount:format(found.gone) end
    self.right:SetText(table.concat(lost, ", "))
    self.left:SetPoint("TOPLEFT", 0, -y)
    self.right:SetPoint("TOPRIGHT", 0, -y)
    y = y + LINE
    self.far:SetShown(found.far > 0)
    if found.far > 0 then
        self.far:SetText(L.raidFar:format(found.far))
        self.far:SetPoint("TOPLEFT", 0, -y)
        y = y + LINE
    end
    return y
end

function Check:Close()
    self.open, self.example, self.checking, self.ticket = false, nil, false, nil
    self:Draw()
end

-- The button of the raid leader and the command
function Check:Toggle()
    if not self.on then return ns:Report(L.raidOff:format(self.title)) end
    if self.open or self.example then return self:Close() end
    if InCombatLockdown() then return ns:Report(L.raidFight) end
    if not Panel.Yes(IsInGroup) then return ns:Report(L.raidAlone) end
    self.open, self.ticket = true, nil
    self:Draw()
end

Panel.New(Check, { width = 280, place = { x = 0.72, y = 0.14 }, every = 1.5, closes = true })

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if not Check.on then return end
    ns:Try("raidCheck", function()
        if event == "PLAYER_REGEN_DISABLED" then
            if Check.open or Check.example then Check:Close() end
        elseif event == "READY_CHECK" then
            Check.checking = true
            if not Check.db.auto or InCombatLockdown() then return end
            if not Check.open or Check.ticket then Check.ticket = {} end -- it was not the player who opened it. A new one each time: the end of the last check no longer closes it
            Check.open = true
            Check:Draw()
        else
            local mine = Check.ticket
            C_Timer.After(STAY, function()
                if mine and mine == Check.ticket then Check:Close() elseif not Check.open then Check.checking = false end
            end)
        end
    end)
end)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "READY_CHECK", "READY_CHECK_FINISHED" }) do pcall(events.RegisterEvent, events, event) end
