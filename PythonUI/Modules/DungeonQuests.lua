-- The quests of the player that belong to a dungeon, whatever the tracker shows: what is left of each and which boss it
-- needs. Data/DungeonMaps.lua knows many quests by their number. Others belong here if the quest log puts them under the
-- dungeon or if they name one of its bosses. The dungeon window, the plate below the minimap and the map use it.
--
--   ns.DungeonQuests:List(id, name)  { { id, title, level, done, failed, objectives, bosses = { name, ... },
--                                    spots = { { name, floor, x, y }, ... }, areas = { { name, floor, x, y, floor, x, y, ... } } } }, id: number of the map of the dungeon
--   :Boss(id, name)                  "killed", "fight" or nil, and what this run knows about the boss
--   :Needs(id, name, boss)           the quests that still need this boss
--   :Next()                          what to do next where the player is: { quest, text, have, need, percent }
--   :Missing(id, name)               bosses of this run whose place is not known
--   quest.nowhere: something is left, but no place of it is known. spot.back: who takes the quest back
--   .stamp                           another number after each change of the quest log
local _, ns = ...
local data = ns.QuestData

local quests = { stamp = 0 }
ns.DungeonQuests = quests

local SHORT = 5                             -- a word of a name with fewer letters says too little
local cache, log = {}, nil

local function plain(name) return (name:lower():gsub("^the ", "")) end

local function has(line, name) return name ~= "" and line:lower():find(name:lower(), 1, true) ~= nil end

-- "Head of VanCleef" belongs to "Edwin VanCleef".
local function about(line, boss)
    if has(line, boss) then return true end
    local last = boss:match("(%S+)$")
    return last ~= nil and #last >= SHORT and has(line, last)
end

local function info(id) return ns.DungeonMaps[id] or {} end
quests.Info = function(_, id) return info(id) end

local function run(id)
    local now = ns.Dungeon.run
    return now and now.id == id and now or nil
end

-- All names of bosses there: of our data and of the list of the game
local function bosses(id)
    local list, seen = {}, {}
    local function add(name)
        if not seen[name:lower()] then seen[name:lower()], list[#list + 1] = true, name end
    end
    for name in pairs(info(id).bosses or {}) do add(name) end
    for _, boss in ipairs(run(id) and run(id).bosses or {}) do add(boss.name) end
    table.sort(list)
    return list
end

local function belongs(quest, id, name, names)
    local known = (info(id).quests or {})[quest.id]
    if known then return known end
    -- Not the other way round: the quests of the Wetlands do not belong to "Excavation Site: Wetlands".
    local zone, place = plain(quest.zone or ""), plain(name or "")
    if zone ~= "" then
        local same = ns.DungeonLoot:Known(nil, zone) -- such as "Sunken Temple" and "The Temple of Atal'Hakkar"
        if place ~= "" and zone:find(place, 1, true) or same and same == ns.DungeonLoot:Known(id, place) then return {} end
    end
    for _, part in ipairs(quest.objectives) do
        for _, boss in ipairs(names) do if has(part.text, boss) then return {} end end
    end
end

-- What is left of a quest: bosses and places. A part that is finished needs its boss no more.
local function left(quest, known, names, wide, ends)
    local result, spots, seen = {}, {}, {}
    -- Ready, or nothing to do but to talk: who takes it back, if that is inside
    if not quest.failed and (quest.done or #quest.objectives == 0) then
        for _, one in ipairs(ends or {}) do spots[#spots + 1] = { name = one[1], floor = one[2], x = one[3], y = one[4], back = true } end
    end
    if quest.done or quest.failed then return result, spots, {} end
    local function open(name)
        for _, part in ipairs(quest.objectives) do if about(part.text, name) then return not part.finished end end
        return true
    end
    local function add(name)
        if not seen[name] and open(name) then result[#result + 1] = name end
        seen[name] = true
    end
    for _, one in ipairs(known) do
        if type(one) == "string" then add(one) elseif open(one[1]) then spots[#spots + 1] = { name = one[1] == "Place to reach" and ns.L.dungeonReach or one[1] == "Place to use" and ns.L.dungeonUse or one[1], floor = one[2], x = one[3], y = one[4] } end
    end
    for _, part in ipairs(quest.objectives) do
        if not part.finished then for _, boss in ipairs(names) do if has(part.text, boss) then add(boss) end end end
    end
    local areas = {}
    for _, area in ipairs(wide or {}) do if open(area[1]) then areas[#areas + 1] = area end end
    return result, spots, areas
end

function quests:List(id, name)
    if not id then return {} end
    log = log or data:Log()
    local now = run(id)
    local key = id .. ":" .. (now and #now.bosses or 0)
    if cache[key] then return cache[key] end
    local list, names = {}, bosses(id)
    for _, quest in ipairs(log) do
        local known = belongs(quest, id, name or now and now.name, names)
        if known then
            local need, spots, areas = left(quest, known, names, (info(id).areas or {})[quest.id], (info(id).ends or {})[quest.id])
            list[#list + 1] = { id = quest.id, title = quest.title, level = quest.level, done = quest.done, failed = quest.failed,
                objectives = quest.objectives, bosses = need, spots = spots, areas = areas,
                nowhere = info(id).floors and not quest.done and not quest.failed and #quest.objectives > 0 and #need + #spots + #areas == 0 or nil }
        end
    end
    -- What can still be done comes first, otherwise the order of the quest log
    for i, quest in ipairs(list) do quest.order = (quest.failed and 2 or quest.done and 1 or 0) * 1000 + i end
    table.sort(list, function(a, b) return a.order < b.order end)
    cache[key] = list
    return list
end

local function same(a, b)
    a, b = a:lower(), b:lower()
    return a == b or a:find(b, 1, true) ~= nil or b:find(a, 1, true) ~= nil
end

function quests:Boss(id, name)
    for _, boss in ipairs(run(id) and run(id).bosses or {}) do
        if same(boss.name, name) then return boss.killed and "killed" or boss.fight and "fight" or nil, boss end
    end
end

function quests:Needs(id, name, boss)
    local list = {}
    for _, quest in ipairs(self:List(id, name)) do
        for _, other in ipairs(quest.bosses) do
            if same(other, boss) then
                list[#list + 1] = quest
                break
            end
        end
    end
    return list
end

function quests:Next()
    local now = ns.Dungeon.run
    if not now then return end
    local list = self:List(now.id, now.name)
    local function look(quest)
        if quest.done or quest.failed then return end
        for _, part in ipairs(quest.objectives) do
            local gone = false
            for _, boss in ipairs(quest.bosses) do
                if about(part.text, boss) and self:Boss(now.id, boss) == "killed" then gone = true end
            end
            if not part.finished and not gone then
                return { quest = quest, text = data.Bare(part.text), have = part.have, need = part.need, percent = part.percent }
            end
        end
    end
    for _, quest in ipairs(list) do -- what the player chose himself comes first
        local found = quest.id == data.focus and look(quest)
        if found then return found end
    end
    for _, quest in ipairs(list) do
        local found = look(quest)
        if found then return found end
    end
end

function quests:Missing(id)
    local list = {}
    for _, boss in ipairs(run(id) and run(id).bosses or {}) do
        local known = false
        for name in pairs(info(id).bosses or {}) do known = known or same(name, boss.name) end
        if not known then list[#list + 1] = boss end
    end
    return list
end

-- The parts of a quest in short lines, with what the group has: for windows and tips
function quests:Lines(quest)
    local lines = {}
    if quest.done or quest.failed then
        lines[1] = { text = quest.failed and ns.L.dungeonQuestFailed or ns.L.dungeonQuestDone, done = quest.done }
        return lines
    end
    for _, part in ipairs(quest.objectives) do
        local value = part.need and (part.percent and math.floor(part.have) .. "%" or part.have .. "/" .. part.need) or nil
        lines[#lines + 1] = { text = data.Bare(part.text), value = value, done = part.finished }
    end
    if quest.nowhere then lines[#lines + 1] = { text = ns.L.dungeonNoSpot, group = true } end
    local with = ns.QuestTracker and ns.QuestTracker:Mates(quest.id)
    if with then lines[#lines + 1] = { text = with, group = true } end
    return lines
end

---------------------------------------------------------------------------
-- News
---------------------------------------------------------------------------

function quests:Forget()
    log, cache, self.stamp = nil, {}, self.stamp + 1
    if ns.QuestTracker then ns.QuestTracker:Forget() end
end

local events, queued = CreateFrame("Frame"), false
events:SetScript("OnEvent", function()
    if queued then return end
    queued = true -- many of them come at once
    C_Timer.After(0.3, function()
        queued = false
        ns:Try("dungeonQuests", quests.Forget, quests)
    end)
end)
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "UNIT_QUEST_LOG_CHANGED" }) do
    pcall(events.RegisterEvent, events, event)
end
