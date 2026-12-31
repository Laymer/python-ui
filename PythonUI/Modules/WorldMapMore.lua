-- What else belongs to the world map (component of WorldMap.lua): switches and upgrades in OpenMap, and without OpenMap
-- two settings of the game (coordinates, fading) and a window that can be moved and made smaller or larger.
local _, ns = ...
local L, world = ns.L, ns.WorldMap
local read, number = world.Read, world.Number

local OWNER = "PythonUI"

---------------------------------------------------------------------------
-- OpenMap: only its public interface
---------------------------------------------------------------------------

local connected = false
local ICON = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapStop.tga"

function world:Connect()
    local api = self:OpenMap()
    if not api or connected then return end
    connected = true
    if api.RegisterMenuToggle then
        for _, one in ipairs({ { "inside", L.mapInside }, { "route", L.mapRoute }, { "card", L.mapCard }, { "loot", L.mapLoot } }) do
            local key = one[1]
            pcall(api.RegisterMenuToggle, OWNER, { id = key, label = one[2], icon = ICON, section = "Python UI", tab = "show",
                get = function() return self:IsOn(key) end, set = function(on) self:Switch(key, on and true or false) end })
        end
    end
    if api.RegisterDungeonSection then
        pcall(api.RegisterDungeonSection, OWNER, function(info)
            local title, lines
            ns:Try("worldMap.dungeon", function()
                if self:IsOn("loot") then title, lines = self:Section(info) end
            end)
            return title, lines
        end)
    end
    self:Relist()
    if api.RegisterCallback then
        pcall(api.RegisterCallback, self, "OpenMap_DungeonMapShown", function() self.dungeon = true end)
        pcall(api.RegisterCallback, self, "OpenMap_DungeonMapHidden", function() self.dungeon = false end)
    end
end

-- The quests in the card of a dungeon. Saying it again makes OpenMap ask again.
function world:Relist()
    local api = self:OpenMap()
    if not (api and api.RegisterDungeonSection) then return end
    pcall(api.RegisterDungeonSection, OWNER .. "Quests", function(info)
        local title, lines
        ns:Try("worldMap.quests", function()
            if self:IsOn("inside") then title, lines = self:QuestSection(info) end
        end)
        return title, lines
    end)
end

-- A title and the lines for the card of a dungeon. Several wings: each item once
function world:Section(info)
    local lines, seen = {}, {}
    for _, instance in ipairs(type(info) == "table" and type(info.instances) == "table" and info.instances or {}) do
        for _, line in ipairs(type(instance.name) == "string" and self:Upgrades(instance.name) or {}) do
            if not seen[line] then seen[line], lines[#lines + 1] = true, line end
        end
    end
    if #lines > 0 then return L.mapUpgrades, lines end
end

---------------------------------------------------------------------------
-- Settings of the game. The value of the player comes back when the switch here goes off.
---------------------------------------------------------------------------

local SETTINGS = { coords = { "worldMapShowPlayerCoords", "worldMapShowCursorCoords" }, fade = { "mapFade" } }

local function get(name)
    local value = read(C_CVar and C_CVar.GetCVar or GetCVar, name)
    return ns:Readable(value) and value ~= nil and tostring(value) or nil
end

local function set(name, value) pcall(C_CVar and C_CVar.SetCVar or SetCVar, name, value) end

local function settings()
    if world:OpenMap() then return end -- it holds the same settings
    local kept = type(ns.character.mapSettings) == "table" and ns.character.mapSettings or {}
    ns.character.mapSettings = kept
    for key, list in pairs(SETTINGS) do
        for _, name in ipairs(list) do
            local value = get(name)
            if value and world:IsOn(key) then
                if kept[name] == nil then
                    kept[name] = value
                    set(name, "1")
                end
            elseif value and kept[name] ~= nil then
                set(name, tostring(kept[name]))
                kept[name] = nil
            end
        end
    end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local MOVERS = { "MoveAny", "BlizzMove", "Leatrix_Maps", "Mapster", "ClassicUIForever", "ClassicUI_Forever" }
local handle, drag
local scaled = false                        -- the size of the map is ours

local function others()
    if world:OpenMap() or ClassicUIForeverAPI then return true end
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    for _, name in ipairs(MOVERS) do if read(loaded, name) then return true end end
    return false
end

local function share(value) return number(value) and value >= 0 and value <= 1 end

local function maximized(map) return read(map.IsMaximized, map) and true or false end

local function resize(map, scale)
    if math.abs((number(read(map.GetScale, map)) or 1) - scale) > 0.001 then map:SetScale(scale) end
    scaled = scale ~= 1
end

local function place(map, scale)
    local saved = world.db.mapPlace
    if type(saved) ~= "table" or not share(saved.x) or not share(saved.y) then return end
    local all, tall = UIParent:GetWidth(), UIParent:GetHeight()
    local wide, high = (number(map:GetWidth()) or 0) * scale, (number(map:GetHeight()) or 0) * scale
    -- At least the title stays on the screen.
    local x = math.max(80 - wide, math.min(saved.x * all, all - 80)) / scale
    local y = math.max(0, math.min(saved.y * tall, tall - math.min(high, 40))) / scale
    local point, to, other, nowX, nowY = map:GetPoint(1)
    if point == "TOPLEFT" and to == UIParent and other == "TOPLEFT" and math.abs((nowX or 0) - x) < 0.5 and math.abs((nowY or 0) + y) < 0.5 then return end
    map:ClearAllPoints()
    map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
end

local function cursor()
    local x, y = read(GetCursorPosition)
    local scale = number(read(UIParent.GetEffectiveScale, UIParent))
    if number(x) and number(y) and scale then return x / scale, y / scale end
end

local function create()
    handle = CreateFrame("Frame", nil, WorldMapFrame)
    world.handle = handle
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        local x, y = cursor()
        local left, top = world.Box(WorldMapFrame)
        if x and left and not InCombatLockdown() then drag = { x = left - x, y = top - y } end
    end)
    handle:SetScript("OnDragStop", function() drag = nil end)
    handle:SetScript("OnHide", function() drag = nil end)
end

-- Each frame while the map is open: the game puts its windows back into its own places.
function world:Window()
    local map = WorldMapFrame
    local open = map and map:IsShown() and not others() and not self:Battle() and not InCombatLockdown()
    if not open then
        if handle then handle:Hide() end
        return
    end
    local large = maximized(map)
    if large or not self:IsOn() then
        if scaled then resize(map, 1) end
        if handle then handle:Hide() end
        return
    end
    local scale = number(self.db.mapSize) or 1
    if scaled or scale ~= 1 then resize(map, scale) end
    if not self.db.move then
        if handle then handle:Hide() end
        return
    end
    if not handle then create() end
    if drag then
        local x, y = cursor()
        local all, tall = UIParent:GetWidth(), UIParent:GetHeight()
        if x then
            self.db.mapPlace = { x = math.max(0, math.min(1, (x + drag.x) / all)), y = math.max(0, math.min(1, (tall - y - drag.y) / tall)) }
        end
    end
    place(map, scale)
    local left, top, width = self.Box(map)
    if not left then return handle:Hide() end
    -- Between the picture at the left and the buttons at the right
    handle:ClearAllPoints()
    handle:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + 60 * scale, top)
    handle:SetSize(math.max(40, width - 130 * scale), 22 * scale)
    handle:SetFrameStrata(map:GetFrameStrata())
    self:Fit(handle, map)
    handle:SetFrameLevel(math.min(9500, (number(read(map.GetFrameLevel, map)) or 1) + 600)) -- over the title, which has 510
    handle:Show()
end

-- With OpenMap a search field stands in the title of the map. Questie writes coordinates there, behind the field.
local hidden
function world:Tidy()
    local frame = WorldMapFrame and WorldMapFrame.BorderFrame
    local text = frame and (frame.TitleContainer and frame.TitleContainer.TitleText or frame.TitleText)
    if not text or not text.SetAlpha then return end
    local questie = read(function() return Questie.db.profile.mapCoordinatesEnabled end)
    local hide = self:IsOn("tidy") and self:OpenMap() ~= nil and questie == true and WorldMapFrame:IsShown()
    if hide == (hidden or false) then return end
    hidden = hide
    text:SetAlpha(hide and 0 or 1)
end

function world:ResetWindow()
    self.db.mapPlace = nil
    ns.Components:Set(self.id, "mapSize", 1)
    ns:Report(L.mapResetNote)
end

world.actions = { { title = world.title, label = L.mapReset, run = function() world:ResetWindow() end } }

function world:Game()
    self:Connect()
    ns:RunOutOfCombat("worldMap.settings", settings)
    local api = self:OpenMap()
    if api and api.RefreshMenuToggles then pcall(api.RefreshMenuToggles) end
end
