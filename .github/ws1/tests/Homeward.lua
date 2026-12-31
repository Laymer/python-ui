-- The way home: which casts count, what is seen at each time, that it always ends, and that it never stays dark.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local kept = {}
for _, name in ipairs({ "CreateFrame", "UIParent", "InCombatLockdown", "GetTime", "UnitCastingInfo", "C_Item" }) do kept[name] = _G[name] end
local now, fight, made, said, part = 100, false, {}, {}, nil
function object:GetWidth() return self.w end
function object:GetHeight() return self.h end
function object:RegisterUnitEvent(event, unit) assert(unit == "player") self.events[event] = true end
function object:SetFrameStrata(v) self.strata = v end
CreateFrame = function(kind, _, parent) local f = new(parent, kind) if parent then f.w, f.h = 1365, 768 end made[#made + 1] = f return f end
UIParent = new(nil, "Frame") UIParent:SetSize(1365, 768)
GetTime = function() return now end
InCombatLockdown = function() return fight end
local info = function() return "Hearthstone", "", "", now * 1000, now * 1000 + 10000 end
UnitCastingInfo = info
C_Item = { GetItemSpell = function(id) assert(id == 6948) return "Hearthstone", 777 end }
local ns = { L = { homewardOff = "off", battlePreview = "show" }, Neutral = {}, Readable = function(_, v) return not rawequal(v, c.secret) end, Report = function(_, t) said[#said + 1] = t end,
    Try = function(_, _, fn, ...) fn(...) end, Components = { Register = function(_, it) part = it end } }
for _, file in ipairs({ "Util", "Homeward" }) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local db = {}
for _, option in ipairs(part.options) do assert(part.defaults[option.key] == true, option.key) end
for k, v in pairs(part.defaults) do db[k] = v end
db.fold = false -- first without it, see below
local theme = { textures = { minimapSigils = "circle" }, colors = { glow = { 1, .5, .1, 1 } } }
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme(theme, "DRUID", "FERAL")
assert(not part.root) -- nothing is made before the first cast
local watch for _, f in ipairs(made) do if f.events.UNIT_SPELLCAST_START then watch = f end end
local function on(event, ...) assert(watch.events[event], event) watch.scripts.OnEvent(watch, event, ...) end
local function start(spell, guid) on("UNIT_SPELLCAST_START", "player", guid or "a", spell or 8690) end
local function pass(seconds) for _ = 1, math.floor(seconds * 50 + .5) do now = now + .02 if part.root.shown then part.root.scripts.OnUpdate() end end end
local function flying() local n = 0 for _, p in ipairs(part.root.pieces) do if p.texture.shown then n = n + 1 end end return n end

-- Every look has a way to move, its opening and the edge of it, and each class has three
local count = 0
for class, looks in pairs(part.LOOKS) do
    assert(looks[looks.first], class)
    for key, look in pairs(looks) do
        if key ~= "first" then
            count = count + 1
            for _, name in ipairs({ part.OPEN[look[2]], part.RIM[look[2]] }) do assert(io.open("PythonUI/Media/Shared/" .. name, "rb"), name):close() end
            assert(io.open("PythonUI/Media/Resources/Homeward_" .. class .. "_" .. key .. ".tga", "rb"), key):close()
        end
    end
end
assert(count == 27)

-- Another spell and a secret one are none of its business
start(5185) assert(not part.root) start(c.secret) assert(not part.root)
-- The whole way: more and more pieces, all of it below the interface
start() assert(part.root.shown and part.root.strata == "BACKGROUND")
pass(2) local few = flying() assert(few > 3 and part.root.circles[1].shown and part.root.circles[1].w > part.root.circles[1].h * 2.5)
assert(part.root.pieces[1].texture.path:find("Homeward_DRUID_FERAL", 1, true) and not part.root.dark.shown)
pass(6) assert(flying() > few)
pass(1.9) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(.5)
assert(part.root.dark.shown and part.root.dark.alpha == 1)
on("LOADING_SCREEN_ENABLED") pass(6) assert(part.root.dark.shown and flying() == 0) -- waits for the end of the loading screen
on("LOADING_SCREEN_DISABLED") assert(not part.root.dark.shown and part.root.torn.shown and part.root.torn.masked == 1 and part.root.rim.path:find("RimClaws", 1, true))
pass(.3) local size = part.root.hole.w pass(.6) assert(part.root.hole.w > size * 1.5) pass(1) assert(not part.root.shown and not part.root.torn.shown)
-- No loading screen: it opens by itself. One that never ends does not leave it dark either.
start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(1.8) assert(part.root.torn.shown) pass(2) assert(not part.root.shown)
start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) on("LOADING_SCREEN_ENABLED") pass(23) assert(not part.root.shown)
-- Broken off, or the game says nothing at all: it falls and is gone. The end of another cast changes nothing.
start() pass(3) on("UNIT_SPELLCAST_INTERRUPTED", "player", "b") pass(.2) assert(part.root.circles[1].shown and flying() > 0)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "b", 8690) pass(.1) assert(not part.root.dark.shown)
on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(.3) assert(part.root.shown) pass(.6) assert(not part.root.shown)
start() pass(11.5) assert(not part.root.shown)
-- A fight, death and switching it off end it at once
start() pass(1) on("PLAYER_REGEN_DISABLED") assert(not part.root.shown)
fight = true start() assert(not part.root.shown) fight = false
start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(.5) on("PLAYER_DEAD") assert(not part.root.shown and not part.root.dark.shown)
start() pass(1) part:SetEnabled(false) assert(not part.root.shown and not watch.events.UNIT_SPELLCAST_START and not watch.events.UNIT_SPELLCAST_START)
part:Example() assert(said[1] == "off" and not part.root.shown) part:SetEnabled(true)
-- The stone may have another spell, the shamans have their own, and the time may be secret or missing
for _, spell in ipairs({ 777, 556 }) do start(spell) assert(part.root.shown) part:Stop() end
for _, fn in ipairs({ function() return "x", "", "", c.secret, c.secret end, function() end, function() error("no") end }) do UnitCastingInfo = fn start() pass(9) assert(part.root.shown and not part.root.dark.shown) part:Stop() end
UnitCastingInfo = nil start() assert(part.root.shown) part:Stop() UnitCastingInfo = info
-- Without the dark, without pieces, without the circle
db.arrive = false start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(.5) assert(part.root.shown and not part.root.dark.shown) pass(1) assert(not part.root.shown) db.arrive = true
db.pieces = false start() pass(4) assert(flying() == 0 and part.root.circles[1].shown) part:Stop() db.pieces = true
db.circle = false start() pass(4) assert(flying() > 0 and not part.root.circles[1].shown) part:Stop() db.circle = true
-- The example runs by itself to the end, and a real cast takes over
part.actions[1].run() pass(2) assert(part.root.shown and flying() > 0) pass(4.6) assert(part.root.dark.shown) pass(5) assert(not part.root.shown)
part:Example() pass(1) start(8690, "z") part:Example() pass(9) assert(not part.root.dark.shown) on("UNIT_SPELLCAST_SUCCEEDED", "player", "z", 8690) pass(.5) assert(part.root.dark.shown) part:Stop()
-- The world folds together: only at the end of the cast, from outside of the screen into the middle
db.fold = true
local function hole() -- the narrowest ring: how much of the height of the screen its hole takes
    local least
    for i = 1, 4 do
        local t = part.root.sheets[i]
        if t.shown then
            local q = t.coords
            local wide = math.sqrt((q[5] - q[1]) ^ 2 + (q[6] - q[2]) ^ 2) -- so much of the picture the width of the screen shows
            least = math.min(least or 99, 0.26 * 1365 / wide / 768)
        end
    end
    return least
end
local function streaming() local n = 0 for _, p in ipairs(part.root.stream) do if p.texture.shown then n = n + 1 end end return n end
local function closed() for _, t in ipairs(part.root.sheets) do if t.shown then return false end end return not part.root.behind.shown and streaming() == 0 end
start() pass(5) assert(closed())
pass(1) assert(part.root.behind.shown and hole() > 0.95) -- its corners are still outside
local before = hole() for _ = 1, 7 do pass(.5) assert(hole() < before) before = hole() end
assert(before < 0.35 and streaming() > 5 and not part.root.dark.shown and part.root.sheets[5].path:find("OpenClaws", 1, true) and part.root.sheets[6].path:find("RimClaws", 1, true))
assert(part.root.sheets[1].path:find("FoldTorn", 1, true))
pass(.5) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(.2) assert(hole() < before / 2 and not part.root.dark.shown)
pass(.2) assert(closed() and part.root.dark.shown and part.root.dark.alpha == 1 and flying() == 0)
on("LOADING_SCREEN_ENABLED") pass(4) assert(part.root.dark.shown) on("LOADING_SCREEN_DISABLED") assert(part.root.torn.shown and not part.root.dark.shown) pass(2) assert(not part.root.shown)
-- Broken off: it springs open. A fight: it is gone at once. A loading screen that never ends: it opens.
start() pass(9) before = hole() on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(.2) assert(hole() > before) pass(.4) assert(closed()) pass(.3) assert(not part.root.shown)
start() pass(9) on("PLAYER_REGEN_DISABLED") assert(not part.root.shown and closed())
start() pass(9) pass(3) assert(not part.root.shown and closed())
start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) on("LOADING_SCREEN_ENABLED") pass(23) assert(not part.root.shown)
-- The next cast begins with nothing of the last one, a short cast folds later, and without the opening the dark goes by itself
start() pass(1) assert(closed()) part:Stop()
db.arrive = false start() pass(10) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(.36) assert(part.root.dark.shown) pass(.6) assert(not part.root.shown) db.arrive = true
db.pieces = false start() pass(9) assert(streaming() == 0 and part.root.behind.shown) part:Stop() db.pieces = true
part.root.w = c.secret start() pass(9) assert(part.root.shown and closed()) part:Stop() part.root.w = 1365
part.root.w = 3440 start() pass(5.6) assert(hole() > 1.2) part:Stop() part.root.w = 1365 -- a very wide screen
for _, look in pairs(part.LOOKS) do for key, one in pairs(look) do if key ~= "first" then assert(one.fold == nil or part.FOLD[one.fold], key) end end end
for _, name in pairs(part.FOLD) do assert(io.open("PythonUI/Media/Shared/" .. name, "rb"), name):close() end
assert(io.open("PythonUI/Media/Shared/" .. part.BEHIND, "rb")):close()

-- All 27 play from the start to the end in every size. A character without a specialization borrows a look of its class.
for class, looks in pairs(part.LOOKS) do for key in pairs(looks) do if key ~= "first" then
    part:ApplyTheme(theme, class, key) part:SetScale(count % 2 == 0 and .5 or 2) count = count + 1
    start() pass(9.9) assert(flying() > 0, class .. key) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(4) assert(not part.root.shown, class .. key)
end end end
part:ApplyTheme(theme, "MAGE", "DEFAULT") start() assert(part.root.pieces[1].texture.path:find("MAGE_FROST", 1, true)) part:Stop()
part:ApplyTheme(theme, "MAGE", "first") start() assert(part.root.pieces[1].texture.path:find("MAGE_FROST", 1, true)) part:Stop()
part:ApplyTheme(ns.Neutral, "MAGE", "FROST") start() assert(not part.root.shown)
part:ApplyTheme(theme, nil, nil) start() assert(not part.root.shown)
for name in pairs({ CreateFrame = 1, UIParent = 1, InCombatLockdown = 1, GetTime = 1, UnitCastingInfo = 1, C_Item = 1 }) do _G[name] = kept[name] end
