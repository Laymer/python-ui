-- The dungeon window: the time, bosses with and without a list of the game, deaths, reload, a way back as a ghost,
-- a reset dungeon, secret values, and which items of the gear lists drop here.
local c, ns = ...
local names = { "CreateFrame", "UIParent", "print", "GetInstanceInfo", "GetServerTime", "GetInstanceLockTimeRemaining", "GetInstanceLockTimeRemainingEncounter",
    "UnitExists", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitIsFeignDeath", "UnitGUID", "UnitCanAttack", "UnitIsUnit", "GetNumGroupMembers", "IsInRaid",
    "UnitFactionGroup", "GetInventoryItemID", "GetInventoryItemLink", "C_Item", "GameTooltip", "ITEM_QUALITY_COLORS", "GetTime" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end

local time, place, locks = 10000, nil, nil
local dead, guids, feign, raid, count, target = {}, {}, {}, false, 1, nil
GetServerTime = function() return time end
GetTime = function() return time end
GetInstanceInfo = function() if place then return place[1], place[2], 1, "Normal", 5, 0, false, place[3], 5 end return "Outside", "none", 0, "", 0, 0, false, 0, 0 end
GetInstanceLockTimeRemaining = function() return 0, false, locks and #locks or 0, 0 end
GetInstanceLockTimeRemainingEncounter = function(i) return locks[i][1], "", locks[i][2] or false, false end
UnitExists = function(unit) return unit == "player" or guids[unit] ~= nil end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function(unit) return dead[guids[unit] or unit] or false end
UnitIsFeignDeath = function(unit) return feign[guids[unit] or unit] or false end
UnitGUID = function(unit) if unit == "target" then return target end return guids[unit] or c.guid end
UnitCanAttack = function() return target ~= nil end
UnitIsUnit = function(a) return a == "raid1" end
GetNumGroupMembers = function() return count end
IsInRaid = function() return raid end
UnitFactionGroup = function() return "Alliance" end
local wears, bags, loaded = {}, {}, true
GetInventoryItemID = function(_, at) return wears[at] end
GetInventoryItemLink = function(_, at) return wears[at] and "item:" .. wears[at] or nil end
C_Item = { GetItemInfo = function(id)
        id = tonumber(tostring(id):match("%d+"))
        local text = ns.Gear.items[id] or ns.Leveling.items[id]
        if loaded and text then return text:match("^[^|]*"), "item:" .. id, 3 end
    end, GetItemCount = function(id) return bags[id] or 0 end, GetItemIconByID = function() return 1 end }
ITEM_QUALITY_COLORS = { [3] = { r = 0, g = .4, b = 1 } }
local said
print = function(_, text) said = text end
local make, rect = CreateFrame, nil
local function child(parent)
    local f = make()
    f.parent = parent
    f.CreateFontString, f.CreateTexture = child, child
    f.IsShown = function(self) return self.shown ~= false end
    f.Raise = function(self) self.raised = (self.raised or 0) + 1 end
    f.GetRect = function() return unpack(rect or { 0, 0, 1, 1 }) end
    f.RegisterEvent = function(self, event) self.on = self.on or {}; self.on[event] = true end
    f.UnregisterEvent = function(self, event) if self.on then self.on[event] = nil end end
    return f
end
CreateFrame = function(_, _, parent) return child(parent) end
UIParent = child()
UIParent.GetSize = function() return 1000, 800 end
UIParent.GetHeight = function() return 800 end
UIParent.GetWidth = function() return 1000 end
local D, W, Loot, L = ns.Dungeon, ns.DungeonWindow, ns.DungeonLoot, ns.L
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local db = ns.Components.byID.dungeon.db
for _, option in ipairs(W.options) do assert(W.defaults[option.key] ~= nil, option.key) end

-- The frames that listen, made while the files were loaded
local gate, news, items
for _, f in ipairs(c.made) do
    local w = f.watched or {}
    if w.ZONE_CHANGED_NEW_AREA and w.PLAYER_LOGOUT then gate = gate or {}; gate[#gate + 1] = f end
    if w.BAG_UPDATE_DELAYED and w.GET_ITEM_INFO_RECEIVED then items = f end
end
local function go(where)
    place = where
    for _, f in ipairs(gate) do f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD") end
    c:flush()
    for _, f in ipairs(c.made) do if f.watched and f.watched.ENCOUNTER_START then news = f end end
end
local function fight(event, ...) news.scripts.OnEvent(news, event, ...) end
local function pass(seconds) time = time + seconds news.scripts.OnUpdate(news, 1.1) end
local function lines()
    local out = {}
    local function walk(f) if f.shown == false then return end end
    for _, f in ipairs(c.made) do
        if f.text and f.text ~= "" and f.shown ~= false and f.parent and f.parent.shown ~= false and (f.parent.parent == W.body) then out[#out + 1] = f.text end
    end
    return table.concat(out, "\n")
end
local function has(text) return lines():find(text, 1, true) ~= nil end

local MINES, KEEP = { "The Deadmines", "party", 36 }, { "Shadowfang Keep", "party", 33 }
c.level = 20
go(nil)
assert(not D.run and not W.root)
go(MINES)
assert(D.run and W.root.shown and W.name.text == "The Deadmines" and has("0:00") and has(L.dungeonAlive))

-- Without a list: only bosses that were fought
fight("ENCOUNTER_START", 1, "Rhahk'Zor", 1, 5)
assert(has(L.dungeonFight))
pass(65)
fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 0)
assert(has("1 try") and D:Count() == 0)
fight("ENCOUNTER_START", 1, "Rhahk'Zor", 1, 5)
fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 0)
assert(has("2 tries"))
pass(60)
fight("ENCOUNTER_START", 1, "Rhahk'Zor", 1, 5)
fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
assert(has("2:05") and has("1 boss killed") and D.run.bosses[1].killed == 125)
fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1) -- told twice
assert(#D.run.bosses == 1 and D.run.bosses[1].killed == 125)
-- Secret or missing values
fight("ENCOUNTER_START", c.secret, c.secret)
fight("ENCOUNTER_END", c.secret, c.secret, 1, 5, 1)
fight("ENCOUNTER_END", 2, "Sneed", 1, 5, c.secret)
fight("ENCOUNTER_START")
assert(#D.run.bosses == 1)

-- With a list: its order, and what is known already
locks = { { "Sneed" }, { "Rhahk'Zor", true }, { "Gilnid", true }, { "Edwin VanCleef" } }
D:Bosses() W:Draw()
assert(D.listed and D.run.bosses[1].name == "Sneed" and D.run.bosses[2].killed == 125 and D.run.bosses[3].killed == true)
assert(has("2 of 4 bosses") and has(L.dungeonDone))
locks = { { "Sneed" }, { c.secret } }
D:Bosses()
assert(#D.run.bosses == 4) -- half a list is none

-- Deaths: only the moment counts, a hunter who plays dead does not, nor somebody who was dead before
count, guids = 3, { party1 = "g1", party2 = "g2" }
dead.g2 = true
pass(1) pass(1)
assert(D.run.group == 0)
dead.g1 = true pass(1) pass(1)
assert(D.run.group == 1 and D.run.own == 0)
dead.g1, dead.g2 = nil, nil pass(1)
guids = { party1 = "g2", party2 = "g1" } -- the places in the group change
pass(1)
feign.g1, dead.g1 = true, true pass(1)
assert(D.run.group == 1)
feign.g1, dead.g1 = nil, nil pass(1)
dead.player = true
pass(1) pass(1)
assert(D.run.own == 1 and has("you 1, group 1"), lines())

-- Out as a ghost and back: the same run
local run = D.run
go(nil)
assert(not D.run and not W.root.shown and ns.character.dungeon == run and run.left)
time = time + 200
go(MINES)
assert(D.run == run and not run.left and D:Seconds() > 325 and D.run.own == 1)
dead.player = nil pass(1)
-- A reload: written at logout, read again
for _, f in ipairs(gate) do f.scripts.OnEvent(f, "PLAYER_LOGOUT") end
D.run = nil
go(MINES)
assert(D.run == run)
-- Another dungeon, or the same one much later: a new run
go(KEEP)
assert(D.run ~= run and D.run.name == "Shadowfang Keep" and #D.run.bosses == 0)
locks = nil
go(MINES)
fight("ENCOUNTER_START", 1, "Rhahk'Zor") fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
run = D.run
go(nil) time = time + 31 * 60 go(MINES)
assert(D.run ~= run)
-- A reset copy of the same dungeon: told by the number that its enemies carry
target = "Creature-0-1-36-777-644-0001"
fight("PLAYER_TARGET_CHANGED")
fight("ENCOUNTER_START", 1, "Rhahk'Zor") fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
run = D.run
fight("PLAYER_TARGET_CHANGED")
assert(D.run == run and run.zone == "777")
go(nil) time = time + 60 go(MINES)
assert(D.run == run)
target = c.secret fight("PLAYER_TARGET_CHANGED")
target = "Player-1-0002" fight("PLAYER_TARGET_CHANGED")
assert(D.run == run)
time = time + 20
target = "Creature-0-1-36-888-644-0001" fight("PLAYER_TARGET_CHANGED")
assert(D.run ~= run and #D.run.bosses == 0 and D:Seconds() == 20 and D.run.zone == "888")
-- Or by a boss that lives again
fight("ENCOUNTER_START", 1, "Rhahk'Zor") fight("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
run, target = D.run, nil
fight("ENCOUNTER_START", 1, "Rhahk'Zor") assert(D.run == run)
go(nil) go(MINES)
fight("ENCOUNTER_START", 1, "Rhahk'Zor")
assert(D.run ~= run and #D.run.bosses == 1 and not D.run.bosses[1].killed)
-- Broken saved data
go(nil)
for _, bad in ipairs({ 5, {}, { id = 36, bosses = { 1 }, began = 1, own = 0, group = 0 }, { id = 36, bosses = {}, began = "x", own = 0, group = 0 },
    { id = 36, bosses = {}, began = time + 99, own = 0, group = 0 } }) do
    ns.character.dungeon = bad
    go(MINES) assert(D.run and D.run ~= bad) go(nil)
end

-- A raid, and its switch
raid, count, guids = true, 3, { raid1 = c.guid, raid2 = "r2", raid3 = "r3" }
go({ "Hyjal Summit", "raid", 5000 })
assert(W.root.shown)
pass(1) dead[c.guid], dead.player, dead.r3 = true, true, true pass(1)
assert(D.run.own == 1 and D.run.group == 1) -- the player is in the raid, too, and counts once
ns.Components:Set("dungeon", "raids", false) c:flush() assert(not W.root.shown)
ns.Components:Set("dungeon", "raids", true) c:flush() assert(W.root.shown)
-- Many bosses: the first ones killed make room
local long = {}
for i = 1, 20 do long[i] = { "Boss " .. i, i <= 5 } end
locks = long D:Bosses() W:Draw()
assert(has("and 7 more") and not has("Boss 1\n") and has("Boss 18") and not has("Boss 19"), lines())
raid, count, locks, dead = false, 1, nil, {}
go(nil)
go({ "Warsong Gulch", "pvp", 489 }) assert(not D.run and not W.root.shown)

-- Where items come from. Every dungeon of the lists is found by the name that the game gives.
for _, dungeon in ipairs(ns.Quests.dungeons) do assert(Loot:Known(1, dungeon[1]) == dungeon[1], dungeon[1]) end
assert(Loot:Known(1, "Lower Blackrock Spire") == "Blackrock Spire" and Loot:Known(1, "The Temple of Atal'Hakkar") == "Sunken Temple")
assert(Loot:Known(1, "Stormwind Stockade") == "The Stockade" and Loot:Known(36, "Die Todesminen") == "The Deadmines" and Loot:Known(1, "Somewhere") == nil)
local function from(text, dungeon, boss)
    local here, who = Loot:From(text, dungeon)
    assert(here and who == boss, text .. ": " .. tostring(who))
end
from("Isalien, Dire Maul East", "Dire Maul", "Isalien")
from("Dire Maul North, Tribute Chest", "Dire Maul", "Tribute Chest")
from("Drops in The Temple of Atal'Hakkar", "Sunken Temple", nil)
from("Baron Rivendare in Stratholme Service Gate", "Stratholme", "Baron Rivendare")
from("Gizrul the Slavener in Lower Blackrock Spire", "Blackrock Spire", "Gizrul the Slavener")
from("General Angerforge (Blackrock Depths), Leatherworking or Auction House", "Blackrock Depths", "General Angerforge")
from("Scholomance, Jandice Barov / Stratholme living side, Cannon Master Willey", "Stratholme", "Cannon Master Willey")
from("Trash, Stratholme / Scholomance / Blackrock Spire", "Stratholme", "Trash")
from("Kirtonos the Herald", "Scholomance", "Kirtonos the Herald")
assert(not Loot:From("Quest: The Emerald Dream..., Dire Maul", "Dire Maul") and not Loot:From("World drop", "Dire Maul"))
for _, list in ipairs({ ns.Gear.items, ns.Leveling.items }) do
    for _, text in pairs(list) do
        for _, dungeon in ipairs(ns.Quests.dungeons) do
            local _, boss = Loot:From(text:match("|(.*)$") or "", dungeon[1])
            assert(not boss or boss:find("^[%u\"]") and not boss:find("[(),]") and not boss:find(dungeon[1], 1, true), text)
        end
    end
end

-- Upgrades: every specialization finds something at 60 somewhere, never what is worn or in the bags
c.level = 60
for name, specs in pairs(ns.Gear.classes) do
    for spec in pairs(specs) do
        local found = 0
        for _, dungeon in ipairs({ "Stratholme", "Scholomance", "Blackrock Depths", "Blackrock Spire", "Dire Maul" }) do found = found + #Loot:Upgrades(dungeon, name, spec, 60) end
        assert(found > 0, name .. spec)
    end
end
local list
for _, dungeon in ipairs({ "Stratholme", "Scholomance", "Blackrock Depths", "Blackrock Spire", "Dire Maul" }) do
    local new = Loot:Upgrades(dungeon, "WARRIOR", "ARMS", 60)
    if #new > 0 then list, place = new, dungeon end
end
local first, number = list[1], #list
assert(first.name and first.item and not first.level)
bags[first.item] = 1
assert(#Loot:Upgrades(place, "WARRIOR", "ARMS", 60) == number - 1)
bags = {}
for at = 1, 18 do wears[at] = first.item end
for _, item in ipairs(Loot:Upgrades(place, "WARRIOR", "ARMS", 60)) do assert(item.item ~= first.item) end
wears = {}
-- Below 60: what fits the level now, then what comes soon
local some = 0
for level = 15, 59 do
    for _, dungeon in ipairs(ns.Quests.dungeons) do
        local before = 0
        for _, item in ipairs(Loot:Upgrades(dungeon[1], "WARRIOR", "ARMS", level)) do
            assert(not item.level or item.level > level and item.level <= level + 5)
            assert((item.level or 0) >= before)
            before, some = item.level or 0, some + 1
        end
    end
end
assert(some > 50)

-- In the window: at most five, names that load later, and those of dead bosses last
W:ApplyTheme(ns.Themes:GetActive(), "WARRIOR", "ARMS")
loaded = false
go({ "Stratholme", "party", 329 })
assert(has(L.dungeonUpgrades) and next(W.waits))
loaded = true
local waiting = next(W.waits)
items.scripts.OnEvent(items, "GET_ITEM_INFO_RECEIVED", waiting) c:flush()
assert(not next(W.waits) and W.list[1].quality == 3)
local boss
for _, item in ipairs(W.list) do if item.boss and item.boss ~= "Trash" then boss = boss or item.boss end end
if boss then
    fight("ENCOUNTER_START", 9, boss) fight("ENCOUNTER_END", 9, boss, 1, 5, 1)
    assert(has(boss))
end
W:ApplyTheme(ns.Themes:GetActive(), "WARRIOR", "DEFAULT")
assert(not has(L.dungeonUpgrades) and not has(L.dungeonNoUpgrades)) -- no specialization, no advice
for _, key in ipairs({ "time", "bosses", "deaths", "upgrades" }) do ns.Components:Set("dungeon", key, false) end
c:flush() assert(lines() == L.dungeonEmpty, lines())
for _, key in ipairs({ "time", "bosses", "deaths", "upgrades" }) do ns.Components:Set("dungeon", key, true) end

-- One line, moving, its place in a profile, off
W.toggle.scripts.OnClick()
assert(db.minimized and not W.body.shown and W.name.text:find("^%d+:%d%d"))
W.toggle.scripts.OnClick()
local header = W.toggle.parent
header.scripts.OnDragStart() rect = { 250, 400, 250, 200 }
header.scripts.OnDragStop()
assert(db.place.x == 0.25 and db.place.y == 0.25)
assert(ns.Profiles:Capture().at.dungeon.place.x == 0.25)
db.locked = true header.scripts.OnDragStart() assert(not W.dragging) db.locked = false
W:Reset() assert(not db.place)
-- It stands beside the quest tracker, never on it, wherever both were put
local Q, root, scale = ns.QuestTracker, W.root, W.scale
local was = { root = Q.root, x = Q.x, y = Q.y, scale = Q.scale }
local wide, put = ns.Components.byID.questTracker.db.wide, root.SetPoint
local at root.SetPoint = function(_, _, _, _, x, y) at = { x * scale, -y * scale } end
local function free() return at[1] + 250 * scale <= Q.x or at[1] >= Q.x + wide * Q.scale or at[2] + root:GetHeight() * scale <= Q.y or at[2] >= Q.y + Q.root:GetHeight() * Q.scale end
Q.root, Q.scale = child(UIParent), 1 Q.root:SetSize(wide, 400)
Q.x, Q.y = 985 - wide, 264 Q.root.shown = true W:Place() assert(free() and at[1] < Q.x and at[1] >= 0 and at[2] == .33 * 800, at[1])
db.place = { x = (Q.x - 20) / 1000, y = .5 } W:Place() assert(free() and at[1] < Q.x and at[2] == 400) -- also from a place of the player
Q.x = 10 db.place = { x = .1, y = .5 } W:Place() assert(free() and at[1] > Q.x) -- the list at the left side
Q.x = 985 - wide db.place = { x = .1, y = .5 } W:Place() assert(at[1] == 100) -- not in the way: it stays
db.place = nil Q.root.shown = false Q:Tell() assert(at[1] == 985 - 250 * scale) -- back when the list is gone
Q.root.shown = true Q:Tell() assert(free())
W.dragging = true at = nil Q:Tell() assert(not at) W.dragging = false
Q.root, Q.x, Q.y, Q.scale = was.root, was.x, was.y, was.scale root.SetPoint = put
assert(root.raised and root.raised >= 1)
go(nil)
SlashCmdList.PYTHONUI("dungeon")
assert(W.root.shown and has("Edwin VanCleef") and has("3 of 7 bosses") and W.close.shown)
go(MINES) assert(not W.close.shown and not has("Mr. Smite")) -- a real dungeon ends the example
W:Example(true) assert(not has("Mr. Smite"))
go(nil)
ns.Components:Set("dungeon", "enabled", false) c:flush()
W:Example(true) assert(said == L.dungeonOff and not W.root.shown)
go(MINES) assert(D.run and not W.root.shown)
go(nil)
for _, name in ipairs(names) do _G[name] = kept[name] end
