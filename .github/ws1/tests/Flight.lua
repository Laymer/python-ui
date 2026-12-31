-- The flight timer: it learns each flight once, knows parts and the way back, and survives a reload in the air.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent Enum C_Timer hooksecurefunc GetTime GetServerTime UnitOnTaxi UnitFactionGroup NumTaxiNodes TaxiNodeGetType TaxiNodeName
    GetNumRoutes TaxiGetNodeSlot TakeTaxiNode TaxiRequestEarlyLanding]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetJustifyH SetWordWrap SetStatusBarColor SetMovable SetClampedToScreen StartMoving StopMovingOrSizing RegisterForDrag SetMinMaxValues]]):gmatch("%S+") do object[name] = function() end end
function object:SetHeight(h) self.h = h end
function object:GetHeight() return self.h end
function object:SetText(t) self.text = t end
function object:SetValue(v) assert(v >= 0 and v <= 1) self.value = v end
function object:CreateFontString() local t = new(self, "text") t.font = {"font", 10, ""} return t end
function object:SetStatusBarTexture(path) self.fill = self.fill or new(self, "texture") self.fill.path = path end
function object:GetStatusBarTexture() return self.fill end
local made, said, now, clock = {}, {}, 100, 5000
CreateFrame = function(kind, _, parent) local f = new(parent, kind) made[#made + 1] = f return f end
UIParent = new(nil, "Frame") UIParent:SetSize(1000, 600)
Enum = {UITextureSliceMode={Stretched=0}}
hooksecurefunc = function(name, fn) local old = _G[name] _G[name] = function(...) old(...) fn(...) end end
GetTime, GetServerTime = function() return now end, function() return clock end
local air, home = false, "Stormwind, Elwynn"
UnitOnTaxi, UnitFactionGroup = function() return air end, function() return "Alliance" end
local nodes = {"Stormwind, Elwynn", "Sentinel Hill, Westfall", "Darkshire, Duskwood", "Booty Bay, Stranglethorn"}
NumTaxiNodes = function() return #nodes end
TaxiNodeName = function(i) return nodes[i] end
TaxiNodeGetType = function(i) return nodes[i] == home and "CURRENT" or "REACHABLE" end
GetNumRoutes = function(i) return i == 4 and home == nodes[1] and 3 or 1 end
TaxiGetNodeSlot = function(i, hop, source) assert(i == 4 and source == false) return hop + 1 end -- by Sentinel Hill and Darkshire
TakeTaxiNode, TaxiRequestEarlyLanding = function() end, function() end
local function load(database, character)
    local part
    local ns = {Say=function(text) return text end, L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(), database=database, character=character,
        BarLook={DIM={}, LIFT={DRUID_FERAL=.2}}, Neutral={textures={}, colors={primary={1, 1, 1}, accent={1, 1, 1}, text={1, 1, 1}}},
        Components={Register=function(_, it) part = it end}, RunOutOfCombat=function(_, _, fn) fn() end, Try=function(_, _, fn, ...) fn(...) end,
        Report=function(_, a) said[#said + 1] = a end, Readable=function(_, v) return not rawequal(v, c.secret) end}
    for _, file in ipairs({"Util", "Movers", "FlightTimer"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
    local db = {} for k, v in pairs(part.defaults) do db[k] = v end
    for _, option in ipairs(part.options) do assert(db[option.key] ~= nil) end
    part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true)
    part:ApplyTheme({textures={frameBorder="rim", buttonBorder="b"}, colors={glow={1, .5, .1, 1}, primary={1, .5, .1, 1}, text={1, 1, 1, 1}}}, "DRUID", "FERAL")
    return part, ns, db
end
local store, me = {}, {}
local part, ns, db = load(store, me)
local L = ns.L
local driver for _, f in ipairs(made) do if f.events.PLAYER_ENTERING_WORLD then driver = f end end
local function root() local found for _, f in ipairs(made) do if f.bar then found = f end end return found end
local function pass(seconds) for _ = 1, seconds * 2 do now, clock = now + .5, clock + .5 if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver, .5) end end end
assert(not root() and not driver.scripts.OnUpdate) -- nothing runs while nobody flies

-- The first flight counts up and is remembered.
TakeTaxiNode(2) assert(driver.scripts.OnUpdate and not root()) pass(2) air = true pass(1)
assert(root().shown and root().name.text == "Sentinel Hill" and root().bar.value == 0 and root().time.text:find("learning", 1, true) and me.flight)
pass(80) air = false pass(3)
local first = store.flightTimes["Stormwind, Elwynn>Sentinel Hill, Westfall"]
assert(first and math.abs(first - 80.5) < 1.1 and not root().shown and not driver.scripts.OnUpdate and #said == 1 and said[1]:find("Sentinel Hill", 1, true) and not me.flight)
-- The second one counts down, says nothing, and corrects the time.
TakeTaxiNode(2) air = true pass(1) pass(40) assert(root().time.text == "0:40" or root().time.text == "0:41", root().time.text) assert(root().bar.value > .45 and root().bar.value < .55)
pass(45) assert(root().time.text == L.flightSoon and root().bar.value == 1) air = false pass(.5) air = true pass(1) assert(root().shown) -- a short gap is no landing
air = false pass(3) assert(#said == 1 and store.flightTimes["Stormwind, Elwynn>Sentinel Hill, Westfall"] > first + 5)
-- The way back is an estimate.
home = nodes[2] TakeTaxiNode(1) air = true pass(1) assert(root().time.text:find("about", 1, true)) TaxiRequestEarlyLanding() pass(9) air = false pass(3)
assert(not store.flightTimes["Sentinel Hill, Westfall>Stormwind, Elwynn"]) -- he left it early
-- Several stops: the sum of the parts, less what a landing costs; unknown when a part is
home = nodes[1] local route = {nodes[1], nodes[2], nodes[3], nodes[4]}
assert(part.Guess(route) == nil) store.flightTimes = {[nodes[1] .. ">" .. nodes[2]]=80, [nodes[3] .. ">" .. nodes[2]]=60, [nodes[3] .. ">" .. nodes[4]]=100, x="broken"}
local seconds, about = part.Guess(route) assert(seconds == 240 - 24 and about)
TakeTaxiNode(4) air = true pass(1) pass(50) assert(root().name.text == "Booty Bay" and me.flight and #me.flight.stops == 4)
-- A reload in the air: the time goes on, and what it was is not remembered.
driver.scripts.OnUpdate = nil made = {} part, ns, db = load(store, me)
for _, f in ipairs(made) do if f.events.PLAYER_ENTERING_WORLD then driver = f end end driver.scripts.OnEvent(driver)
assert(root() and root().shown and root().time.text == "about 2:45" or root().time.text == "about 2:46", root().time.text)
air = false pass(3) assert(not store.flightTimes[table.concat(route, ">")] and not me.flight)
me.flight = {stops={1, c}, began=clock} driver.scripts.OnEvent(driver) assert(not me.flight)
-- No start, secret answers, the same place: nothing
TakeTaxiNode(2) pass(20) assert(not driver.scripts.OnUpdate) TakeTaxiNode(1) assert(not driver.scripts.OnUpdate)
local name = TaxiNodeName TaxiNodeName = function() return c.secret end TakeTaxiNode(2) assert(not driver.scripts.OnUpdate) TaxiNodeName = name
-- The example, its place, off
said = {} part.actions[1].run() assert(root().shown and root().name.text == "Sentinel Hill") pass(13) assert(not root().shown)
db.position = {x=.25, y=.5} part:SetEnabled(true) assert(root().points.CENTER[1] ~= UIParent) part.actions[3].run() assert(root().points.CENTER[1] == UIParent)
part:SetEnabled(false) part.actions[1].run() assert(said[1] == L.flightOff and not root().shown) TakeTaxiNode(2) assert(not driver.scripts.OnUpdate)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
