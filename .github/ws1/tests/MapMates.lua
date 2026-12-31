-- The members of the group above all marks of ours, on the minimap and on the world map.
local c, ns = ...
local names = { "CreateFrame", "UIParent", "Minimap", "C_Minimap", "GetCVarBool", "GetPlayerFacing", "UnitPosition", "UnitExists", "UnitClass", "UnitIsUnit", "UnitIsDeadOrGhost",
    "IsInGroup", "IsInRaid", "RAID_CLASS_COLORS" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local rotates, facing, group, raid = false, 0, true, false
local at = { player = { 1000, 500, 0, 0 }, party1 = { 1050, 500, 0, 0 }, party2 = { 1000, 450, 0, 0 }, party3 = { 1500, 500, 0, 0 }, party4 = { 1000, 500, 0, 1 } }
local classes, dead = { party1 = "MAGE", party2 = "ROGUE" }, {}
CreateFrame = function(kind, _, parent) return new(parent, kind) end
UIParent = new(nil, "Frame")
Minimap = new(UIParent, "Frame") Minimap.w, Minimap.level = 200, 4
C_Minimap = { GetViewRadius = function() return 100 end }
GetCVarBool = function(name) assert(name == "rotateMinimap") return rotates end
GetPlayerFacing = function() return facing end
UnitPosition = function(unit) if at[unit] then return unpack(at[unit]) end end
UnitExists = function(unit) return at[unit] ~= nil or classes[unit] ~= nil end
UnitClass = function(unit) return "", classes[unit] end
UnitIsUnit = function(a, b) return a == b or a == "raid1" and b == "player" end
UnitIsDeadOrGhost = function(unit) return dead[unit] or false end
IsInGroup, IsInRaid = function() return group end, function() return raid end
RAID_CLASS_COLORS = { MAGE = { r = .2, g = .8, b = .9 }, ROGUE = { r = 1, g = .9, b = .4 } }

local M = ns.MapMates
local db = { mini = true, world = true }
local function near(a, b) return math.abs(a - b) < 0.01 end
local function shown(frame) local n = 0 for _, dot in ipairs(frame.dots) do if dot.rim.shown then assert(dot.disc.shown) n = n + 1 end end return n end
local function spot(dot) local p = dot.rim.points.CENTER return p[2], p[3] end
M:OnInitialize(db) M:SetEnabled(true)
local mini = M.mini
assert(mini and mini.parent == Minimap and mini.level == 11 and not M.world) -- the marks of the guide have 6
assert(shown(mini) == 2) -- one is too far away, one on another continent
local x, y = spot(mini.dots[1]) assert(near(x, 0) and near(y, 50) and near(mini.dots[1].disc.color[3], .9)) -- north is up
x, y = spot(mini.dots[2]) assert(near(x, 50) and near(y, 0)) -- a smaller second number lies in the east
-- The map turns with the player: who looks to the west has the north at his right
rotates, facing = true, math.pi / 2 M:ApplyTheme() x, y = spot(mini.dots[1]) assert(near(x, 50) and near(y, 0))
facing = c.secret M:ApplyTheme() assert(shown(mini) == 0) rotates, facing = false, 0
-- Dead: gray. In a dungeon the game tells no places
dead.party1 = true M:ApplyTheme() assert(shown(mini) == 2 and mini.dots[1].disc.color[1] == .6) dead.party1 = nil
local own = at.player at.player = nil mini.scripts.OnUpdate(mini, 1) assert(shown(mini) == 0)
at.player = own at.party1 = { c.secret, c.secret, 0, c.secret } mini.scripts.OnUpdate(mini, 1) assert(shown(mini) == 1) at.party1 = { 1050, 500, 0, 0 }

-- The world map: above every level that our route uses
local before = ns.WorldMap.layer
local layer = new(UIParent, "Frame") layer.level = 300
ns.WorldMap.layer = layer
ns.WorldMap.At = function(_, place) if place.world == 0 then return place.north / 10, place.west / 10 end end
M:Attach(layer)
local world = M.world
assert(world and world.parent == layer and world.level == 334 and shown(world) == 3)
local p = world.dots[1].rim.points.CENTER assert(near(p[2], 105) and near(p[3], -50))
layer.level = 500 M:Attach(layer) assert(world.level == 534)
-- A raid without the player himself; everybody gone
raid, at.raid1, at.raid2 = true, own, { 1000, 520, 0, 0 } classes.raid1, classes.raid2 = "MAGE", "MAGE" M:ApplyTheme() assert(shown(world) == 1 and world.dots[1].size == 9)
raid, group = false, false M:ApplyTheme() assert(not mini.shown and not world.shown) group = true
-- Each map has its switch
db.mini = false M:ApplyTheme() assert(not mini.shown and world.shown) db.mini, db.world = true, false M:ApplyTheme() assert(mini.shown and not world.shown)
M:SetEnabled(false) assert(not mini.shown and not world.shown) M:Attach(layer) assert(not world.shown)
ns.WorldMap.layer, ns.WorldMap.At = before, nil
for _, name in ipairs(names) do _G[name] = kept[name] end
