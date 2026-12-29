-- The quest page: every level of every race has a stop, and nothing sends a player to a town of the other side.
local c, ns = ...
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
local data, page = ns.Quests, ns.QuestPage
assert(data.date:match("^2026%-%d%d%-%d%d$"))
print("DATE " .. data.date)

local function short(text, most, where)
    assert(type(text) == "string" and #text > 2 and #text <= most and not text:find("%s$"), where .. ": " .. tostring(text))
end
local function town(place, where)
    short(place[1], 32, where)
    assert(#place == 1 or place[2] > 0 and place[2] < 100 and place[3] > 0 and place[3] < 100, where)
end
for name, zone in pairs(data.zones) do
    assert(zone[1] < zone[2] and zone[2] <= 60 and (zone.Alliance or zone.Horde or zone.both), name)
    short(zone.how, 100, name)
    if zone.careful then short(zone.careful, 80, name) end
    for _, side in ipairs({ "Alliance", "Horde", "both" }) do if zone[side] then town(zone[side], name) end end
end

local races = {
    Alliance = { "Human", "Dwarf", "Gnome", "NightElf", "Skyborne", "", "Unheard" },
    Horde = { "Orc", "Troll", "Tauren", "Scourge", "Skyborne", "", "Unheard" },
}
for side, list in pairs(races) do
    for _, race in ipairs(list) do
        local at = 1
        for _, stop in ipairs(ns:QuestRoute(side, race)) do
            local where = side .. " " .. race .. " " .. stop[1]
            local zone = assert(data.zones[stop[1]], where)
            assert(stop[2] == at and stop[3] >= at, where .. ": a gap at level " .. at)
            assert(stop[2] >= zone[1] - 1 and stop[3] <= zone[2] + 1, where .. ": outside of the zone's levels")
            assert(stop.town or zone[side] or zone.both, where .. ": no town")
            if stop.town then town(stop.town, where) end
            at = stop[3] + 1
        end
        assert(at == 60, side .. " " .. race)
        for level = 1, 59 do
            for _, other in ipairs(ns:QuestOthers(side, race, level)) do
                assert(data.zones[other.name][side] or data.zones[other.name].both)
                assert(other.name ~= "Zephras Isle" or race == "Skyborne")
            end
        end
    end
end
local last = 0
for _, dungeon in ipairs(data.dungeons) do
    short(dungeon[1], 30, "dungeon") short(dungeon[4], 50, dungeon[1])
    assert(dungeon[2] >= last and dungeon[3] >= dungeon[2] and dungeon[3] <= 60, dungeon[1])
    assert(dungeon.only == nil or races[dungeon.only], dungeon[1])
    if type(dungeon.note) == "table" then assert(dungeon.note.Alliance and dungeon.note.Horde) end
    last = dungeon[2]
end

-- What the page says
local side, race = "Alliance", "NightElf"
UnitFactionGroup = function() return side, "localized" end
UnitRace = function() return "localized", race, 4 end
local said, stat, line = {}, page.Stat, page.Line
page.Stat = function(self, mark, name, reasons, ...)
    said[#said + 1] = mark .. name
    for _, item in ipairs(reasons) do said[#said + 1] = item.reason end
    return stat(self, mark, name, reasons, ...)
end
page.Line = function(self, text, ...) said[#said + 1] = text return line(self, text, ...) end
local function draw(level)
    c.level, said = level, {}
    page:Refresh("ROGUE", "COMBAT")
    return table.concat(said, "\n")
end
local function has(text, what) assert(text:find(what, 1, true), what .. " is missing in\n" .. text) end
local text = draw(21)
has(text, "Your route at level 21") has(text, ">Ashenvale") has(text, "level 21 to 22") has(text, "Astranaar (37, 50)") has(text, "+At level 23: Duskwood")
assert(not text:find("Splintertree", 1, true) and not text:find("The Barrens", 1, true))
side, race = "Horde", "Scourge"
text = draw(12)
has(text, ">Silverpine Forest") has(text, "+At level 15: The Barrens") has(text, "The Crossroads (52, 30)")
text = draw(22)
has(text, ">The Barrens") has(text, "Camp Taurajo (45, 59)") has(text, "Wailing Caverns")
text = draw(29)
has(text, "City of Dalaran") has(text, "Wordeen Voidglare") assert(not text:find("Emissary Jacques", 1, true))
race = "WindshaperSkyborne"
has(draw(5), ">Zephras Isle")
race = c.secret
has(draw(5), ">Durotar") -- the usual start
assert(not draw(59):find("+At level", 1, true))
-- The whole route opens and closes.
draw(30)
local shown = #said
page.buttons[1].scripts.OnClick()
assert(page.whole)
draw(30)
assert(#said == shown + #ns:QuestRoute("Horde", "Orc"))
page.buttons[1].scripts.OnClick()
assert(not page.whole)
has(draw(60), "You are level 60") assert(not text:find(">Tanaris", 1, true))
side = c.secret
has(draw(30), ns.L.questUnknown)
side = "Neutral"
has(draw(30), ns.L.questUnknown)
for _, item in ipairs(page.lines) do assert(item.x + item.w <= ns.SpecWindow.CONTENT) end
page.Stat, page.Line = nil, nil
UnitFactionGroup, UnitRace = nil, nil
c.level = 60
