-- Component "mapMates": the members of the group on the minimap and on the world map, in the colors of their classes.
-- The game paints its own dots into the minimap and below our marks on the world map, so quest areas, trails and routes
-- cover them. These dots stand above all of that, at the same places. Where the game tells no places, as in dungeons
-- and battlegrounds, there are none, and nothing of ours lies on those maps either.
local _, ns = ...
local Panel = ns.RaidPanel

local DOT = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapDot.tga"
local SMALL, PARTY, RAID = 9, 13, 9      -- sizes: raid on the minimap, party, raid on the world map
local RIM = 3                            -- both edges together
local ROUND = 0.94                       -- part of the minimap that is free of its ring
local ABOVE_MINI, ABOVE_WORLD = 7, 34    -- levels above the maps: the marks of the guide have 6, those of the route up to 14 and their names above
local EVERY = 0.05

local mates = {
    id = "mapMates", title = "Group on the Maps",
    defaults = { enabled = true, scale = 1, mini = true, world = true },
    options = {
        { type = "toggle", key = "mini", label = "On the minimap" },
        { type = "toggle", key = "world", label = "On the world map" },
    },
}
ns.MapMates = mates

local read, number = ns.Read, function(value) return type(value) == "number" and value or nil end
local units, raid = {}, false
local mini, world

local function look()
    raid = Panel.Yes(IsInRaid)
    units = {}
    if not Panel.Yes(IsInGroup) then return end
    for _, unit in ipairs(Panel.Units()) do
        if unit ~= "player" and not Panel.Yes(UnitIsUnit, unit, "player") then units[#units + 1] = unit end
    end
end

local function layer(parent, above)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:EnableMouse(false)
    frame:SetFrameLevel((number(read(parent.GetFrameLevel, parent)) or 1) + above)
    frame.dots = {}
    return frame
end

local function put(frame, i, unit, x, y, size, point)
    local dot = frame.dots[i]
    if not dot then
        dot = { rim = frame:CreateTexture(nil, "ARTWORK"), disc = frame:CreateTexture(nil, "OVERLAY") }
        dot.rim:SetTexture(DOT)
        dot.rim:SetVertexColor(0.02, 0.02, 0.02)
        dot.disc:SetTexture(DOT)
        dot.disc:SetPoint("CENTER", dot.rim, "CENTER", 0, 0)
        frame.dots[i] = dot
    end
    if dot.size ~= size then
        dot.size = size
        dot.rim:SetSize(size + RIM, size + RIM)
        dot.disc:SetSize(size, size)
    end
    dot.rim:ClearAllPoints()
    dot.rim:SetPoint("CENTER", frame, point, x, y)
    local class = Panel.Yes(UnitIsDeadOrGhost, unit) and "DEAD" or Panel.Class(unit)
    if dot.class ~= class then
        dot.class = class
        local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then dot.disc:SetVertexColor(color.r, color.g, color.b)
        elseif class == "DEAD" then dot.disc:SetVertexColor(0.6, 0.6, 0.6)
        else dot.disc:SetVertexColor(1, 1, 1) end
    end
    dot.rim:Show()
    dot.disc:Show()
end

local function rest(frame, from)
    for i = from, #frame.dots do
        frame.dots[i].rim:Hide()
        frame.dots[i].disc:Hide()
    end
end

local function placeOf(unit)
    local ok, north, west, _, at = pcall(UnitPosition, unit)
    if ok and ns:Readable(north) and ns:Readable(west) and ns:Readable(at) and number(north) and number(west) and number(at) then return north, west, at end
end

local function drawMini()
    local n = 0
    local north, west, at = placeOf("player")
    local view, width = number(read(C_Minimap and C_Minimap.GetViewRadius)), number(read(Minimap.GetWidth, Minimap))
    local heading = 0
    if read(GetCVarBool, "rotateMinimap") then heading = number(read(GetPlayerFacing)) end
    if north and view and view > 0 and width and heading then
        local cos, sin, unit = math.cos(heading), math.sin(heading), width / 2 / view
        for _, mate in ipairs(units) do
            local up, right, there = placeOf(mate)
            if up and there == at then
                up, right = (up - north) * unit, (west - right) * unit
                if up * up + right * right <= (width / 2 * ROUND) ^ 2 then
                    n = n + 1
                    put(mini, n, mate, right * cos + up * sin, up * cos - right * sin, (raid and SMALL or PARTY) * mates.size, "CENTER")
                end
            end
        end
    end
    rest(mini, n + 1)
end

local function drawWorld()
    local n = 0
    for _, mate in ipairs(units) do
        local north, west, at = placeOf(mate)
        local x, y
        if north then x, y = ns.WorldMap:At({ north = north, west = west, world = at }) end
        if x then
            n = n + 1
            put(world, n, mate, x, -y, (raid and RAID or PARTY) * mates.size, "TOPLEFT") -- what is outside is cut off
        end
    end
    rest(world, n + 1)
end

local function ticking(frame, draw)
    local wait = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + elapsed
        if wait < EVERY then return end
        wait = 0
        ns:Try("mapMates", draw)
    end)
end

local function refresh()
    look()
    local on = mates.on and #units > 0
    if on and mates.db.mini and Minimap and not mini then
        mini = layer(Minimap, ABOVE_MINI)
        ticking(mini, drawMini)
    end
    local parent = ns.WorldMap and ns.WorldMap.layer
    if on and mates.db.world and parent and not world then
        world = layer(parent, ABOVE_WORLD)
        ticking(world, drawWorld)
    end
    mates.mini, mates.world = mini, world
    if mini then
        mini:SetShown(on and mates.db.mini or false)
        if on and mates.db.mini then ns:Try("mapMates", drawMini) end
    end
    if world then
        world:SetShown(on and mates.db.world or false)
        if on and mates.db.world and parent:IsShown() then ns:Try("mapMates", drawWorld) end
    end
end

-- The world map has made its layer, or moved it to another level.
function mates:Attach(parent)
    if not self.db then return end
    if world then world:SetFrameLevel((number(read(parent.GetFrameLevel, parent)) or 1) + ABOVE_WORLD) elseif self.on then refresh() end
    if world and world:IsShown() then ns:Try("mapMates", drawWorld) end
end

mates.size = 1
function mates:OnInitialize(saved) self.db = saved end
function mates:SetScale(scale)
    self.size = scale
    if self.db then refresh() end
end
function mates:SetEnabled(on)
    self.on = on and true or false
    refresh()
end
function mates:ApplyTheme() refresh() end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function() if mates.db then ns:Try("mapMates", refresh) end end)
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do pcall(events.RegisterEvent, events, event) end

ns.Components:Register(mates)
