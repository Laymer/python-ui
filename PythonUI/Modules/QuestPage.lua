-- The quest page of the window: where to quest at the level of the player, what comes next, and what else fits.
local _, ns = ...
local L = ns.L
local base = ns.StatPriority
local style = base.styles
local page = setmetatable({ id = "questRoute", title = L.quests, tab = "Quests" }, { __index = base })
ns.QuestPage = page

local OTHERS, DUNGEONS = 3, 3

local function ask(fn)
    if not fn then return end
    local first, second = fn("player")
    return ns:Readable(first) and first or nil, ns:Readable(second) and second or nil
end

-- faction, race of the player. Both are nil when the game does not tell.
function ns:QuestSide()
    local faction = ask(UnitFactionGroup)
    if faction ~= "Alliance" and faction ~= "Horde" then return end
    local _, race = ask(UnitRace)
    race = type(race) == "string" and race or ""
    if race:find("Sky", 1, true) then race = "Skyborne" end
    return faction, race
end

-- All stops from level 1 to 59, in order. An unknown race gets the usual start of its side.
function ns:QuestRoute(faction, race)
    local data, route = self.Quests, {}
    local starts = data.start[faction]
    for _, stop in ipairs(starts[race] or starts[data.same[race]] or starts[data.usual[faction]]) do route[#route + 1] = stop end
    for _, stop in ipairs(data.main[faction]) do route[#route + 1] = stop end
    return route
end

local function townOf(zone, faction)
    local place = ns.Quests.zones[zone]
    return place[faction] or place.both
end

local function describe(town)
    return town[2] and L.questTown:format(town[1], town[2], town[3]) or town[1]
end

-- Other zones for this level, those where the level is closest to the middle first
function ns:QuestOthers(faction, race, level, current)
    local list = {}
    for name, place in pairs(self.Quests.zones) do
        if name ~= current and level >= place[1] and level <= place[2] and townOf(name, faction)
            and not (name == "Zephras Isle" and race ~= "Skyborne") then
            list[#list + 1] = { name = name, off = math.abs(level - (place[1] + place[2]) / 2) }
        end
    end
    table.sort(list, function(a, b)
        if a.off ~= b.off then return a.off < b.off end
        return a.name < b.name
    end)
    return list
end

function page:Route(route, faction, level)
    for i, stop in ipairs(route) do
        if level >= stop[2] and level <= stop[3] then
            local place, after = ns.Quests.zones[stop[1]], route[i + 1]
            self:Stat(">", stop[1], {
                { label = L.questStay, reason = L.questLevels:format(stop[2], stop[3]) },
                { label = L.questStart, reason = describe(stop.town or townOf(stop[1], faction)) },
                { label = L.how, reason = place.how },
                { label = L.questCareful, reason = place.careful },
            }, 1)
            if after then
                self:Stat("+", L.questNext:format(after[2], after[1]), {
                    { reason = describe(after.town or townOf(after[1], faction)) },
                }, 0.45)
            end
            return stop[1]
        end
    end
end

function page:Others(faction, race, level, current)
    local list = ns:QuestOthers(faction, race, level, current)
    if #list == 0 then return end
    self.y = self.y + 6
    self:Line(L.questOthers, style.heading)
    for i = 1, math.min(OTHERS, #list) do
        local name = list[i].name
        local place = ns.Quests.zones[name]
        self:Stat("", name, { { reason = L.questOther:format(place[1], place[2], describe(townOf(name, faction))) } }, 0)
    end
end

-- The dungeons for this level, those where it is closest to the middle first
function ns:QuestDungeons(faction, level)
    local list = {}
    for i, dungeon in ipairs(self.Quests.dungeons) do
        if level >= dungeon[2] and level <= dungeon[3] and (not dungeon.only or dungeon.only == faction) then
            list[#list + 1] = { dungeon = dungeon, i = i, off = math.abs(level - (dungeon[2] + dungeon[3]) / 2) }
        end
    end
    table.sort(list, function(a, b)
        if a.off ~= b.off then return a.off < b.off end
        return a.i < b.i
    end)
    return list
end

function page:Dungeons(faction, level)
    local list = ns:QuestDungeons(faction, level)
    if #list == 0 then return end
    self.y = self.y + 6
    self:Line(L.questDungeons, style.heading)
    self:Line(L.questDungeonNote, style.note)
    for i = 1, math.min(DUNGEONS, #list) do
        local dungeon = list[i].dungeon
        local note = dungeon.note
        if type(note) == "table" then note = note[faction] end
        local where = L.questOther:format(dungeon[2], dungeon[3], dungeon[4])
        self:Stat("", dungeon[1], { { reason = note and where .. ". " .. note or where } }, 0.45)
    end
end

function page:Draw(level)
    local data = ns.Quests
    local faction, race = ns:QuestSide()
    if not faction or level < 1 then return self:Line(L.questUnknown, style.note) end
    if level >= 60 then
        self:Line(L.questDone, style.heading)
        self:Line(L.questDoneNote, style.note)
        self:Dungeons(faction, level)
    else
        self:Line(L.questTitle:format(level), style.heading)
        local route = ns:QuestRoute(faction, race)
        local current = self:Route(route, faction, level)
        self:Others(faction, race, level, current)
        self:Dungeons(faction, level)
        self.y = self.y + 4
        self:Button(self.whole and L.questLess or L.questMore, function() self.whole = not self.whole end)
        if self.whole then
            for _, stop in ipairs(route) do
                self:Line(("%d-%d  %s"):format(stop[2], stop[3], stop[1]), level > stop[3] and style.small or nil)
            end
        end
    end
    self:Source(data.date, data.gameVersion, data.sources)
end

ns.SpecWindow:RegisterModule(page)
