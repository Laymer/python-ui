-- Component "worldMap": the route of QuestPage.lua on the world map. Stops with their level, a trail to the next one,
-- and on the map of the game also flight points, dungeon entrances and the levels of the zones. WorldMapCard.lua is the
-- window beside the map, WorldMapMore.lua the rest: OpenMap, settings of the game, the window of the map.
--
-- Everything stands on a layer of our own that belongs to the frame around the map, not to its canvas: marks on the canvas
-- can block buttons of the game. A layer that belonged to the screen would be lost: with each click the game lifts the map
-- over all other windows of the screen. So the layer has to follow the canvas: it looks each frame while the map is open, and draws only after a change.
-- With OpenMap the places come from its public interface (OpenMapAPI, major 1).
local _, ns = ...
local L, data = ns.L, ns.QuestData

local world = {
    id = "worldMap", title = "World Map",
    defaults = { enabled = true, scale = 1, inside = true, route = true, area = true, whole = false, card = true, cardSize = 1, loot = true, folded = false, tidy = true,
        levels = true, flights = true, dungeons = true, coords = true, fade = true, move = true, mapSize = 1, smoke = true, motion = true },
    options = {
        { type = "toggle", key = "inside", label = "Dungeon map with my quests", tooltip = "Inside a dungeon the map shows its bosses, a \"!\" where your quests need something, a dot for each group of enemies you need, and what is done. With OpenMap or Dungeon Journal the marks stand on their dungeon maps. The game does not tell where you are inside." },
        { type = "toggle", key = "route", label = "Level route on the map", tooltip = "Where to quest at your level and where to go next. The arrows point straight at the next stop, not along the roads." },
        { type = "toggle", key = "area", label = "Area of the quest I follow", tooltip = "Its sign is lit, and its area has the color of your specialization, as on the minimap. Click a quest to follow it. Otherwise it is the nearest one." },
        { type = "toggle", key = "whole", label = "Show the whole route from level 1 to 60" },
        { type = "toggle", key = "card", label = "\"Your way\" beside the map", tooltip = "What to do in your zone, how to get to the next one, other zones and dungeons for your level." },
        { type = "slider", key = "cardSize", label = "Size of \"Your way\"", min = 0.7, max = 1.6, step = 0.05, percent = true },
        { type = "toggle", key = "loot", label = "Upgrades for you in dungeons", tooltip = "At the dungeon entrances of the map, and with OpenMap on the maps of the dungeons." },
        { type = "toggle", key = "tidy", label = "No Questie coordinates in the title", tooltip = "Only with OpenMap: its search field stands there, and it has coordinates of its own." },
        { type = "toggle", key = "levels", label = "Levels of the zones", tooltip = "At the bottom of the map, for the zone below your mouse. OpenMap shows its own." },
        { type = "toggle", key = "flights", label = "Flight points", tooltip = "Gray: not learned yet. Visit a flight master once, so that they are known. OpenMap shows its own." },
        { type = "toggle", key = "dungeons", label = "Dungeon entrances", tooltip = "OpenMap shows its own." },
        { type = "toggle", key = "coords", label = "Coordinates of you and your mouse", tooltip = "A setting of the game. OpenMap has its own." },
        { type = "toggle", key = "fade", label = "Fade the map while I walk", tooltip = "A setting of the game. OpenMap has its own." },
        { type = "toggle", key = "move", label = "Drag the map by its title", tooltip = "Not in combat, in battlegrounds or while the map fills the screen. OpenMap has its own." },
        { type = "slider", key = "mapSize", label = "Size of the map window", min = 0.6, max = 1.5, step = 0.05, percent = true, tooltip = "Not while the map fills the screen. With OpenMap, drag a corner of the map instead." },
        { type = "toggle", key = "smoke", label = "Smoke around \"Your way\"" },
        { type = "toggle", key = "motion", label = "Moving smoke" },
    },
}
ns.WorldMap = world

-- Whole names: the check of a release looks for them.
local STOP = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapStop.tga"
local POINT = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapDot.tga"
local GATE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapGate.tga"
local PLATE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapPlate.tga"
local ARROW = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestChevron.tga"
local CORNERS = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestMark.tga"
local FLIGHT = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local SIZES = { done = 26, now = 44, next = 35, later = 30, goal = 52, flight = 18, gate = 26 }
local STEP, DOT, CHEVRON = 21, 9, 17        -- between two marks of a way, and their sizes
local PIECES, BOW = 48, 0.13                -- a way is a bow of so many pieces
local MOST = 120                            -- marks of all ways together
local BEFORE, AFTER = 3, 2                  -- stops beside the present and the next one
local WALK = 5                              -- yards: the way to a place is drawn again after so many
local SCAN = 0.5                            -- seconds between two looks at the frames of others
local CLOSED = 0.15                         -- seconds between two looks while the map is closed
local GOLD = { 1, 0.82, 0.24 }
world.GOLD = GOLD

local db, theme, class, spec
local enabled = false
local layer, driver
local last = {}
local names                                 -- number of a map -> our name of the zone

---------------------------------------------------------------------------
-- What the game tells
---------------------------------------------------------------------------

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
end
world.Read = read

local function number(value) return ns:Readable(value) and type(value) == "number" and value == value and math.abs(value) < math.huge and value or nil end
world.Number = number

local function controller()
    local on = read(function() return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() end)
    return ns:Readable(on) and on and true or false
end

function world:Battle()
    local _, kind = read(GetInstanceInfo)
    return ns:Readable(kind) and (kind == "pvp" or kind == "arena")
end

-- The interface of OpenMap, nil without it
function world:OpenMap()
    local api = OpenMapAPI
    if type(api) == "table" and api.major == 1 and (number(api.version) or 0) >= 2 and type(api.CanvasFromWorldPos) == "function" then return api end
end

local function stitched(api) return read(api.IsStitched) and true or false end

function world:Level() return number(read(UnitLevel, "player")) or 0 end

-- Left, top, width and height in the measure of UIParent
local function box(frame)
    local own, all = number(read(frame.GetEffectiveScale, frame)), number(read(UIParent.GetEffectiveScale, UIParent))
    local left, top = number(read(frame.GetLeft, frame)), number(read(frame.GetTop, frame))
    local width, height = number(read(frame.GetWidth, frame)), number(read(frame.GetHeight, frame))
    if not (own and all and left and top and width and height) or all <= 0 or own <= 0 or width <= 0 or height <= 0 then return end
    local k = own / all
    return left * k, top * k, width * k, height * k
end
world.Box = box

local view = {}

-- The size of the screen for a frame that belongs to the map
function world:Fit(frame, parent, size)
    local own, all = number(read(parent.GetEffectiveScale, parent)), number(read(UIParent.GetEffectiveScale, UIParent))
    if own and all and own > 0 and all > 0 then frame:SetScale(all / own * (size or 1)) end
end

local function children(frame)
    local ok, list = pcall(function() return { frame:GetChildren() } end)
    return ok and list or {}
end
world.Children = children

-- The highest frame on the canvas as it is now: the numbers of OpenMap are from before the map was lifted.
local top, topAt = nil, {}
local function highest(canvas, base)
    local now = GetTime()
    if top and topAt.canvas == canvas and topAt.base == base and now - topAt.time < SCAN then return top end
    top, topAt.canvas, topAt.base, topAt.time = base, canvas, base, now
    local function look(frame, deep)
        for _, child in ipairs(children(frame)) do
            local level = number(read(child.GetFrameLevel, child))
            if level and level > top and level < base + 8500 then top = level end
            if deep then look(child) end
        end
    end
    look(canvas, true)
    return top
end

-- The marks of quests on the map, the game's own and those of Questie: nothing of ours may cover them. Their places are
-- kept as parts of the canvas, so that they are looked up only now and then while the map is moved.
local QUESTS = { "QuestPinTemplate", "QuestOfferPinTemplate", "StorylineQuestPinTemplate", "QuestHubPinTemplate" }
local QUESTIE = "HereBeDragonsPinsTemplateQuestie" -- one frame as large as the map, with all marks in it
local PEOPLE = { available = true, complete = true } -- who has a quest or takes one back; Questie has hundreds of others
local LARGE = 70                            -- more than this is no mark but an area
local pins, pinsAt = {}, {}
local function questMarks()
    local now = GetTime()
    if pinsAt.canvas == view.canvas and pinsAt.id == view.id and pinsAt.wide == view.wide and now - pinsAt.time < SCAN then return end
    pinsAt.canvas, pinsAt.id, pinsAt.wide, pinsAt.time = view.canvas, view.id, view.wide, now
    local found, sum = {}, 0
    local function add(pin, quest)
        if #found >= 150 or not pin:IsVisible() then return end
        local x, y, wide, high = box(pin)
        if not x or wide > LARGE or high > LARGE then return end
        local one = { (x + wide / 2 - view.left - view.x) / view.wide, (view.top - y + high / 2 - view.y) / view.high, wide / 2, high / 2, quest = quest and number(pin.questID) }
        found[#found + 1] = one
        sum = sum + math.floor(one[1] * 2000 + 0.5) + math.floor(one[2] * 2000 + 0.5) * 7 + math.floor(wide + 0.5) * 13
    end
    for _, template in ipairs(QUESTS) do
        pcall(function() for pin in view.map:EnumeratePinsByTemplate(template) do add(pin, true) end end)
    end
    pcall(function()
        for layer in view.map:EnumeratePinsByTemplate(QUESTIE) do
            for _, icon in ipairs({ layer:GetChildren() }) do
                if type(icon.data) == "table" and PEOPLE[icon.data.Type] then add(icon) end
            end
        end
    end)
    pins, view.pins = found, #found .. ":" .. sum
end

-- The game's own sign of a quest: its middle and its width on the layer
function world:PinOf(id)
    if not view.id or pinsAt.id ~= view.id then return end
    for _, one in ipairs(pins) do
        if one.quest == id then return view.x + one[1] * view.wide, view.y + one[2] * view.high, one[3] * 2 end
    end
end

-- Where the map is now. nil: closed, or not a map for us
function world:View()
    local map = WorldMapFrame
    if not map or not map:IsShown() or controller() or self:Battle() then return end
    local scroll, canvas, id = map.ScrollContainer, read(map.GetCanvas, map), number(read(map.GetMapID, map))
    if not (scroll and canvas and (id or self:Indoors())) then return end
    local api, strata, level = self:OpenMap(), map:GetFrameStrata(), nil
    view.other = api ~= nil -- OpenMap shows the rest itself, on every map
    if api and stitched(api) then
        if self.dungeon then return end
        local host = OpenMap
        local module = type(host) == "table" and read(host.GetModule, host, "worldmap")
        if type(module) == "table" and module.OwnCanvas then
            local own, _, ownLevel, ownStrata = read(module.OwnCanvas) -- in a fight
            if own then canvas, level, strata = own, (number(ownLevel) or 0) + 20, ownStrata or strata end
        elseif InCombatLockdown() then
            return
        end
    else
        api = nil
    end
    level = level or highest(canvas, number(read(scroll.GetFrameLevel, scroll)) or 0) + 5
    local left, top, width, height = box(scroll)
    local x, y, wide, high = box(canvas)
    if not left or not x then return end
    view.map, view.scroll, view.canvas, view.api, view.id, view.strata, view.level = map, scroll, canvas, api, id, strata, math.min(level, 9400)
    view.left, view.top, view.width, view.height = left, top, width, height
    view.x, view.y, view.wide, view.high = x - left, top - y, wide, high
    if not id then -- some dungeons have no map in the game
        view.pins, view.quest, view.loops, view.spot, view.goal, view.north, view.west, view.at = nil, nil, nil, nil, nil, nil, nil, nil
        return view
    end
    questMarks()
    local quest, loops = self:AreaOf()
    view.quest, view.loops, view.spot = quest and quest.id, loops, quest and (quest.game or quest.spot) or nil
    view.done = quest and quest.done or nil
    -- Where the player stands matters only while he is led somewhere.
    local goal = data.goal
    view.goal, view.north, view.west, view.at = goal and goal.title or nil, nil, nil, nil
    if goal then
        local north, west, _, at = read(UnitPosition, "player")
        if number(north) and number(west) and number(at) then
            view.north, view.west, view.at = math.floor(north / WALK) * WALK, math.floor(west / WALK) * WALK, at
        end
    end
    return view
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------

-- A place in yards on the open map, 0 to 1. It may lie outside.
function world:Project(spot)
    if view.api then
        local x, y = read(view.api.CanvasFromWorldPos, spot.world, spot.north, spot.west)
        return number(x), number(y)
    end
    if view.id ~= ns.Places.world then return data:Point(view.id, spot) end
    local continent = ns.Places.continents[spot.world]
    if not continent then return end
    local x, y = data:Point(continent, spot)
    local left, right, top, bottom = read(C_Map and C_Map.GetMapRectOnMap, continent, view.id)
    if not (x and number(left) and number(right) and number(top) and number(bottom)) or right <= left then return end
    return left + x * (right - left), top + y * (bottom - top)
end

-- On the layer: from its left upper corner to the right and down
function world:At(spot)
    local x, y = self:Project(spot)
    if x and y then return view.x + x * view.wide, view.y + y * view.high end
end

function world:Name(map)
    if not names then
        names = {}
        for name, id in pairs(ns.Places.maps) do names[id] = name end
    end
    return names[map]
end

function world:Town(zone, faction, town)
    local place = ns.Quests.zones[zone]
    return town or place[faction] or place.both
end

local function spotOf(zone, town)
    return town and town[2] and data:World(ns.Places.maps[zone], town[2] / 100, town[3] / 100) or nil
end
world.SpotOf = spotOf

-- The route of the player: { { zone, from, to, town, spot, state = "done", "now", "next" or "later" }, ... }
function world:Stops()
    local faction, race = ns:QuestSide()
    local level = self:Level()
    self.stops, self.now, self.faction, self.race = {}, nil, faction, race
    if not faction or level < 1 then return self.stops end
    for i, stop in ipairs(ns:QuestRoute(faction, race)) do
        local town = self:Town(stop[1], faction, stop.town)
        self.stops[i] = { zone = stop[1], from = stop[2], to = stop[3], town = town, spot = spotOf(stop[1], town),
            state = level > stop[3] and "done" or level < stop[2] and "later" or "now" }
        if self.stops[i].state == "now" then self.now = i end
    end
    local after = self.now and self.stops[self.now + 1]
    if after then after.state = "next" end
    return self.stops
end

function world:Way(from, to)
    local ways = ns.Places.ways[self.faction] or {}
    return ways[from.zone] and ways[from.zone][to.zone]
end

-- Red, orange, yellow, green, gray, as the game colors enemies
function world:Tone(first, final)
    local level = self:Level()
    if first > level + 4 then return 1, 0.3, 0.25 end
    if first > level + 1 then return 1, 0.6, 0.25 end
    if final >= level - 1 then return 1, 0.86, 0.3 end
    if final >= level - 7 then return 0.4, 0.88, 0.42 end
    return 0.62, 0.62, 0.62
end

function world:Color()
    local color = theme.colors.glow or theme.colors.accent
    return color[1], color[2], color[3]
end

---------------------------------------------------------------------------
-- Leading there: the guide on the minimap does it (Skins/QuestGuide.lua)
---------------------------------------------------------------------------

function world:Leads(title) return data.goal ~= nil and data.goal.title == title end

function world:Lead(title, spot)
    if not spot or self:Leads(title) then return data:Lead(nil) end
    data:Lead({ id = "place", kind = "place", title = title, spot = spot, objectives = {} })
    if ns.QuestGuide and not ns.QuestGuide:IsOn() then ns.QuestGuide:Toggle() end
    local here = data.position
    if here and here.world ~= spot.world and not (self.card and self.card:Tells()) then ns:Report(L.mapFar:format(title)) end
    self:Turn(spot)
end

-- OpenMap glides to a place that is not on the screen.
function world:Turn(spot)
    local api = view.api
    if not (layer and layer:IsVisible() and api and api.WorldFromMap and api.ShowWorld) or InCombatLockdown() then return end
    local x, y = self:At(spot)
    if not x or x > 20 and y > 20 and x < view.width - 20 and y < view.height - 20 then return end
    local u, v = read(api.WorldFromMap, view.id, self:Project(spot))
    if number(u) and number(v) then read(api.ShowWorld, u, v) end
end

---------------------------------------------------------------------------
-- Flight points. The game calls all of them found; what is really learned is told only at a flight master.
---------------------------------------------------------------------------

local LEARNED = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }

function world:TaxiOpened()
    local count = number(read(NumTaxiNodes))
    if not count then return end
    local flights = type(ns.character.flights) == "table" and ns.character.flights or {}
    ns.character.flights = flights
    local found = {}
    for i = 1, count do
        local name, kind = read(TaxiNodeName, i), read(TaxiNodeGetType, i)
        if ns:Readable(name) and type(name) == "string" and name ~= "" and ns:Readable(kind) then
            if LEARNED[kind] then found[name] = true elseif kind == "DISTANT" and found[name] == nil then found[name] = false end
        end
    end
    for name, learned in pairs(found) do flights[name] = learned end
end

local function short(name) return (name:gsub(",.*", ""):gsub("^The ", "")) end

-- true, false, or nil: nobody knows, or there is none
function world:Learned(town)
    town = short(town)
    for name, learned in pairs(type(ns.character.flights) == "table" and ns.character.flights or {}) do
        if type(name) == "string" then
            local other = short(name)
            if other ~= "" and (town:find(other, 1, true) == 1 or other:find(town, 1, true) == 1) then return learned end
        end
    end
end

local flights
function world:Flights()
    if flights then return flights end
    local list = {}
    local side = Enum and Enum.FlightPathFaction or {}
    local other = self.faction == "Alliance" and (side.Horde or 1) or side.Alliance or 2
    for _, continent in pairs(ns.Places.continents) do
        local nodes = read(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap, continent)
        for _, node in ipairs(ns:Readable(nodes) and type(nodes) == "table" and nodes or {}) do
            local at = node.position
            local x, y = at and number(at.x), at and number(at.y)
            local spot = x and y and data:World(continent, x, y)
            if spot and ns:Readable(node.name) and type(node.name) == "string" and ns:Readable(node.faction) and node.faction ~= other then
                list[#list + 1] = { name = node.name, spot = spot }
            end
        end
    end
    if #list > 0 then flights = list end
    return list
end

local gates
function world:Gates()
    if gates then return gates end
    local list = {}
    for _, dungeon in ipairs(ns.Quests.dungeons) do
        local at = ns.Places.entrances[dungeon[1]]
        local spot = at and (at.map and data:World(at.map, at[1], at[2]) or not at.map and { world = at[1], north = at[2], west = at[3] })
        if spot then list[#list + 1] = { name = dungeon[1], dungeon = dungeon, spot = spot } end
    end
    gates = list
    return list
end

-- The map of the game may have these itself.
local function native(template)
    local count = number(read(view.map.GetNumActivePinsByTemplate, view.map, template))
    return count ~= nil and count > 0
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

local pools, used = { mark = {}, pin = {}, plate = {} }, {}

local function take(kind, create)
    used[kind] = used[kind] + 1
    local part = pools[kind][used[kind]]
    if not part then
        part = create()
        pools[kind][used[kind]] = part
    end
    part:Show()
    return part
end

local function newPin()
    local pin = CreateFrame("Button", nil, layer)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints()
    pin.text = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pin.text:SetPoint("CENTER", 0, 0)
    pin.check = pin:CreateTexture(nil, "OVERLAY")
    pin.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    pin.check:SetPoint("CENTER", 0, 0)
    -- The other buttons still belong to the map.
    if pin.SetPassThroughButtons and not InCombatLockdown() then pcall(pin.SetPassThroughButtons, pin, "RightButton") end
    pin:SetScript("OnEnter", function() world:Tip(pin) end)
    pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    pin:SetScript("OnClick", function() world:Click(pin) end)
    return pin
end

local function newPlate()
    local plate = CreateFrame("Frame", nil, layer)
    plate:EnableMouse(false)
    plate.ground = plate:CreateTexture(nil, "BACKGROUND")
    plate.ground:SetAllPoints()
    plate.ground:SetTexture(PLATE)
    plate.ground:SetTextureSliceMargins(16, 16, 16, 16)
    plate.ground:SetVertexColor(0.04, 0.04, 0.05, 0.84)
    plate.name = plate:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    plate.name:SetPoint("TOP", 0, -4)
    plate.level = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plate.level:SetPoint("TOP", plate.name, "BOTTOM", 0, -1)
    return plate
end

local function put(region, x, y, width, height)
    region:ClearAllPoints()
    region:SetPoint("CENTER", layer, "TOPLEFT", x, -y)
    region:SetSize(width, height or width)
end

local function on(x, y, room) return x > -room and y > -room and x < view.width + room and y < view.height + room end

-- Does a mark of ours cover a quest?
local function covers(x, y, half)
    for _, one in ipairs(pins) do
        if math.abs(view.x + one[1] * view.wide - x) < half + one[3] and math.abs(view.y + one[2] * view.high - y) < half + one[4] then return true end
    end
    return false
end

-- The nearest place beside the quests. In the middle of very many: where it belongs, but smaller
local ASIDE, FAR_ASIDE = 9, 150             -- pixels between two tries, and as far as it goes
local function aside(x, y, size)
    if not covers(x, y, size / 2 + 2) then return x, y, size end
    for away = ASIDE, FAR_ASIDE, ASIDE do
        for turn = 0, 15 do
            local angle = turn * math.pi / 8
            local px, py = x + math.sin(angle) * away, y + math.cos(angle) * away
            if on(px, py, -size / 2) and not covers(px, py, size / 2 + 2) then return px, py, size end
        end
    end
    return x, y, size * 0.6
end

-- A bow from one stop to the next one. now: arrows, otherwise dots. band: only a few small ones, near the edge of the map
local BAND, LITTLE = 100, 13
local function way(x1, y1, x2, y2, now, r, g, b, alpha, from, to, bow, band)
    local s = db.scale
    bow = bow or BOW
    local cx, cy = (x1 + x2) / 2 - (y2 - y1) * bow, (y1 + y2) / 2 + (x2 - x1) * bow
    local length, points = 0, {}
    for i = 0, PIECES do
        local t = i / PIECES
        points[i] = { (1 - t) ^ 2 * x1 + 2 * (1 - t) * t * cx + t * t * x2, (1 - t) ^ 2 * y1 + 2 * (1 - t) * t * cy + t * t * y2 }
        if i > 0 then length = length + math.sqrt((points[i][1] - points[i - 1][1]) ^ 2 + (points[i][2] - points[i - 1][2]) ^ 2) end
    end
    local step, at, passed = (now and STEP or STEP * 0.8) * s, from, 0
    for i = 1, PIECES do
        local a, c = points[i - 1], points[i]
        local dx, dy = c[1] - a[1], c[2] - a[2]
        local piece = math.sqrt(dx * dx + dy * dy)
        if on(a[1], a[2], piece) or on(c[1], c[2], piece) then
            while at <= passed + piece and at <= length - to do
                local k = piece > 0 and math.max(0, at - passed) / piece or 0
                local x, y = a[1] + dx * k, a[2] + dy * k
                if on(x, y, 20) and used.mark < MOST and not covers(x, y, 5) and not (band and on(x, y, -BAND * s)) then
                    local mark = take("mark", function() return layer:CreateTexture(nil, "ARTWORK") end)
                    mark:SetTexture(now and ARROW or POINT)
                    mark:SetRotation(now and -math.atan2(dx, -dy) or 0)
                    mark:SetVertexColor(r, g, b, alpha)
                    mark.x, mark.y = x, y
                    put(mark, x, y, (band and LITTLE or now and CHEVRON or DOT) * s)
                end
                at = at + step
            end
        elseif at < passed + piece then
            at = at + math.ceil((passed + piece - at) / step) * step
        end
        passed = passed + piece
    end
end

local taken = {}
local function free(left, top, right, bottom, own)
    for _, other in ipairs(taken) do
        if other.own ~= own and left < other[3] and right > other[1] and top < other[4] and bottom > other[2] then return false end
    end
    return left > 2 and top > 2 and right < view.width - 2 and bottom < view.height - 2
end

-- name, line: what stands on it. gray: a stop that is done
local function plateOf(stop, x, y, size, name, line, gray)
    local plate = take("plate", newPlate)
    plate:SetScale(1)
    local r, g, b = world:Color()
    plate.name:SetText(name)
    plate.level:SetText(line)
    if gray then r, g, b = 0.75, 0.75, 0.75 end
    plate.name:SetTextColor(r, g, b)
    local width = math.max(number(plate.name:GetStringWidth()) or 60, number(plate.level:GetStringWidth()) or 40) + 16
    local height = 34
    -- Below, above, at the right or at the left: where it covers the fewest marks of the ways
    local best, least
    local up, side = size / 2 + 4 + height / 2, size / 2 + 5 + width / 2
    for _, off in ipairs({ { 0, up }, { 0, -up }, { side, 0 }, { -side, 0 } }) do
        local px, py = x + off[1], y + off[2]
        local place = { px - width / 2, py - height / 2, px + width / 2, py + height / 2, own = stop, x = px, y = py }
        if free(place[1], place[2], place[3], place[4], stop) then
            local covered = 0
            for i = 1, used.mark do
                local mark = pools.mark[i]
                if mark.x > place[1] - 8 and mark.x < place[3] + 8 and mark.y > place[2] - 8 and mark.y < place[4] + 8 then covered = covered + 1 end
            end
            if not least or covered < least then best, least = place, covered end
        end
    end
    if best then
        taken[#taken + 1] = best
        return put(plate, best.x, best.y, width, height)
    end
    plate:Hide()
    used.plate = used.plate - 1 -- no room: the tooltip says it
end

local function pin(kind, x, y, size, picture, info)
    local part = take("pin", newPin)
    part.kind, part.info = kind, info
    put(part, x, y, size)
    part.icon:SetTexture(picture)
    part.icon:SetDesaturated(false)
    part.icon:SetVertexColor(1, 1, 1)
    part.icon:SetAlpha(1)
    part:EnableMouse(true)
    part.text:SetText("")
    part.check:Hide()
    return part
end

-- On the map of a single zone only the ways that begin or end there
local function wanted(a, b)
    if view.api or view.id == ns.Places.world then return true end
    for _, continent in pairs(ns.Places.continents) do if view.id == continent then return true end end
    return ns.Places.maps[a.zone] == view.id or ns.Places.maps[b.zone] == view.id
end

-- The way from the player to the place he is led to, and the place itself
function world:Goal()
    local goal = data.goal
    local x, y = self:At(goal.spot)
    if not x then return end
    local s, r, g, b = db.scale, self:Color()
    local size, line = SIZES.goal * s, L.mapFarShort
    if view.at == goal.spot.world then
        local px, py = self:At({ north = view.north, west = view.west, world = view.at })
        if px then way(px, py, x, y, true, r, g, b, 1, 18 * s, size / 2 + 6 * s, 0) end
        line = data:Yards(math.sqrt((goal.spot.north - view.north) ^ 2 + (goal.spot.west - view.west) ^ 2))
    end
    if not on(x, y, size) then return end
    local part = pin("goal", x, y, size, CORNERS, goal)
    part:EnableMouse(false) -- what the map has there keeps its own tooltip
    part:SetFrameLevel(view.level + 14)
    part.icon:SetVertexColor(r, g, b)
    taken[#taken + 1] = { x - size / 2, y - size / 2, x + size / 2, y + size / 2, own = goal }
    plateOf(goal, x, y, size, goal.title, line)
end

-- Whether a zone fills much of the map. Then its mark and its name say nothing new, and would cover the town.
local CLOSE = 0.4
local TOWN = 62 -- the way begins and ends this far from the middle of a town then
local function close(zone)
    local map = ns.Places.maps[zone]
    local a, b = map and data:World(map, 0, 0), map and data:World(map, 1, 1)
    if not (a and b) then return false end
    local x1 = world:At(a)
    local x2 = world:At(b)
    return x1 ~= nil and x2 ~= nil and math.abs(x2 - x1) > CLOSE * view.width
end

function world:Route()
    local s, r, g, b = db.scale, self:Color()
    local first, final = 1, #self.stops
    if not db.whole then
        first, final = (self.now or 0) - BEFORE, (self.now or -9) + 1 + AFTER
    end
    local shown, inside = {}, false -- inside: the map shows a single zone. Then only a hint which way it goes on
    for i, stop in ipairs(self.stops) do
        if i >= first and i <= final and stop.spot then
            local x, y = self:At(stop.spot)
            if x then
                local size, near = SIZES[stop.state] * s, close(stop.zone)
                if not near and on(x, y, 0) then x, y, size = aside(x, y, size) end
                inside = inside or near and on(x, y, 0)
                shown[i] = { stop = stop, x = x, y = y, size = size, near = near }
            end
        end
    end
    for i in ipairs(self.stops) do
        local a, c = shown[i], shown[i + 1]
        if a and c and not data.goal and wanted(a.stop, c.stop) then -- one way at a time
            local state = c.stop.state
            local from, to = a.near and TOWN * s or a.size / 2 + 8 * s, c.near and TOWN * s or c.size / 2 + 6 * s
            if state == "next" then
                way(a.x, a.y, c.x, c.y, true, r, g, b, inside and 0.85 or 1, from, to, nil, inside and not on(c.x, c.y, 0))
            elseif inside then
                state = nil -- no dots across the zone
            elseif state == "later" then
                if db.whole and not (a.near or c.near) then way(a.x, a.y, c.x, c.y, false, r, g, b, 0.75, from, to) end
            elseif not (a.near or c.near) then
                way(a.x, a.y, c.x, c.y, false, 0.66, 0.66, 0.66, 0.8, from, to)
            end
        end
    end
    -- The most important ones first: they get the room for their names, and stand on top.
    local order = {}
    for _, one in pairs(shown) do if not one.near and on(one.x, one.y, one.size) then order[#order + 1] = one end end
    local weight = { now = 1, next = 2, later = 3, done = 4 }
    table.sort(order, function(a, c)
        local one, two = weight[a.stop.state], weight[c.stop.state]
        if one ~= two then return one < two end
        return a.stop.from < c.stop.from
    end)
    for _, one in ipairs(order) do
        local half = one.size / 2
        taken[#taken + 1] = { one.x - half, one.y - half, one.x + half, one.y + half, own = one.stop }
    end
    for i, one in ipairs(order) do
        local stop = one.stop
        local part = pin("stop", one.x, one.y, one.size, STOP, stop)
        part:SetFrameLevel(view.level + 12 - math.min(10, i))
        if stop.state == "done" then
            part.icon:SetVertexColor(0.62, 0.62, 0.62)
            part.check:SetSize(one.size * 0.8, one.size * 0.8)
            part.check:SetDesaturated(true)
            part.check:Show()
        else
            part.icon:SetVertexColor(r, g, b)
            part.text:SetText(stop.from)
        end
        plateOf(stop, one.x, one.y, one.size, stop.zone, L.mapLevel:format(stop.from .. "-" .. stop.to), stop.state == "done")
    end
end

function world:Extras()
    if view.other or view.id == ns.Places.world then return end
    local s = db.scale
    if db.flights and not native("FlightPointPinTemplate") then
        for _, flight in ipairs(self:Flights()) do
            local x, y = self:At(flight.spot)
            if x and on(x, y, 0) then
                local part = pin("flight", x, y, SIZES.flight * s, FLIGHT, flight)
                part:SetFrameLevel(view.level)
                if self:Learned(flight.name) == false then
                    part.icon:SetDesaturated(true)
                    part.icon:SetVertexColor(0.7, 0.7, 0.7)
                end
            end
        end
    end
    if db.dungeons and not native("DungeonEntrancePinTemplate") then
        for _, gate in ipairs(self:Gates()) do
            local x, y = self:At(gate.spot)
            if x and on(x, y, 0) then
                local part = pin("gate", x, y, SIZES.gate * s, GATE, gate)
                part:SetFrameLevel(view.level + 1)
                part.icon:SetVertexColor(self:Tone(gate.dungeon[2], gate.dungeon[3]))
            end
        end
    end
end

-- The zone below the mouse with its levels
function world:Hover()
    local text = ""
    if db.levels and not view.other then
        local zone = self:Name(view.id)
        local x, y = read(GetCursorPosition)
        local scale = number(read(UIParent.GetEffectiveScale, UIParent))
        if not zone and number(x) and number(y) and scale then
            x, y = (x / scale - view.left - view.x) / view.wide, (view.top - y / scale - view.y) / view.high
            if x > 0 and x < 1 and y > 0 and y < 1 then
                local info = read(C_Map and C_Map.GetMapInfoAtPosition, view.id, x, y)
                zone = ns:Readable(info) and type(info) == "table" and number(info.mapID) and self:Name(info.mapID)
            end
        end
        if zone then
            local place = ns.Quests.zones[zone]
            text = zone .. "  " .. L.mapLevel:format(place[1] .. "-" .. place[2])
            layer.zone.name:SetTextColor(self:Tone(place[1], place[2]))
        end
    end
    if text == layer.zone.shown then return end
    layer.zone.shown = text
    layer.zone.name:SetText(text)
    layer.zone:SetShown(text ~= "")
    layer.zone:SetSize((number(layer.zone.name:GetStringWidth()) or 100) + 24, 24)
end

local function create()
    layer = CreateFrame("Frame", nil, view.scroll)
    world.layer = layer
    layer:EnableMouse(false)
    layer:SetClipsChildren(true)
    layer:Hide()
    local zone = CreateFrame("Frame", nil, layer)
    layer.zone = zone
    zone:SetPoint("BOTTOM", 0, 8)
    zone:EnableMouse(false)
    zone.ground = zone:CreateTexture(nil, "BACKGROUND")
    zone.ground:SetAllPoints()
    zone.ground:SetTexture(PLATE)
    zone.ground:SetTextureSliceMargins(12, 12, 12, 12)
    zone.ground:SetVertexColor(0.04, 0.04, 0.05, 0.84)
    zone.name = zone:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zone.name:SetPoint("CENTER", 0, 0)
    zone:Hide()
end

function world:Draw()
    if not self.stops then self:Stops() end
    self:Fit(layer, view.scroll)
    layer:ClearAllPoints()
    layer:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", view.left, view.top)
    layer:SetSize(view.width, view.height)
    layer:SetFrameStrata(view.strata)
    layer:SetFrameLevel(view.level)
    for kind in pairs(pools) do used[kind] = 0 end
    taken = {}
    for i, one in ipairs(pins) do
        local x, y = view.x + one[1] * view.wide, view.y + one[2] * view.high
        taken[i] = { x - one[3], y - one[4], x + one[3], y + one[4] }
    end
    self:DrawArea(view)
    if data.goal then self:Goal() end
    if db.route and self:Level() < 60 then self:Route() end
    self:Extras()
    ns.MapMates:Attach(layer)
    for kind, pool in pairs(pools) do for i = used[kind] + 1, #pool do pool[i]:Hide() end end
end

local WATCHED = { "id", "api", "strata", "level", "left", "top", "width", "height", "x", "y", "wide", "high", "goal", "north", "west", "at", "quest", "loops", "spot", "done", "pins" }

function world:Look()
    local shown = enabled and theme and self:View()
    local covered = theme and self.DungeonLook and self:DungeonLook(shown or nil)
    if self.card then self.card:Follow(shown and view or nil) end
    if self.Window then self:Window() end
    if self.Tidy then self:Tidy() end
    if not shown then
        if layer then layer:Hide() end
        last.id = nil
        return
    end
    if covered or not shown.id then
        if layer then layer:Hide() end
        last.id = 0 -- open: look each frame
        return
    end
    if not layer then create() end
    local changed = not layer:IsShown()
    for _, key in ipairs(WATCHED) do
        if last[key] ~= view[key] then changed, last[key] = true, view[key] end
    end
    if changed then self:Draw() end
    layer:Show()
    self:Hover()
end

function world:Tip(part)
    if not GameTooltip then return end
    local info, kind = part.info, part.kind
    GameTooltip:SetOwner(part, "ANCHOR_RIGHT")
    if kind == "stop" then
        local place = ns.Quests.zones[info.zone]
        GameTooltip:SetText(info.zone, self:Color())
        GameTooltip:AddLine(L.mapLevel:format(info.from .. "-" .. info.to) .. (info.state == "done" and ", " .. L.mapDone:lower() or ""), 1, 1, 1)
        GameTooltip:AddLine(place.how, 0.8, 0.8, 0.8, true)
        if place.careful then GameTooltip:AddLine(L.mapCareful:format(place.careful), 1, 0.6, 0.35, true) end
        if info.state == "next" then
            local how = self:Way(self.stops[self.now], info)
            if how then GameTooltip:AddLine(how, 0.45, 0.9, 0.5, true) end
        end
        GameTooltip:AddLine(self:Leads(info.town[1]) and L.mapClickStop or L.mapClickLead .. ", " .. info.town[1], unpack(GOLD))
    elseif kind == "flight" then
        local learned = self:Learned(info.name)
        GameTooltip:SetText(info.name, unpack(GOLD))
        GameTooltip:AddLine(learned == nil and L.mapFlight or learned and L.mapLearned or L.mapNotLearned, 1, 1, 1)
        GameTooltip:AddLine(self:Leads(info.name) and L.mapClickStop or L.mapClickLead, unpack(GOLD))
    else
        local dungeon = info.dungeon
        GameTooltip:SetText(info.name, self:Tone(dungeon[2], dungeon[3]))
        GameTooltip:AddLine(L.mapLevel:format(dungeon[2] .. "-" .. dungeon[3]), 1, 1, 1)
        local note = type(dungeon.note) == "table" and dungeon.note[self.faction] or type(dungeon.note) == "string" and dungeon.note
        if note then GameTooltip:AddLine(note, 0.8, 0.8, 0.8, true) end
        local lines = self:Upgrades(info.name)
        if lines and #lines > 0 then
            GameTooltip:AddLine(L.mapUpgrades, self:Color())
            for _, line in ipairs(lines) do GameTooltip:AddLine(line, 1, 1, 1) end
        end
        GameTooltip:AddLine(self:Leads(info.name) and L.mapClickStop or L.mapClickLead, unpack(GOLD))
    end
    GameTooltip:Show()
end

function world:Click(part)
    local info = part.info
    self:Lead(part.kind == "stop" and info.town[1] or info.name, info.spot)
    self:Tip(part)
end

---------------------------------------------------------------------------
-- What a dungeon has for the player
---------------------------------------------------------------------------

local UPGRADES = 6

function world:Upgrades(name, id)
    local level = self:Level()
    if not (db.loot and class and spec and spec ~= "DEFAULT" and level > 0) then return end
    local dungeon = ns.DungeonLoot:Known(id, name)
    if not dungeon then return end
    local lines = {}
    for i, item in ipairs(ns.DungeonLoot:Upgrades(dungeon, class, spec, level)) do
        if i > UPGRADES then break end
        local color = item.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
        local text = color and color.hex and color.hex .. item.name .. "|r" or item.name
        if item.level and item.level > level then text = L.mapAt:format(text, item.level) end
        lines[#lines + 1] = item.boss and L.mapFrom:format(text, item.boss) or text
    end
    return lines
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function world:IsOn(key) return enabled and (key == nil or db[key]) and true or false end

-- For the switches in the menu of OpenMap and on the card: the part itself comes back with the first one
function world:Switch(key, value)
    if value and not enabled then ns.Components:Set(self.id, "enabled", true) end
    ns.Components:Set(self.id, key, value)
end

function world:Refresh()
    self.stops, last.id = nil, nil
    self:Stops()
    if self.card then self.card:Refresh(theme, enabled) end
    if ns.QuestGuide and ns.QuestGuide.ForMap then ns.QuestGuide:ForMap(enabled and db.area) end
end

local function onEvent(_, event)
    if event == "TAXIMAP_OPENED" then world:TaxiOpened() end
    if world.Connect then world:Connect() end -- OpenMap may load later
    if event ~= "TAXIMAP_OPENED" or enabled then
        flights = nil
        if theme then world:Refresh() end
    end
end

function world:OnInitialize(saved)
    db = saved
    self.db = saved
    driver = CreateFrame("Frame")
    self.driver = driver
    driver:SetScript("OnEvent", function(...) ns:Try("worldMap.event", onEvent, ...) end)
    for _, event in ipairs({ "TAXIMAP_OPENED", "PLAYER_LEVEL_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
        pcall(driver.RegisterEvent, driver, event)
    end
    if self.Connect then self:Connect() end
end

local wait = 0
local function onUpdate(_, elapsed)
    wait = wait + elapsed
    if not last.id and wait < CLOSED then return end
    wait = 0
    ns:Try("worldMap", world.Look, world)
end

function world:SetEnabled(value)
    enabled = value and true or false
    driver:SetScript("OnUpdate", enabled and onUpdate or nil)
    if theme then self:Refresh() end
    self:Look()
    if self.Game then self:Game() end
end

function world:SetScale()
    last.id = nil
end

function world:ApplyTheme(now, newClass, newSpec)
    theme, class, spec = now, newClass, newSpec
    self:Refresh()
    if self.Game then self:Game() end
end

ns.Components:Register(world)
