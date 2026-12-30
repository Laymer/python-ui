-- Battlegrounds: bases, flags, timers, who wins, reloads, secret values, the window, its example and the recording.
local c, ns = ...
local names = { "GetTime", "GetInstanceInfo", "C_AreaPoiInfo", "C_UIWidgetManager", "C_PvP", "GetServerTime", "GetBattlefieldArenaFaction",
    "UnitExists", "UnitFactionGroup", "UnitName", "UnitPvpClassification", "print" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local said = {}
print = function(_, text) said[#said + 1] = text end

local now, server, instance, duration, over = 1000, 50000, nil, 0, false
local points, bar, row, icons, units = {}, nil, nil, {}, {}
GetTime = function() return now end
GetServerTime = function() return server end
GetInstanceInfo = function() return "x", instance and "pvp" or "none", 0, "", 0, 0, false, instance end
GetBattlefieldArenaFaction = function() return 1 end
C_PvP = { GetActiveMatchDuration = function() return duration end, IsMatchComplete = function() return over end, GetActiveMatchWinner = function() return 1 end }
C_AreaPoiInfo = {
    GetAreaPOIForMap = function() local ids = {} for id in pairs(points) do ids[#ids + 1] = id end return ids end,
    GetAreaPOIInfo = function(_, id) return points[id] end,
}
C_UIWidgetManager = {
    GetTopCenterWidgetSetID = function() return 1 end,
    GetAllWidgetsBySetID = function() local all = {} for id in pairs(icons) do all[#all + 1] = { widgetID = id, widgetType = 0 } end
        if row then all[#all + 1] = { widgetID = 7860, widgetType = 14 } end return all end,
    GetIconAndTextWidgetVisualizationInfo = function(id) return icons[id] end,
    GetDoubleStatusBarWidgetVisualizationInfo = function(id) if id == 7467 then return bar end end,
    GetDoubleStateIconRowVisualizationInfo = function(id) if id == 7860 or id == 1645 then return row end end,
}
UnitExists = function(unit) return units[unit] ~= nil end
UnitFactionGroup = function(unit) return units[unit] and units[unit].side or "Alliance" end
UnitName = function(unit) return units[unit] and units[unit].name end
UnitPvpClassification = function(unit) return units[unit] and units[unit].flag end

local make = CreateFrame
local function child(parent)
    local f = make()
    f.parent = parent
    f.CreateFontString, f.CreateTexture = child, child
    return f
end
CreateFrame = function(_, _, parent) return child(parent) end
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local B, W, L = ns.Battle, ns.BattleWindow, ns.L
local function pass(seconds) now, server = now + seconds, server + seconds if type(duration) == "number" and duration > 0 then duration = duration + seconds end end
local function enter(id) instance = id B:Check() end
local function look(seconds) pass(seconds or 0) B:Poll() end
local function near(a, b, by) return a and math.abs(a - b) < (by or .01) end
local function left(key) local timer = B.timers[key] return timer and timer.ends - now end
-- What can be read in the window: every text that is shown
local function visible(f)
    while f do
        if f.shown == false then return false end
        f = f.parent
    end
    return true
end
local function says(text)
    for _, f in ipairs(c.made) do
        if type(f.text) == "string" and f.text:find(text, 1, true) and visible(f) then return true end
    end
end

-- Outside there is no window and no work.
assert(not B.map and not W.root)
B:Poll()
enter(nil)
assert(not W.root)

---------------------------------------------------------------------------
-- Arathi Basin
---------------------------------------------------------------------------
local function base(id, name, icon) points[id] = { name = name, textureIndex = icon } end
base(1, "Stables", 36) base(2, "Farm", 31) base(3, "Blacksmith", 26) base(4, "Lumber Mill", 21) base(5, "Gold Mine", 16)
bar = { leftBarValue = 0, rightBarValue = 0, leftBarMax = 2000 }
enter(529)
assert(B.map.id == "ab" and W.root.shown and #B.bases == 5 and B.bases[1].name == "Blacksmith" and next(B.timers) == nil)
assert(says("Arathi Basin") and says("Stables") and not B:Race())
duration = 10
base(1, "Stables", 37) base(2, "Farm", 34)
look()
assert(near(left("base:Stables"), 61) and B.timers["base:Stables"].side == "alliance" and B.timers["base:Farm"].side == "horde")
assert(says("1:01") and says("Match time 0:10"))
look(30)
assert(near(left("base:Stables"), 31)) -- it goes on, it does not start again
-- Defended: no timer. The other side attacks: a new one. Captured: gone.
base(2, "Farm", 35) look() assert(not B.timers["base:Farm"] and B:Held("horde") == 1)
base(1, "Stables", 39) look() assert(near(left("base:Stables"), 61) and B.timers["base:Stables"].side == "horde")
base(1, "Stables", 38) look() assert(not B.timers["base:Stables"] and B:Held("alliance") == 1)
-- The game is late: the timer waits at zero for a moment, then it goes.
base(3, "Blacksmith", 27) look() pass(61) look() assert(left("base:Blacksmith") == 0 and says("0:00"))
look(5) assert(not B.timers["base:Blacksmith"])
base(3, "Blacksmith", 28) look()
assert(B:Held("alliance") == 2 and B:Held("horde") == 1)

-- 2 against 1: 2000 points in 1800 seconds, the Horde then has 1500.
local race = B:Race()
assert(race.winner == "alliance" and near(race.seconds, 1800) and race.loser == 1500)
assert(B:Need() == 3 and says("You win in 30:00") and says("(2000 : 1500)") and says("Hold 3 bases to win, you have 2"))
bar = { leftBarValue = 500, rightBarValue = 1900, leftBarMax = 2000 } look()
race = B:Race() assert(race.winner == "horde" and near(race.seconds, 120) and race.loser == 630 and says("You lose in 2:00"))
assert(B:Need() == 5)
-- Both the same: no winner yet. No bases: none.
bar = { leftBarValue = 100, rightBarValue = 100, leftBarMax = 2000 } base(3, "Blacksmith", 26) look() assert(not B:Race())
base(1, "Stables", 36) base(2, "Farm", 31) look() assert(not B:Race())
-- The score moves faster than the list says: what was measured counts, but only for the same number of bases.
base(1, "Stables", 38) look()
for i = 1, 6 do bar = { leftBarValue = 100 + i * 10, rightBarValue = 100, leftBarMax = 2000 } look(5) end
assert(near(B:Rate("alliance", 1), 2) and near(B:Rate("alliance", 2), 10 / 9))
for i = 1, 3 do bar = { leftBarValue = 160 + i * 10, rightBarValue = 100, leftBarMax = 2000 } look(12) end
base(2, "Farm", 33) look() assert(near(B:Rate("alliance", 2), 10 / 9))

-- Secret values and empty answers: nothing breaks, nothing is guessed.
local before = #said
bar = { leftBarValue = c.secret, rightBarValue = 5, leftBarMax = 2000 } look() assert(B.score.alliance == 190)
base(1, c.secret, 38) base(2, "Farm", c.secret) points[9] = c.secret look()
points = {} look() assert(#B.bases > 0)
duration = c.secret look() assert(not B:Clock()) W:Tick()
duration = 700
bar = nil look()
local ask = C_AreaPoiInfo.GetAreaPOIForMap
C_AreaPoiInfo.GetAreaPOIForMap = function() error("refused") end look()
C_AreaPoiInfo.GetAreaPOIForMap = function() return c.secret end look()
C_AreaPoiInfo.GetAreaPOIForMap = ask
assert(#said == before)
-- Without points on the map the row of icons tells the bases.
row = { leftIcons = { { iconState = 2, state2Tooltip = "a" }, { iconState = 0, state2Tooltip = "b" } }, rightIcons = { { iconState = 0, state2Tooltip = "a" }, { iconState = 1, state2Tooltip = "b" } } }
look() assert(#B.bases == 2 and B.bases[1].side == "alliance" and B.bases[2].by == "horde" and B.bases[1].name == "Base 1")
row = nil

---------------------------------------------------------------------------
-- A reload, and joining late
---------------------------------------------------------------------------
enter(nil) assert(not W.root.shown and not B.map)
base(1, "Stables", 36) base(2, "Farm", 31)
duration = 100 enter(529)
base(1, "Stables", 37) look() pass(20) B:Save()
assert(ns.character.battle.timers["base:Stables"])
local saved = ns.character.battle
B:Clear() pass(5) enter(529)
assert(near(left("base:Stables"), 36) and ns.character.battle == nil)
B:Clear() enter(529) assert(not B.timers["base:Stables"] and B.bases[2].by == "alliance", "an attack with an unknown start has no time")
ns.character.battle = saved B:Clear() pass(3000) duration = 100 enter(529) assert(not next(B.timers), "another match")
ns.character.battle = { map = "ab", began = "x", timers = 5 } B:Clear() enter(529) ns.character.battle = 7 B:Clear() enter(529)
ns.character.battle = nil
-- The end stops everything.
base(2, "Farm", 34) look() assert(left("base:Farm"))
over = true look() assert(B.over and not next(B.timers) and not B:Race() and W.root.shown)
B:Save() assert(ns.character.battle == nil)
over = false B:Check() assert(B.over) B:Check(true) assert(not B.over and B.map and W.root.shown) -- the next match on the same map
enter(nil)

---------------------------------------------------------------------------
-- Darkspear Islands: the row of icons and the flag
---------------------------------------------------------------------------
points = {} base(8768, "Camp", nil) base(8771, "Ruins", nil)
local function islands(a, h) -- "2010f1" is camp, ruins, tower, cove, flag
    local function side(states)
        local result = {}
        for i, name in ipairs({ "has Camp", "has Ruins", "has Tower", "has Cove", "" }) do result[i] = { iconState = tonumber(states:sub(i, i)), state2Tooltip = name } end
        return result
    end
    row = { leftIcons = side(a), rightIcons = side(h) }
end
local function points2(a, h) bar = { leftBarValue = a, rightBarValue = h, leftBarMax = 2000 } end
islands("00000", "00000") points2(0, 0) duration = 5
enter(2997)
assert(B.map.id == "ds" and #B.bases == 4 and B.bases[2].name == "Ruins" and B.bases[3].name == "Base 3" and B.flagsKnown)
islands("10000", "00000") look() assert(near(left("base:Camp"), 60))
islands("20001", "00000") look() assert(not B.timers["base:Camp"] and B.carrying.alliance and says("Flag: ") and says("carried by the Alliance"))
units.arena1 = { side = "Alliance", name = "Runner" } look() assert(B.carriers.alliance.name == "Runner" and says("Flag: Runner"))
units.arena1.name = c.secret look() assert(B.carriers.alliance and says("carried by the Alliance"))
units.arena1 = nil
-- A capture: the score jumps, at the same time or a moment before
points2(80, 0) look() assert(not B.timers.flag)
islands("20000", "00000") look(1) assert(near(left("flag"), 23) and not B.timers["flag:alliance"] and not says("carried by"))
-- Somebody takes it again: no timer
islands("20001", "00000") look(20) assert(not B.timers.flag)
islands("20000", "00000") look() points2(160, 0) look(.5) assert(near(left("flag"), 24))
look(30)
-- Dropped: no points
islands("20000", "00001") look() islands("20000", "00000") look() assert(not B.timers["flag:horde"])
look(1) assert(near(left("flag:horde"), 11) and says(L.battleFlagDropped))
look(12) assert(not B.timers["flag:horde"])
-- A flag does not count as speed.
assert(near(B:Rate("alliance", 1), 1))
race = B:Race() assert(race.winner == "alliance" and near(race.seconds, 1840, 2))
enter(nil)

---------------------------------------------------------------------------
-- Warsong Gulch
---------------------------------------------------------------------------
bar, row, points = nil, nil, {}
local function gulch(a, aState, h, hState)
    icons = { [20] = { text = h .. "/3", state = hState, orderIndex = 2 }, [21] = { text = a .. "/3", state = aState, orderIndex = 1 },
        [22] = { text = "Time: 20", state = 1, orderIndex = 0 } }
end
gulch(0, 1, 0, 1) duration = 0 enter(489)
assert(B.score.alliance == 0 and B.score.max == 3 and says("Alliance flag: at its base") and says("Horde flag: at its base") and not B:Need() and not B:Race())
gulch(0, 2, 0, 1) units.raid3 = { side = "Alliance", name = "Friend", flag = 1 } units.raid2 = { side = "Alliance", name = "Nobody" } look()
assert(B.carrying.alliance and says("Horde flag: Friend") and says("Alliance flag: at its base"))
gulch(0, 1, 0, 1) look() look(1) assert(near(left("flag:alliance"), 9) and B.timers["flag:alliance"].side == "horde" and says("Horde flag returns") and says("Horde flag: not at its base"))
gulch(0, 2, 0, 1) look() assert(not next(B.timers))
-- The score is first, the carrier follows two seconds later.
gulch(1, 2, 0, 1) look() gulch(1, 1, 0, 1) look(2) assert(near(left("flag"), 10) and not B.timers["flag:alliance"])
look(1) look(1) assert(not B.timers["flag:alliance"])
look(20) gulch(2, 1, 2, 1) look() assert(says("The next capture wins"))
gulch(2, 1, 1, 1) look() assert(says("Your next capture wins"))
gulch(1, 1, 2, 1) look() assert(says("Their next capture wins"))
gulch(1, 1, 3, 1) look() assert(not says("next capture wins"))
icons[21].text = c.secret look() icons = {} look()
enter(nil)

---------------------------------------------------------------------------
-- Alterac Valley
---------------------------------------------------------------------------
local function valley(changes)
    points = {}
    for i, item in ipairs(B.VALLEY) do
        local kind = item[2]
        points[item[kind == "tower" and 5 or 4]] = { name = "x", textureIndex = kind == "mine" and 1 or kind == "tower" and (item[3] == "horde" and 10 or 11) or item[3] == "horde" and 13 or 15 }
    end
    for old, new in pairs(changes or {}) do points[old] = nil points[new[1]] = { name = "x", textureIndex = new[2] } end
end
valley() duration = 60 enter(30)
assert(#B.bases == 17 and B:Standing("alliance") == 4 and B:Standing("horde") == 4 and near(left("general"), 1140) and says("Generals get weaker") and says("19:00"))
valley({ [1252] = { 1378, 9 }, [1208] = { 1398, 14 } }) look()
assert(near(left("base:av5"), 301) and says("Iceblood Tower") and says("Stormpike Graveyard") and B.timers["base:av5"].side == "alliance" and B.timers["base:av10"].side == "horde")
valley({ [1252] = { 1377, 55 }, [1208] = { 1399, 13 } }) look(301)
assert(not B.timers["base:av5"] and B:Standing("horde") == 3 and B.bases[5].gone and B.bases[10].side == "horde" and says("Towers  |cff66a3ff4|r  :  |cffff61573|r"))
look(900) assert(not B.timers.general)
points[1378] = c.secret look()

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
-- Every place is kept for its map.
W.dragging = true
W.root.left, W.root.bottom = 100, 768 - 200 - W.root.h
W:FinishDrag()
assert(W.root.x == 100 and W.root.y == -200)
W.toggle.scripts.OnClick() assert(W.root.h == 35 and not W.panel.shown and says("Towers"))
look() W.toggle.scripts.OnClick() assert(W.root.h > 200 and W.panel.shown)
c.combat = true look() assert(W.root.shown) c.combat = false
enter(nil) enter(529) assert(W.root.x ~= 100)
enter(nil) enter(30) assert(W.root.x == 100)
W:Reset() assert(W.root.x ~= 100)
ns.Components:Set("battle", "scale", 1.25) c:flush() assert(W.root.scale == 1.25)
ns.Components:Set("battle", "general", false) c:flush() assert(not says("Generals get weaker"))
ns.Components:Set("battle", "av", false) c:flush() assert(not W.root.shown and B.map)
ns.Components:Set("battle", "av", true) c:flush() assert(W.root.shown)
ns.Components:Set("battle", "enabled", false) c:flush() assert(not W.root.shown)
SlashCmdList.PYTHONUI("battle") assert(said[#said] == L.battleOff and not W.root.shown)
ns.Components:Set("battle", "enabled", true) c:flush() enter(nil)

-- The example shows one map after the other, and a real battleground ends it.
for _, title in ipairs({ "Warsong Gulch", "Arathi Basin", "Alterac Valley", "Darkspear Islands", "Warsong Gulch" }) do
    SlashCmdList.PYTHONUI("battle") assert(W.root.shown and says(title) and W.more.shown)
    now = now + 3 W:Tick()
end
W.close.scripts.OnClick() assert(not W.root.shown)
W.more.scripts.OnClick() assert(W.root.shown) enter(529) assert(says("Arathi Basin") and not W.more.shown)
enter(nil) assert(not W.root.shown)

---------------------------------------------------------------------------
-- The recording
---------------------------------------------------------------------------
points = {} base(1, "Stables", 36) bar = nil
enter(529) assert(not PythonUIDB.record) enter(nil)
SlashCmdList.PYTHONUI("record") assert(PythonUIDB.recording)
units = { arena1 = { side = "Horde", name = "Somebody", flag = 0 } }
gulch(0, 1, 0, 2) duration = 5 enter(489)
look() look() gulch(0, 1, 1, 1) look(3) icons[21].text = c.secret look(1)
over = true look() over = false enter(nil)
local log = PythonUIDB.record.wsg
assert(#log == 5 and log[2]:find("i20:2:2:0/3", 1, true) and log[5]:find("end winner=1", 1, true), #log)
for _, line in ipairs(log) do assert(type(line) == "string" and not line:find("Somebody") and not line:find("Time")) end
SlashCmdList.PYTHONUI("record") assert(not PythonUIDB.recording and PythonUIDB.record.wsg)
CreateFrame = make
for _, name in ipairs(names) do _G[name] = kept[name] end
