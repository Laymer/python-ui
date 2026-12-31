-- Component "healerMana": a small window with the mana of every healer in the group. The game may keep it secret in a
-- fight: its own bar and text show it all the same, only the sum of all healers is missing then.
local _, ns = ...
local L, Panel = ns.L, ns.RaidPanel

local MANA, LOW = 0, 0.25
local ROW, MOST = 25, 8
local BLUE, RED = { 0.2, 0.45, 0.98 }, { 0.9, 0.25, 0.2 }
local DRINK = 430 -- every drink has a buff of this name

local Mana = {
    id = "healerMana", title = "Healer Mana",
    defaults = { enabled = true, scale = 1, locked = false, minimized = false, drinks = true, outside = false },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "drinks", label = "Show who is drinking", tooltip = "Only outside of fights. The game does not tell it in a fight." },
        { type = "toggle", key = "outside", label = "Also outside of dungeons and raids" },
    },
}
ns.HealerMana = Mana

local SAMPLE = { { "Anwen", "PRIEST", 82 }, { "Brack", "SHAMAN", 56 }, { "Mirel", "DRUID", 17 }, { "Tomas", "PALADIN", 64, L.raidDrinks } }

function Mana:Wanted() return Panel.Inside() or self.db.outside and Panel.Yes(IsInGroup) end

function Mana:Build()
    self.rows = {}
    for i = 1, MOST do
        local row = CreateFrame("Frame", nil, self.body)
        row:SetSize(self.content, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.value = Panel.Text(row, "GameFontHighlightSmall", "RIGHT")
        row.value:SetPoint("TOPRIGHT", 0, -2)
        row.name = Panel.Text(row, "GameFontHighlightSmall", "LEFT")
        row.name:SetPoint("TOPLEFT", 0, -2)
        row.name:SetPoint("RIGHT", row.value, "LEFT", -6, 0)
        row.bar = Panel.Bar(row, self.content - 2, 5)
        row.bar:SetPoint("TOPLEFT", 1, -16)
        self.rows[i] = row
    end
end

local curve
-- Blue, red when it is low. The game picks the color, so it may be secret as well.
local function color(unit)
    if not (UnitPowerPercent and C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum.LuaCurveType) then return end
    if not curve then
        curve = C_CurveUtil.CreateColorCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(0, CreateColor(RED[1], RED[2], RED[3], 1))
        curve:AddPoint(LOW, CreateColor(BLUE[1], BLUE[2], BLUE[3], 1))
    end
    local ok, value = pcall(UnitPowerPercent, unit, MANA, false, curve)
    if ok and type(value) == "table" then return value end
end

local function drinks(unit)
    if InCombatLockdown() or not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return false end
    local name = ns.Read(C_Spell and C_Spell.GetSpellName, DRINK)
    return name ~= nil and ns.Read(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL") ~= nil
end

local function healers()
    local list = {}
    for _, unit in ipairs(Panel.Units()) do
        local class = Panel.Class(unit)
        if Panel.Heals(unit, class) then list[#list + 1] = { unit = unit, class = class } end
    end
    return list
end

function Mana:Fill(open)
    local list = self.example and SAMPLE or healers()
    local count = math.min(#list, MOST)
    if count == 0 then return end
    local sum, known = 0, 0
    for i, row in ipairs(self.rows) do
        local item = list[i]
        row:SetShown(item ~= nil)
        if item then
            local unit, note, tint = item.unit, nil, nil
            Panel.Tint(row.name, item.class or item[2])
            local mana, light = item[3], nil
            if not unit then row.name:SetText(item[1]) end
            if unit then
                row.name:SetText(Panel.Name(unit))
                mana = Panel.Percent(UnitPowerPercent, UnitPower, UnitPowerMax, unit, MANA, false)
                light = color(unit)
                if Panel.Yes(UnitIsDeadOrGhost, unit) then
                    note, tint, mana = L.raidDead, Panel.GRAY, 0
                elseif ns.Read(UnitIsConnected, unit) == false then
                    note, tint, mana = L.raidGone, Panel.GRAY, 0
                elseif self.db.drinks and drinks(unit) then
                    note, tint = L.raidDrinks, { 0.47, 0.75, 1 }
                end
            elseif item[4] then
                note, tint = item[4], { 0.47, 0.75, 1 }
            end
            row.bar:SetValue(mana)
            local readable = ns:Readable(mana)
            if light then
                row.bar:SetStatusBarColor(light:GetRGB())
            else
                row.bar:SetStatusBarColor(unpack(readable and mana < LOW * 100 and RED or BLUE))
            end
            if readable then sum, known = sum + mana, known + 1 end
            if note then
                row.value:SetText(note)
                row.value:SetTextColor(tint[1], tint[2], tint[3])
            else
                row.value:SetFormattedText("%.0f%%", mana)
                row.value:SetTextColor(1, 1, 1)
            end
        end
    end
    self.name:SetText(known == #list and L.raidHealersAll:format(math.floor(sum / known + 0.5)) or L.raidHealers)
    return count * ROW
end

Panel.New(Mana, { width = 200, place = { x = 0.8, y = 0.3 }, every = 0.5 })
