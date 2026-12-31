-- The windows for raids: healer mana, tanks and targets, raid check and the bar of the leader. Also with everything
-- secret in a fight, and always beside each other.
local c, ns = ...
local names = { "CreateFrame", "UIParent", "print", "IsInRaid", "IsInGroup", "IsInInstance", "UnitExists", "UnitClass", "UnitName", "UnitIsUnit", "UnitIsConnected",
    "UnitIsDeadOrGhost", "UnitIsVisible", "UnitGroupRolesAssigned", "GetPartyAssignment", "UnitPowerPercent", "UnitHealthPercent", "UnitPower", "UnitPowerMax",
    "UnitHealth", "UnitHealthMax", "UnitCanAttack", "UnitIsGroupLeader", "UnitIsGroupAssistant", "C_CurveUtil", "C_UnitAuras", "C_Spell", "CreateColor", "Enum",
    "RAID_CLASS_COLORS", "GameTooltip", "GetReadyCheckStatus" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end

local units, raid, group, inside, secret, said = {}, false, true, true, false, nil
local leader, assistant, kind = false, false, "party"
local function flag(key, other) return function(unit) local u = units[unit] if not u then return nil end if u[key] == nil then return other end return u[key] end end
local function hide(fn) return function(...) local value = fn(...) if secret then return c.secret end return value end end
IsInRaid, IsInGroup, IsInInstance = function() return raid end, function() return group end, function() return inside, inside and kind or "none" end
UnitExists = function(unit) return units[unit] ~= nil end
UnitClass = function(unit) return "", units[unit] and units[unit].class end
UnitName = hide(flag("name"))
UnitIsUnit = hide(function(a, b) return units[a] ~= nil and units[a] == units[b] end)
UnitIsConnected, UnitIsDeadOrGhost, UnitIsVisible = flag("on", true), flag("dead", false), flag("near", true)
UnitGroupRolesAssigned = flag("role", "NONE")
GetPartyAssignment = function(kind, unit) assert(kind == "MAINTANK") return units[unit].main or false end
UnitCanAttack = function() return true end
UnitIsGroupLeader, UnitIsGroupAssistant = function() return leader end, function() return assistant end
UnitPower, UnitPowerMax = hide(flag("mana", 0)), hide(function() return 100 end)
UnitHealth, UnitHealthMax = hide(flag("health", 100)), hide(function() return 100 end)
UnitPowerPercent, UnitHealthPercent, C_CurveUtil = nil, nil, nil
Enum = { LuaCurveType = { Step = 1 } }
CreateColor = function(r, g, b) return { r = r, g = g, b = b, GetRGB = function(self) return self.r, self.g, self.b end } end
C_Spell = { GetSpellName = function(id) return "Spell " .. id end, GetSpellTexture = function(id) return id end }
C_UnitAuras = {
    GetAuraDataBySpellName = function(unit, name) return (units[unit].buffs or {})[name] and {} or nil end,
    GetAuraDataByIndex = function(unit, i) local n = 0 for name in pairs(units[unit].buffs or {}) do n = n + 1 if n == i then return { name = name, spellId = 1 } end end end,
}
RAID_CLASS_COLORS = {}
for class in pairs(ns.Classes) do RAID_CLASS_COLORS[class] = { r = .1, g = .2, b = .3, colorStr = "ff123456", WrapTextInColorCode = function(_, text) return text end } end
print = function(_, text) said = text end

local make = CreateFrame
local function child(parent, kind)
    local f = make()
    f.parent, f.kind, f.attributes = parent, kind, {}
    f.CreateFontString, f.CreateTexture = function(self) return child(self, "text") end, function(self) return child(self, "texture") end
    f.IsShown = function(self) return self.shown ~= false end
    local function locked(self)
        assert(not (c.combat and self.protected), "the protected bar was touched in a fight")
    end
    f.SetShown = function(self, on) assert(type(on) == "boolean") locked(self) self.shown = on end
    f.Show, f.Hide = function(self) self:SetShown(true) end, function(self) self:SetShown(false) end
    f.SetPoint = function(self, point, a, b, x, y)
        locked(self)
        self.at = { point, a, b, x, y }
    end
    f.SetAttribute = function(self, name, value) locked(self) self.attributes[name] = value end
    f.SetText = function(self, text) assert(text ~= nil) self.text = text end
    f.SetFormattedText = function(self, format, value) if rawequal(value, c.secret) then self.text = value else self.text = format:format(value) end end
    f.SetTextColor = function(self, ...) self.ink = { ... } end
    f.SetStatusBarColor = function(self, ...) self.fill = { ... } end
    f.SetVertexColor = function(self, ...) self.color = { ... } end
    f.SetValue = function(self, value) assert(value ~= nil) self.value = value end
    for name in ("SetStatusBarTexture SetMinMaxValues SetRotation SetAlpha SetFrameStrata StartMoving"):gmatch("%S+") do f[name] = function() end end
    return f
end
CreateFrame = function(kind, _, parent, template)
    local f = child(parent, kind)
    if template and template:find("Secure") then
        f.protected = true
        local above = parent
        while above and above ~= UIParent do above.protected = true above = above.parent end
    end
    return f
end
UIParent = child()
local WIDTH, HEIGHT = 1366, 768
UIParent.GetSize, UIParent.GetWidth, UIParent.GetHeight = function() return WIDTH, HEIGHT end, function() return WIDTH end, function() return HEIGHT end
GameTooltip = child()

PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
assert(loadfile("PythonUI/Skins/Util.lua"))("PythonUI", ns)
ns.Plaque = { New = function(root) return { frame = child(root), Paint = function() end, SetShown = function() end } end }
ns.BuffReminder = { Name = function(id) return "Spell " .. id end, Read = function(unit) return units[unit].buffs or {}, false end }
local Mana, Tanks, Check, Bar, L = ns.HealerMana, ns.TankTargets, ns.RaidCheck, ns.LeaderBar, ns.L
local function rows(window) local n = 0 for _, row in ipairs(window.rows) do if row:IsShown() then n = n + 1 end end return n end
local function up(window) return window.root ~= nil and window.root:IsShown() end
local function draw() Mana:Draw() Tanks:Draw() Check:Draw() end
local function apart(list)
    for i, a in ipairs(list) do
        assert(a[1] >= 0 and a[2] >= 0 and a[1] + a[3] <= WIDTH and a[2] + a[4] <= HEIGHT, "outside of the screen")
        for j = i + 1, #list do
            local b = list[j]
            assert(a[1] >= b[1] + b[3] or b[1] >= a[1] + a[3] or a[2] >= b[2] + b[4] or b[2] >= a[2] + a[4], "one on the other: " .. i .. " " .. j)
        end
    end
end

-- Nobody to show: no window
units.player = { class = "WARRIOR", name = "Me", role = "DAMAGER" }
draw() assert(not up(Mana) and not up(Tanks) and not up(Check))

-- A party in a dungeon
units.party1 = { class = "PRIEST", name = "Anwen", mana = 80, role = "HEALER" }
units.party2 = { class = "WARRIOR", name = "Torben", health = 60, role = "TANK" }
units.party3 = { class = "PRIEST", name = "Shade", role = "DAMAGER" }
units.party4 = { class = "DRUID", name = "Mirel", mana = 20 } -- no role and nothing known: a druid may heal
units.party2target = { name = "Ogre", health = 50 }
units.party2targettarget = units.party2
draw()
assert(up(Mana) and rows(Mana) == 2 and Mana.rows[1].name.text == "Anwen" and Mana.rows[1].value.text == "80%" and Mana.rows[2].value.text == "20%")
assert(Mana.rows[1].bar.fill[3] > 0.9 and Mana.rows[2].bar.fill[1] == 0.9) -- blue, and red when low
assert(Mana.name.text == L.raidHealersAll:format(50))
assert(up(Tanks) and rows(Tanks) == 1)
local row = Tanks.rows[1]
assert(row.own.text.text == "Torben" and row.own.value == 60 and row.enemy.text.text == "Ogre" and row.enemy.value == 50)
assert(row.victim.text == L.raidAttacks:format("Torben") and row.victim.ink[2] == 0.9)
units.party2targettarget = units.party1 Tanks:Draw() assert(row.victim.text == L.raidAttacks:format("Anwen") and row.victim.ink[1] == 1)
units.party2target, units.party2targettarget = nil, nil Tanks:Draw() assert(row.enemy.text.text == L.raidNoTarget and row.enemy.value == 0 and row.victim.text == "")
-- Drinking, dead and gone
units.party1.buffs = { ["Spell 430"] = true } Mana:Draw() assert(Mana.rows[1].value.text == L.raidDrinks)
units.party1.dead = true Mana:Draw() assert(Mana.rows[1].value.text == L.raidDead and Mana.rows[1].bar.value == 0)
units.party1.on, units.party1.dead = false, nil Mana:Draw() assert(Mana.rows[1].value.text == L.raidGone)
units.party1.on, units.party1.buffs = nil, nil

-- A fight in which the game says nothing: the values go straight into the bars, the roles are remembered
units.party2target = { name = "Ogre", health = 50 } units.party2targettarget = units.party2
c.combat, secret = true, true
units.party2.role = "NONE"
local asked = 0
C_CurveUtil = {
    CreateCurve = function() return { AddPoint = function() end } end,
    CreateColorCurve = function() return { AddPoint = function() end, SetType = function() end } end,
    EvaluateColorFromBoolean = function(value, yes, no) assert(rawequal(value, c.secret) and yes.g == 0.9 and no) asked = asked + 1 return yes end,
}
UnitPowerPercent = function(_, kind, _, curve) assert(kind == 0) return curve.SetType and CreateColor(0, 0, 1) or c.secret end
UnitHealthPercent = function() return c.secret end
draw()
assert(rows(Mana) == 2 and rawequal(Mana.rows[1].name.text, c.secret) and rawequal(Mana.rows[1].bar.value, c.secret) and rawequal(Mana.rows[1].value.text, c.secret))
assert(Mana.name.text == L.raidHealers and Mana.rows[1].bar.fill[3] == 1)
assert(rows(Tanks) == 1 and rawequal(row.own.value, c.secret) and rawequal(row.victim.text, c.secret) and asked == 1 and row.victim.ink[2] == 0.9)
C_CurveUtil.EvaluateColorFromBoolean = nil Tanks:Draw() assert(row.victim.ink[1] == 0.72) -- cannot be told
UnitPowerPercent, UnitHealthPercent, C_CurveUtil, c.combat, secret, units.party2.role = nil, nil, nil, false, false, "TANK"

-- The raid check: with a ready check, never in a fight, and closed a moment later
units.player.buffs = { ["Spell 21562"] = true }
for _, it in ipairs({ "party1", "party3", "party4" }) do units[it].buffs = { ["Spell 21562"] = true } end
units.party3.near = false
local function check(event)
    for _, f in ipairs(c.made) do if f.watched and f.watched[event] and f.scripts.OnEvent and f.watched.READY_CHECK_FINISHED then f.scripts.OnEvent(f, event) end end
end
c.combat = true Check:Toggle() assert(said == L.raidFight and not up(Check)) c.combat = false
group = false Check:Toggle() assert(said == L.raidAlone) group = true
Check:Toggle() assert(up(Check))
assert(Check.rows[1].value.text == L.raidMissing:format(1) and Check.rows[1].who.text:find("Torben", 1, true) and Check.far.text == L.raidFar:format(1))
assert(Check.rows[2].value.text == L.raidMissing:format(4)) -- mark of the wild: nobody has it, one is too far away
assert(Check.left.text == L.raidPlayers:format(5) and Check.right.text == "")
units.party4.dead, units.party3.on = true, false Check:Draw() assert(Check.right.text == L.raidDeadCount:format(1) .. ", " .. L.raidGoneCount:format(1))
units.party4.dead, units.party3.on = nil, nil
Check:Toggle() assert(not up(Check))
c.timers = {}
check("READY_CHECK") assert(up(Check)) check("READY_CHECK_FINISHED") c:flush() assert(not up(Check))
Check:Toggle() check("READY_CHECK") check("READY_CHECK_FINISHED") c:flush() assert(up(Check)) -- the player opened it: it stays
check("PLAYER_REGEN_DISABLED") assert(not up(Check))
-- A second ready check soon after the first: the end of the first one does not close the window of the second
c.timers = {}
check("READY_CHECK") check("READY_CHECK_FINISHED") check("READY_CHECK") c:flush() assert(up(Check))
check("READY_CHECK_FINISHED") c:flush() assert(not up(Check))
Check.db.auto = false check("READY_CHECK") assert(Check.checking and not up(Check)) check("READY_CHECK_FINISHED") c:flush() assert(not Check.checking) Check.db.auto = true
-- In a fight what was known counts, but not for somebody else at the same place
local guid = UnitGUID
UnitGUID = function(unit) return units[unit] and units[unit].name end
local healer = units.party1
units.party1 = { name = "Healer", class = "PRIEST", role = "HEALER" } assert(ns.RaidPanel.Heals("party1", "PRIEST")) c.combat = true
units.party1.role = nil assert(ns.RaidPanel.Heals("party1", "PRIEST"))
units.party1 = { name = "Another", class = "PRIEST", role = "DAMAGER" } assert(not ns.RaidPanel.Heals("party1", "PRIEST"))
units.party1, c.combat, UnitGUID = healer, false, guid ns.RaidPanel.Heals("party1", healer.class)
SlashCmdList.PYTHONUI("raidcheck") assert(up(Check)) SlashCmdList.PYTHONUI("raidcheck") assert(not up(Check))

-- The bar of the leader: only for who leads, and nothing of it changes in a fight
assert(not up(Bar))
leader = true Bar:ApplyTheme(Bar.theme) c:flush() assert(up(Bar))
assert(Bar.buttons[2].attributes.macrotext1 == "/countdown 10" and Bar.buttons[2].attributes.macrotext2 == "/countdown 0")
-- Only in dungeons and raids. Elsewhere the command brings it, until the player goes somewhere else.
inside = false Bar:SetScale(1) c:flush() assert(not up(Bar))
SlashCmdList.PYTHONUI("leader") c:flush() assert(up(Bar)) SlashCmdList.PYTHONUI("leader") c:flush() assert(not up(Bar))
Bar:Toggle() c:flush() assert(up(Bar))
for _, f in ipairs(c.made) do if f.watched and f.watched.PARTY_LEADER_CHANGED and f.scripts.OnEvent then f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD") end end c:flush() assert(not up(Bar))
Bar.db.show = "always" Bar:SetScale(1) c:flush() assert(up(Bar)) Bar.db.show = "inside"
inside, kind = true, "pvp" Bar:SetScale(1) c:flush() assert(not up(Bar)) Mana:Draw() Tanks:Draw() assert(not up(Mana) and not up(Tanks)) kind = "party"
leader = false Bar:Toggle() assert(said == L.raidNoLead) leader = true Bar:SetScale(1) c:flush() assert(up(Bar))
assert(Bar.buttons[1].attributes.macrotext == "/readycheck" and Bar.buttons[3].attributes.action == "clear-all")
Bar.db.party = false Bar:SetScale(1) c:flush() assert(not up(Bar))
raid, assistant, leader = true, true, false Bar:SetScale(1) c:flush() assert(up(Bar))
c.combat, assistant = true, false Bar:SetScale(1) Bar:SetEnabled(false) Bar:SetEnabled(true) assert(up(Bar))
c.combat = false c:event("PLAYER_REGEN_ENABLED") c:flush() assert(not up(Bar))
Bar.buttons[4].scripts.OnClick()
if up(Check) then Check:Toggle() end

-- A raid with eight healers, all windows at once, also beside the dungeon window and the quests
for i = 1, 40 do units["raid" .. i] = { class = i <= 10 and "PRIEST" or i <= 16 and "WARRIOR" or "MAGE", name = "N" .. i, mana = 50, role = i <= 10 and "HEALER" or i <= 16 and "TANK" or "DAMAGER" } end
units.raid40 = units.player
assistant = true Bar:SetScale(1) c:flush()
Check:Toggle() draw()
assert(rows(Mana) == 8 and rows(Tanks) == 4 and up(Check) and up(Bar) and Mana.name.text == L.raidHealers)
apart({ Mana.box, Tanks.box, Check.box, Bar.box })
local D, Q = ns.DungeonWindow, ns.QuestTracker
local rootD, rootQ, x, y, scale = D.root, Q.root, Q.x, Q.y, Q.scale
D.root, D.box = child(), { 786, 253, 250, 330 }
Q.root, Q.x, Q.y, Q.scale = child(), 0.985 * WIDTH - ns.Components.byID.questTracker.db.wide, 253, 1 Q.root.h = 300
ns.RaidPanel.Settle() apart({ Mana.box, Tanks.box, Check.box, Bar.box, D.box, Q:Box() })
-- What the player has moved stays, and the others make room
Mana.db.place = { x = 0.3, y = 0.5 } Mana:Place() ns.RaidPanel.Settle()
assert(math.abs(Mana.box[1] - 0.3 * WIDTH) < 1) apart({ Mana.box, Tanks.box, Check.box, Bar.box, D.box, Q:Box() })
Mana:Reset() assert(Mana.db.place == nil)
D.root, D.box, Q.root, Q.x, Q.y, Q.scale = rootD, nil, rootQ, x, y, scale
Check:Toggle()

-- Alone: examples for the settings, which end with a fight. Switched off: only a word
raid, group, inside, assistant = false, false, false, false
Bar:SetScale(1) c:flush() draw() assert(not up(Mana) and not up(Tanks) and not up(Bar))
for _, part in ipairs({ Mana, Tanks, Check }) do part:Example() assert(up(part) and rows(part) >= 3) end
Bar:Example() c:flush() assert(up(Bar)) Bar:Example() c:flush() assert(not up(Bar))
for _, part in ipairs({ Mana, Tanks }) do part.example = nil part:Draw() assert(not up(part)) end
Check:Close() assert(not up(Check))
for _, part in ipairs({ Mana, Tanks, Check, Bar }) do
    ns.Components:Set(part.id, "enabled", false) c:flush()
    part:Example() assert(said == L.raidOff:format(part.title) and not up(part))
end
for _, name in ipairs(names) do _G[name] = kept[name] end
