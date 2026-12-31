-- Component "tankTargets": a small window with every tank, what he fights and whom that enemy attacks. Green: a tank,
-- red: somebody else. In a fight the game may keep names, health and that answer secret. Then its own texts, bars and
-- colors show them, and nothing here knows them.
local _, ns = ...
local L, Panel = ns.L, ns.RaidPanel

local ROW, BAR, GAP, MOST = 36, 16, 22, 4
local ENEMY = { 0.62, 0.14, 0.11 }

local Tanks = {
    id = "tankTargets", title = "Tanks and Targets",
    defaults = { enabled = true, scale = 1, locked = false, minimized = false, outside = false },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "outside", label = "Also outside of dungeons and raids" },
    },
}
ns.TankTargets = Tanks

local SAMPLE = {
    { "Torben", "WARRIOR", 71, "Molten Giant", 58, "Torben", true }, { "Brunna", "DRUID", 44, "Firelord", 37, "Brunna", true },
    { "Aldric", "PALADIN", 90, "Core Hound", 83, "Liora", false },
}

function Tanks:Wanted() return Panel.Inside() or self.db.outside and Panel.Yes(IsInGroup) end

function Tanks:Build()
    self.rows = {}
    local wide = (self.content - GAP) / 2 - 1
    for i = 1, MOST do
        local row = CreateFrame("Frame", nil, self.body)
        row:SetSize(self.content, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.own, row.enemy = Panel.Bar(row, wide, BAR), Panel.Bar(row, wide, BAR)
        row.own:SetPoint("TOPLEFT", 1, -2)
        row.enemy:SetPoint("TOPRIGHT", -1, -2)
        row.enemy:SetStatusBarColor(ENEMY[1], ENEMY[2], ENEMY[3])
        for _, bar in ipairs({ row.own, row.enemy }) do
            bar.text = Panel.Text(bar, "GameFontHighlightSmall", "LEFT")
            bar.text:SetPoint("LEFT", 4, 0)
            bar.text:SetPoint("RIGHT", -3, 0)
        end
        row.arrow = row:CreateTexture(nil, "ARTWORK")
        row.arrow:SetTexture("Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestChevron.tga")
        row.arrow:SetRotation(-math.pi / 2)
        row.arrow:SetSize(13, 13)
        row.arrow:SetPoint("CENTER", row, "TOP", 0, -2 - BAR / 2)
        row.victim = Panel.Text(row, "GameFontHighlightSmall", "LEFT")
        row.victim:SetPoint("TOPLEFT", row.enemy, "BOTTOMLEFT", 2, -2)
        row.victim:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        self.rows[i] = row
    end
end

local green, red
-- The color of whom the enemy attacks: green if it is one of the tanks. The answers may be secret, so the game picks
-- the color from them, one tank after the other.
local function judge(victim, tanks)
    green, red = green or CreateColor(unpack(Panel.GREEN)), red or CreateColor(unpack(Panel.RED))
    local color, secret = red, false
    for _, tank in ipairs(tanks) do
        local ok, same = pcall(UnitIsUnit, victim, tank)
        if ok and ns:Readable(same) then
            if same then return green end
        elseif ok and C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean then
            local fine, next = pcall(C_CurveUtil.EvaluateColorFromBoolean, same, green, color)
            if not fine then return end
            color, secret = next, true
        else
            return -- the game does not say
        end
    end
    return color, secret
end

local function health(unit) return Panel.Percent(UnitHealthPercent, UnitHealth, UnitHealthMax, unit, true) end

local function paint(row, color)
    if color then
        row.victim:SetTextColor(color:GetRGB())
        row.arrow:SetVertexColor(color:GetRGB())
    else
        row.victim:SetTextColor(unpack(Panel.GRAY))
        row.arrow:SetVertexColor(unpack(Panel.GRAY))
    end
end

function Tanks:Fill()
    local list = {}
    if self.example then
        list = SAMPLE
    else
        for _, unit in ipairs(Panel.Units()) do
            if #list < MOST and Panel.Tanks(unit) then list[#list + 1] = unit end
        end
    end
    if #list == 0 then return end
    self.name:SetText(L.raidTanks)
    for i, row in ipairs(self.rows) do
        local unit = list[i]
        row:SetShown(unit ~= nil)
        if unit then
            local sample = self.example and unit
            local class = sample and sample[2] or Panel.Class(unit)
            local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            row.own:SetStatusBarColor((color and color.r or 0.5) * 0.66, (color and color.g or 0.5) * 0.66, (color and color.b or 0.5) * 0.66)
            local target = not sample and (unit == "player" and "target" or unit .. "target")
            local fights = sample or Panel.Yes(UnitExists, target)
            if sample then
                row.own.text:SetText(sample[1])
                row.own:SetValue(sample[3])
                row.enemy.text:SetText(sample[4])
                row.enemy:SetValue(sample[5])
            else
                row.own.text:SetText(Panel.Name(unit))
                row.own:SetValue(health(unit))
                if fights then
                    row.enemy.text:SetText(Panel.Name(target))
                    row.enemy:SetValue(health(target))
                else
                    row.enemy.text:SetText(L.raidNoTarget)
                    row.enemy:SetValue(0)
                end
            end
            row.enemy.text:SetAlpha(fights and 1 or 0.55)
            local victim = fights and not sample and target .. "target"
            if sample then
                row.victim:SetText(L.raidAttacks:format(sample[6]))
                paint(row, CreateColor(unpack(sample[7] and Panel.GREEN or Panel.RED)))
            elseif victim and Panel.Yes(UnitExists, victim) and Panel.Yes(UnitCanAttack, "player", target) then
                row.victim:SetFormattedText(L.raidAttacks, Panel.Name(victim))
                paint(row, (judge(victim, list)))
            else
                row.victim:SetText("")
                paint(row)
            end
        end
    end
    return #list * ROW
end

Panel.New(Tanks, { width = 270, place = { x = 0.8, y = 0.52 }, every = 0.2 })
