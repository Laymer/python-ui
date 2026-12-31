-- The way home: which casts count, what is seen at each time, that it always ends, and that it never stays dark.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local kept = {}
for _, name in ipairs({ "CreateFrame", "UIParent", "InCombatLockdown", "GetTime", "UnitCastingInfo", "C_Item" }) do kept[name] = _G[name] end
local now, fight, made, said, part = 100, false, {}, {}, nil
function object:GetWidth() return self.w end
function object:GetHeight() return self.h end
function object:RegisterUnitEvent(event, unit) assert(unit == "player") self.events[event] = true end
function object:SetBlendMode(v) self.mode = v end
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
local theme = { textures = { minimapSigils = "circle" }, colors = { glow = { 1, .5, .1, 1 } } }
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme(theme, "DRUID", "FERAL")
assert(not part.root) -- nothing is made before the first cast
local watch for _, f in ipairs(made) do if f.events.UNIT_SPELLCAST_START then watch = f end end
local function on(event, ...) assert(watch.events[event], event) watch.scripts.OnEvent(watch, event, ...) end
local function start(spell, guid) on("UNIT_SPELLCAST_START", "player", guid or "a", spell or 8690) end
local function pass(seconds) for _ = 1, math.floor(seconds * 50 + .5) do now = now + .02 if part.root.shown then part.root.scripts.OnUpdate() end end end
local function streaming() local n = 0 for _, p in ipairs(part.root.stream) do if p.texture.shown then n = n + 1 end end return n end
local function hole() -- how much of the height of the screen the opening of the portal takes. Far outside of the screen it is not drawn.
    local t = part.root.rings[1]
    if not t.shown then return 99 end
    local q = t.coords
    return 0.3 / math.sqrt((q[3] - q[1]) ^ 2 + (q[4] - q[2]) ^ 2)
end
local function closed()
    for _, list in ipairs({ part.root.flows, part.root.rings, part.root.rays, part.root.waves, part.root.closing, { part.root.behind, part.root.flash, part.root.full } }) do for _, t in ipairs(list) do if t.shown then return false end end end
    return streaming() == 0
end
local function free() -- nothing comes near the character in the middle
    for _, p in ipairs(part.root.stream) do local t = p.texture local at = t.points.CENTER if t.shown and math.sqrt(at[2] ^ 2 + (at[3] / 0.62) ^ 2) < 180 then return false end end
    return true
end
local function done(guid) on("UNIT_SPELLCAST_SUCCEEDED", "player", guid or "a", 8690) end

-- Every look has its shape, and its energy, and each class has three
local count = 0
for class, looks in pairs(part.LOOKS) do
    assert(looks[looks.first], class)
    for key, look in pairs(looks) do
        if key ~= "first" then
            count = count + 1
            for _, name in ipairs({ part.FULL[look[1]], part.FOLD[look.fold or "Flow"], unpack(part.OTHERS) }) do assert(io.open("PythonUI/Media/Shared/" .. name, "rb"), name):close() end
            assert(io.open("PythonUI/Media/Resources/Homeward_" .. class .. "_" .. key .. ".tga", "rb"), key):close()
        end
    end
end
assert(count == 27)

-- Another spell and a secret one are none of its business
start(5185) assert(not part.root) start(c.secret) assert(not part.root)
-- The whole way. It starts at once, and closes from outside of the screen into the middle, below the interface
start() assert(part.root.shown and part.root.strata == "BACKGROUND")
pass(.04) assert(part.root.rings[1].shown and part.root.flash.shown and hole() < 0.8 and not part.root.dark.shown)
pass(.4) local before = hole() assert(before < 0.47 and before > 0.42 and not part.root.flash.shown and not part.root.closing[1].shown)
local most, least = 0, 9
for i = 1, 84 do
    pass(.1) assert(hole() <= before + 0.01 and free()) before = hole()
    if i > 20 then most, least = math.max(most, part.root.rings[2].alpha), math.min(least, part.root.rings[2].alpha) end
    for _, t in ipairs(part.root.rays) do if t.shown then local q = t.coords assert(0.13 / math.sqrt((q[3] - q[1]) ^ 2 + (q[4] - q[2]) ^ 2) > 0.2) end end -- no light on the character either
    assert(math.abs(part.root.free.h * 0.26 / 768 - before) < 0.02) -- and the shape is cut out where the player can be seen
end
assert(most > 0.8 and least < 0.4 and before < 0.25 and streaming() > 20 and part.root.rays[1].mode == "ADD") -- the beats
pass(.8) assert(part.root.stream[1].texture.path:find("Homeward_DRUID_FERAL", 1, true) and part.root.flows[1].path:find("FoldWild", 1, true) and part.root.rays[1].path:find("FoldRays", 1, true))
assert(part.root.closing[1].path:find("BurstClaws", 1, true) and part.root.closing[1].shown and part.root.closing[1].masked == 1 and part.root.closing[2].path:find("BurstClaws", 1, true) and part.root.waves[1].masked == 1)
pass(.3) before = hole() local size = part.root.closing[1].w
done() pass(.2) assert(hole() < before * 0.7 and part.root.closing[1].w < size * 0.7 and not part.root.dark.shown)
pass(.22) assert(part.root.dark.shown and part.root.dark.alpha == 1 and part.root.flash.shown and part.root.full.shown and part.root.full.path:find("BurstClaws", 1, true) and part.root.waves[1].shown and not part.root.rings[1].shown and not part.root.closing[1].shown)
size = part.root.full.w pass(.4) assert(part.root.full.w > size * 1.3 and part.root.full.w > 768) -- larger than the screen is high
on("LOADING_SCREEN_ENABLED") pass(6) assert(closed() and part.root.dark.shown) -- waits for the end of the loading screen
on("LOADING_SCREEN_DISABLED") assert(not part.root.dark.shown and part.root.behind.shown and part.root.behind.alpha == 1 and hole() < 0.02)
pass(.2) assert(part.root.full.shown) pass(.6) assert(not part.root.full.shown) before = hole() assert(before > 0.25) pass(.6) assert(hole() > before * 1.3) pass(1) assert(not part.root.shown and closed())
-- No loading screen: it opens by itself. One that never ends does not leave it dark either.
start() pass(10) done() pass(2) assert(part.root.behind.shown and not part.root.dark.shown) pass(2.4) assert(not part.root.shown)
start() pass(10) done() on("LOADING_SCREEN_ENABLED") pass(24) assert(not part.root.shown)
-- Broken off: it opens again. The end of another cast changes nothing.
start() pass(9.3) before = hole() on("UNIT_SPELLCAST_INTERRUPTED", "player", "b") pass(.1) assert(hole() < before)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "b", 8690) pass(.1) assert(not part.root.dark.shown) before = hole()
on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(.2) assert(hole() > before and streaming() == 0) pass(.5) assert(not part.root.shown and closed())
start() pass(.1) on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(.7) assert(not part.root.shown and closed())
start() pass(12) assert(not part.root.shown and closed()) -- the game says nothing at all
-- A fight, death and switching it off end it at once
start() pass(9) on("PLAYER_REGEN_DISABLED") assert(not part.root.shown and closed())
fight = true start() assert(not part.root.shown) fight = false
start() pass(10) done() pass(.9) on("PLAYER_DEAD") assert(not part.root.shown and not part.root.dark.shown)
start() pass(9) part:SetEnabled(false) assert(not part.root.shown and closed() and not watch.events.UNIT_SPELLCAST_START)
part:Example() assert(said[1] == "off" and not part.root.shown) part:SetEnabled(true)
-- The stone may have another spell, the shamans have their own, and the time may be secret or missing
for _, spell in ipairs({ 777, 556 }) do start(spell) assert(part.root.shown) part:Stop() end
for _, fn in ipairs({ function() return "x", "", "", c.secret, c.secret end, function() end, function() error("no") end }) do UnitCastingInfo = fn start() pass(9) assert(part.root.behind.shown and not part.root.dark.shown) part:Stop() end
UnitCastingInfo = nil start() assert(part.root.shown) part:Stop() UnitCastingInfo = info
-- Without the opening the dark goes by itself. Without the portal it only gets dark. Without both there is nothing.
db.arrive = false start() pass(10) done() pass(.4) assert(part.root.dark.shown) pass(1.4) assert(not part.root.shown)
db.fold = false start() pass(9.9) assert(closed()) done() assert(not part.root.shown)
db.arrive = true start() pass(10) assert(closed()) done() pass(.1) assert(part.root.dark.alpha > 0 and part.root.dark.alpha < 0.5) pass(.5) assert(part.root.dark.alpha == 1) on("LOADING_SCREEN_DISABLED") assert(part.root.behind.shown and not part.root.full.shown) pass(.5) assert(hole() > .3) part:Stop() db.fold = true
db.light = false start() for _ = 1, 117 do pass(.1) if _ == 100 then done() end assert(not part.root.flash.shown and not part.root.rays[1].shown and not part.root.waves[1].shown) end
assert(part.root.dark.shown) pass(1) assert(part.root.behind.shown and not part.root.waves[1].shown) part:Stop() db.light = true
db.pieces = false start() pass(9) assert(streaming() == 0 and part.root.behind.shown) part:Stop() db.pieces = true
-- The size of the screen may be secret, and it may be very wide
part.root.w = c.secret start() pass(9) assert(part.root.shown and closed()) part:Stop() part.root.w = 1365
part.root.w = 3440 start() pass(.5) assert(part.root.rings[1].shown) part:Stop() part.root.w = 1365
-- The example runs by itself to the end, and a real cast takes over
part.actions[1].run() pass(4) assert(part.root.behind.shown) pass(3.6) assert(part.root.dark.shown) pass(5) assert(not part.root.shown)
part:Example() pass(1) start(8690, "z") part:Example() pass(9) assert(not part.root.dark.shown) done("z") pass(.5) assert(part.root.dark.shown) part:Stop()
-- All 27 play from the start to the end in every size. A character without a specialization borrows a look of its class.
for class, looks in pairs(part.LOOKS) do for key in pairs(looks) do if key ~= "first" then
    part:ApplyTheme(theme, class, key) part:SetScale(count % 2 == 0 and .5 or 2) count = count + 1
    start() pass(9.9) assert(streaming() > 0 and part.root.behind.shown, class .. key) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(4.4) assert(not part.root.shown, class .. key)
end end end
part:ApplyTheme(theme, "MAGE", "DEFAULT") start() assert(part.root.stream[1].texture.path:find("MAGE_FROST", 1, true)) part:Stop()
part:ApplyTheme(theme, "MAGE", "first") start() assert(part.root.stream[1].texture.path:find("MAGE_FROST", 1, true)) part:Stop()
part:ApplyTheme(ns.Neutral, "MAGE", "FROST") start() assert(not part.root.shown)
part:ApplyTheme(theme, nil, nil) start() assert(not part.root.shown)
for name in pairs({ CreateFrame = 1, UIParent = 1, InCombatLockdown = 1, GetTime = 1, UnitCastingInfo = 1, C_Item = 1 }) do _G[name] = kept[name] end
