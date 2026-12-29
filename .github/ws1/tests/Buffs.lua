-- The buff reminder: what counts as missing, when it stays quiet, and how it comes and goes.
local c, ns = ...
local kept = {CreateFrame=CreateFrame, UIParent=UIParent, Enum=Enum}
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
local names = {}
for id, name in pairs({[1459]="Intellect", [10157]="Intellect", [23028]="Brilliance", [168]="Frost Armor", [7302]="Ice Armor", [10220]="Ice Armor", [6117]="Mage Armor", [22783]="Mage Armor",
    [6673]="Battle Shout", [2842]="Poisons", [19740]="Might", [19742]="Wisdom", [465]="Devotion", [25780]="Righteous Fury", [25782]="Greater Might"}) do names[id] = name end
GetTime = function() return clock end
C_SpellBook = {IsSpellKnown=function(id) return book[id] or false end}
C_Spell = {GetSpellName=function(id) return names[id] end, GetSpellTexture=function(id) return id end}
C_UnitAuras = {GetAuraDataByIndex=function(unit, i, filter) assert(unit == "player" and filter == "HELPFUL" and not c.combat); return buffs[i] end}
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
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme, "MAGE", "FROST")
local root, events, text
for _, f in ipairs(made) do
    if f.scripts.OnEvent then events = f end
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
db.stay = true
wait(60) assert(told())
db.stay = false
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
state.IsResting, db.resting = true, true
wait(1, "UNIT_AURA") assert(told())
state.IsResting, db.resting = false, false
secret = true
wait(1, "UNIT_AURA") assert(not told())
secret = false
root.go.playing = false
wait(100) assert(told())
buffs = {{name=c.secret, expirationTime=1, duration=1}}
wait(1, "UNIT_AURA") assert(not told())
-- Only in a group
root.go.playing, buffs, book = false, {}, {[6673]=true}
part:ApplyTheme(theme, "WARRIOR", "ARMS")
wait(100) assert(not told())
state.IsInGroup = true
wait(1, "GROUP_ROSTER_UPDATE") assert(told() == "Rebuff: Battle Shout")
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
root.go.playing = false
weapons = {[16]={sort=20}}
wait(100) assert(not told())
part:SetEnabled(false)
assert(not root.shown)
-- Every class has something, and only one timer is ever due.
for class, entry in pairs(ns.Classes) do
    assert(ns.Buffs[class], class)
    for key in pairs(ns.Buffs[class]) do assert(key == "all" or key == "DEFAULT" or ns:Spec(class, key), class .. key) end
end
c.timers = {}
for name in ("GetTime C_SpellBook C_Spell C_UnitAuras C_Secrets GetInventoryItemID C_Item IsInGroup IsInInstance UnitIsDeadOrGhost IsMounted UnitOnTaxi UnitInVehicle IsResting"):gmatch("%S+") do _G[name] = nil end
for name, value in pairs(kept) do _G[name] = value end
