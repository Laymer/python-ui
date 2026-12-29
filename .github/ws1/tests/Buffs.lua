-- The buff reminder: what counts as missing, when it stays quiet, and how it comes and goes.
local c, ns = ...
local kept = {CreateFrame=CreateFrame, UIParent=UIParent, Enum=Enum, UnitGUID=UnitGUID, UnitClass=UnitClass}
local object = {}
object.__index = function(_, k) return object[k] or type(k) == "string" and k:match("^%u") and function() end or nil end
local made = {}
local function new(parent) local f = setmetatable({parent=parent, shown=true, scripts={}}, object); made[#made+1] = f; return f end
function object:CreateTexture() return new(self) end
object.CreateFontString, object.CreateAnimationGroup, object.CreateAnimation = object.CreateTexture, object.CreateTexture, object.CreateTexture
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:IsShown() return self.shown end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing or false end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:SetText(text) self.text = text end
function object:SetPoint(_, _, _, x, y) self.x, self.y = x, y end
CreateFrame, UIParent = function(_, _, parent) return new(parent) end, new()

-- The world
local clock, book, buffs, bag, secret = 1000, {}, {}, {}, false
local members = {}
local names = {}
for id, name in pairs({[1459]="Intellect", [10157]="Intellect", [23028]="Brilliance", [168]="Frost Armor", [7302]="Ice Armor", [10220]="Ice Armor", [6117]="Mage Armor", [22783]="Mage Armor",
    [6673]="Battle Shout", [2842]="Poisons", [19740]="Might", [19742]="Wisdom", [465]="Devotion", [25780]="Righteous Fury", [25782]="Greater Might", [20217]="Kings", [1243]="Fortitude", [14752]="Spirit", [1126]="Mark", [467]="Thorns"}) do names[id] = name end
GetTime = function() return clock end
C_SpellBook = {IsSpellKnown=function(id) return book[id] or false end}
C_Spell = {GetSpellName=function(id) return names[id] end, GetSpellTexture=function(id) return id end}
C_UnitAuras = {GetAuraDataByIndex=function(unit, i, filter) assert(filter == "HELPFUL" and not c.combat); return (unit == "player" and buffs or members[unit].buffs)[i] end}
C_Secrets = {ShouldAurasBeSecret=function() return secret end}
Enum = {WeaponSlot={MainHand=0, OffHand=1}, ItemEnchantType={Permanent=1}}
local weapons = {}
GetInventoryItemID = function(_, place) return weapons[place] and place end
C_Item = {
    GetItemInfoInstant=function(place) return place, "", "", "", 1, weapons[place].class or 2, weapons[place].sort or 7 end,
    GetWeaponEnchantInfo=function(slot) return weapons[slot == 0 and 16 or 17].on or {} end,
}
local state = {}
for _, name in ipairs({"IsInGroup", "IsInInstance", "UnitIsDeadOrGhost", "IsMounted", "UnitOnTaxi", "UnitInVehicle", "IsResting"}) do _G[name] = function() return state[name] or false end end
local function has(...) buffs = {} for _, name in ipairs({...}) do buffs[#buffs+1] = {name=name, expirationTime=clock + 3000, duration=3600} end end

local part
local world = setmetatable({Components={Register=function(_, it) part = it end}}, {__index=ns})
function world:RunOutOfCombat(_, fn) assert(not c.combat); fn() end
for _, file in ipairs({"Util", "Aura", "BuffReminder"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
c.timers = {}
local theme = {name="x", colors={accent={1, 0, 0, 1}, glow={0, 1, 0, 1}}, textures={}}
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
assert(db.hold and db.cities)
db.hold, db.cities = false, false -- each is tested on its own
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme, "MAGE", "FROST")
local root, events, text
for _, f in ipairs(made) do
    if f.scripts.OnEvent then events = events or f end
    if f.icons then root = f end
end
text = root.text
assert(root and events and not root.shown)
local function run() local due = c.timers; c.timers = {}; for _, t in ipairs(due) do t[2]() end end
local function wait(seconds, event, ...) clock = clock + seconds; if event then events.scripts.OnEvent(events, event, ...) end; run() end
local function told() return root.shown and not root.go.playing and text.text end

-- Nothing known yet: silent. The best rank and the armor of the specialization are named.
wait(5) assert(not told())
book = {[1459]=true, [168]=true}
wait(1, "UNIT_AURA") assert(told() == "Rebuff: Frost Armor, Intellect")
book = {[1459]=true, [168]=true, [7302]=true, [6117]=true}
wait(1, "SPELLS_CHANGED") assert(told() == "Rebuff: Ice Armor, Intellect")
part:ApplyTheme(theme, "MAGE", "ARCANE")
wait(1) assert(told() == "Rebuff: Mage Armor, Intellect")
-- Any armor counts, and so does the buff of the whole group.
has("Frost Armor", "Brilliance")
wait(1, "UNIT_AURA") assert(not told() and root.go.playing)
root.go.scripts.OnFinished() assert(not root.shown)
-- It leaves on its own and comes back after a while, or at a ready check.
root.go.playing = false
has("Frost Armor")
wait(1, "UNIT_AURA") assert(told() == "Rebuff: Intellect")
wait(11) assert(not told())
root.go.scripts.OnFinished() root.go.playing = false
wait(30) assert(not told())
wait(1, "READY_CHECK") assert(told())
wait(11) root.go.scripts.OnFinished() root.go.playing = false
wait(30) wait(30) assert(not told())
wait(30) assert(told() == "Rebuff: Intellect")
db.hold = true
wait(60) assert(told()) wait(60) assert(told())
db.hold = false
-- About to run out
has("Frost Armor", "Intellect")
wait(1, "UNIT_AURA") assert(not told())
root.go.scripts.OnFinished() root.go.playing = false
wait(2900) assert(told() == "Running out: Intellect, " .. "Frost Armor" or told() == "Running out: Mage Armor, Intellect")
buffs = {{name="Frost Armor", expirationTime=0, duration=0}, {name="Intellect", expirationTime=clock + 50, duration=60}}
wait(1, "UNIT_AURA") assert(not told()) -- no end, or one that is short anyway
-- Fights, hidden buffs, death, a mount and the city: silent, without a guess
root.go.playing = false
buffs = {}
wait(100) assert(told())
c.combat = true
events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED")
assert(not root.shown)
events.scripts.OnEvent(events, "UNIT_AURA") run() assert(not root.shown)
c.combat = false
wait(1, "PLAYER_REGEN_ENABLED") wait(100) assert(told())
for _, name in ipairs({"UnitIsDeadOrGhost", "IsMounted", "UnitOnTaxi", "UnitInVehicle", "IsResting"}) do
    state[name] = true
    wait(1, "UNIT_AURA") assert(not told(), name)
    state[name] = false
    wait(1, "UNIT_AURA") assert(told(), name)
end
state.IsResting, db.cities = true, true
wait(1, "UNIT_AURA") assert(told())
state.IsResting, db.cities = false, false
secret = true
wait(1, "UNIT_AURA") assert(not told())
secret = false
root.go.playing = false
wait(100) assert(told())
buffs = {{name=c.secret, expirationTime=1, duration=1}}
wait(1, "UNIT_AURA") assert(not told())
-- A hidden buff that has nothing to do with it does not silence the reminder, if the game says so.
local open = {[1459]=true, [10157]=true, [168]=true, [23028]=true}
C_Secrets.ShouldSpellAuraBeSecret = function(id) return not open[id] end
part:ApplyTheme(theme, "MAGE", "FROST")
wait(100) assert(told() == "Rebuff: Intellect") -- an armor may be the hidden one
secret = true wait(100) assert(told() == "Rebuff: Intellect") secret = false
C_Secrets.ShouldSpellAuraBeSecret = nil
-- In a battleground the game refuses the question with an error: no message, no guess, and no question for each member.
do
    local read, questions = C_UnitAuras.GetAuraDataByIndex, 0
    C_Secrets.ShouldSpellAuraBeSecret = function() return false end
    buffs = {}
    wait(100) assert(told())
    C_UnitAuras.GetAuraDataByIndex = function() questions = questions + 1 error("Auras cannot be accessed when secret while tainted by 'PythonUI'") end
    local said, print_ = 0, print
    print = function() said = said + 1 end
    for _ = 1, 5 do wait(100, "UNIT_AURA") assert(not told()) end
    print = print_
    assert(said == 0 and questions == 5, questions)
    C_UnitAuras.GetAuraDataByIndex, root.go.playing = read, false
    wait(100) assert(told()) -- outside again
    C_Secrets.ShouldSpellAuraBeSecret = nil
end
-- Only the time is hidden: the buff is there.
buffs = {{name="Intellect", expirationTime=c.secret, duration=c.secret}, {name="Frost Armor", expirationTime=0, duration=0}}
wait(100) assert(not told())
-- A rank that our lists do not know
root.go.playing, buffs, book = false, {}, {[99]=true}
names[99] = "Intellect"
C_Spell.GetSpellInfo = function(name) return name == "Intellect" and {spellID=99} or nil end
wait(100) assert(told() == "Rebuff: Intellect")
C_Spell.GetSpellInfo, names[99] = nil, nil
-- It waits for the buff, also after a fight, and looks often. In a city it leaves after a while.
db.hold, book = true, {[1459]=true}
wait(100) assert(told()) wait(50) assert(told())
assert(c.timers[1][1] == 5)
c.combat = true events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED") assert(not root.shown) c.combat = false
wait(1, "PLAYER_REGEN_ENABLED") assert(told(), "lost after a fight")
state.IsResting, db.cities = true, true
wait(20) assert(not told()) root.go.scripts.OnFinished() root.go.playing = false
wait(200) assert(not told()) wait(100) assert(told())
state.IsResting, db.cities, db.hold = false, false, false
-- An error does not end it.
local read, report = C_UnitAuras.GetAuraDataByIndex, world.Report
world.Report = function() end
C_UnitAuras.GetAuraDataByIndex = function() error("x") end
wait(100) wait(30)
C_UnitAuras.GetAuraDataByIndex, world.Report = read, report
root:Hide() wait(100) assert(told())
-- Only in a group
root.go.playing, buffs, book = false, {}, {[6673]=true}
part:ApplyTheme(theme, "WARRIOR", "ARMS")
wait(100) assert(not told())
state.IsInGroup = true
wait(1, "GROUP_ROSTER_UPDATE") assert(told() == "Rebuff: Battle Shout")
db.hold = true wait(20) assert(not told(), "a short one is not waited for") db.hold = false root.go.playing = false
-- Blessings: another one is fine
book = {[19740]=true, [465]=true, [25780]=true}
part:ApplyTheme(theme, "PALADIN", "PROTECTION")
wait(100) assert(told() == "Rebuff: Righteous Fury, Might, Devotion")
has("Wisdom", "Devotion")
wait(100) assert(told() == "Rebuff: Righteous Fury")
-- Weapons: a permanent enchant is no poison, a shield needs none
book, buffs = {[2842]=true}, {}
part:ApplyTheme(theme, "ROGUE", "SUBTLETY")
wait(100) assert(not told())
root.go.playing = false
weapons = {[16]={on={{hasEnchant=true, enchantType=1}}}, [17]={class=4}}
wait(100) assert(told() == "Rebuff: Poison on the main hand")
weapons = {[16]={on={{hasEnchant=true, enchantType=1}, {hasEnchant=true, enchantType=2}}}, [17]={on={{hasEnchant=false, enchantType=0}}}}
wait(100) assert(told() == "Rebuff: Poison on the off hand")
weapons[17].on = {{hasEnchant=c.secret}}
wait(1, "UNIT_INVENTORY_CHANGED") assert(not told())
-- Weapons are read even while every buff is hidden, and from level 20 on every rogue has poisons.
weapons[17].on, secret, root.go.playing = {}, true, false
wait(100) assert(told() == "Rebuff: Poison on the off hand")
local level = UnitLevel UnitLevel = function() return 10 end
book = {} wait(100) assert(not told()) root.go.playing = false
UnitLevel = function() return 20 end
wait(100) assert(told() == "Rebuff: Poison on the off hand")
UnitLevel, secret, book = level, false, {[2842]=true}
root.go.playing = false
weapons = {[16]={sort=20}}
wait(100) assert(not told())

-- The party: who misses what, only those who can be buffed right now, and no reminder twice for the same.
weapons, state.IsInGroup, state.IsMounted = {}, true, false
local function flag(name) return function(unit) return members[unit] and members[unit][name] or false end end
UnitExists, UnitIsPlayer = function(unit) return members[unit] ~= nil end, function(unit) return members[unit] ~= nil end
UnitIsConnected, UnitIsVisible = flag("on"), flag("near")
UnitIsDeadOrGhost = function(unit) return members[unit] and members[unit].dead or false end
UnitCanAssist = function(me, unit) assert(me == "player"); return not members[unit].foe end
UnitName = function(unit) return members[unit].name end
UnitGUID = function(unit) return members[unit] and members[unit].name end
UnitClass = function(unit) if members[unit] then return "x", members[unit].class end end
UnitGroupRolesAssigned = function(unit) return members[unit].role or "NONE" end
C_Spell.IsSpellInRange = function(_, unit) return members[unit].reach end
RAID_CLASS_COLORS = {WARRIOR={r=1, g=0, b=0}}
local specs = {}
world.Inspect = {Spec=function(_, unit) return specs[unit] end}
local function member(name, class, ...)
    local list = {}
    for _, buff in ipairs({...}) do list[#list+1] = {name=buff, expirationTime=0, duration=0} end
    return {name=name, class=class, on=true, near=true, buffs=list}
end
local partyEvents = {}
for _, f in ipairs(made) do if f.scripts.OnEvent and f ~= events then partyEvents[#partyEvents+1] = f end end
assert(#partyEvents == 44)
local function party(class, key, spells, own, group)
    part:ApplyTheme(theme, class, key)
    book = {}
    for _, id in ipairs(spells) do book[id] = true end
    has(unpack(own))
    members, root.go.playing = group, false
    wait(100) wait(2)
    return told()
end
local anna, ben, cora = "Anna", "|cffff0000Ben|r", "Cora"
local function group() return {party1=member("Anna", "MAGE"), party2=member("Ben", "WARRIOR"), party3=member("Cora", "HUNTER")} end
assert(party("MAGE", "FROST", {1459}, {"Intellect"}, group()) == "Buff " .. anna .. ", " .. cora .. ": Intellect") -- no mana, no need
assert(party("PRIEST", "HOLY", {1243, 14752}, {"Fortitude", "Spirit"}, group())
    == "Buff " .. anna .. ", " .. ben .. ", " .. cora .. ": Fortitude\nBuff " .. anna .. ", " .. cora .. ": Spirit")
assert(root.icons[1][1].shown and root.icons[2][1].shown and not root.icons[3][1].shown)
-- Own buffs first
assert(party("PRIEST", "HOLY", {1243}, {}, {party1=member("Anna", "MAGE")}) == "Rebuff: Fortitude\nBuff Anna: Fortitude")
-- Somebody got the buff: the others stay on the screen. All have it: it leaves.
party("PRIEST", "HOLY", {1243}, {"Fortitude"}, group())
members.party1 = member("Anna", "MAGE", "Fortitude")
for _ = 1, 5 do for _, f in ipairs(partyEvents) do f.scripts.OnEvent(f, "UNIT_AURA", c.secret) end end
local looks = 0
for _, timer in ipairs(c.timers) do if timer[1] == 1 then looks = looks + 1 end end
assert(looks == 1, "one look for many changes")
clock = clock + 1 run()
assert(told() == "Buff " .. ben .. ", Cora: Fortitude")
members.party2, members.party3 = member("Ben", "WARRIOR", "Fortitude"), nil
wait(1, "GROUP_ROSTER_UPDATE") assert(not told())
-- A ready check is answered even if a member gets a buff at the same moment.
party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=member("Anna", "MAGE")})
wait(11) root.go.scripts.OnFinished() root.go.playing = false
partyEvents[1].scripts.OnEvent(partyEvents[1], "UNIT_AURA")
events.scripts.OnEvent(events, "READY_CHECK")
clock = clock + 1 run() assert(told(), "lost ready check")
-- A member who leaves and returns is not told about again at once, a new one is, once it is sure.
party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=member("Anna", "MAGE")})
wait(11) root.go.scripts.OnFinished() root.go.playing = false
members.party1.near = false wait(5, "GROUP_ROSTER_UPDATE")
members.party1.near = true wait(1, "GROUP_ROSTER_UPDATE") wait(3) assert(not told())
members.party2 = member("Ben", "WARRIOR")
wait(1, "GROUP_ROSTER_UPDATE") assert(not told())
wait(2) assert(told() == "Buff Anna, " .. ben .. ": Fortitude")
-- Nobody who cannot be buffed, and never a guess
for field, value in pairs({on=false, near=false, dead=true, foe=true, reach=false, name=c.secret, class=c.secret}) do
    local one = member("Anna", "MAGE")
    one[field] = value
    assert(not party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=one}), field)
end
local hidden = member("Anna", "MAGE") hidden.buffs = {{name=c.secret}}
assert(not party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=hidden}))
local unknown = member("Anna", "MAGE") unknown.reach = c.secret
assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=unknown}))
-- Running out
local late = member("Anna", "MAGE") late.buffs = {{name="Fortitude", expirationTime=clock + 170, duration=3600}}
assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, {party1=late}) == "Running out on Anna: Fortitude")
-- Thorns for tanks, by role or by talents. A blessing that suits, and any other one is fine.
local tank = member("Ben", "WARRIOR", "Mark") tank.role = "TANK"
assert(party("DRUID", "BALANCE", {1126, 467}, {"Mark"}, {party1=member("Anna", "MAGE", "Mark"), party2=tank}) == "Buff " .. ben .. ": Thorns")
tank.role, specs = c.secret, {party2="PROTECTION"}
assert(party("DRUID", "BALANCE", {1126, 467}, {"Mark"}, {party2=tank}) == "Buff " .. ben .. ": Thorns")
specs = {}
assert(not party("DRUID", "BALANCE", {1126, 467}, {"Mark"}, {party2=tank}))
specs = {party3="FERAL"}
assert(party("PALADIN", "HOLY", {19742, 19740}, {"Wisdom"}, {party1=member("Anna", "MAGE"), party2=member("Ben", "WARRIOR", "Greater Might"), party3=member("Dora", "DRUID")})
    == "Buff Anna: Wisdom\nBuff Dora: Might")
-- A raid: names of a few, a number for many, never the player, and a switch of its own.
IsInRaid = function() return state.IsInRaid or false end
UnitIsUnit = function(a, b) return a == b or a == "raid1" and b == "player" end
state.IsInRaid = true
local function crowd(n) local list = {} for i = 1, n do list["raid" .. i] = member("R" .. i, "MAGE") end return list end
assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, crowd(4)) == "Buff R2, R3, R4: Fortitude")
assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, crowd(40)) == "Buff 39 players: Fortitude")
for _, f in ipairs(partyEvents) do f.scripts.OnEvent(f, "UNIT_AURA", c.secret) end
local slow = 0
for _, timer in ipairs(c.timers) do if timer[1] == 3 then slow = slow + 1 end end
assert(slow == 1)
db.party = false assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, crowd(2)) == "Buff R2: Fortitude")
db.party, db.raid = true, false assert(not party("PRIEST", "HOLY", {1243}, {"Fortitude"}, crowd(40)))
db.raid, state.IsInRaid = true, false
IsInRaid, UnitIsUnit = nil, nil
-- Alone, turned off, in a fight, and classes without such buffs
state.IsInGroup = false
assert(not party("PRIEST", "HOLY", {1243}, {"Fortitude"}, group()))
state.IsInGroup, db.party = true, false
assert(not party("PRIEST", "HOLY", {1243}, {"Fortitude"}, group()))
db.party = true
assert(party("PRIEST", "HOLY", {1243}, {"Fortitude"}, group()))
c.combat = true
events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED")
partyEvents[1].scripts.OnEvent() clock = clock + 100 run() assert(not root.shown)
c.combat = false
assert(not party("ROGUE", "COMBAT", {}, {}, group()))
for class, rules in pairs(ns.PartyBuffs) do
    assert(ns.Classes[class])
    for _, rule in ipairs(rules) do assert(rule.spells or rule.tank and rule.melee and rule.caster) end
end
members = {}
part:SetEnabled(false)
assert(not root.shown)
-- Every class has something, and only one timer is ever due.
for class, entry in pairs(ns.Classes) do
    assert(ns.Buffs[class], class)
    for _, spec in ipairs(entry) do -- with every spell in the book and no buff at all, each of them has a reminder
        part:ApplyTheme(theme, class, spec.key)
        C_SpellBook.IsSpellKnown = function() return true end
        C_Spell.GetSpellName = function(id) return "s" .. id end
        weapons, buffs, state.IsInGroup = {[16]={}, [17]={}}, {}, true
        local list = part:Missing()
        assert(#list > 0, class .. spec.key)
    end
    for key in pairs(ns.Buffs[class]) do assert(key == "all" or key == "DEFAULT" or ns:Spec(class, key), class .. key) end
end
c.timers = {}
for name in ("GetTime C_SpellBook C_Spell C_UnitAuras C_Secrets GetInventoryItemID C_Item IsInGroup IsInInstance UnitIsDeadOrGhost IsMounted UnitOnTaxi UnitInVehicle IsResting UnitExists UnitIsPlayer UnitIsConnected UnitIsVisible UnitCanAssist UnitName UnitGroupRolesAssigned RAID_CLASS_COLORS"):gmatch("%S+") do _G[name] = nil end
for name, value in pairs(kept) do _G[name] = value end
