-- The ready list: what it finds, what it keeps quiet about, when it comes and goes.
local c, ns = ...
local names = { "GetInventoryItemDurability", "GetInventoryItemTexture", "GetInventoryItemCount", "UnitUsesAmmo", "UnitClass", "C_Container",
    "C_Spell", "GetTime", "InCombatLockdown", "print", "INVSLOT_AMMO" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local wear, free, family, arrows, quiver, class, time, combat, uses, missing = {}, { 4, 4, 0, 0, 0 }, {}, 1000, "arrow", "HUNTER", 100, false, true, {}
GetInventoryItemDurability = function(slot) if wear[slot] then return unpack(wear[slot]) end end
GetInventoryItemTexture = function(_, slot) if slot == 0 then return quiver end return "item" .. slot end
GetInventoryItemCount = function() return arrows end
UnitUsesAmmo = function() return uses end
UnitClass = function() return class, class end
C_Container = { GetContainerNumFreeSlots = function(bag) return free[bag + 1], family[bag + 1] or 0 end }
C_Spell = { GetSpellTexture = function(id) return "spell" .. id end }
GetTime = function() return time end
InCombatLockdown = function() return combat end
local said
print = function(_, text) said = text end
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local List, L = ns.ReadyList, ns.L
for _, option in ipairs(List.options) do assert(List.defaults[option.key] ~= nil, option.key) end
local reminder, notice = ns.BuffReminder, ns.Notice
local shown, hidden = nil, 0
ns.BuffReminder = { Missing = function() return missing end }
ns.Notice = { Show = function(_, title, text, icons, more) shown = { title = title, text = text, icons = icons, more = more } return shown end,
    Hide = function(_, ticket) assert(ticket) hidden = hidden + 1 if ticket == shown then shown = nil end end }
local function look() return table.concat((List:Look()), "\n") end
local fight
for _, f in ipairs(c.made) do local w = f.watched or {} if w.PLAYER_REGEN_DISABLED and w.PLAYER_REGEN_ENABLED and f.scripts.OnEvent then fight = fight or {} fight[#fight + 1] = f end end
local function battle(on) combat = on for _, f in ipairs(fight) do f.scripts.OnEvent(f, on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end end

-- Nothing wrong, no note
assert(look() == "")
List:Enter() c:flush() assert(not shown)

-- Gear
wear = { [1] = { 30, 100 }, [4] = { 0, 10 }, [5] = { 29, 100 }, [16] = { 5, 40 } }
local lines, icons = List:Look()
assert(lines[1] == L.readyGear:format("2 pieces", 13) and icons[1] == "item16", lines[1])
wear = { [18] = { 0, 40 } } assert(look() == L.readyBroken:format("1 piece"))
wear = { [1] = { c.secret, 100 }, [2] = { 0, 0 }, [3] = { 5 } } assert(look() == "")
wear = {}
-- Bags: a quiver does not count
free = { 2, 1, 16, 0, 0 } family = { 0, 0, 1 } assert(look() == L.readyBags:format(3))
free = { 0, 0, 0, 0, 0 } assert(look() == L.readyFull)
free = { c.secret } assert(look() == "") free = {} assert(look() == "")
free = { 5, 0, 0, 0, 0 } assert(look() == "")
-- Ammunition, for hunters who shoot
arrows = 199 assert(look() == L.readyAmmo:format(199))
quiver = nil assert(look() == L.readyNoAmmo)
uses = false assert(look() == "") uses = true
quiver = c.secret assert(look() == "") quiver = "arrow"
arrows = c.secret assert(look() == "") arrows = 10
class = "WARRIOR" assert(look() == "") class = "HUNTER"
arrows = 200 assert(look() == "")
-- Buffs: not the ones of a few minutes
missing = { { spell = 1, name = "Trueshot Aura" }, { spell = 2, name = "Shout", brief = true }, { spell = 3, name = "Hawk", soon = true } }
lines, icons = List:Look()
assert(lines[1] == L.readyBuffs:format("Trueshot Aura, Hawk") and icons[1] == "spell1" and icons[2] == "spell3" and #icons == 2)
missing = {} for i = 1, 6 do missing[i] = { spell = i, name = "B" .. i } end
assert(look() == L.readyBuffs:format("B1, B2, B3, B4 and 2 more"), look())
missing = nil assert(look() == "")

-- One note with everything, below the buff reminder
missing, free, arrows, wear = { { spell = 1, name = "Hawk" } }, { 1, 0, 0, 0, 0 }, 5, { [1] = { 1, 100 } }
List:Enter() c:flush()
assert(shown and shown.title == L.readyTitle and select(2, shown.text:gsub("\n", "")) == 3 and #shown.icons == 4 and shown.more.top == 150)
ns.Components.byID.buffReminder = { db = { enabled = true, height = 120, scale = 1 } }
List:Example() assert(shown.more.top == 210)
ns.Components.byID.buffReminder.db.height = 400 List:Example() assert(shown.more.top == 150)
ns.Components.byID.buffReminder = nil

-- Never in combat: it goes, and comes after a fight that was in the way
battle(true) assert(not shown)
List:Example() assert(not shown)
List:Enter() c:flush() assert(not shown)
battle(false) c:flush() assert(shown)
battle(true) battle(false) c:flush() assert(not shown) -- once
combat = true List:Enter() c:flush() time = time + 500 battle(false) c:flush() assert(not shown) -- too late
-- Out again before it came, and gone with the way out
List:Enter() List:Leave() c:flush() assert(not shown)
List:Enter() c:flush() assert(shown) List:Leave() assert(not shown)

-- Switches
for _, key in ipairs({ "gear", "buffs", "ammo", "bags" }) do ns.Components:Set("readyList", key, false) end
assert(look() == "")
for _, key in ipairs({ "gear", "buffs", "ammo", "bags" }) do ns.Components:Set("readyList", key, true) end
List.actions[1].run() assert(shown)
ns.Components:Set("readyList", "enabled", false) c:flush() assert(not shown)
List:Enter() c:flush() assert(not shown)
List:Example() assert(not shown and said:find("Ready List", 1, true))
-- Without the functions of the game
ns.Components:Set("readyList", "enabled", true) c:flush()
GetInventoryItemDurability, GetInventoryItemTexture, C_Container, ns.BuffReminder = nil, nil, nil, nil
assert(look() == "") List:Enter() c:flush() assert(not shown)
ns.BuffReminder, ns.Notice = reminder, notice
for _, name in ipairs(names) do _G[name] = kept[name] end
