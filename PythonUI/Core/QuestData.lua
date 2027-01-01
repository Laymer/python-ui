-- The quests of the player for the tracker (QuestTracker.lua) and the guide on the minimap (Skins/QuestGuide.lua):
-- what is left to do, where it is and how far away. Everything comes from the game itself. With Questie installed the
-- exact places come from there; if that ever fails, the places of the game are used again without a word.
--
--   ns.QuestData:Watch(key, fn)   fn(changed) while there are quests. changed: other quests or texts, not only ways
--   ns.QuestData:Watch(key, nil)
--   data.list                     { quest, ... } sorted by zone and distance, data.count of data.most in the log
--   data.near                     the three nearest with a place, the focused one first; quest.number 1, 2 or 3
--   quest                         id, title, level, zone, done, failed, auto, objectives, item, kind ("quest",
--                                 "achievement", "recipe"), spot { north, west, world, name, radius }, distance in
--                                 yards. radius: an area with many targets around its middle. inside: the player is there
--   data.position                 { north, west, world } or nil, as in dungeons, where the game keeps it for itself
--   data.body                     as a ghost: { title, spot, distance } of the body, then it is the only one in data.near
--   data:Lead(goal)               leads to a place that is no quest, { title, spot }, until the player is there. nil: no more
--   data:Focus(id)                leads there first, the same id again or nil: to the nearest one
--   data.sorting                  "fixed": the player's zone first, then by name, lowest level first; the list stands still.
--                                 Otherwise the nearest first
--   data.follows                  true: a quest that is new in the log is followed by itself, as Questie does it
--   data:First()                  the quest that is followed: the focused one, otherwise the nearest one. nil: none
--   data:NewIcon(parent), data:Dress(icon, quest, lit, size, r, g, b)   the sign of a quest as the game draws it
local _, ns = ...
local L = ns.L

local data = { list = {}, near = {}, count = 0, most = 25, order = "tracked" }
ns.QuestData = data

local SOON, STEP, SORT = 0.3, 0.5, 6 -- seconds: after news of the game, between two looks, between two sortings
local NEAR = 3
local FAR = 400000           -- Questie: more than this is another continent
local LINES = 4              -- of an achievement
local CHOICE = 1.5         -- seconds in which the game chooses a quest by itself
local AREA, MOST = 70, 240   -- radius of an area in yards; so many places of a quest are looked at
local ARRIVE, LEAVE = 10, 25 -- yards beyond the area where the player counts as being in it, or no longer
local BETTER = 60            -- another area has to be so much nearer to be the new goal
local THERE = 40             -- yards: the player has reached a place
local TRIES = 3              -- so often Questie may fail before its places are left alone

local watchers = {}
local frame
local waiting, wait, sorted = false, 0, 0
local corners, places, spots, asked, areas = {}, {}, {}, {}, {}
local failed, turn = 0, 0
local chosen = 0

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok and ns:Readable(a) and ns:Readable(b) and ns:Readable(c) and ns:Readable(d) then return a, b, c, d end
end

local function number(value) return ns:Readable(value) and type(value) == "number" and value or nil end
local function text(value) return ns:Readable(value) and type(value) == "string" and value ~= "" and value or nil end
local function yes(value) return ns:Readable(value) and value == true end
local function list(value) return ns:Readable(value) and type(value) == "table" and value or {} end

---------------------------------------------------------------------------
-- Questie
---------------------------------------------------------------------------

local function part(name)
    if type(QuestieLoader) ~= "table" then return end
    local ok, module = pcall(QuestieLoader.ImportModule, QuestieLoader, name)
    return ok and type(module) == "table" and module or nil
end

function data:Questie()
    return type(Questie) == "table" and type(Questie.API) == "table" and Questie.API.isReady == true
end

-- true, false, or nil when Questie does not say
local function questieTracks(id)
    if not data:Questie() then return end
    local tracker = part("QuestieTracker")
    local tracks = read(tracker and tracker.IsTrackedByQuestie, id)
    if type(tracks) == "boolean" then return tracks end
end

-- Where the targets of a quest live, for each part of it that is not done. The nearest single one would be another one
-- at every step: the goal would walk along with the player. So they are put together to areas, which stay where they are.
local function targets(known, map)
    local list, key = {}, known.Id or 0
    for i, part in ipairs({ known.Objectives or {}, known.SpecialObjectives or {} }) do
        for index, goal in pairs(part) do
            if goal.spawnList and (not goal.Needed or goal.Needed ~= goal.Collected) then
                for id, one in pairs(goal.spawnList) do
                    list[#list + 1] = one
                    key = key + (number(index) or 0) * 7919 * i + (number(id) or 1)
                end
            end
        end
    end
    return list, key .. ":" .. #list .. ":" .. map
end

local function points(list, world, zones)
    local all = {}
    for _, one in ipairs(list) do
        for area, spawns in pairs(one.Spawns or {}) do
            local map = zones:GetUiMapIdByAreaId(area)
            for _, at in pairs(spawns) do
                if at[1] == -1 or at[2] == -1 then return end -- in a dungeon: Questie knows its entrance
                local place = map and data:World(map, at[1] / 100, at[2] / 100)
                if place and place.world == world then
                    place.name = text(one.Name)
                    all[#all + 1] = place
                end
            end
        end
    end
    if #all <= MOST then return all end
    local some = {}
    for i = 1, MOST do some[i] = all[math.floor((i - 1) * #all / MOST) + 1] end
    return some
end

local function apart(a, b) return math.sqrt((a.north - b.north) ^ 2 + (a.west - b.west) ^ 2) end

-- The place with the most others around it is the first area, and so on with what is left.
local function group(all)
    local around, order = {}, {}
    for i = 1, #all do around[i], order[i] = 0, i end
    for i = 1, #all do
        for k = i + 1, #all do
            if apart(all[i], all[k]) <= AREA then around[i], around[k] = around[i] + 1, around[k] + 1 end
        end
    end
    table.sort(order, function(a, b) if around[a] ~= around[b] then return around[a] > around[b] end return a < b end)
    local result, taken, largest = {}, {}, 0
    for _, i in ipairs(order) do
        if not taken[i] then
            local members, north, west = {}, 0, 0
            for k = 1, #all do
                if not taken[k] and apart(all[i], all[k]) <= AREA then
                    taken[k], members[#members + 1] = true, all[k]
                    north, west = north + all[k].north, west + all[k].west
                end
            end
            local middle = { north = north / #members, west = west / #members }
            local best = members[1] -- a real place: the middle itself may lie in a lake
            for _, one in ipairs(members) do if apart(one, middle) < apart(best, middle) then best = one end end
            local radius = 0
            for _, one in ipairs(members) do radius = math.max(radius, apart(one, best)) end
            largest = math.max(largest, #members)
            result[#result + 1] = { north = best.north, west = best.west, world = best.world, name = best.name, count = #members,
                radius = #members > 1 and math.min(AREA, radius) or nil }
        end
    end
    -- A single stray one is no goal while there is a whole camp.
    local good = {}
    for _, area in ipairs(result) do if area.count * 5 >= largest then good[#good + 1] = area end end
    return good
end

-- The nearest area. Once chosen it stays the goal, unless another one is clearly nearer.
local function area(quest, known, zones)
    local here = data.position
    if quest.done or not here then return end
    local list, key = targets(known, here.world)
    local mine = areas[quest.id]
    if not mine or mine.key ~= key then
        local all = #list > 0 and points(list, here.world, zones)
        mine = { key = key, list = all and group(all) or {} }
        areas[quest.id] = mine
    end
    local best
    for _, one in ipairs(mine.list) do if not best or apart(one, here) < apart(best, here) then best = one end end
    local old = mine.goal
    if old and (old.inside or apart(best, here) + BETTER > apart(old, here)) then best = old end
    mine.goal = best
    return best
end

-- The place for what is left of a quest. Quests with hundreds of places are asked less often.
local function questieSpot(quest, now)
    local ways, base, zones = part("DistanceUtils"), part("QuestieDB"), part("ZoneDB")
    if not (ways and base and zones and ways.GetNearestSpawnForQuest and base.GetQuest) then return end
    local start = debugprofilestop and debugprofilestop() or 0
    local ok, spot = pcall(function()
        local known = base.GetQuest(quest.id)
        if not known then return end
        local fixed = area(quest, known, zones)
        if fixed then return fixed end
        local place, zone, name, distance = ways.GetNearestSpawnForQuest(known)
        if type(place) ~= "table" or not number(distance) or distance > FAR then return end
        local map = zones:GetUiMapIdByAreaId(zone)
        local found = map and number(place[1]) and number(place[2]) and data:World(map, place[1] / 100, place[2] / 100)
        if found then found.name = text(name) end
        return found
    end)
    local cost = debugprofilestop and debugprofilestop() - start or 0
    asked[quest.id] = now + math.min(20, 1 + cost)
    if not ok then
        failed = failed + 1
        return
    end
    spots[quest.id] = spot or false
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------

-- A place on a map, as parts of its size, in yards of the world
function data:World(map, x, y)
    local corner = corners[map]
    if corner == nil then
        corner = false
        if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
            local world, first = read(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(0, 0))
            local _, last = read(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(1, 1))
            if number(world) and first and last and number(first.x) and number(first.y) and number(last.x) and number(last.y) then
                corner = { world = world, north = first.x, west = first.y, down = last.x - first.x, right = last.y - first.y }
            end
        end
        corners[map] = corner
    end
    if not corner then return end
    return { north = corner.north + corner.down * y, west = corner.west + corner.right * x, world = corner.world }
end

-- The other way round: where a spot is on a map, 0 to 1. It may lie outside. nil: in another world
function data:Point(map, spot)
    self:World(map, 0, 0)
    local corner = corners[map]
    if not corner or corner.world ~= spot.world or corner.right == 0 or corner.down == 0 then return end
    return (spot.west - corner.west) / corner.right, (spot.north - corner.north) / corner.down
end

local function readPosition()
    local north, west, _, world = read(UnitPosition, "player")
    if not (number(north) and number(west) and number(world)) then return end
    local here = data.here or {}
    data.here = here
    here.north, here.west, here.world = north, west, world
    return here
end

-- What the game marks on a map: the middle of the area, or who takes the quest when it is done
local function onMap(map)
    local known = places[map]
    if known then return known end
    known = {}
    places[map] = known
    for _, info in ipairs(list(read(C_QuestLog.GetQuestsOnMap, map))) do
        if type(info) == "table" then
            local id, x, y = number(info.questID), number(info.x), number(info.y)
            if id and x and y and not yes(info.isQuestStart) then
                known[id] = data:World(number(info.mapID) or map, x, y)
                if known[id] then known[id].map = map end -- where the game knows its area
            end
        end
    end
    return known
end

local function gameSpot(quest)
    local map = number(read(C_Map and C_Map.GetBestMapForUnit, "player"))
    local spot = map and onMap(map)[quest.id]
    if spot then return spot end
    local other = number(read(GetQuestUiMapID, quest.id))
    if other and other > 0 and other ~= map then spot = onMap(other)[quest.id] end
    if spot then return spot end
    local way, x, y = read(C_QuestLog.GetNextWaypoint, quest.id)
    if number(way) and number(x) and number(y) then return data:World(way, x, y) end
end

local function findSpot(quest)
    if quest.kind ~= "quest" then return end
    local exact = data:Questie() and failed < TRIES and spots[quest.id]
    quest.spot = exact or quest.game
end

-- The outline of the area of a quest, as it is drawn on the maps, tells more than one point in it: how far its edge is,
-- where the nearest part of it lies, and whether the player is in it. data.outline comes from the guide on the minimap.
-- yards, inside, north, west. nil: there is no outline here
local within = {}
local ENTER, EXIT = 0, 8 -- yards beyond the edge: nothing flickers while the player walks along it
function data:Reach(quest, north, west, at)
    local loops = quest.kind == "quest" and not quest.done and self.outline and self.outline(quest.id)
    if not loops or loops.world ~= at then return end
    local inside, best, bestNorth, bestWest = false, nil, nil, nil
    for _, loop in ipairs(loops) do
        local before = loop[#loop]
        for _, point in ipairs(loop) do
            local n1, w1, n2, w2 = before[1], before[2], point[1], point[2]
            if (w1 > west) ~= (w2 > west) and north < (n2 - n1) * (west - w1) / (w2 - w1) + n1 then inside = not inside end
            local dn, dw = n2 - n1, w2 - w1
            local long = dn * dn + dw * dw
            local t = long > 0 and math.max(0, math.min(1, ((north - n1) * dn + (west - w1) * dw) / long)) or 0
            local pn, pw = n1 + t * dn, w1 + t * dw
            local off = (pn - north) ^ 2 + (pw - west) ^ 2
            if not best or off < best then best, bestNorth, bestWest = off, pn, pw end
            before = point
        end
    end
    if not best then return end
    local yards = math.sqrt(best)
    inside = inside or yards <= (within[quest.id] and EXIT or ENTER)
    within[quest.id] = inside or nil
    return inside and 0 or yards, inside, bestNorth, bestWest
end

local function measure(quest)
    local here, spot = data.position, quest.spot
    quest.distance, quest.inside = nil, nil
    if here then
        local yards, inside = data:Reach(quest, here.north, here.west, here.world)
        if yards then
            quest.distance, quest.inside = yards, inside or nil
            return
        end
    end
    if here and spot and spot.world == here.world then
        quest.distance = apart(spot, here)
        if spot.radius then
            spot.inside = quest.distance <= spot.radius + (spot.inside and LEAVE or ARRIVE)
            quest.inside = spot.inside
        end
    end
end

---------------------------------------------------------------------------
-- The log
---------------------------------------------------------------------------

-- "7/10 Boars slain" and "Boars slain: 7/10" without the numbers, which stand beside it
local function bare(line)
    local short = line:gsub("^%s*%d+%s*/%s*%d+%s+", ""):gsub("%s*[:：]?%s*%d+%s*/%s*%d+%s*$", "")
    return short ~= "" and short or line
end

data.Bare = bare

local function objectives(id)
    local result = {}
    for _, info in ipairs(list(read(C_QuestLog.GetQuestObjectives, id))) do
        local line = type(info) == "table" and text(info.text)
        if line then
            local have, need = number(info.numFulfilled), number(info.numRequired)
            local one = { text = line, finished = yes(info.finished) }
            if text(info.type) == "progressbar" then
                one.have, one.need, one.percent = number(read(GetQuestProgressBarPercent, id)) or 0, 100, true
            elseif have and need and need > 1 then
                one.text, one.have, one.need = bare(line), math.min(have, need), need
            end
            result[#result + 1] = one
        end
    end
    return result
end

local function item(index, done)
    local link, icon, _, whenDone = read(GetQuestLogSpecialItemInfo, index)
    if text(link) and icon and (not done or whenDone) then return { link = link, icon = icon, id = tonumber(link:match("item:(%d+)")) } end
end

-- Questie follows every quest until the player says no. The game forgets some, and those before the addon was there.
local function follow(id)
    if not data.follows or data.order ~= "tracked" or type(Questie) == "table" or not ns.character then return end
    if type(ns.character.followed) ~= "table" then ns.character.followed = {} end
    local known = ns.character.followed
    if known[id] then return end
    known[id] = true
    if read(C_QuestLog.GetQuestWatchType, id) == nil then read(C_QuestLog.AddQuestWatch, id) end
end

local function wanted(quest, map)
    if data.order == "all" or quest.id == data.focus then return true end
    if data.order == "zone" then return quest.onMap or map and onMap(map)[quest.id] ~= nil end
    local tracks = questieTracks(quest.id)
    if tracks ~= nil then return tracks end
    return read(C_QuestLog.GetQuestWatchType, quest.id) ~= nil
end

local function readLog()
    local result, zone, count = {}, nil, 0
    local map = number(read(C_Map and C_Map.GetBestMapForUnit, "player"))
    for index = 1, number(read(C_QuestLog.GetNumQuestLogEntries)) or 0 do
        local info = read(C_QuestLog.GetInfo, index)
        if type(info) == "table" then
            local id, title = number(info.questID), text(info.title)
            if yes(info.isHeader) then
                zone = title
            elseif id and title and not (yes(info.isHidden) or yes(info.isBounty) or yes(info.isTask)) then
                count = count + 1
                local quest = { kind = "quest", id = id, title = title, level = number(info.difficultyLevel) or number(info.level), zone = zone or L.questsOther,
                    onMap = yes(info.isOnMap), auto = yes(info.isAutoComplete), index = index }
                follow(id)
                if wanted(quest, map) then
                    quest.done = yes(read(C_QuestLog.IsComplete, id)) or yes(read(C_QuestLog.ReadyForTurnIn, id))
                    quest.failed = yes(read(C_QuestLog.IsFailed, id))
                    quest.objectives = objectives(id)
                    quest.item = item(index, quest.done)
                    quest.game = gameSpot(quest)
                    result[#result + 1] = quest
                end
            end
        end
    end
    data.count, data.most = count, number(read(C_QuestLog.GetMaxNumQuestsCanAccept)) or 25
    return result
end

-- Every quest of the log, whether it is followed or not: without places, for DungeonQuests.lua
function data:Log()
    local result, zone = {}, nil
    for index = 1, number(read(C_QuestLog and C_QuestLog.GetNumQuestLogEntries)) or 0 do
        local info = read(C_QuestLog.GetInfo, index)
        if type(info) == "table" then
            local id, title = number(info.questID), text(info.title)
            if yes(info.isHeader) then
                zone = title
            elseif id and title and not (yes(info.isHidden) or yes(info.isBounty) or yes(info.isTask)) then
                result[#result + 1] = { kind = "quest", id = id, title = title, level = number(info.difficultyLevel) or number(info.level), zone = zone,
                    done = yes(read(C_QuestLog.IsComplete, id)) or yes(read(C_QuestLog.ReadyForTurnIn, id)), failed = yes(read(C_QuestLog.IsFailed, id)),
                    objectives = objectives(id) }
            end
        end
    end
    return result
end

-- Achievements and recipes that the player follows: they stand in the same list of the game.
local function readGoals(result)
    local kinds = Enum and Enum.ContentTrackingType
    if kinds and C_ContentTracking and C_ContentTracking.GetTrackedIDs then
        for _, id in ipairs(list(read(C_ContentTracking.GetTrackedIDs, kinds.Achievement))) do
            local _, title, _, earned = read(GetAchievementInfo, id)
            if text(title) and not earned then
                local goal = { kind = "achievement", id = id, title = title, zone = L.questsGoals, objectives = {} }
                for i = 1, number(read(GetAchievementNumCriteria, id)) or 0 do
                    local ok, name, _, finished, have, need = pcall(GetAchievementCriteriaInfo, id, i)
                    if ok and text(name) and ns:Readable(finished) and not finished and #goal.objectives < LINES then
                        have, need = number(have), number(need)
                        local bar = have and need and need > 1
                        goal.objectives[#goal.objectives + 1] = { text = name, have = bar and math.min(have, need) or nil, need = bar and need or nil }
                    end
                end
                result[#result + 1] = goal
            end
        end
    end
    local craft = C_TradeSkillUI
    for _, id in ipairs(craft and list(read(craft.GetRecipesTracked, false)) or {}) do
        local recipe = read(craft.GetRecipeSchematic, id, false)
        local title = type(recipe) == "table" and text(recipe.name)
        if title then
            local goal = { kind = "recipe", id = id, title = title, zone = L.questsGoals, objectives = {} }
            for _, slot in ipairs(list(recipe.reagentSlotSchematics)) do
                local first = type(slot.reagents) == "table" and slot.reagents[1]
                local need, thing = number(slot.quantityRequired), first and number(first.itemID)
                if yes(slot.required) and thing and need then
                    local name = text(read(C_Item and C_Item.GetItemNameByID, thing))
                    local have = number(read(C_Item and C_Item.GetItemCount, thing, true)) or 0
                    if name then
                        goal.objectives[#goal.objectives + 1] = { text = name, have = math.min(have, need), need = need, finished = have >= need }
                    end
                end
            end
            result[#result + 1] = goal
        end
    end
end

---------------------------------------------------------------------------
-- Order
---------------------------------------------------------------------------

local function way(quest)
    if quest.id == data.focus and quest.kind == "quest" then return -1 end
    return quest.inside and 0 or quest.distance or 1e9
end

local function nearer(a, b)
    local first, second = way(a), way(b)
    if first ~= second then return first < second end
    if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
    return a.id < b.id
end

local function steady(a, b)
    if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
    if a.title ~= b.title then return a.title < b.title end
    return a.id < b.id
end

local function sort()
    if data.sorting == "fixed" then
        local here = text(read(GetRealZoneText))
        return table.sort(data.list, function(a, b)
            if (a.kind == "quest") ~= (b.kind == "quest") then return a.kind == "quest" end
            if a.zone == b.zone then return steady(a, b) end
            if (a.zone == here) ~= (b.zone == here) then return a.zone == here end
            return a.zone < b.zone
        end)
    end
    local zones = {}
    for _, quest in ipairs(data.list) do
        local best = zones[quest.zone]
        if not best or nearer(quest, best) then zones[quest.zone] = quest end
    end
    table.sort(data.list, function(a, b)
        if (a.kind == "quest") ~= (b.kind == "quest") then return a.kind == "quest" end
        if a.zone ~= b.zone then return nearer(zones[a.zone], zones[b.zone]) end
        return nearer(a, b)
    end)
end

-- As a ghost: where the body lies. In a battleground everybody is brought back anyway.
local function body()
    if not data.wantsBody or not yes(read(UnitIsGhost, "player")) then return end
    local _, kind = read(GetInstanceInfo)
    if kind == "pvp" or kind == "arena" then return end
    local map = number(read(C_Map and C_Map.GetBestMapForUnit, "player"))
    for _ = 1, 3 do -- the zone, the continent, the world
        if not map or map == 0 then return end
        local at = read(C_DeathInfo and C_DeathInfo.GetCorpseMapPosition, map)
        local x, y = type(at) == "table" and number(at.x), type(at) == "table" and number(at.y)
        local spot = x and y and (x ~= 0 or y ~= 0) and data:World(map, x, y)
        if spot then return { kind = "body", id = "body", title = L.guideBody, spot = spot, objectives = {} } end
        local info = read(C_Map.GetMapInfo, map)
        map = type(info) == "table" and number(info.parentMapID)
    end
end

local function rank()
    local changed, near = false, {}
    local now = body()
    if (now ~= nil) ~= (data.body ~= nil) then changed = true end
    data.body = now
    if now then measure(now) end
    for _, quest in ipairs(data.list) do
        if quest.distance and not quest.failed then near[#near + 1] = quest end
    end
    table.sort(near, nearer)
    if data.goal then
        measure(data.goal)
        if data.goal.distance and data.goal.distance < THERE then
            data.goal, changed = nil, true
        elseif data.goal.distance then
            table.insert(near, 1, data.goal)
        end
    end
    if now and now.distance then near = { now } end
    for i = #near, NEAR + 1, -1 do near[i] = nil end
    for _, quest in ipairs(data.list) do
        local now
        for i, other in ipairs(near) do if other == quest then now = i end end
        if quest.number ~= now then quest.number, changed = now, true end
    end
    data.near = near
    return changed
end

---------------------------------------------------------------------------
-- Work
---------------------------------------------------------------------------

local function tell(changed)
    for key, fn in pairs(watchers) do ns:Try("quests." .. key, fn, changed) end
end

-- The game paints the area of a chosen quest white on the minimap, with a picture that no addon can change. The guide
-- wants it in its own look (data.free): it keeps leading to the quest, and the game lets go of it. Whoever insists on
-- the choice wins after a few times.
local letGo = { id = nil, times = 0, at = 0 }
local FEW, LONG = 3, 5 -- times, seconds between them
local function release()
    if not data.free or InCombatLockdown() then return end
    local id = number(read(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID))
    if not id or id == 0 then return end
    local now = GetTime()
    if letGo.id ~= id or now - letGo.at > LONG then letGo.id, letGo.times = id, 0 end
    if letGo.times >= FEW then return end
    letGo.times, letGo.at = letGo.times + 1, now
    read(C_SuperTrack.SetSuperTrackedQuestID, 0)
end

local function locate()
    data.position = readPosition()
    for _, quest in ipairs(data.list) do
        findSpot(quest)
        measure(quest)
    end
end

function data:Read()
    waiting = false
    if not next(watchers) then return end
    places = {}
    local result = readLog()
    readGoals(result)
    self.list = result
    local still
    for _, quest in ipairs(result) do still = still or quest.kind == "quest" and quest.id == self.focus end
    if not still then self.focus = nil end
    locate()
    sort()
    rank()
    sorted = GetTime()
    release() -- also what was chosen before the login
    tell(true)
end

function data:Soon()
    if not C_QuestLog then return end
    if waiting or not next(watchers) then return end
    waiting = true
    C_Timer.After(SOON, function() ns:Try("quests.read", self.Read, self) end)
end

-- One quest at each step, the first one as often as all others together
local function askQuestie(now)
    if failed >= TRIES or not data:Questie() then return end
    turn = turn + 1
    local first = data.near[1]
    if turn % 2 == 0 and first and now >= (asked[first.id] or 0) then return questieSpot(first, now) end
    local oldest
    for _, quest in ipairs(data.list) do
        local at = quest.kind == "quest" and (asked[quest.id] or 0)
        if at and at <= now and (not oldest or at < (asked[oldest.id] or 0)) then oldest = quest end
    end
    if oldest then questieSpot(oldest, now) end
end

function data:Look()
    local now = GetTime()
    askQuestie(now)
    locate()
    local changed = rank()
    if now - sorted >= SORT and not self.held then -- not below the mouse of the player
        sorted = now
        local before = {}
        for i, quest in ipairs(self.list) do before[i] = quest end
        sort()
        for i, quest in ipairs(self.list) do changed = changed or before[i] ~= quest end
    end
    tell(changed)
end

function data:Lead(goal)
    self.goal = goal
    self.position = readPosition()
    rank()
    tell(true)
end

function data:Focus(id)
    self.goal = nil
    if id == self.focus then id = nil end
    self.focus = id
    if self:Questie() then
        if id then read(Questie.API.SetFocusQuest, id) else read(Questie.API.ClearFocusQuest) end
        self.focus = id -- the game tells about it in between
    end
    sort()
    rank()
    tell(true)
end

function data:Untrack(quest)
    if quest.kind == "achievement" then
        read(C_ContentTracking.StopTracking, Enum.ContentTrackingType.Achievement, quest.id, Enum.ContentTrackingStopType and Enum.ContentTrackingStopType.Manual)
    elseif quest.kind == "recipe" then
        read(C_TradeSkillUI.SetRecipeTracked, quest.id, false, false)
    else
        local tracker = questieTracks(quest.id) and part("QuestieTracker")
        if tracker and tracker.UntrackQuestId then
            read(tracker.UntrackQuestId, tracker, quest.id)
        else
            read(C_QuestLog.RemoveQuestWatch, quest.id)
        end
    end
    self:Soon()
end

function data:SetOrder(order, sorting, follows)
    if self.order == order and self.sorting == sorting and (self.follows or not follows) then
        self.follows = follows
        return
    end
    self.order, self.sorting, self.follows = order, sorting, follows
    self:Soon()
end

-- The player may choose a quest on the map of the game, too. After a quest was taken or given back the game chooses one
-- itself, sometimes before it tells about the quest: that does not count.
local picked -- by the player, kept until it is his way: the game may have let go of it by then
local function superTracked()
    local mine = picked
    picked = nil
    if GetTime() - chosen < CHOICE then return release() end
    local id = number(read(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID))
    if id == 0 then id = nil end
    if data.free then id = id or mine end
    if not id and data.free then return end -- it was let go, the way stays
    release()
    if id == data.focus then return end
    data.focus = id
    if id then data.goal = nil end
    sort()
    rank()
    tell(true) -- at once, the player has just clicked
    data:Soon()
end

local EVENTS = { "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_POI_UPDATE",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_ENTERING_WORLD", "SUPER_TRACKING_CHANGED", "CONTENT_TRACKING_UPDATE",
    "TRACKED_ACHIEVEMENT_UPDATE", "TRACKED_RECIPE_UPDATE", "BAG_UPDATE_DELAYED" }

local CHOOSES = { QUEST_ACCEPTED = true, QUEST_REMOVED = true, QUEST_TURNED_IN = true, PLAYER_ENTERING_WORLD = true }

local function onEvent(_, event, id)
    if event == "SUPER_TRACKING_CHANGED" then
        local now = number(read(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID))
        if now and now > 0 then picked = now end
        -- With the map open it was a click there, and that is answered at once.
        local open = WorldMapFrame and read(WorldMapFrame.IsShown, WorldMapFrame)
        C_Timer.After(open and 0.05 or CHOICE / 3, function() ns:Try("quests.focus", superTracked) end)
        return
    end
    if CHOOSES[event] then chosen = GetTime() end
    if (event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN") and number(id) then
        spots[id], asked[id], areas[id] = nil, nil, nil
        if ns.character and type(ns.character.followed) == "table" then ns.character.followed[id] = nil end
    end
    if event == "QUEST_LOG_UPDATE" then
        for quest in pairs(asked) do asked[quest] = math.min(asked[quest], GetTime() + 1) end -- another part may be next
    end
    data:Soon()
end

-- Questie needs a while after the login. It knows then which quest was in focus the last time.
local function ready()
    local db = Questie.db
    data.focus = data.focus or number(db and db.char and db.char.TrackerFocus)
    data:Soon()
end

---------------------------------------------------------------------------
-- The signs of the quests, the same on the minimap, on the world map and in the tracker: those of the game
---------------------------------------------------------------------------

local BUTTON = "UI-QuestPoi-QuestNumber"
local DONE, OPEN, OPEN_LIT = "UI-QuestIcon-TurnIn-Normal", "Quest-In-Progress-Icon-yellow", "Quest-In-Progress-Icon-Brown"
local ROUND = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapStop.tga"
local CORNERS = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestMark.tga"
local WHOLE = 32 -- the round picture of the game with its free edge; what is seen of it is 20 wide

function data:First()
    if self.focus then
        for _, quest in ipairs(self.list) do if quest.kind == "quest" and quest.id == self.focus then return quest end end
    end
    local first = self.near[1]
    return first and first.kind == "quest" and first or nil
end

function data:NewIcon(parent, kind)
    local icon = CreateFrame(kind or "Frame", nil, parent)
    icon.base = icon:CreateTexture(nil, "ARTWORK", nil, 1)
    icon.base:SetPoint("CENTER", 0, 0)
    icon.sign = icon:CreateTexture(nil, "ARTWORK", nil, 2)
    icon.sign:SetPoint("CENTER", 0, 0)
    icon.text = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    icon.text:SetPoint("CENTER", 0, 0)
    return icon
end

local function atlas(texture, name, k)
    local info = read(C_Texture and C_Texture.GetAtlasInfo, name)
    local width, height = type(info) == "table" and number(info.width), type(info) == "table" and number(info.height)
    if not (width and height and width > 0) then return false end
    texture:SetAtlas(name)
    texture:SetSize(width * k, height * k)
    return true
end

-- size: how wide the round picture is on the screen. The color is for what the game has no sign for.
function data:Dress(icon, quest, lit, size, r, g, b)
    local kind = quest.kind == "quest" and (quest.done and "done" or "open") or quest.kind
    if icon.kind == kind and icon.lit == lit and icon.size == size and icon.r == r and icon.g == g and icon.b == b then return end
    icon.kind, icon.lit, icon.size, icon.r, icon.g, icon.b = kind, lit, size, r, g, b
    icon:SetSize(size, size)
    icon.text:SetText("")
    icon.sign:Hide()
    icon.base:SetTexCoord(0, 1, 0, 1)
    icon.base:SetVertexColor(1, 1, 1)
    local k = size / 20
    if quest.kind == "quest" and atlas(icon.base, BUTTON .. (lit and "-SuperTracked" or ""), k)
        and atlas(icon.sign, kind == "done" and DONE or lit and OPEN_LIT or OPEN, k) then
        return icon.sign:Show()
    end
    icon.base:SetTexture(quest.kind == "place" and CORNERS or ROUND)
    icon.base:SetSize(WHOLE * k, WHOLE * k)
    icon.base:SetVertexColor(r or 1, g or 0.82, b or 0.24)
    if quest.kind == "quest" then icon.text:SetText(kind == "done" and "?" or "...") end
end

function data:Watch(key, fn)
    local before = next(watchers) ~= nil
    watchers[key] = fn
    local now = next(watchers) ~= nil
    if now and not frame then
        frame = CreateFrame("Frame")
        frame:SetScript("OnEvent", onEvent)
        if type(Questie) == "table" and type(Questie.API) == "table" then
            pcall(Questie.API.RegisterOnReady, function() ns:Try("quests.questie", ready) end)
        end
    end
    if now and not before then
        for _, event in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, event) end
        frame:SetScript("OnUpdate", function(_, elapsed)
            wait = wait + elapsed
            if wait < STEP then return end
            wait = 0
            ns:Try("quests.look", self.Look, self)
        end)
        frame:Show()
    elseif before and not now then
        for _, event in ipairs(EVENTS) do pcall(frame.UnregisterEvent, frame, event) end
        frame:SetScript("OnUpdate", nil)
        self.list, self.near = {}, {}
    end
    if fn then self:Soon() end
end

function data:Way(quest)
    return quest.inside and L.questsHere or self:Yards(quest.distance)
end

function data:Yards(distance)
    if not distance then return "" end
    if distance >= 1000 then return L.questsFar:format(distance / 1000) end
    return L.questsYards:format(math.floor(distance + 0.5))
end
