-- The quest tracker and the guide on the minimap: the log of the game, places and distances, Questie with its list and
-- its errors, the lists of the others that are hidden and come back, items after a fight, secret values, the drawing.
local c, ns = ...
local globals = {} -- the other suites run in the same game: nothing of this one may stay
for name, value in pairs(_G) do globals[name] = value end
local L, data, W = ns.L, ns.QuestData, ns.QuestTracker
local said = {}
local plainPrint = print
print = function(_, text) said[#said + 1] = text end
local now = 100
GetTime = function() return now end
UIParent.GetWidth = function(self) return self.w end

local made, base = {}, getmetatable(CreateFrame()).__index
local function child(parent)
    local f = CreateFrame()
    f.parent, made[#made + 1] = parent, f
    f.CreateTexture, f.CreateFontString = child, child
    f.IsShown = function(self) return self.shown ~= false end
    f.hooks = {}
    f.HookScript = function(self, name, fn) self.hooks[name] = fn end
    f.SetAlpha = function(self, a) self.alpha = a end
    f.SetAttribute = function(self, k, v) assert(not c.combat, "protected") self.attributes = self.attributes or {} self.attributes[k] = v end
    f.SetRotation = function(self, r) self.turned = r end
    f.SetTexture = function(self, t) self.path = t end
    f.SetVertexColor = function(self, r) self.red = r end
    f.SetGradient, f.UnregisterEvent, f.SetSmoothing = base.RegisterDrag or function() end, function() end, function() end
    f.EnableMouseWheel = function() end
    return f
end
local plainFrame = CreateFrame
local function frames(kind, _, parent, template)
    local f = child(parent)
    f.kind, f.template = kind, template
    if template == "SecureActionButtonTemplate" then
        for _, name in ipairs({ "SetPoint", "SetSize", "Show", "Hide", "SetShown", "ClearAllPoints" }) do
            f[name] = function(self, ...) assert(not c.combat, "protected: " .. name) return base[name](self, ...) end
        end
    end
    f.SetCooldown = function(self, a, b) self.cool = b end
    return f
end
local source = plainFrame
CreateFrame = function(...) if select("#", ...) == 0 then return source() end return frames(...) end
CreateColor = function(...) return { ... } end

-- The world: one map of 1000 x 1000 yards. North and west grow to the upper left.
local here = { 500, 500, 0, 1 }
UnitPosition = function() return unpack(here) end
CreateVector2D = function(x, y) return { x = x, y = y } end
C_Map = { GetBestMapForUnit = function() return 10 end,
    GetWorldPosFromMapPos = function(map, at) return map == 30 and 2 or 1, { x = 1000 - at.y * 1000, y = 1000 - at.x * 1000 } end }
local log, watched, onMap = {}, {}, {}
local removed
C_QuestLog = {
    GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end,
    GetQuestObjectives = function(id) for _, q in ipairs(log) do if q.questID == id then return q.goals end end end,
    IsComplete = function(id) for _, q in ipairs(log) do if q.questID == id then return q.complete or false end end end,
    ReadyForTurnIn = function() return nil end, IsFailed = function() return false end,
    GetQuestWatchType = function(id) return watched[id] end, RemoveQuestWatch = function(id) removed = id watched[id] = nil end,
    GetQuestsOnMap = function(map) return onMap[map] end, GetNextWaypoint = function() end, GetMaxNumQuestsCanAccept = function() return 20 end,
}
local super = 0
C_SuperTrack = { GetSuperTrackedQuestID = function() return super end }
local items = {}
GetQuestLogSpecialItemInfo = function(index) local it = items[index] if it then return it, 123, 1, false end end
GetInstanceInfo = function() return "x", c.place or "none" end
local function goal(text, have, need) return { text = text, type = "monster", finished = have >= need, numFulfilled = have, numRequired = need } end
local function quest(id, title, more)
    local q = { questID = id, title = title, difficultyLevel = 20 + id % 10, isHeader = false, isHidden = false, isBounty = false, isTask = false, isOnMap = true, isAutoComplete = false }
    for k, v in pairs(more or {}) do q[k] = v end
    return q
end
log = {
    { isHeader = true, title = "Duskwood" },
    quest(101, "Worgen in the Woods", { goals = { goal("7/10 Nightbane Worgen slain", 7, 10), goal("Boss slain: 1/1", 1, 1) } }),
    quest(102, "The Legend", { complete = true, goals = {} }),
    quest(103, "Not followed", { goals = {} }),
    quest(104, "Hidden", { isHidden = true }),
    { isHeader = true, title = "Wetlands" },
    quest(105, "Ooze", { goals = { { text = "Fill it", type = "progressbar", finished = false, numFulfilled = 0, numRequired = 1 } } }),
    quest(106, "Far away", { goals = {} }),
}
GetQuestProgressBarPercent = function() return 40 end
watched = { [101] = 0, [102] = 0, [105] = 0, [106] = 0 }
onMap = { [10] = { { questID = 101, x = 0.5, y = 0.3 }, { questID = 102, x = 0.6, y = 0.5 }, { questID = 105, x = 0.5, y = 0.9 }, { questID = 106, x = 0.5, y = 0.5, mapID = 30 },
    { questID = 103, x = 0.5, y = 0.5 } } }

ObjectiveTrackerFrame = frames("Frame")
local scenario = { full = false, HasContents = function(self) return self.full end }
QuestObjectiveTracker = frames("Frame")
QuestObjectiveTracker.HasContents = function() return true end
ObjectiveTrackerFrame.modules = { scenario, QuestObjectiveTracker }
ObjectiveTrackerFrame.shown = true

PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
ns.Components.byID.questTracker.db.sorting = "near" W:ApplyTheme(ns.Neutral) c:flush()
local function visible(f)
    while f do if f.shown == false then return false end f = f.parent end
    return true
end
local function says(text)
    for _, f in ipairs(made) do if type(f.text) == "string" and f.text:find(text, 1, true) and visible(f) then return f end end
end
local function read() data:Soon() c:flush() end
local function byID(id) for _, q in ipairs(data.list) do if q.id == id then return q end end end
read()

---------------------------------------------------------------------------
-- The log of the game
---------------------------------------------------------------------------
assert(#data.list == 4 and data.count == 5 and data.most == 20)
assert(math.abs(byID(101).distance - 200) < .01 and math.abs(byID(102).distance - 100) < .01 and math.abs(byID(105).distance - 400) < .01)
assert(byID(106).spot and not byID(106).distance) -- another continent
assert(byID(102).number == 1 and byID(101).number == 2 and byID(105).number == 3 and not byID(106).number)
assert(data.list[1].id == 102 and data.list[2].id == 101 and data.list[3].zone == "Wetlands")
assert(byID(101).objectives[1].text == "Nightbane Worgen slain" and byID(101).objectives[1].have == 7 and not byID(101).objectives[2].need)
assert(byID(105).objectives[1].percent and byID(105).objectives[1].have == 40)
assert(says("[21] Worgen in the Woods") and says("7/10") and says("40%") and says("Duskwood") and says(L.questsReady) and says("100 yd") and says("5/20"))
assert(not says("Not followed") and not says("Hidden"))
-- Far away in thousands
assert(data:Yards(1234) == "1.2k yd" and data:Yards(99.6) == "100 yd" and data:Yards(nil) == "")

-- What moves with the player: the ways, without a new list
local frame = c.made[#c.made]
here = { 500, 480, 0, 1 }
data:Look()
assert(says("120 yd") or says("80 yd"))
here = { 110, 500, 0, 1 } data:Look()
assert(byID(105).number == 1 and byID(102).number == 3 or byID(105).number == 1)
assert(data.list[1].id == 102) -- not at once: the list must not jump
now = now + 10 data.held = true data:Look() assert(data.list[1].id == 102) -- never below the mouse
data.held = nil data:Look() assert(data.list[1].id == 105)
-- A dungeon: no position, no numbers, no error
here = {} data:Look() assert(#data.near == 0 and not byID(101).distance and says("Worgen in the Woods"))
here = { c.secret, c.secret, c.secret, c.secret } data:Look() assert(#data.near == 0)
here = { 500, 500, 0, 1 } data:Look()

-- A click leads to a quest, a second one back to the nearest
data:Focus(105) assert(byID(105).number == 1 and data.list[1].id == 105)
data:Focus(105) assert(byID(102).number == 1 and not data.focus)
-- On the map of the game, too; but not what the game chooses by itself when a quest is new
local events
for _, f in ipairs(made) do if f.scripts.OnEvent and f.watched and f.watched.QUEST_LOG_UPDATE and f.watched.TRACKED_RECIPE_UPDATE then events = f end end
now = now + 10 super = 101 events.scripts.OnEvent(events, "SUPER_TRACKING_CHANGED") c:flush() assert(data.focus == 101 and byID(101).number == 1)
super = 105 events.scripts.OnEvent(events, "SUPER_TRACKING_CHANGED") events.scripts.OnEvent(events, "QUEST_ACCEPTED", 105) c:flush() assert(data.focus == 101)
now = now + 10 super = 0 events.scripts.OnEvent(events, "SUPER_TRACKING_CHANGED") c:flush() assert(not data.focus)

-- Which quests
W:ApplyTheme(ns.Neutral)
local db = ns.Components.byID.questTracker.db
db.order = "all" W:ApplyTheme(ns.Neutral) c:flush() assert(#data.list == 5 and says("Not followed"))
db.order = "zone" W:ApplyTheme(ns.Neutral) c:flush() assert(#data.list == 5)
db.order = "tracked" W:ApplyTheme(ns.Neutral) c:flush() assert(#data.list == 4)
-- As Questie does it: a fixed order, zones that fold up, colors by difficulty, and a new quest is followed once
local zoneNow, colored = "Wetlands", nil
GetRealZoneText = function() return zoneNow end GetQuestDifficultyColor = function(level) colored = level return { r = 1, g = 0, b = 0 } end
local function ids() local s = "" for _, q in ipairs(data.list) do s = s .. q.id .. " " end return s end
db.sorting = "fixed" W:ApplyTheme(ns.Neutral) c:flush() assert(ids() == "105 106 101 102 " and colored, ids())
here = { 110, 500, 0, 1 } now = now + 20 data:Look() data:Focus(102) assert(ids() == "105 106 101 102 ") data:Focus(102) here = { 500, 500, 0, 1 }
zoneNow = "Duskwood" read() assert(ids() == "101 102 105 106 ")
W:Fold("Duskwood") assert(says("+ Duskwood (2)") and not says("The Legend") and says("Ooze")) W:Fold("Duskwood") assert(says("The Legend") and not says("+ Duskwood"))
ns.character.followed = nil
C_QuestLog.AddQuestWatch = function(id) watched[id] = 0 return true end read() read() assert(byID(103))
data:Untrack(byID(103)) c:flush() read() assert(not byID(103) and not watched[103]) -- a no stays a no
C_QuestLog.AddQuestWatch = nil
InputUtil = { IsGamepadUIEnabled = function() return true end } W:Draw() assert(W.root.shown == false) db.pad = true W:Draw() assert(says("The Legend")) db.pad = false InputUtil = nil
GetRealZoneText, GetQuestDifficultyColor = nil, nil db.sorting = "near" W:ApplyTheme(ns.Neutral) c:flush()
db.most = 3 W:Draw() assert(says("+ 1 more") and not says("Far away")) W:Scroll(1) assert(says("Far away") and not says("The Legend")) W:Scroll(5) W:Scroll(-9) assert(says("The Legend")) db.most = 8 W:Draw()
db.minimized = true W:Draw() assert(not says("The Legend") and says("5/20")) db.minimized = false W:Draw()
-- Shift and click
IsShiftKeyDown = function() return true end W:Click(byID(105), "LeftButton") c:flush() assert(removed == 105 and not byID(105)) IsShiftKeyDown = nil watched[105] = 0 read()
-- A click opens the quest, never in a fight, and a right click leads there
local opened QuestMapFrame_OpenToQuestDetails = function(id) opened = id end
c.combat = true W:Click(byID(101), "LeftButton") assert(not opened) c.combat = nil W:Click(byID(101), "LeftButton") assert(opened == 101 and data.focus ~= 101)
opened = nil W:Click(byID(101), "RightButton") assert(data.focus == 101 and not opened) W:Click(byID(101), "RightButton") c:flush() assert(not data.focus)
-- What the game keeps secret or does not have costs nothing
local kept = C_QuestLog.GetInfo C_QuestLog.GetInfo = function(i) if i == 2 then return c.secret end if i == 3 then return { questID = c.secret, title = "x" } end return kept(i) end
read() assert(#data.list == 2) C_QuestLog.GetInfo = kept
kept = onMap onMap = {} read() assert(#data.list == 4 and #data.near == 0) onMap = kept read() assert(#data.near == 3)
-- A battleground hides it
c.place = "pvp" W:Draw() assert(not says("The Legend") and W.root.shown == false) c.place = nil W:Draw() assert(says("The Legend"))

---------------------------------------------------------------------------
-- The list of the game
---------------------------------------------------------------------------
assert(ObjectiveTrackerFrame.shown == false and ObjectiveTrackerFrame.alpha == 0)
ObjectiveTrackerFrame.shown = true c.combat = true ObjectiveTrackerFrame.hooks.OnShow() assert(ObjectiveTrackerFrame.shown and ObjectiveTrackerFrame.alpha == 0)
c.combat = nil ns:Drain() assert(ObjectiveTrackerFrame.shown == false)
scenario.full = true W:Draw() assert(ObjectiveTrackerFrame.shown and ObjectiveTrackerFrame.alpha == 1 and QuestObjectiveTracker.alpha == 0)
scenario.full = false W:Draw() assert(ObjectiveTrackerFrame.shown == false and QuestObjectiveTracker.alpha == 1)
W:SetEnabled(false) assert(ObjectiveTrackerFrame.shown and ObjectiveTrackerFrame.alpha == 1 and W.root.shown == false)
W:SetEnabled(true) c:flush() assert(ObjectiveTrackerFrame.shown == false and says("The Legend"))
-- With a controller the list of the game stays
InputUtil = { IsGamepadUIEnabled = function() return true end } W:Draw() assert(ObjectiveTrackerFrame.shown and W.root.shown == false) InputUtil = nil W:Draw()

---------------------------------------------------------------------------
-- Quest items: protected, so only outside of a fight
---------------------------------------------------------------------------
local function buttons() local n = 0 for _, f in ipairs(made) do if f.template == "SecureActionButtonTemplate" and f.shown then n = n + 1 end end return n end
assert(buttons() == 0)
items[2] = "|Hitem:555|h" c.combat = true read() assert(buttons() == 0) c.combat = nil ns:Drain() assert(buttons() == 1)
for _, f in ipairs(made) do if f.template == "SecureActionButtonTemplate" then assert(f.attributes.item == "item:555" and f.attributes.type == "item" and f.x and f.x > 0) end end
c.combat = true W:SetScale(1.1) W:Reset() W:SetEnabled(false) assert(buttons() == 1) c.combat = nil ns:Drain() assert(buttons() == 0)
items = {} W:SetScale(1) W:SetEnabled(true) c:flush()

---------------------------------------------------------------------------
-- Goals: achievements and recipes that the player follows
---------------------------------------------------------------------------
Enum.ContentTrackingType = { Achievement = 2 }
C_ContentTracking = { GetTrackedIDs = function() return { 7, 8 } end }
GetAchievementInfo = function(id) return id, "Explorer " .. id, 10, id == 8 end
GetAchievementNumCriteria = function() return 2 end
GetAchievementCriteriaInfo = function(_, i) return "Part " .. i, 0, i == 1, 3, 5 end
C_TradeSkillUI = { GetRecipesTracked = function() return { 9 } end,
    GetRecipeSchematic = function() return { name = "Strong Potion", reagentSlotSchematics = { { required = true, quantityRequired = 4, reagents = { { itemID = 77 } } }, { required = false } } } end }
C_Item = { GetItemNameByID = function() return "Herb" end, GetItemCount = function() return 1 end }
read() assert(#data.list == 6 and says("Explorer 7") and not says("Explorer 8") and says("Part 2") and says("3/5") and says("Strong Potion") and says("Herb") and says("1/4") and says(L.questsGoals))
assert(data.list[5].kind ~= "quest" and data.list[6].kind ~= "quest")
C_ContentTracking, C_TradeSkillUI = nil, nil read()

---------------------------------------------------------------------------
-- Questie
---------------------------------------------------------------------------
local untracked, focus, spotFor, breaks = {}, nil, {}, false
local modules = {
    QuestieTracker = { IsTrackedByQuestie = function(id) return not untracked[id] end, UntrackQuestId = function(_, id) untracked[id] = true end },
    QuestieDB = { GetQuest = function(id) return { id = id } end },
    ZoneDB = { GetUiMapIdByAreaId = function(_, area) return area end },
    DistanceUtils = { GetNearestSpawnForQuest = function(q) if breaks then error("changed") end local s = spotFor[q.id] if s then return { s[1], s[2] }, 10, s[3], s[4] or 50 end return nil, nil, nil, 999999999 end },
}
QuestieLoader = { ImportModule = function(_, name) return modules[name] or {} end }
Questie = { db = { char = {}, profile = { trackerEnabled = true } }, API = { isReady = false, SetFocusQuest = function(id) focus = id return true end, ClearFocusQuest = function() focus = nil end } }
Questie_BaseFrame = frames("Frame") Questie_BaseFrame.shown = true
W:Draw() assert(Questie_BaseFrame.shown == false and Questie_BaseFrame.alpha == 0)
read() assert(#data.list == 4) -- not ready yet: as without it
Questie.API.isReady = true read() assert(#data.list == 5 and byID(103)) -- follows all
spotFor[101] = { 50, 45, "Nightbane Worgen" }
for _ = 1, 20 do now = now + 1 data:Look() end
assert(math.abs(byID(101).distance - 50) < .01 and byID(101).spot.name == "Nightbane Worgen" and byID(101).number == 2)
assert(math.abs(byID(102).distance - 100) < .01) -- Questie knows nothing: the place of the game
spotFor[102] = { 1, 1, "x", 600000 } for _ = 1, 20 do now = now + 1 data:Look() end assert(math.abs(byID(102).distance - 100) < .01)
data:Focus(102) assert(focus == 102) data:Focus(102) assert(focus == nil)
data:Untrack(byID(103)) c:flush() assert(untracked[103] and not byID(103))
-- A camp with 40 monsters, 200 yards to the south, and a stray one beside the player: the goal is the camp, and it stays
-- where it is while the player walks to it, through it and out again.
local camp = { Id = 101, Objectives = { { Needed = 10, Collected = 7, spawnList = { [1] = { Name = "Nightbane Worgen", Spawns = { [10] = { { 50, 51 } } } } } },
    { Needed = 5, Collected = 5, spawnList = { [2] = { Name = "Boss", Spawns = { [10] = { { 50, 50 } } } } } } } }
local places = camp.Objectives[1].spawnList[1].Spawns[10]
for i = 0, 39 do places[#places + 1] = { 46 + i % 8, 68 + math.floor(i / 8) * 1.5 } end
local plainQuest = modules.QuestieDB.GetQuest
modules.QuestieDB.GetQuest = function(id) return id == 101 and camp or plainQuest(id) end
local function look(n) for _ = 1, n do now = now + 1 data:Look() end end
data:Focus(101) read() look(20)
local goal = byID(101).spot
assert(goal.name == "Nightbane Worgen" and goal.radius and goal.radius <= 70 and byID(101).distance > 180 and byID(101).distance < 240 and not byID(101).inside)
local north, west, entered, left = goal.north, goal.west, nil, nil
for step = 0, 110 do -- 5 yards at a time, with a turn to the side
    here = { 500 - step * 5, 500 + math.sin(step / 3) * 15, 0, 1 }
    look(3)
    if step % 7 == 0 then read() look(8) end
    local q = byID(101)
    assert(q.spot.north == north and q.spot.west == west, "the goal has moved")
    if q.inside then entered = entered or step assert(not left, "in and out") elseif entered then left = left or step end
end
assert(entered and left and left - entered > 15)
here = { north, west, 0, 1 } look(6) assert(says(L.questsHere) and byID(101).number == 1)
-- A second camp is a goal only when it is clearly nearer. A part that is done is none.
for i = 0, 19 do places[#places + 1] = { 10 + i % 5, 70 + math.floor(i / 5) } end
camp.Objectives[1].spawnList[3] = { Name = "Other", Spawns = {} } look(8)
here = { 280, 500, 0, 1 } look(6) assert(byID(101).spot.north == north)
here = { 280, 870, 0, 1 } look(12) assert(math.abs(byID(101).spot.west - 880) < 25 and byID(101).inside)
camp.Objectives[1].Collected = 10 look(8) assert(byID(101).spot.name ~= "Nightbane Worgen")
camp.Objectives[1].Collected = 7 places[1] = { -1, -1 } look(8) assert(byID(101).spot.name == "Nightbane Worgen" or byID(101).spot.name == "x" or byID(101).spot.north)
modules.QuestieDB.GetQuest = plainQuest here = { 500, 500, 0, 1 } data:Focus(101) read() look(20)
-- Something in Questie has changed: the places of the game, and nobody hears about it
said = {} breaks = true for _ = 1, 40 do now = now + 1 data:Look() end assert(#said == 0 and math.abs(byID(101).distance - 200) < .01)
modules.QuestieTracker.IsTrackedByQuestie = function() error("changed") end read() assert(#said == 0 and #data.list == 4)
modules.QuestieTracker = nil read() assert(#data.list == 4)
-- Both lists come back as they were: Questie hides the one of the game
ObjectiveTrackerFrame.shown = false
W:SetEnabled(false) assert(Questie_BaseFrame.shown and Questie_BaseFrame.alpha == 1 and ObjectiveTrackerFrame.shown == false)
W:SetEnabled(true) c:flush() assert(Questie_BaseFrame.shown == false)
Questie, QuestieLoader = nil, nil read()

---------------------------------------------------------------------------
-- Sizes: the text, its rows and the window, with one title that keeps the shape of its ends
---------------------------------------------------------------------------
local function tall() return W.root.h end
db.text, db.wide = 1, 230 W:ApplyTheme(ns.Neutral) local small, row = tall(), says("The Legend") assert(W.root.w == 230)
db.text = 2 W:ApplyTheme(ns.Neutral) assert(tall() > small * 1.7 and W.root.w == 230)
db.wide = 520 W:ApplyTheme(ns.Neutral) assert(W.root.w == 520 and W.header.h == 56)
local total = 0 for i, t in ipairs(W.banner) do total = total + t.w assert(t.h == 56 and (i == 2 or t.w == 112)) end assert(total == W.header.w)
db.text, db.wide = 1.2, 290 W:ApplyTheme(ns.Neutral)

---------------------------------------------------------------------------
-- An example, dragging, and nothing left to do
---------------------------------------------------------------------------
W:Example() assert(says("Digging Through the Ooze") and says("4/25") and not says("Worgen in the Woods slain")) W:Example() assert(not says("Digging Through the Ooze"))
local head = W.header head.scripts.OnDragStart() assert(W.dragging) W.root.left, W.root.bottom = 200, 300 head.scripts.OnDragStop() assert(not W.dragging and db.place.x > 0.19 and db.place.x < 0.2)
db.locked = true head.scripts.OnDragStart() assert(not W.dragging) W:Reset() assert(not db.place)
local before = log log = {} read() assert(W.root.shown == false and #data.near == 0) log = before read()

---------------------------------------------------------------------------
-- The guide on the minimap
---------------------------------------------------------------------------
Minimap = frames("Frame") Minimap:SetSize(198, 198) Minimap.GetWidth = function(self) return self.w end
local blob, painted = {}, 0
for _, kind in ipairs({ "Quest", "Task" }) do for _, name in ipairs({ "Inside", "Outside", "Ring" }) do
    Minimap["Set" .. kind .. "Blob" .. name .. "Texture"] = function() error("the minimap paints pictures of an addon green") end
    Minimap["Set" .. kind .. "Blob" .. name .. "Alpha"] = function(_, a) painted = painted + 1 blob[kind .. name] = a end
end end
C_Minimap = { GetViewRadius = function() return 150 end }
local facing = nil
GetCVarBool = function() return facing ~= nil end GetPlayerFacing = function() return facing end
ns.Skin = { IsSecret = function(v) return issecretvalue(v) end, Color = function() return 1, .5, .2 end, Clamp = function(v) return v end, Sign = function(t, name) t.sign = name return t end }
ns.Aura = { MEDIA = "M/" }
local part
local register = ns.Components.Register ns.Components.Register = function(_, p) part = p end
assert(loadfile("PythonUI/Skins/QuestGuide.lua"))("PythonUI", ns) ns.Components.Register = register
local options = {} for k, v in pairs(part.defaults) do options[k] = v end options.look = false -- the areas have a part of their own below
part:OnInitialize(options) part:SetScale(1) part:ApplyTheme(ns.Neutral) assert(painted == 0) -- off: nothing is touched
local look = { colors = {} }
part:SetEnabled(true) part:ApplyTheme(look, "DRUID", "FERAL") c:flush() assert(painted == 0 and data.free) -- the areas of the game stay untouched
-- A quest that is chosen in the game: the guide leads to it and the choice is let go, never in a fight, and not against who insists.
local gone, focus = 0, data.focus
C_SuperTrack.SetSuperTrackedQuestID = function(id) assert(id == 0 and not c.combat) gone, super = gone + 1, 0 end
InCombatLockdown = function() return c.combat or false end
local function choose(id) super = id now = now + 5 read() end
choose(102) assert(gone == 1 and super == 0) choose(102) assert(gone == 2)
c.combat = true choose(103) assert(gone == 2 and super == 103) c.combat = nil read() assert(gone == 3)
for _ = 1, 9 do super = 104 now = now + 0.1 data:Read() end assert(gone == 6 and super == 104) super = 0
-- The player chooses one on the map, and it is let go before the guide has looked: it is his way all the same.
local listens for _, f in ipairs(c.made) do if (f.watched or {}).SUPER_TRACKING_CHANGED then listens = f end end
assert(listens) now = now + 60 data.focus = nil super = 105
listens.scripts.OnEvent(listens, "SUPER_TRACKING_CHANGED") data:Read() assert(super == 0 and data.focus == nil)
c:flush() assert(data.focus == 105) listens.scripts.OnEvent(listens, "SUPER_TRACKING_CHANGED") c:flush() assert(data.focus == 105) gone = 6
options.chosen = false part:ApplyTheme(look, "DRUID", "FERAL") assert(not data.free) choose(102) assert(gone == 6) super = 0 options.chosen = true
options.hide = true part:ApplyTheme(look, "DRUID", "FERAL") c:flush() assert(painted == 6 and blob.QuestInside == 0 and blob.TaskRing == 0)
part:ApplyTheme(look, "DRUID", "FERAL") c:flush() assert(painted == 6) options.hide = false
data.focus = focus part:ApplyTheme(ns.Neutral) c:flush() read()
local function shown(path) local t = {} for _, f in ipairs(made) do if f.path == "M/" .. path and f.shown then t[#t + 1] = f end end return t end
local root = Minimap for _, f in ipairs(made) do if f.parent == Minimap then root = f end end
-- North of the player is up, 100 yards to the east lies the first quest, on the map.
local function at(x, y, f) return math.abs(f.x - x) < 1 and math.abs(f.y - y) < 1 end
base.SetPoint = base.SetPoint
part:Draw()
local function signs() local t = {} for _, f in ipairs(root.signs) do if f.shown then t[#t + 1] = f end end return t end
local function redraw() part:ApplyTheme(ns.Neutral) part:Draw() end
local function line() return root.line.shown and root.line.goal.text .. " | " .. root.line.distance.text end
-- The quest that is followed is lit and stands at its place. The others are off the map: nothing of them.
local now102 = signs() assert(byID(102).number == 1 and #now102 == 1 and now102[1].lit and at(66, 0, now102[1]) and now102[1].quests[1] == byID(102))
-- The arrow points there although the quest is on the map, and its distance stands clear of the sign.
assert(root.arrow.shown and at(90, 0, root.arrow) and root.far.shown and root.far.text == "100 yd" and at(38, 0, root.far)) -- beside the sign, which is wide
assert(#shown("QuestChevron.tga") == 1 and line():find("100 yd", 1, true), line())
-- The map turns: the player looks to the east, and the quest is ahead of him.
facing = -math.pi / 2 part:Draw() assert(at(0, 66, signs()[1]))
facing = c.secret part:Draw() assert(#signs() == 0) facing = nil part:Draw() assert(#signs() == 1)
-- Off the map: at the edge with an arrow that points there, lower at the top because of the emblem.
C_Minimap.GetViewRadius = function() return 60 end part:Draw()
local one = signs()[1] assert(#signs() == 1 and at(72, 0, one) and root.arrow.shown and at(90, 0, root.arrow) and math.abs(root.arrow.turned + math.pi / 2) < .001)
facing = -math.pi / 2 part:Draw() assert(at(0, 59, one) and at(0, 77, root.arrow) and math.abs(root.arrow.turned) < .001) facing = nil
C_Minimap.GetViewRadius = function() return c.secret end part:Draw() assert(#signs() == 0 and not root.arrow.shown) C_Minimap.GetViewRadius = function() return 60 end part:Draw()
-- A larger view: all of them at their places, only one lit. The trail is there only for who wants it.
C_Minimap.GetViewRadius = function() return 600 end part:Draw()
do
    local lit = 0 for _, f in ipairs(signs()) do if f.lit then lit = lit + 1 end end
    assert(#signs() >= 3 and lit == 1 and root.arrow.shown and #shown("QuestChevron.tga") == 1 and at(62, 0, root.far), #signs() .. " " .. lit .. tostring(root.arrow.shown) .. #shown("QuestChevron.tga") .. #data.list)
    C_Minimap.GetViewRadius = function() return 60 end options.arrow = false redraw() assert(not root.arrow.shown and not root.far.shown) options.arrow = true
    -- Once the player is there, it points to nothing.
    local was = here[2] here[2] = byID(102).spot.west + 10 data:Look() redraw() assert(not root.arrow.shown and not root.far.shown) here[2] = was data:Look()
    -- A long name is cut, what is done of it never
    byID(102).objectives, was = { { text = "Pygmy Venom Web Spider slain", have = 9, need = 15 } }, byID(102).objectives local done = byID(102).done byID(102).done = nil redraw()
    assert(root.line.goal.text == "Pygmy Venom Web Spider slain" and root.line.distance.text == "9/15   100 yd", line()) byID(102).objectives, byID(102).done = was, done
    options.path = true redraw() assert(#shown("QuestChevron.tga") == 7, #shown("QuestChevron.tga")) -- six and the arrow
    byID(102).inside = true redraw() assert(#shown("QuestChevron.tga") == 0 and line():find(L.questsHere, 1, true), #shown("QuestChevron.tga") .. tostring(line())) byID(102).inside = nil options.path = false
    -- The same place: one sign for all of them, and its tooltip tells about each
    local kept = {} for _, q in ipairs(data.list) do if q.spot then kept[q] = { q.spot.north, q.spot.west } q.spot.north, q.spot.west = here[1] + 30, here[2] end end
    redraw() assert(#signs() == 1 and #signs()[1].quests >= 3)
    for q in pairs(kept) do q.spot.north = here[1] + 4 end redraw() -- so close that it would cover the arrow of the player: gone
    assert(#signs() == 0)
    -- On the way there it stays at its real place and gets smaller. It never walks along with the player.
    local before for yards = 24, 1, -1 do
        for q in pairs(kept) do q.spot.north = here[1] + yards end redraw()
        local sign = signs()[1] local reach = yards / 60 * 99
        if sign then assert(math.abs(sign.x) < .01 and math.abs(sign.y - reach) < .01 and sign.y - sign.size / 2 >= 7.99 and sign.size <= (before or 20), yards .. " " .. sign.y .. " " .. sign.size) before = sign.size
        else assert(reach < 13, reach) end
    end
    assert(before and before < 20)
    -- The area counts, not a point in it: 100 to 200 yards to the east. The arrow and the line tell the way to its edge.
    local function again() local mine = data.outline part:ApplyTheme(ns.Neutral) data.outline = mine part:Draw() end
    local outline, lead = data.outline, data:First() local done, old = lead.done, here[2] lead.done = nil
    local e = old data.outline = function(id) return id == lead.id and { { { here[1] - 50, e - 100 }, { here[1] - 50, e - 200 }, { here[1] + 50, e - 200 }, { here[1] + 50, e - 100 } }, world = here[4] } or nil end
    for q in pairs(kept) do q.spot.north, q.spot.west = here[1], e - 150 end
    data:Look() again() assert(math.abs(lead.distance - 100) < .01 and not lead.inside and root.arrow.shown and root.far.text == "100 yd" and at(90, 0, root.arrow) and line():find("100 yd", 1, true))
    here[2] = e - 101 data:Look() again() assert(lead.inside and not root.arrow.shown and not root.far.shown and line():find(L.questsHere, 1, true))
    here[2] = e - 95 data:Look() again() assert(lead.inside and not root.arrow.shown) -- at the edge nothing flickers
    here[2] = e - 80 data:Look() again() assert(not lead.inside and root.arrow.shown and root.far.text == "20 yd")
    here[2] = old data.outline, lead.done = outline, done data:Look()
    for q in pairs(kept) do q.spot.north, q.spot.west = here[1] + 30, here[2] end redraw()
    local tip, told = GameTooltip, {}
    GameTooltip = setmetatable({ SetText = function(_, t) told[#told + 1] = t end, AddLine = function(_, t) told[#told + 1] = t end }, { __index = function() return function() end end })
    signs()[1].scripts.OnEnter() signs()[1].scripts.OnLeave() GameTooltip = tip
    local all = table.concat(told, "\n") assert(all:find("Worgen", 1, true) and all:find("yd", 1, true), all)
    for q, at in pairs(kept) do q.spot.north, q.spot.west = at[1], at[2] end
    -- A click follows that quest, a second one the nearest again. At one place each click takes the next one.
    local focus, sign = data.focus, signs()[1] data.focus = nil
    local pair = { sign.quests[1], sign.quests[2] } sign.quests = { pair[1], pair[2] }
    sign.scripts.OnClick() assert(data.focus == pair[1].id and data:First() == pair[1]) sign.quests = { pair[1], pair[2] }
    sign.scripts.OnClick() assert(data.focus == pair[2].id) sign.quests = { pair[1], pair[2] }
    sign.scripts.OnClick() assert(data.focus == nil) sign.quests = { { kind = "body", id = "body" } } sign.scripts.OnClick() assert(data.focus == nil)
    data.focus = focus sign.quests = {} data:Look() redraw()
    -- The signs of the game, as soon as it has them
    C_Texture = { GetAtlasInfo = function(name) return { width = name:find("Icon") and 14 or 32, height = name:find("Icon") and 14 or 32 } end }
    local atlas = base.SetAtlas base.SetAtlas = function(self, name) self.atlas = name end
    local icon = data:NewIcon(root) data:Dress(icon, { kind = "quest" }, true, 20) assert(icon.base.atlas == "UI-QuestPoi-QuestNumber-SuperTracked" and icon.sign.atlas == "Quest-In-Progress-Icon-Brown" and icon.base.w == 32 and icon.w == 20)
    data:Dress(icon, { kind = "quest", done = true }, false, 10) assert(icon.base.atlas == "UI-QuestPoi-QuestNumber" and icon.sign.atlas == "UI-QuestIcon-TurnIn-Normal" and icon.base.w == 16 and icon.sign.shown)
    C_Texture.GetAtlasInfo = function() return nil end data:Dress(icon, { kind = "quest", done = true }, true, 10) assert(icon.text.text == "?" and not icon.sign.shown)
    C_Texture, base.SetAtlas = nil, atlas
    -- The line stands below the plate, and inside the map where the tracker is in its way.
    local info, box = ns.InfoPlate, W.Box
    local under = CreateFrame("Frame") ns.InfoPlate = { Bottom = function() return under end }
    root.line.GetWidth = function(self) return self.w end root.line.GetLeft, root.line.GetTop, root.line.GetEffectiveScale = function() return 500 end, function() return 300 end, function() return 1 end
    local to, scaled, high = nil, rawget(UIParent, "GetEffectiveScale"), rawget(UIParent, "GetHeight") root.line.SetPoint = function(_, _, other) to = other end
    UIParent.GetEffectiveScale, UIParent.GetHeight = function() return 1 end, function() return 768 end
    W.Box = function() return nil end byID(102).title = "A" root.line.said = nil redraw() assert(to == under)
    W.Box = function() return { 520, 470, 200, 200 } end root.line.said = nil redraw() assert(to == Minimap)
    ns.InfoPlate, W.Box, UIParent.GetEffectiveScale, UIParent.GetHeight = info, box, scaled, high
end
C_Minimap.GetViewRadius = function() return 60 end read() redraw()
-- The tracker has the same signs. A click on one follows that quest, a second click the nearest one again.
do
    local icons = {} for _, f in ipairs(made) do if f.kind and f.base and f.sign and f.scripts.OnClick and f.shown ~= false then icons[#icons + 1] = f end end
    assert(#icons >= 3)
    local before, hit = data.focus, false
    for _, icon in ipairs(icons) do
        icon.scripts.OnClick()
        if data.focus and data.focus ~= before then hit = true assert(data:First().id == data.focus) data:Focus(data.focus) break end
    end
    assert(hit) data.focus = before read() redraw()
end
-- The button in the title of the tracker: off and on again at once, also in a fight and after it was off in the settings.
local set, wrote = ns.Components.Set, {}
ns.Components.Set = function(_, id, key, value) assert(id == "questGuide") options[key], wrote[key] = value, value return true end
W:Draw() assert(part:IsOn() and W.guide.icon.alpha == 1 and W.guide.shown) c:flush() assert(root.shown)
c.combat = true W.guide.scripts.OnClick() assert(not part:IsOn() and wrote.ways == false and root.shown == false and W.guide.icon.alpha == 0.6 and says("The Legend")) c.combat = nil
W.guide.scripts.OnClick() c:flush() assert(part:IsOn() and root.shown and W.guide.icon.alpha == 1)
part:SetEnabled(false) W:Draw() assert(W.guide.icon.alpha == 0.6) W.guide.scripts.OnClick() c:flush() assert(wrote.enabled and root.shown)
ns.Components.Set = set
---------------------------------------------------------------------------
-- The areas of the quests: their outline is asked for, point by point, and drawn in the round map
---------------------------------------------------------------------------
do
    local plain, whole, alphas, answers = CreateFrame, base.SetPoint, 0, true
    local asked, drawnID, mapped, seen = 0, nil, nil, {}
    -- 300 to 500 yards of an L, and a round part apart from it. In parts of the map, from the upper left
    local function inside(x, y)
        if x >= .55 and x <= .75 and y >= .45 and y <= .52 or x >= .55 and x <= .60 and y >= .45 and y <= .65 then return true end
        return (x - .40) ^ 2 + (y - .40) ^ 2 < .03 ^ 2
    end
    local kind = "good"
    CreateFrame = function(k, ...)
        if k == nil then return plain() end
        if k == "QuestPOIFrame" and kind == "missing" then error("no such frame") end
        local f = plain(k, ...)
        if k == "QuestPOIFrame" then
            seen[#seen + 1] = f
            f.GetRect = function() return 0, 0, 1002, 668 end
            f.SetMapID = function(_, id) mapped = id end
            f.DrawNone = function() drawnID = nil end
            f.DrawBlob = function(_, id, on) assert(on and f.shown and mapped) drawnID = id end
            f.UpdateMouseOverTooltip = function(_, x, y)
                asked = asked + 1
                if kind == "always" then return drawnID end
                if kind == "secret" then return c.secret end
                if kind == "good" and drawnID == 102 and mapped == 10 and inside(x, y) then return 102, 1 end
            end
        end
        f.CreateLine = function(self) local l = child(self) l.isLine = true
            l.SetStartPoint = function(_, _, _, x, y) l.x1, l.y1 = x, y end l.SetEndPoint = function(_, _, _, x, y) l.x2, l.y2 = x, y end
            l.SetThickness = function(_, w) l.wide = w end return l end
        return f
    end
    base.SetColorTexture = base.SetColorTexture or function() end
    local function fresh(what)
        kind, painted, asked, seen, mapped, made = what, 0, 0, {}, nil, made
        local mine ns.Components.Register = function(_, p) mine = p end
        assert(loadfile("PythonUI/Skins/QuestGuide.lua"))("PythonUI", ns) ns.Components.Register = register
        local o = {} for k, v in pairs(mine.defaults) do o[k] = v end o.ways, o.chosen = false, false
        local first = #made
        mine:OnInitialize(o) mine:SetScale(1) mine:SetEnabled(true) mine:ApplyTheme(look, "DRUID", "FERAL") read()
        local zone for i = first + 1, #made do if made[i].parent == Minimap and made[i].ground then zone = made[i] end end
        return mine, zone, o
    end
    local function run(zone, frames) for _ = 1, frames do now = now + .02 zone.scripts.OnUpdate(zone, .04) end c:flush() end
    onMap[10][1].x, onMap[10][1].y = .6, .5 facing = nil C_Minimap.GetViewRadius = function() return 200 end read()
    -- Only the area of the quest that is followed
    data.focus = 102 local mine, zone, o = fresh("good")
    assert(zone and painted == 0) run(zone, 3) assert(painted == 0 and zone.strokes == 0) -- blue until there is something else
    run(zone, 400) assert(asked > 5000 and painted == 3 and blob.QuestOutside == 0 and zone.strokes > 8 and zone.stripes > 20, zone.strokes)
    assert(seen[1].shown == false and drawnID == nil)
    -- Every line lies on the outline (99 units are 200 yards) and within the ring, every stripe within the area.
    local unit = 99 / 200
    local function place(x, y) return .5 + x / unit / 1000, .5 - y / unit / 1000 end
    local function near(x, y) local a, b = place(x, y) local yes, no
        for i = 0, 15 do local w = i * math.pi / 8 if inside(a + math.cos(w) * .006, b + math.sin(w) * .006) then yes = true else no = true end end return yes and no end
    for i = 1, zone.strokes do local l = zone.lines[i][2]
        local mx, my = (l.x1 + l.x2) / 2, (l.y1 + l.y2) / 2
        assert(near(mx, my), mx .. " " .. my) assert(math.sqrt(l.x1 ^ 2 + l.y1 ^ 2) < 99 and math.sqrt(l.x2 ^ 2 + l.y2 ^ 2) < 99 and l.shown) end
    local sum = 0 for i = 1, zone.stripes do local t = zone.ground[i] assert(t.shown and inside(place(t.x + t.w / 2, t.y))) sum = sum + t.w * t.h end
    local real = 0 for x = -97, 97 do for y = -97, 97 do if x * x + y * y < 97.5 ^ 2 and inside(place(x, y)) then real = real + 1 end end end
    assert(math.abs(sum - real) < real * .06, sum .. " " .. real)
    -- Nothing moves: nothing is asked or drawn. A turn of the map turns the picture. Out of sight: all hidden.
    local before = asked run(zone, 50) assert(asked == before)
    local x1, y1 = zone.lines[1][2].x1, zone.lines[1][2].y1
    facing = math.pi / 2 run(zone, 2) local l = zone.lines[1][2] assert(math.abs(l.x1 - y1) < 1 and math.abs(l.y1 + x1) < 1) facing = nil
    -- A small step moves the whole picture and nothing in it; a larger one draws it anew. Both show the same place.
    run(zone, 2) local line, places = zone.lines[1][2], 0 local x0, y0, set = line.x1, line.y1, line.SetStartPoint
    line.SetStartPoint = function(...) places = places + 1 return set(...) end
    here[1], here[2] = 501, 501 run(zone, 1) assert(places == 0 and line.x1 == x0 and math.abs(zone.x - unit) < .001 and math.abs(zone.y + unit) < .001)
    here[1], here[2] = 504, 504 run(zone, 1) assert(places == 1 and zone.x == 0 and zone.y == 0 and math.abs(line.x1 - x0 - 4 * unit) < .01 and math.abs(line.y1 - y0 + 4 * unit) < .01)
    here[1], here[2] = 500, 500
    here[1] = 5 run(zone, 2) assert(zone.strokes == 0 and zone.stripes == 0 and zone.lines[1][1].shown == false and zone.ground[1].shown == false) here[1] = 500
    -- In the middle of a large area: the ground fills the map, no outline.
    C_Minimap.GetViewRadius = function() return 10 end here[1], here[2] = 520, 420 run(zone, 2) assert(zone.strokes == 0 and zone.stripes == 65) here[1], here[2] = 500, 500
    C_Minimap.GetViewRadius = function() return c.secret end run(zone, 2) assert(zone.stripes == 0) C_Minimap.GetViewRadius = function() return 200 end run(zone, 2) assert(zone.stripes > 20)
    -- A part of the quest is done and its area is gone.
    kind = "none" for _, q in ipairs(log) do if q.questID == 102 then q.goals = { { text = "Gone", finished = true } } end end
    read() run(zone, 400) assert(zone.strokes == 0) mine:SetEnabled(false) assert(zone.shown == false)
    -- Whatever fails: the blue areas stay, the game is asked a few times only, and nothing is reported.
    for _, what in ipairs({ "missing", "always", "secret", "none" }) do
        mine, zone, o = fresh(what) run(zone, 400) now = now + 100 run(zone, 400) now = now + 100 run(zone, 400)
        assert(painted == 0 and zone.strokes == 0 and #seen <= 1, what) mine:SetEnabled(false)
    end
    -- Off: no frame at all
    mine, zone, o = fresh("good") o.look = false mine:ApplyTheme(look, "DRUID", "FERAL") assert(zone.shown == false and painted == 0) mine:SetEnabled(false)
    data.focus = nil CreateFrame = plain C_Minimap.GetViewRadius = function() return 60 end onMap[10][1].x, onMap[10][1].y = .8, .5 read()
    part:SetEnabled(true) c:flush()
end
options.numbers, options.distance, options.path, options.arrow = false, false, false, false part:ApplyTheme(ns.Neutral) assert(root.shown == false)
options.numbers = true part:ApplyTheme(ns.Neutral) c:flush() assert(root.shown)
-- As a ghost: only the way to the body, whole, even while the guide is off. The zone may not know it, the continent does.
do
    local ghost, corpse = true, { [20] = { x = .5, y = .8 } }
    UnitIsGhost = function() return ghost end
    C_DeathInfo = { GetCorpseMapPosition = function(map) return corpse[map] end }
    C_Map.GetMapInfo = function(map) return { parentMapID = map == 10 and 20 or 0 } end
    options.ways = false part:ApplyTheme(ns.Neutral) data:Look() part:Draw()
    assert(data.body and #data.near == 1 and math.abs(data.body.distance - 300) < .01 and root.shown and signs()[1].skull.shown)
    assert(#signs() == 1 and #shown("QuestChevron.tga") == 7 and line() == L.guideBody .. " | 300 yd", line())
    c.place = "pvp" data:Look() assert(not data.body and root.shown == false) c.place = nil
    corpse[20] = nil data:Look() assert(not data.body) corpse[10] = { x = c.secret, y = 0 } data:Look() assert(not data.body) corpse[10] = { x = .5, y = .8 } data:Look() assert(data.body)
    options.body = false part:ApplyTheme(ns.Neutral) data:Look() assert(not data.body and root.shown == false) options.body = true
    options.ways = true part:ApplyTheme(ns.Neutral) data:Look() part:Draw() assert(data.body and root.shown)
    ghost = false data:Look() part:Draw() assert(not data.body and #data.near == 3 and #signs() == 1 and not signs()[1].skull.shown)
    UnitIsGhost, C_DeathInfo = nil, nil
end
part:SetEnabled(false) assert(root.shown == false)
-- The quest that was clicked is always there, also one that is not followed.
watched[103] = nil read() assert(not byID(103)) data:Focus(103) read() assert(byID(103) and byID(103).number == 1) data:Focus(103) read() assert(not byID(103))
-- The party: names and progress in one line, only names when the game tells no more, and nothing in a raid.
do
    local units, on, told, raid = { party1 = { "Toren", "WARRIOR" }, party2 = { "Mira", "ROGUE" }, party3 = { "Ilse", "MAGE" } }, { party3 = true }, nil, false
    UnitExists = function(u) return units[u] ~= nil end UnitName = function(u) return units[u][1] end UnitClass = function(u) return units[u][2], units[u][2] end
    IsInRaid = function() return raid end RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" } }
    C_QuestLog.IsUnitOnQuest = function(u, id) return id == 101 and on[u] or false end
    local asks = 0
    C_TooltipInfo = { GetQuestPartyProgress = function(id) asks = asks + 1 if id == 101 then return told end end }
    local news for _, f in ipairs(made) do if f.watched and f.watched.GROUP_ROSTER_UPDATE then news = f end end
    read() assert(says(L.questsParty:format("Ilse")))
    told = { lines = { { type = 17, leftText = "Worgen" }, { type = 18, leftText = "|cffffffffToren|r" }, { type = 8, leftText = " - Nightbane Worgen: 3/10" }, { type = 8, leftText = "Boss slain: 1/1" },
        { type = 18, leftText = "Mira-Realm" }, { type = 8, leftText = "10/10 Nightbane Worgen" }, { type = 18, leftText = "Stranger" }, { type = 8, leftText = "1/9 x" }, { type = c.secret, leftText = c.secret } } }
    news.scripts.OnEvent(news, "UNIT_QUEST_LOG_CHANGED", "party1") c:flush()
    assert(says("Toren 4/11, |cfffff468Mira|r " .. L.questsPartyDone .. ", Ilse"))
    asks = 0 W:Draw() W:Draw() assert(asks == 0) -- asked again only after news
    raid = true read() assert(not says("Toren")) raid = false read() assert(says("Toren"))
    db.party = false W:ApplyTheme(ns.Neutral) assert(not says("Toren")) db.party = true
    UnitExists, C_TooltipInfo, IsInRaid = nil, nil, nil W:ApplyTheme(ns.Neutral)
end
-- Both off: nothing listens any more.
W:SetEnabled(false) assert(#data.list == 0) data:Soon() assert(c:flush() == 0)
---------------------------------------------------------------------------
-- Every "local x = ns.Something" at the head of a file finds it: in the order in which the game loads the files.
---------------------------------------------------------------------------
do
    local place, files, sets = {}, {}, {}
    local function text(path) local f = assert(io.open("PythonUI/" .. path, "rb"), path) local all = f:read("*a"):gsub("\r", "") f:close() return all end
    for xml in text("PythonUI.toc"):gmatch("\n([%w/]+%.xml)") do
        local folder = xml:match("^(.*/)")
        for file in text(xml):gmatch('<Script file="([^"]+)"') do files[#files + 1] = folder .. file place[folder .. file] = #files end
    end
    assert(#files > 100 and place["Core/QuestData.lua"] < place["Skins/QuestGuide.lua"])
    for i, file in ipairs(files) do for name in text(file):gmatch("\nns%.(%u%w+) =") do sets[name] = math.min(sets[name] or 9999, i) end end
    for i, file in ipairs(files) do
        for left, right in ("\n" .. text(file)):gmatch("\nlocal ([%w_, ]+) = ([^\n]+)") do
            if not right:find("function") and not right:find("%(") then
                for name in right:gmatch("ns%.(%u%w+)") do assert(not sets[name] or sets[name] <= i, file .. " needs " .. name .. " before it is there") end
            end
        end
    end
end
print = plainPrint
for name in pairs(_G) do if globals[name] == nil then _G[name] = nil end end
for name, value in pairs(globals) do _G[name] = value end
