-- What happens in a battleground: owners of the bases, flags, the score, and how long everything takes.
-- BattleWindow.lua draws it. It works only inside a battleground, looks once a second and when the game has news.
--
-- Everything comes from the score display and the points of the map. Chat of battlegrounds is never read: the
-- game keeps it secret there, and code that touches it breaks the chat window. A value that the game keeps to
-- itself leaves its line empty.
--
--   ns.Battle.map        what is known about this battleground (MAPS), nil: outside
--   ns.Battle.bases      { { key, name, side, by, gone, group, home }, ... }  side: owner, by: attacker
--   ns.Battle.timers     { [key] = { kind, name, side, ends, length } }       ends: GetTime()
--   ns.Battle.score      { alliance, horde, max }
--   ns.Battle.carrying   { alliance = true }: the Alliance carries a flag. carriers: { alliance = { unit, name, class } }
local _, ns = ...
local L = ns.L

local Battle = { bases = {}, timers = {}, carrying = {}, carriers = {} }
ns.Battle = Battle

local SIDES = { "alliance", "horde" }
local OTHER = { alliance = "horde", horde = "alliance" }
Battle.SIDES, Battle.OTHER = SIDES, OTHER

local SCORE = 7467           -- the score bar, the Alliance is on its left
local ICON_TEXT = 0          -- Enum.UIWidgetVisualizationType.IconAndText
local HOLD = 5               -- seconds that a finished timer waits for the game to say what happened
local CAPTURE = 3            -- the score and the carrier change within so many seconds
local SAME = 20              -- seconds: a saved match that began at the same time is this one
local TICKS, OFF = 4, 0.15   -- so many steps of the score make a measurement, and it counts from this difference on
local GENERAL = 1200         -- the generals of Alterac Valley are stronger for 20 minutes

-- Seconds and points as measured by others in this version of the game (DBM-PvP, Forever BG).
--   capture: from the attack to the capture    back, dropped: until a flag returns after a capture, on the ground
--   rates: points a second for 1, 2, 3 ... bases    jump: more points at once are a flag
--   row: the display that shows the state of every base
local MAPS = {
    [489] = { id = "wsg", ui = 1460, title = "Warsong Gulch", back = 12, dropped = 10 },
    [529] = { id = "ab", ui = 1461, title = "Arathi Basin", capture = 61, row = 1645, total = 5,
        rates = { 10 / 12, 10 / 9, 10 / 6, 10 / 3, 30 }, step = 10 },
    [30] = { id = "av", ui = 1459, title = "Alterac Valley", capture = 301 },
    [2997] = { id = "ds", ui = 2524, title = "Darkspear Islands", capture = 60, row = 7860, rowFirst = true, total = 4,
        rates = { 1, 1.5, 2, 25 }, step = 2, jump = 50, back = 24, dropped = 12 },
}
Battle.MAPS = MAPS

-- Pictures of the points on the map: { owner, attacker }. Every kind of base has five of them.
local ICONS = { [1] = {}, [2] = { "horde" }, [3] = { "alliance" }, [4] = { nil, "alliance" }, [8] = {}, [9] = { nil, "alliance" },
    [10] = { "horde" }, [11] = { "alliance" }, [12] = { nil, "horde" }, [13] = { "horde" }, [14] = { nil, "horde" }, [15] = { "alliance" } }
for _, first in ipairs({ 16, 21, 26, 31, 36, 136, 141, 146, 151 }) do
    ICONS[first], ICONS[first + 1], ICONS[first + 2] = {}, { nil, "alliance" }, { "alliance" }
    ICONS[first + 3], ICONS[first + 4] = { nil, "horde" }, { "horde" }
end
for _, first in ipairs({ 205, 210, 215 }) do
    ICONS[first], ICONS[first + 1], ICONS[first + 2] = { "alliance" }, { "horde" }, {}
    ICONS[first + 3], ICONS[first + 4] = { nil, "alliance" }, { nil, "horde" }
end

-- Alterac Valley has a number for each state of an objective (list from AVOTracker, MIT). The first one of a tower: destroyed.
local VALLEY = {
    { "Dun Baldar North", "tower", "alliance", 1352, 1250, 1353, 1354 },
    { "Dun Baldar South", "tower", "alliance", 1355, 1249, 1356, 1357 },
    { "Icewing", "tower", "alliance", 1380, 1251, 1381, 1382 },
    { "Stonehearth", "tower", "alliance", 1389, 1347, 1390, 1391 },
    { "Iceblood", "tower", "horde", 1377, 1252, 1378, 1379 },
    { "Tower Point", "tower", "horde", 1405, 1254, 1406, 1407 },
    { "East Frostwolf", "tower", "horde", 1362, 1255, 1363, 1364 },
    { "West Frostwolf", "tower", "horde", 1528, 1527, 1529, 1530 },
    { "Aid Station", "graveyard", "alliance", 1348, 1395, 1396, 1397 },
    { "Stormpike", "graveyard", "alliance", 1208, 1398, 1399, 1400 },
    { "Stonehearth", "graveyard", "alliance", 1350, 1392, 1393, 1394 },
    { "Snowfall", "graveyard", "alliance", 1209, 1386, 1387, 1388, 1682 },
    { "Iceblood", "graveyard", "horde", 1349, 1374, 1375, 1376 },
    { "Frostwolf", "graveyard", "horde", 1210, 1368, 1369, 1370 },
    { "Relief Hut", "graveyard", "horde", 1351, 1371, 1372, 1373 },
    { "Irondeep", "mine", "alliance", 1099, 1383, 1384 },
    { "Coldtooth", "mine", "horde", 1102, 1358, 1359 },
}
Battle.VALLEY = VALLEY
-- Iceblood is a tower and a graveyard: a timer says which one.
local PLAIN = { ["Tower Point"] = true, ["Aid Station"] = true, ["Relief Hut"] = true }
function Battle:Label(item)
    if PLAIN[item[1]] then return item[1] end
    return L.battleKinds[item[2] == "tower" and item[3] == "alliance" and "bunker" or item[2]]:format(item[1])
end
local valleyAt = {}
for i, item in ipairs(VALLEY) do
    for at = 4, #item do valleyAt[item[at]] = i end
end

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------

-- The first result of a function of the game, nil if there is no such function or the value is secret.
local function read(fn, ...)
    if not fn then return end
    local ok, value = pcall(fn, ...)
    if ok and ns:Readable(value) then return value end
end
Battle.Read = read

local function field(info, key, kind)
    local value = type(info) == "table" and info[key]
    if ns:Readable(value) and type(value) == kind then return value end
end

local function widget(name, id)
    local info = read(C_UIWidgetManager and C_UIWidgetManager[name], id)
    return type(info) == "table" and info or nil
end

local function list(value)
    return ns:Readable(value) and type(value) == "table" and value or {}
end

-- 0: Horde, 1: Alliance. Also right for somebody who fights for the other side.
function Battle:Own()
    local index = read(GetBattlefieldArenaFaction)
    if index == 0 then return "horde" elseif index == 1 then return "alliance" end
    return read(UnitFactionGroup, "player") == "Horde" and "horde" or "alliance"
end

function Battle:Points()
    local result = {}
    local areas = C_AreaPoiInfo
    for _, id in ipairs(list(read(areas and areas.GetAreaPOIForMap, self.map.ui))) do
        local info = ns:Readable(id) and read(areas.GetAreaPOIInfo, self.map.ui, id)
        if info then result[#result + 1] = { id = id, name = field(info, "name", "string"), icon = field(info, "textureIndex", "number") } end
    end
    return result
end

local function byPoints(points)
    local bases = {}
    for _, point in ipairs(points) do
        local state = point.name and ICONS[point.icon]
        if state then bases[#bases + 1] = { key = point.name, name = point.name, side = state[1], by = state[2] } end
    end
    table.sort(bases, function(a, b) return a.name < b.name end)
    return bases
end

local function byValley(points)
    local found, bases = {}, {}
    for _, point in ipairs(points) do
        local at = valleyAt[point.id]
        local item = at and VALLEY[at]
        local gone = item and item[2] == "tower" and point.id == item[4]
        local state = ICONS[point.icon]
        if item and (gone or state) then
            found[at] = { key = "av" .. at, name = item[1], label = Battle:Label(item), group = item[2], home = item[3], gone = gone or nil,
                side = not gone and state[1] or nil, by = not gone and state[2] or nil }
        end
    end
    for at = 1, #VALLEY do bases[#bases + 1] = found[at] end
    return bases
end

-- The text of an icon ("Alliance has captured Ruins") has the name of the base in it, in every language.
function Battle:NameOf(text, points, index)
    if text then
        for _, point in ipairs(points) do
            if point.name and point.name ~= "" and text:find(point.name, 1, true) then return point.name end
        end
    end
    return L.battleBase:format(index)
end

-- An icon for each side and base: 1 attacked by this side, 2 owned. The one without a second text is the flag.
function Battle:Row(points)
    local info = widget("GetDoubleStateIconRowVisualizationInfo", self.map.row)
    if not info then return {} end
    local bases, at, flags = {}, {}, nil
    for index, side in ipairs(SIDES) do
        for i, icon in ipairs(list(info[index == 1 and "leftIcons" or "rightIcons"])) do
            local state, text = field(icon, "iconState", "number"), field(icon, "state2Tooltip", "string")
            if state and text == "" and self.map.back then
                flags = flags or {}
                flags[side] = state == 1
            elseif state then
                local name = self:NameOf(text, points, i)
                local base = at[name]
                if not base then
                    base = { key = name, name = name }
                    at[name], bases[#bases + 1] = base, base
                end
                if state == 1 then base.by = side elseif state == 2 then base.side = side end
            end
        end
    end
    return bases, flags
end

function Battle:ReadBases()
    local map = self.map
    if not map.capture then return {} end
    local points = self:Points()
    if map.id == "av" then return byValley(points) end
    local row, flags = self:Row(points)
    if map.rowFirst and #row > 0 then return row, flags end
    local bases = byPoints(points)
    return #bases > 0 and bases or row, flags
end

-- "2/3" beside a flag. The Alliance comes first. 2: this side carries the flag of the other one.
function Battle:ReadFlags()
    local set = read(C_UIWidgetManager and C_UIWidgetManager.GetTopCenterWidgetSetID)
    local found = {}
    for _, item in ipairs(list(set and read(C_UIWidgetManager.GetAllWidgetsBySetID, set))) do
        if field(item, "widgetType", "number") == ICON_TEXT then
            local info = widget("GetIconAndTextWidgetVisualizationInfo", field(item, "widgetID", "number"))
            local count, max = (field(info, "text", "string") or ""):match("(%d+)%s*/%s*(%d+)")
            local state = field(info, "state", "number")
            if count and state and state > 0 then
                found[#found + 1] = { count = tonumber(count), max = tonumber(max), carrying = state == 2,
                    order = field(info, "orderIndex", "number") or 0, id = item.widgetID }
            end
        end
    end
    if #found ~= 2 then return end
    table.sort(found, function(a, b) return a.order ~= b.order and a.order < b.order or a.order == b.order and a.id < b.id end)
    return { alliance = found[1].count, horde = found[2].count, max = found[1].max },
        { alliance = found[1].carrying, horde = found[2].carrying }
end

function Battle:ReadScore()
    if not self.map.rates then return end
    local info = widget("GetDoubleStatusBarWidgetVisualizationInfo", SCORE)
    local left, right, max = field(info, "leftBarValue", "number"), field(info, "rightBarValue", "number"), field(info, "leftBarMax", "number")
    if left and right and max and max > 0 then return { alliance = left, horde = right, max = max } end
end

---------------------------------------------------------------------------
-- Timers
---------------------------------------------------------------------------

function Battle:Timer(key, kind, name, side, seconds, length)
    if seconds > 0 then
        self.timers[key] = { kind = kind, name = name, side = side, ends = GetTime() + seconds, length = length or seconds }
    end
end

-- An attack counts from the moment it is seen. One that was already going on when the player came has no time.
function Battle:Bases(bases)
    local capture = self.map.capture
    if #bases == 0 then return end -- the map is not ready for a moment
    local known = self.known
    self.bases, self.known = bases, {}
    for _, base in ipairs(bases) do
        local key = "base:" .. base.key
        self.known[base.key] = base.by or "none"
        local before = known and known[base.key]
        if not base.by then
            self.timers[key] = nil
        elseif before and before ~= base.by then
            self:Timer(key, "capture", base.label or base.name, base.by, capture)
        end
    end
end

-- Without the flag: it was captured if the score has moved at the same time, otherwise it lies on the ground.
function Battle:Flags(carrying)
    local now = GetTime()
    self.flagsKnown = true
    for _, side in ipairs(SIDES) do
        local has = carrying[side] or false
        if has then
            self.loose[side] = nil
            self.timers.flag, self.timers["flag:" .. side] = nil, nil
        elseif self.carrying[side] then
            self.loose[side] = now
        end
        self.carrying[side] = has or nil
    end
end

function Battle:Loose()
    local now, map = GetTime(), self.map
    for _, side in ipairs(SIDES) do
        local loose, scored = self.loose[side], self.scored[side]
        local on = "flag:" .. side
        -- The score often moves a moment before the carrier has lost the flag.
        if scored and (not self.carrying[side] or now - scored > CAPTURE) then
            self.loose[side], self.scored[side], self.timers[on] = nil, nil, nil
            self:Timer("flag", "flag", L.battleFlagBack, side, map.back - (now - scored), map.back)
        elseif loose and not scored and now - loose >= 1 then
            self.loose[side] = nil
            local owner = map.id == "wsg" and OTHER[side] or nil
            self:Timer(on, "flag", owner and L.battleReturns[owner] or L.battleFlagDropped, owner, map.dropped - (now - loose), map.dropped)
        end
    end
end

function Battle:Prune()
    local now = GetTime()
    for key, timer in pairs(self.timers) do
        if now >= timer.ends + (timer.kind == "capture" and HOLD or 0) then self.timers[key] = nil end
    end
end

-- The next loading screen may be a reload: the timers go on afterwards.
function Battle:Save()
    local character = ns.character
    if not character then return end
    character.battle = nil
    local server = read(GetServerTime)
    if not (self.map and self.clock and self.clock > 0 and type(server) == "number") or self.over then return end
    local now, timers = GetTime(), {}
    for key, timer in pairs(self.timers) do
        if timer.kind == "capture" then timers[key] = { side = timer.side, ends = server + timer.ends - now } end
    end
    if next(timers) then character.battle = { map = self.map.id, began = server - self.clock, timers = timers } end
end

function Battle:Restore()
    local saved, server = ns.character and ns.character.battle, read(GetServerTime)
    if type(saved) ~= "table" then return end
    if not (self.clock and self.clock > 0) then return end
    ns.character.battle = nil
    if saved.map ~= self.map.id or type(server) ~= "number" or type(saved.began) ~= "number" or type(saved.timers) ~= "table"
        or math.abs(server - self.clock - saved.began) > SAME then return end
    for _, base in ipairs(self.bases) do
        local key = "base:" .. base.key
        local timer = saved.timers[key]
        if base.by and not self.timers[key] and type(timer) == "table" and timer.side == base.by and type(timer.ends) == "number" then
            local left = timer.ends - server
            if left <= self.map.capture then self:Timer(key, "capture", base.label or base.name, base.by, left, self.map.capture) end
        end
    end
end

---------------------------------------------------------------------------
-- The score
---------------------------------------------------------------------------

function Battle:Held(side)
    local count = 0
    for _, base in ipairs(self.bases) do if base.side == side then count = count + 1 end end
    return count
end

-- Measures the steps of the score while a side keeps the same number of bases.
function Battle:Measure(side, before, score)
    local ticks, held, now = self.ticks[side], self:Held(side), GetTime()
    local gained = score - before
    if self.map.jump and gained > self.map.jump then
        self.scored[side] = now
        if ticks then ticks.from, ticks.to = ticks.from + gained, (ticks.to or ticks.from) + gained end
        return
    end
    if gained < 0 or not ticks or ticks.held ~= held then
        self.ticks[side] = { held = held, from = score, to = score, began = now, last = now, n = 0 }
    else
        ticks.n, ticks.last, ticks.to = ticks.n + 1, now, score
    end
end

function Battle:Score(score, flags)
    local old = self.score
    self.score = score
    if not old then return end
    for _, side in ipairs(SIDES) do
        if score[side] ~= old[side] then
            if flags then
                if score[side] > old[side] then self.scored[side] = GetTime() end
            else
                self:Measure(side, old[side], score[side])
            end
        end
    end
end

-- Points a second with so many bases. What was measured counts more than the list.
function Battle:Rate(side, held)
    local rate = self.map.rates[held] or 0
    local ticks = self.ticks[side]
    if ticks and ticks.held == held and ticks.n >= TICKS and ticks.last > ticks.began then
        local measured = (ticks.to - ticks.from) / (ticks.last - ticks.began)
        if measured > 0 and (rate == 0 or math.abs(measured / rate - 1) > OFF) then rate = measured end
    end
    return rate
end

local function timeFor(points, rate)
    return points <= 0 and 0 or rate > 0 and points / rate or math.huge
end

-- { winner, seconds, loser = final score of the other side }, nil: nobody holds a base
function Battle:Race()
    local score, map = self.score, self.map
    if not (score and map and map.rates) or #self.bases == 0 or self.over then return end
    local now, time, rate = GetTime(), {}, {}
    for _, side in ipairs(SIDES) do
        rate[side] = self:Rate(side, self:Held(side))
        local ticks = self.ticks[side]
        local since = ticks and rate[side] > 0 and math.min(now - ticks.last, map.step / rate[side]) or 0
        time[side] = math.max(0, timeFor(score.max - score[side], rate[side]) - since)
    end
    if time.alliance == time.horde then return end
    local winner = time.alliance < time.horde and "alliance" or "horde"
    local other = OTHER[winner]
    local final = math.floor((score[other] + rate[other] * time[winner]) / map.step) * map.step
    return { winner = winner, seconds = time[winner], loser = math.min(score.max - map.step, math.max(score[other], final)) }
end

-- How many bases the player's side must hold to be first, if the other side holds the rest. nil: too late
function Battle:Need()
    local score, map = self.score, self.map
    if not (score and map and map.rates) or #self.bases == 0 or self.over then return end
    local own = self:Own()
    for held = 1, map.total do
        if timeFor(score.max - score[own], self:Rate(own, held))
            < timeFor(score.max - score[OTHER[own]], self:Rate(OTHER[own], map.total - held)) then return held end
    end
end

-- Towers and bunkers that still stand
function Battle:Standing(side)
    local count = 0
    for _, base in ipairs(self.bases) do if base.group == "tower" and base.home == side and not base.gone then count = count + 1 end end
    return count
end

---------------------------------------------------------------------------
-- Who carries a flag. The game gives carriers the units arena1 and arena2, those of the own side are in the raid.
---------------------------------------------------------------------------

local function sideOf(unit)
    local faction = read(UnitFactionGroup, unit)
    return faction == "Alliance" and "alliance" or faction == "Horde" and "horde" or nil
end

function Battle:FindCarriers()
    local carriers = {}
    self.carriers = carriers
    if not (self.carrying.alliance or self.carrying.horde) then return end
    local function look(unit, certain)
        if not read(UnitExists, unit) then return end
        local side = sideOf(unit)
        if not side or carriers[side] or not self.carrying[side] then return end
        if not certain and type(read(UnitPvpClassification, unit)) ~= "number" then return end
        local class
        if UnitClass then
            local ok, _, token = pcall(UnitClass, unit)
            class = ok and ns:Readable(token) and token or nil
        end
        carriers[side] = { unit = unit, name = read(UnitName, unit), class = class }
    end
    for i = 1, 2 do look("arena" .. i, true) end
    local own = self:Own()
    if self.carrying[own] and not carriers[own] then
        for i = 1, self.map.id == "wsg" and 10 or 15 do look("raid" .. i) end
    end
end

---------------------------------------------------------------------------
-- In and out
---------------------------------------------------------------------------

function Battle:Clock()
    return self.clock and self.clock + (self.over and 0 or GetTime() - self.clockAt) or nil
end

function Battle:Poll()
    if not self.map then return end
    if self.over then return end
    local clock = read(C_PvP and C_PvP.GetActiveMatchDuration)
    self.clock, self.clockAt = type(clock) == "number" and clock > 0 and clock or nil, GetTime()
    local bases, flags = self:ReadBases()
    local score = self:ReadScore()
    self:Bases(bases)
    if self.map.id == "wsg" then
        score, flags = self:ReadFlags()
        if score then self:Score(score, true) end
    elseif score then
        self:Score(score)
    end
    if flags then self:Flags(flags) end
    if self.map.back then self:Loose() end
    if self.map.id == "av" and self.clock and self.clock < GENERAL then
        self.timers.general = { kind = "general", name = L.battleGeneral, ends = GetTime() + GENERAL - self.clock, length = GENERAL }
    end
    self:Restore()
    self:Prune()
    self:FindCarriers()
    if read(C_PvP and C_PvP.IsMatchComplete) then self.over, self.timers = true, {} end
    if ns.BattleRecord then ns.BattleRecord:Note() end
    if ns.BattleWindow then ns.BattleWindow:Draw() end
end

function Battle:Clear()
    self.map, self.score, self.clock, self.over, self.known, self.flagsKnown = nil, nil, nil, nil, nil, nil
    self.bases, self.timers, self.carrying, self.carriers = {}, {}, {}, {}
    self.loose, self.scored, self.ticks = {}, {}, {}
end
Battle:Clear()

local inside = CreateFrame("Frame")
local queued = false
local NEWS = { "AREA_POIS_UPDATED", "UPDATE_UI_WIDGET", "PVP_MATCH_COMPLETE" }

local function look() ns:Try("battle", Battle.Poll, Battle) end

inside:SetScript("OnEvent", function()
    if queued then return end
    queued = true -- many of them come at once
    C_Timer.After(0.3, function()
        queued = false
        look()
    end)
end)

local function where()
    local ok, _, kind, _, _, _, _, _, id = pcall(GetInstanceInfo or function() end)
    if ok and ns:Readable(kind) and ns:Readable(id) and kind == "pvp" then return MAPS[id] end
end

-- fresh: after a loading screen, which may lead from one match into another on the same map
function Battle:Check(fresh)
    local map = where()
    if map == self.map and not (fresh and map) then return end
    self:Clear()
    self.map = map
    for _, event in ipairs(NEWS) do
        if map then pcall(inside.RegisterEvent, inside, event) else pcall(inside.UnregisterEvent, inside, event) end
    end
    local wait = 0
    inside:SetScript("OnUpdate", map and function(_, elapsed)
        wait = wait + elapsed
        if wait < 1 then return end
        wait = 0
        look()
    end or nil)
    if ns.BattleRecord then ns.BattleRecord:Enter(map) end
    if ns.HonorTracker then ns.HonorTracker:Enter(map) end
    if ns.BattleWindow then ns.BattleWindow:Enter(map) end
    if map then self:Poll() end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if not ns.character then return end
    if event == "PLAYER_LOGOUT" then return ns:Try("battle", Battle.Save, Battle) end
    C_Timer.After(0.5, function() ns:Try("battle", Battle.Check, Battle, event == "PLAYER_ENTERING_WORLD") end)
end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_LOGOUT" }) do pcall(events.RegisterEvent, events, event) end
