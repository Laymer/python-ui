-- The world map: the route with its marks, the card beside it, OpenMap through its interface, the extras on the map of the
-- game, its settings and its window; closed, in battlegrounds, with a controller and with secret values nothing happens.
local c, ns = ...
local globals = {} -- the other suites run in the same game: nothing of this one may stay
for name, value in pairs(_G) do globals[name] = value end
local L, W, data = ns.L, ns.WorldMap, ns.QuestData
local said = {}
print = function(_, text) said[#said + 1] = text end
local now = 100
GetTime = function() return now end

local made, base = {}, getmetatable(CreateFrame()).__index
local function child(parent)
    local f = CreateFrame()
    f.parent, made[#made + 1] = parent, f
    f.CreateTexture, f.CreateFontString = child, child
    f.IsShown = function(self) return self.shown ~= false end
    f.SetTexture = function(self, t) self.path = t end
    f.SetTextColor = function(self, r, g, b) self.color = { r, g, b } end
    f.SetVertexColor = f.SetTextColor
    f.SetRotation = function(self, r) self.turned = r end
    f.SetAlpha = function(self, a) self.alpha = a end
    f.SetDesaturated = function(self, on) self.gray = on end
    f.SetFrameLevel, f.SetFrameStrata = function(self, l) self.level = l end, function(self, s) self.strata = s end
    f.SetPoint = function(self, p, a, b, x, y) self.point = { p, a, b, x, y } return base.SetPoint(self, p, a, b, x, y) end
    f.GetFrameLevel = function(self) return self.level or 1 end
    f.IsVisible = function(self) while self do if self.shown == false then return false end self = self.parent end return true end
    f.GetChildren = function(self) local t = {} for _, one in ipairs(made) do if one.parent == self and one.kind then t[#t + 1] = one end end return unpack(t) end
    f.SetClipsChildren, f.SetGradient, f.SetSmoothing = function() end, function() end, function() end
    return f
end
local source = CreateFrame
CreateFrame = function(...) if select("#", ...) == 0 then return source() end local f = child((select(3, ...))) f.kind = ... return f end
CreateColor = function(...) return { ... } end
CreateVector2D = function(x, y) return { x = x, y = y } end
UIParent.GetWidth = function(self) return self.w end
UIParent:SetSize(1600, 900)
local lines = {}
GameTooltip = { SetOwner = function() lines = {} end, SetText = function(_, t) lines[1] = t end, AddLine = function(_, t) assert(type(t) == "string") lines[#lines + 1] = t end,
    Show = function() end, Hide = function() end }
local function tells(text) return table.concat(lines, "\n"):find(text, 1, true) ~= nil end
local cursorX, cursorY = 0, 0
GetCursorPosition = function() return cursorX, cursorY end

local function frames(parent, level) local f = CreateFrame("Frame", nil, parent) f.level = level return f end

---------------------------------------------------------------------------
-- The world: left, right, top, bottom in yards
---------------------------------------------------------------------------
local rects = {
    [1414] = { 1, 17066, -19733, 12799, -11733 }, [1415] = { 0, 18171, -22569, 11176, -15973 },
    [1429] = { 0, 1535, -1935, -7939, -10254 }, [1436] = { 0, 3016, -483, -9400, -11733 }, [1433] = { 0, -1570, -3741, -8575, -10022 },
    [1431] = { 0, 833, -1866, -9716, -11516 }, [1437] = { 0, -389, -4525, -2147, -4904 }, [1413] = { 1, 2622, -7510, 1612, -5143 },
    [1453] = { 0, 1380, 36, -8278, -9175 },
}
local home = 1429
local function info(map, x, y)
    if map == 1415 then return x < .5 and { mapID = 1436 } or { mapID = 1433 } end
end
C_Map = {
    GetBestMapForUnit = function() return home end,
    GetWorldPosFromMapPos = function(map, at)
        local r = rects[map]
        if r then return r[1], { x = r[4] + (r[5] - r[4]) * at.y, y = r[2] + (r[3] - r[2]) * at.x } end
    end,
    GetMapRectOnMap = function(map, on) assert(on == 947) if map == 1414 then return 0, .5, 0, 1 elseif map == 1415 then return .5, 1, 0, 1 end end,
    GetMapInfoAtPosition = info,
}
local here = { -9400, 0, 0, 0 }
UnitPosition = function() return unpack(here) end
C_QuestLog = { GetNumQuestLogEntries = function() return 0 end, GetInfo = function() end, GetMaxNumQuestsCanAccept = function() return 20 end }
UnitFactionGroup = function() return "Alliance" end
UnitRace = function() return "Human", "Human" end
local place = "none"
GetInstanceInfo = function() return "x", place end
Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
C_TaxiMap = { GetTaxiNodesForMap = function(map)
    if map == 1415 then return { { name = "Sentinel Hill, Westfall", position = { x = .43, y = .79 }, faction = 2 }, { name = "Undercity, Tirisfal", position = { x = .4, y = .3 }, faction = 1 },
        { name = "Lakeshire, Redridge", position = { x = .5, y = .75 }, faction = 2 } } end
    return {}
end }

local map = child(UIParent)
WorldMapFrame = map
map.shown, map.id, map.large = false, 1415, false
map.box = { 100, 800, 1000, 700 } -- left, top, width, height on the screen
local function size(f, get)
    f.GetLeft, f.GetTop = function() return get()[1] / f.scale end, function() return get()[2] / f.scale end
    f.GetWidth, f.GetHeight = function() return get()[3] / f.scale end, function() return get()[4] / f.scale end
end
size(map, function() return map.box end)
map.GetFrameStrata, map.GetMapID, map.IsMaximized = function() return "HIGH" end, function() return map.id end, function() return map.large end
map.GetAlpha = function() return map.alpha or 1 end
map.GetPoint = function() if map.point then local p = map.point if type(p[2]) == "table" then return unpack(p, 1, 5) end end return "CENTER", UIParent, "CENTER", 0, 0 end
map.GetNumActivePinsByTemplate = function(_, template) return map.pins == template and 3 or 0 end
local protected = map.SetPoint
map.SetPoint = function(...) assert(not c.combat, "protected") return protected(...) end
map.GetScale = function(self) return self.scale end
map.SetScale = function(self, s) assert(not c.combat, "protected") self.scale = s end
local scroll, canvas = child(map), child(map)
map.ScrollContainer = scroll
map.GetCanvas = function() return canvas end
canvas.box = { 110, 750, 900, 600 }
size(scroll, function() return { 110, 750, 900, 600 } end) size(canvas, function() return canvas.box end)
local cvars = { worldMapShowPlayerCoords = "0", worldMapShowCursorCoords = "0", mapFade = "0" }
C_CVar = { GetCVar = function(name) return cvars[name] end, SetCVar = function(name, value) assert(not c.combat and cvars[name]) cvars[name] = value end }

c.level = 12
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local function look() now = now + 1 for _ = 1, 3 do W.driver.scripts.OnUpdate(W.driver, 1) end c:flush() assert(#said == 0, said[1]) end
local function visible(f) while f do if f.shown == false then return false end f = f.parent end return true end
local function shown(path) local t = {} for _, f in ipairs(made) do if f.path and f.path:find(path, 1, true) and f.parent and visible(f) then t[#t + 1] = f end end return t end
local function says(text) for _, f in ipairs(made) do if type(f.text) == "string" and f.text:find(text, 1, true) and visible(f) then return f end end end
local function stops() local t = {} for _, f in ipairs(shown("MapStop.tga")) do t[f.parent.info.zone] = f.parent end return t end
local db = W.db

---------------------------------------------------------------------------
-- Closed: nothing is made. Open: the route and the card
---------------------------------------------------------------------------
look() assert(not W.layer and not W.card.root)
map.shown = true look()
assert(W.layer.shown and W.layer.w == 900 and W.layer.point[4] == 110 and W.layer.point[5] == 750 and W.layer.strata == "HIGH")
local all = stops()
assert(all["Elwynn Forest"] and all["Westfall"] and all["Redridge Mountains"] and all["Duskwood"])
assert(all["Westfall"].text.text == 10 and all["Westfall"].w > all["Redridge Mountains"].w and all["Elwynn Forest"].check.shown and all["Elwynn Forest"].text.text == "")
-- Sentinel Hill lies where the continent has it.
local spot = W.SpotOf("Westfall", ns.Quests.zones.Westfall.Alliance)
local x = (spot.west - 18171) / (-22569 - 18171) * 900
assert(math.abs(all["Westfall"].point[4] - x) < .01 and spot.world == 0)
assert(#shown("QuestChevron.tga") > 0 or #shown("MapDot.tga") > 0)
for _, mark in ipairs(shown("QuestChevron.tga")) do assert(type(mark.turned) == "number") end
-- The card stands beside the map, at the right.
local card = W.card
assert(card.root.shown and card.root.point[4] == 1104 and card.root.point[5] == 800)
assert(says("Your way, level 12") and says("Westfall") and says(ns.Quests.zones.Westfall.how) and says("Next, at level") and says("Lead me to Sentinel Hill") and says("Also fits your level"))
assert(says("Redridge Mountains") and says(ns.Places.ways.Alliance.Westfall["Redridge Mountains"]) and not says("Horde"))
assert(says("None yet. Hall of Thanes from level 13."))
assert(not says(L.mapKnown) and not says(L.mapUnknown)) -- nobody knows yet
assert(not says(L.mapHere)) home = 1436 look() assert(says(L.mapHere)) home = 1429 look() assert(not says(L.mapHere))
-- All of it belongs to the map: with a click the game lifts the map over every other window of the screen.
assert(W.layer.parent == scroll and card.root.parent ~= map and card.root.parent.parent == map and W.handle.parent == map)
local pinned = frames(canvas, 2300) look() assert(W.layer.level > 2300)
map.level, pinned.level = 4000, 6300 look() assert(W.layer.level > 6300 and card.root.level > 4000 and W.handle.level > 4500) map.level, pinned.level = nil, 2300 look()
-- The measure of the screen, however large the map is
UIParent.scale = .64 look() assert(math.abs(W.layer.scale - .64) < .001 and math.abs(card.root.scale - .64) < .001) UIParent.scale = 1 look()
-- A tab and a panel of others at its side: the card stands beyond them.
local tab, panel = frames(map, 20), frames(map, 20)
size(tab, function() return { 1102, 760, 44, 50 } end) size(panel, function() return { 1150, 800, 200, 600 } end)
panel.shown = false look() assert(card.root.point[4] == 1150) panel.shown = true UIParent:SetSize(2000, 900) look() assert(card.root.point[4] == 1354)
-- Spoken Places puts its tab below the lowest child at the side of the map that is shorter than half of the map, and its
-- panel beyond the widest. The card stands at the map and keeps its place while it grows, shrinks and is folded.
panel.shown = false
SpokenPlacesPanelToggle, SpokenPlacesPanel = tab, panel
size(card.foot, function()
    local at, k = card.root.point, card.root.scale
    return { at[4] * k, at[5] * k - card.height * k + card.foot.point[5] + 1, 250 * k, 1 }
end)
local function column()
    local lowest, reach = 800, 0
    for _, child in ipairs({ map:GetChildren() }) do
        if child ~= tab and child ~= panel and child:IsVisible() then
            local x, y, wide, high = W.Box(child)
            if x and x >= 1088 and x + wide / 2 > 1100 and y <= 812 and y - high >= 88 and high < 350 then
                lowest, reach = math.min(lowest, y - high), math.max(reach, x + wide - 1100)
            end
        end
    end
    return lowest, reach
end
size(tab, function() return { 1102, column() - 3, 44, 50 } end)
size(panel, function() local _, reach = column() return { 1102 + reach, 800, 200, 700 } end)
local function still()
    for _ = 1, 4 do
        look() assert(card.root.point[4] == 1104 and card.root.point[5] == 800)
        assert(card.foot.shown and math.abs(tab:GetTop() - (math.max(100, 800 - card.height) - 3)) < .01) -- right below the card
        assert(panel:GetLeft() >= 1104 + 250)
    end
end
for _, open in ipairs({ false, true }) do
    panel.shown = open
    still() W:Lead("Sentinel Hill", spot) still() W:Lead(nil) still() card.fold.scripts.OnClick() still() card.fold.scripts.OnClick() still()
end
SpokenPlacesPanelToggle, SpokenPlacesPanel = nil, nil
tab.shown, panel.shown = false, false UIParent:SetSize(1600, 900) look() assert(card.root.point[4] == 1104)
-- Nothing new is made while nothing changes.
local before = #made for _ = 1, 20 do look() end assert(#made == before)
-- No room at the right: at the left. Nowhere: on the map.
map.box = { 400, 800, 1000, 700 } look() assert(card.root.point[4] == 146 and not card.foot.shown)
map.box = { 100, 800, 1450, 700 } look() assert(card.root.point[4] == 110 + 900 - 250 - 12)
map.box = { 100, 800, 1000, 700 } look()
card.fold.scripts.OnClick() c:flush() look() assert(db.folded and not says("Lead me to") and says("Your way, level 12")) card.fold.scripts.OnClick() c:flush() look() assert(says("Lead me to"))

---------------------------------------------------------------------------
-- Leading there
---------------------------------------------------------------------------
local button = says("Lead me to Sentinel Hill")
button.run() look()
assert(data.goal and data.goal.title == "Sentinel Hill" and W:Leads("Sentinel Hill") and says("Stop leading me"))
data:Look() assert(data.near[1] == data.goal and data.goal.distance > 500)
here[1], here[2] = spot.north, spot.west data:Look() assert(not data.goal and not data.near[1]) here[1], here[2] = -9400, 0 look() assert(says("Lead me to"))
-- With the button of a stop, and its tooltip
local westfall = stops()["Westfall"]
westfall.scripts.OnEnter() assert(tells("Westfall") and tells("Level 10") and tells(L.mapClickLead))
westfall.scripts.OnClick() assert(data.goal and tells(L.mapClickStop)) westfall.scripts.OnClick() assert(not data.goal)
stops()["Redridge Mountains"].scripts.OnEnter() assert(tells(ns.Places.ways.Alliance.Westfall["Redridge Mountains"]))
stops()["Elwynn Forest"].scripts.OnEnter() assert(tells("done"))
data:Lead({ id = "place", title = "x", spot = { north = 0, west = 0, world = 0 }, objectives = {} }) data:Focus(5) assert(not data.goal) data:Focus(5)
-- The way there is on the map as well: from the player to the place, and no other way beside it.
canvas.box = { -2650, 4090, 7200, 4800 }
    -- So close that the zone fills the map: nothing stands over its town
    ns.Components:Set("worldMap", "enabled", true) c:flush() look() assert(not stops()["Westfall"])
    canvas.box = { -1045, 2270, 3600, 2400 } W:Lead("Sentinel Hill", spot) look()
local way = shown("QuestChevron.tga") assert(#way > 3 and #shown("MapDot.tga") == 0)
local px, py = (here[2] - 18171) / (-22569 - 18171) * 7200 - 2760, (here[1] - 11176) / (-15973 - 11176) * 4800 - 3340
local gx, gy = (spot.west - 18171) / (-22569 - 18171) * 7200 - 2760, (spot.north - 11176) / (-15973 - 11176) * 4800 - 3340
for _, mark in ipairs(way) do -- on the straight line between them
    local mx, my = mark.point[4], -mark.point[5]
    assert(math.abs((gx - px) * (my - py) - (gy - py) * (mx - px)) / math.sqrt((gx - px) ^ 2 + (gy - py) ^ 2) < 1)
end
local corners = shown("QuestMark.tga") assert(#corners >= 1 and says("Leading you to") and says(" yd"))
local first = way[1].point[4] here[2] = here[2] + 400 look() assert(shown("QuestChevron.tga")[1].point[4] ~= first) here[2] = 0 look()
W:Lead("Sentinel Hill", spot) look() assert(not says("Leading you to") and #shown("QuestChevron.tga") > 0)
here[1] = c.secret W:Lead("Sentinel Hill", spot) look() here[1] = -9400 W:Lead(nil) canvas.box = { 110, 750, 900, 600 } look()
-- Another continent: a word about it, in the card or, without it, in the chat
W:Lead("Far", { north = 0, west = 0, world = 1 }) look() assert(says("Far is on another continent")) W:Lead(nil)
card.fold.scripts.OnClick() look() W:Lead("Far", { north = 0, west = 0, world = 1 }) assert(#said == 1) said = {} card.fold.scripts.OnClick() look()
data:Look() assert(data.goal and not data.near[1]) W:Lead("Far", data.goal.spot) assert(not data.goal)

---------------------------------------------------------------------------
-- The map of the game: flight points, dungeons, levels
---------------------------------------------------------------------------
local flights = shown("UI-Taxi-Icon-Green") assert(#flights == 2 and not flights[1].gray)
NumTaxiNodes = function() return 3 end
local nodes = { { "Sentinel Hill, Westfall", "CURRENT" }, { "Lakeshire, Redridge", "DISTANT" }, { "Sentinel Hill, Westfall", "DISTANT" } }
TaxiNodeName, TaxiNodeGetType = function(i) return nodes[i][1] end, function(i) return nodes[i][2] end
W.driver.scripts.OnEvent(W.driver, "TAXIMAP_OPENED") look()
assert(ns.character.flights["Sentinel Hill, Westfall"] == true and ns.character.flights["Lakeshire, Redridge"] == false)
flights = shown("UI-Taxi-Icon-Green") assert(#flights == 2 and not flights[1].gray and flights[2].gray and says(L.mapUnknown))
flights[2].parent.scripts.OnEnter() assert(tells("Lakeshire") and tells(L.mapNotLearned))
nodes[2][2] = "REACHABLE" W.driver.scripts.OnEvent(W.driver, "TAXIMAP_OPENED") look() assert(says(L.mapKnown))
assert(W:Learned("Nowhere") == nil)
local gates = shown("MapGate.tga") assert(#gates > 5)
for _, gate in ipairs(gates) do gate.parent.scripts.OnEnter() assert(tells("Level ")) end
map.pins = "DungeonEntrancePinTemplate" map.alpha = .5 W:Refresh() look() assert(#shown("MapGate.tga") == 0 and #shown("UI-Taxi-Icon-Green") == 2)
map.pins, map.alpha = nil, 1 W:Refresh() look()
cursorX, cursorY = 300, 500 look() assert(says("Westfall  Level ")) cursorX = 900 look() assert(says("Redridge Mountains  Level ")) cursorX = 5 look() assert(not W.layer.zone.shown)
-- The map of one zone: only what lies there. The world: the route, nothing else.
map.id = 1436 look() all = stops()
-- The map of the zone itself: no mark and no name over its town, only the way out of it
assert(not next(all) and says("Westfall  Level ") and #shown("QuestChevron.tga") > 0 and #shown("MapDot.tga") == 0 and #shown("UI-Taxi-Icon-Green") == 1)
for _, f in ipairs(shown("QuestChevron.tga")) do local x, y = f.point[4], -f.point[5] assert(x < 100 or y < 100 or x > 800 or y > 500) end -- only near the edge
map.id = 947 look() all = stops() assert(all["Westfall"].point[4] > 450 and #shown("UI-Taxi-Icon-Green") == 0 and #shown("MapGate.tga") == 0)
map.id = 9999 look() assert(not next(stops())) map.id = 1415 look()
-- The whole route
local count = 0 for _ in pairs(stops()) do count = count + 1 end
says("Show my whole route").run() c:flush() look()
local more = 0 for _ in pairs(stops()) do more = more + 1 end assert(more >= count and db.whole and says("Show only the next steps"))
says("Show only the next steps").run() c:flush() look() assert(not db.whole)
-- Zoomed in: the way is cut at the edge, and there are never too many marks.
canvas.box = { -90000, 90000, 200000, 150000 } look() assert(#shown("QuestChevron.tga") + #shown("MapDot.tga") <= 120) canvas.box = { 110, 750, 900, 600 } look()

---------------------------------------------------------------------------
-- Every level of every race on both sides has its stop, the ways and entrances fit the route
---------------------------------------------------------------------------
for faction, starts in pairs(ns.Quests.start) do
    UnitFactionGroup = function() return faction end
    for race in pairs(starts) do
        UnitRace = function() return race, race end
        for level = 1, 60 do
            c.level = level W:Refresh() look()
            assert((W.now ~= nil) == (level < 60), race .. level)
            if W.now and W.stops[W.now + 1] then assert(W:Way(W.stops[W.now], W.stops[W.now + 1]), race .. ": " .. W.stops[W.now].zone .. " to " .. W.stops[W.now + 1].zone) end
        end
        assert(says("You are level 60") and not next(stops()) and not says("Show my whole route") and not says("Show only"))
    end
end
for zone in pairs(ns.Quests.zones) do assert(ns.Places.maps[zone], zone) end
for _, dungeon in ipairs(ns.Quests.dungeons) do assert(ns.Places.entrances[dungeon[1]], dungeon[1]) end
for faction, froms in pairs(ns.Places.ways) do for from, tos in pairs(froms) do assert(ns.Places.maps[from]) for to, text in pairs(tos) do assert(ns.Places.maps[to] and #text < 130, faction) end end end
UnitFactionGroup, UnitRace, c.level = function() return "Alliance" end, function() return "Human", "Human" end, 12 W:Refresh() look()
-- The game does not tell the side or the level.
UnitFactionGroup = function() return c.secret end W:Refresh() look() assert(says(L.questUnknown) and not next(stops())) UnitFactionGroup = function() return "Alliance" end
c.level = c.secret W:Refresh() look() assert(says("Your way")) c.level = 12 W:Refresh() look()

---------------------------------------------------------------------------
-- Settings of the game: on, and back to what the player had
---------------------------------------------------------------------------
assert(cvars.worldMapShowPlayerCoords == "1" and cvars.mapFade == "1" and ns.character.mapSettings.mapFade == "0")
ns.Components:Set("worldMap", "fade", false) c:flush() assert(cvars.mapFade == "0" and cvars.worldMapShowCursorCoords == "1" and ns.character.mapSettings.mapFade == nil)
ns.Components:Set("worldMap", "fade", true) c:flush() assert(cvars.mapFade == "1")
cvars.mapFade = "0" W:Game() c:flush() assert(cvars.mapFade == "0") -- the player's own change stays
-- The window: untouched until somebody moves it
assert(not map.point and map.scale == 1 and W.handle.shown and W.handle.w > 700)
cursorX, cursorY = 500, 790 W.handle.scripts.OnDragStart() cursorX, cursorY = 600, 690 look() W.handle.scripts.OnDragStop() look()
assert(map.point[1] == "TOPLEFT" and math.abs(map.point[4] - 200) < 1 and math.abs(map.point[5] + 200) < 1)
map.point = nil look() assert(map.point) -- the game has put it back into its own place
ns.Components:Set("worldMap", "mapSize", .8) c:flush() look() assert(map.scale == .8)
map.large = true look() assert(map.scale == 1 and not W.handle.shown) map.large = false look() assert(map.scale == .8)
map.point, c.combat = nil, true look() assert(not map.point and not W.handle.shown and W.layer.shown) c.combat = nil look() assert(map.point)
db.mapPlace = { x = 0 / 0, y = 5 } map.point = nil look() assert(not map.point)
W:ResetWindow() assert(#said == 1) said = {} c:flush() look() assert(map.scale == 1 and not db.mapPlace)
ns.Components:Set("worldMap", "move", false) c:flush() look() assert(not W.handle.shown) ns.Components:Set("worldMap", "move", true) c:flush() look()
C_AddOns = { IsAddOnLoaded = function(name) return name == "BlizzMove" end } look() assert(not W.handle.shown) C_AddOns = globals.C_AddOns look() assert(W.handle.shown)

---------------------------------------------------------------------------
-- Not in battlegrounds, not with a controller, not with secret measures
---------------------------------------------------------------------------
local function gone() look() assert(not W.layer.shown and not card.root.shown) end
place = "pvp" gone() assert(not W.handle.shown) place = "none" look() assert(W.layer.shown and card.root.shown)
InputUtil = { IsGamepadUIEnabled = function() return true end } gone() InputUtil = nil look() assert(W.layer.shown)
local left = scroll.GetLeft scroll.GetLeft = function() return c.secret end gone() scroll.GetLeft = left look() assert(W.layer.shown)
map.GetCanvas = nil gone() map.GetCanvas = function() return canvas end look()
map.shown = false gone() map.shown = true look() assert(W.layer.shown)
-- Each switch, and the one for everything
ns.Components:Set("worldMap", "route", false) c:flush() look() assert(not next(stops()) and card.root.shown and #shown("MapGate.tga") > 0 and not says("Show my whole route"))
ns.Components:Set("worldMap", "card", false) c:flush() look() assert(not card.root.shown)
ns.Components:Set("worldMap", "dungeons", false) ns.Components:Set("worldMap", "flights", false) ns.Components:Set("worldMap", "levels", false) c:flush() look()
assert(#shown("MapGate.tga") == 0 and #shown("UI-Taxi-Icon-Green") == 0)
for _, key in ipairs({ "route", "card", "dungeons", "flights", "levels" }) do ns.Components:Set("worldMap", key, true) end c:flush() look() assert(next(stops()))
db.mapSize = .7 look() assert(map.scale == .7)
ns.Components:Set("worldMap", "enabled", false) c:flush() W:Look() assert(not W.layer.shown and not card.root.shown and map.scale == 1 and not W.handle.shown and cvars.worldMapShowPlayerCoords == "0")
assert(W.driver.scripts.OnUpdate == nil)
db.mapSize = 1 W:Switch("route", true) c:flush() look() assert(W:IsOn() and W.layer.shown)

---------------------------------------------------------------------------
-- OpenMap: its places, its menu, its dungeon card. What it shows itself is not shown again.
---------------------------------------------------------------------------
cvars.worldMapShowPlayerCoords = "0" ns.character.mapSettings = nil
local menu, section, calls, asked = {}, nil, {}, 0
local on = true
OpenMapAPI = { major = 1, version = 7, IsStitched = function() return on end, ArtTopLevel = function() error("from before the map was lifted") end,
    CanvasFromWorldPos = function(world, north, west) assert(world == 0 or world == 1) asked = asked + 1 return .5 - west / 40000, .5 - north / 40000 end,
    RegisterMenuToggle = function(owner, spec) assert(owner == "PythonUI" and type(spec.label) == "string") menu[spec.id] = spec end, RefreshMenuToggles = function() end,
    RegisterDungeonSection = function(owner, fn) if owner == "PythonUI" then section = fn else W.asks = fn end end, RegisterCallback = function(_, event, fn) calls[event] = fn end }
local art, icon = frames(canvas, 3000), nil icon = frames(art, 3084)
W.driver.scripts.OnEvent(W.driver, "PLAYER_ENTERING_WORLD") look()
assert(menu.route and menu.card and menu.loot and section and asked > 0)
assert(math.abs(stops()["Westfall"].point[4] - (.5 - spot.west / 40000) * 900) < .01 and W.layer.level > 3084 and W.layer.level < 3200)
assert(#shown("MapGate.tga") == 0 and #shown("UI-Taxi-Icon-Green") == 0 and not W.handle.shown and not W.layer.zone.shown and cvars.worldMapShowPlayerCoords == "0")
assert(menu.route.get() == true) menu.route.set(false) c:flush() look() assert(menu.route.get() == false and not next(stops()) and card.root.shown) menu.route.set(true) c:flush() look() assert(next(stops()))
-- Questie's coordinates behind the search field
local title = frames(map, 1) map.BorderFrame = { TitleContainer = { TitleText = title }, GetChildren = function() end }
look() assert(title.alpha ~= 0) Questie = { db = { profile = { mapCoordinatesEnabled = true } } } look() assert(title.alpha == 0)
ns.Components:Set("worldMap", "tidy", false) c:flush() look() assert(title.alpha == 1) ns.Components:Set("worldMap", "tidy", true) c:flush() look() assert(title.alpha == 0) Questie = nil look() assert(title.alpha == 1)
-- A place that is not on the screen: OpenMap goes there.
local went OpenMapAPI.WorldFromMap, OpenMapAPI.ShowWorld = function(_, x, y) return x, y end, function(u, v) went = { u, v } end
W:Lead("Near", spot) assert(not went) W:Lead(nil) W:Lead("Beyond", { north = 90000, west = 0, world = 0 }) assert(went and went[2] < 0) W:Lead(nil)
calls.OpenMap_DungeonMapShown() gone() calls.OpenMap_DungeonMapHidden() look() assert(W.layer.shown)
on = false look() assert(W.layer.shown and #shown("MapGate.tga") == 0) on = true look() -- on one of the maps of the game below OpenMap
-- In a fight it has another canvas. Without it ours goes away.
c.combat = true gone()
local own = child(map) size(own, function() return { -490, 1150, 1800, 1200 } end)
OpenMap = { GetModule = function(_, name) assert(name == "worldmap") return { OwnCanvas = function() return own, 1, 50, "DIALOG" end } end }
look() assert(W.layer.shown and W.layer.strata == "DIALOG" and W.layer.level == 70 and math.abs(stops()["Westfall"].point[4] - ((.5 - spot.west / 40000) * 1800 - 600)) < .01)
OpenMap = { GetModule = function() error("changed") end } gone() c.combat, OpenMap = nil, nil look() assert(W.layer.shown)
-- Upgrades on its dungeon card
local Loot, upgrades = ns.DungeonLoot, ns.DungeonLoot.Upgrades
Loot.Upgrades = function(_, dungeon) assert(dungeon == "The Deadmines" or dungeon == "The Stockade") return { { name = "Cruel Barb", boss = "Edwin VanCleef", level = 19 }, { name = "Cape", level = 5 } } end
W:ApplyTheme(W.theme or ns.Neutral, "ROGUE", "COMBAT")
local title, list = section({ instances = { { name = "Deadmines" }, { name = "Deadmines" } } })
assert(title == L.mapUpgrades and #list == 2 and list[1] == "Cruel Barb, level 19, from Edwin VanCleef" and list[2] == "Cape")
menu.loot.set(false) c:flush() assert(section({ instances = { { name = "Deadmines" } } }) == nil) menu.loot.set(true) c:flush()
assert(section({}) == nil and section(nil) == nil and section({ instances = { {}, { name = "Nowhere" } } }) == nil)
Loot.Upgrades = upgrades
assert(#said == 0, said[1])

ns.Components:Set("worldMap", "enabled", false) c:flush()
---------------------------------------------------------------------------
-- Marks of quests in the town: the stop, its name and the arrows make room for them
---------------------------------------------------------------------------
do
    map.shown, map.id, OpenMapAPI, W.dungeon = true, 1415, nil, nil
    canvas.box = { -2650, 4090, 7200, 4800 }
    -- So close that the zone fills the map: nothing stands over its town
    ns.Components:Set("worldMap", "enabled", true) c:flush() look() assert(not stops()["Westfall"])
    canvas.box = { -1045, 2270, 3600, 2400 }
    for key, value in pairs({ enabled = true, route = true }) do ns.Components:Set("worldMap", key, value) end c:flush() W:Refresh() look()
    local stop = stops()["Westfall"] local x, y = stop.point[4], stop.point[5] assert(x > 0 and x < 900 and y < 0)
    local size, count = stop.w, #shown("MapPlate.tga")
    local quests = {}
    local function mark(px, py) local f = frames(canvas, 50) f.box = { 110 + px - 16, 750 + py + 16, 32, 32 } f.GetLeft = function() return f.box[1] end f.GetTop = function() return f.box[2] end f.GetWidth = function() return 32 end f.GetHeight = f.GetWidth quests[#quests + 1] = f end
    map.EnumeratePinsByTemplate = function(_, name) local i = 0 return function() i = i + 1 return name == "QuestPinTemplate" and quests[i] or nil end end
    look() assert(stops()["Westfall"].point[4] == x)
    mark(x, y) mark(x - 34, y) mark(x + 20, y - 40)
    look() stop = stops()["Westfall"]
    assert(stop.w == size and (stop.point[4] ~= x or stop.point[5] ~= y) and math.abs(stop.point[4] - x) < 120 and math.abs(stop.point[5] - y) < 120)
    local function clear(f) for _, q in ipairs(quests) do
        local qx, qy = q.box[1] + 16 - 110, q.box[2] - 16 - 750
        if math.abs(f.point[4] - qx) < f.w / 2 + 16 and math.abs(f.point[5] - qy) < (f.h or f.w) / 2 + 16 then return false end end return true end
    assert(clear(stop)) for _, f in ipairs(shown("QuestChevron.tga")) do local w, h = f.w, f.h f.w, f.h = 10, 10 assert(clear(f)) f.w, f.h = w, h end
    local named for _, f in ipairs(shown("MapPlate.tga")) do if f.parent.name and f.parent.name.text == "Westfall" then named = f.parent end end
    assert(not named or clear(named))
    -- Far too many: smaller, in its place. Gone again: back
    for i = -6, 6 do for k = -6, 6 do mark(x + i * 30, y + k * 30) end end look() stop = stops()["Westfall"] assert(stop.point[4] == x and stop.w < size * .7)
    quests = {} look() assert(stops()["Westfall"].point[4] == x and stops()["Westfall"].w == size)
    -- Questie: one frame as large as the map with the marks in it. Only those of people count.
    mark(x, y) local icon, large = quests[1], frames(canvas, 50) large.box = canvas.box
    large.GetChildren = function() return icon end
    map.EnumeratePinsByTemplate = function(_, name) local i = 0 return function() i = i + 1 return i == 1 and name == "HereBeDragonsPinsTemplateQuestie" and large or nil end end
    icon.data = {Type="monster"} look() assert(stops()["Westfall"].point[4] == x)
    icon.data = {Type="complete"} look() stop = stops()["Westfall"] assert(clear(stop) and stop.w == size)
    map.EnumeratePinsByTemplate = nil look()
end
---------------------------------------------------------------------------
-- The quest that the player has clicked keeps its area
---------------------------------------------------------------------------
do
    map.shown, map.id, OpenMapAPI, W.dungeon = true, 1429, nil, nil
    canvas.box = { 110, 750, 900, 600 }
    for key, value in pairs({ enabled = true, area = true, route = false }) do ns.Components:Set("worldMap", key, value) end c:flush()
    local wants, loops
    ns.QuestGuide = { ForMap = function(_, on) wants = on end, Loops = function(_, id) return id == 7 and loops or nil end, IsOn = function() return true end }
    W:Refresh() assert(wants == true)
    look() assert(not W.area)
    local kept = data.list
    data.list, data.focus = { { kind = "quest", id = 7, title = "Kobolds", game = { north = -9000, west = 0, world = 0 }, spot = { north = -9000, west = 0, world = 0 }, objectives = {} } }, 7
    look() local area = W.area assert(area and area.mark.shown ~= false and area.stripes == 0) -- not known yet: only its sign
    local plain = CreateFrame
    area.CreateLine = function(self) local l = child(self) l.SetStartPoint = function(_, _, _, x, y) l.x1, l.y1 = x, y end l.SetEndPoint = function(_, _, _, x, y) l.x2, l.y2 = x, y end l.SetThickness = function() end l.SetColorTexture = function() end return l end
    base.SetColorTexture = base.SetColorTexture or function() end
    -- A square of 300 yards: 1535 to -1935 are 900 wide, -7939 to -10254 are 600 high
    loops = { { { -8800, 200 }, { -8800, -100 }, { -9100, -100 }, { -9100, 200 } }, world = 0 }
    look() assert(area.mark.shown and area.mark.lit and area.strokes == 4 and area.stripes > 30)
    -- The nearest one, as long as none was clicked. A place that the player is led to is no quest.
    data.focus, data.near = nil, { data.list[1] } look() assert(area.mark.shown and area.stripes > 30)
    data.near = { { kind = "place" } } look() assert(not area.mark.shown and area.stripes == 0) data.near, data.focus = {}, 7
    data.list[1].done = true look() assert(area.mark.kind == "done") data.list[1].done = nil look() assert(area.mark.kind == "open" and area.mark.size == 20)
    -- Over the sign of the game, and as large as that one
    local pinned = W.PinOf W.PinOf = function(_, id) assert(id == 7) return 300, 200, 26 end data.list[1].done = true look()
    assert(area.mark.size == 26 and area.mark.point[4] == 300 and area.mark.point[5] == -200) W.PinOf, data.list[1].done = pinned, nil look()
    local left, right = (1535 - 200) / 3470 * 900, (1535 + 100) / 3470 * 900
    for i = 1, area.stripes do local t = area.ground[i] assert(math.abs(t.point[4] - left) < .1 and math.abs(t.w - (right - left)) < .1 and t.point[5] < -(8800 - 7939) / 2315 * 600 + 3 and t.point[5] > -(9100 - 7939) / 2315 * 600 - 3) end
    local first = area.lines[1][2] assert(first.shown ~= false and first.y1 < 0)
    -- Nothing moves: nothing is drawn. Closer: larger, and only what is on the map.
    local count, draws = area.stripes, 0 local draw = W.DrawArea W.DrawArea = function(...) draws = draws + 1 return draw(...) end
    look() look() assert(draws == 0) canvas.box = { 110 - 3000, 750 + 2000, 9000, 6000 } look() assert(draws == 1)
    for i = 1, area.stripes do local t = area.ground[i] assert(t.point[4] >= 0 and t.point[4] + t.w <= 900.01 and t.point[5] <= 0 and t.point[5] >= -600.01) end
    canvas.box = { 110, 750, 900, 600 } look() assert(area.stripes == count)
    map.EnumeratePinsByTemplate = function(_, name) assert(name == "QuestBlobPinTemplate") local done return function() if not done then done = true return frames(canvas, 40) end end end
    canvas.box[1] = 111 look() assert(area.level == 40 and W.layer.level > 40) map.EnumeratePinsByTemplate, canvas.box[1] = nil, 110
    data.focus = nil look() assert(area.stripes == 0 and area.strokes == 0 and first.shown == false and area.mark.shown == false)
    data.focus = 7 look() assert(area.stripes == count) ns.Components:Set("worldMap", "area", false) c:flush() look() assert(wants == false and area.stripes == 0)
    ns.Components:Set("worldMap", "area", true) ns.Components:Set("worldMap", "enabled", false) c:flush() assert(wants == false)
    data.list, data.focus, W.DrawArea = kept, nil, draw ns.QuestGuide = nil
end
data.goal = nil
for name in pairs(_G) do if globals[name] == nil then _G[name] = nil end end
for name, value in pairs(globals) do _G[name] = value end
Enum.FlightPathFaction, UIParent.GetWidth = nil, nil UIParent:SetSize(1024, 768)
