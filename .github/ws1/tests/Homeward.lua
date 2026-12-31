-- The way home: which casts count, what is seen at each time, that it always ends, and that it never stays dark.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local kept = {}
for _, name in ipairs({ "CreateFrame", "UIParent", "InCombatLockdown", "GetTime", "UnitCastingInfo", "C_Item", "GetFramerate" }) do kept[name] = _G[name] end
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
local frames = 60
GetFramerate = function() return frames end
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
    local t = part.root.behind
    if not t.shown then return 99 end
    local q = t.coords
    return 0.26 / math.sqrt((q[3] - q[1]) ^ 2 + (q[4] - q[2]) ^ 2)
end
local function closed()
    for _, list in ipairs({ { part.root.behind, part.root.hearth, part.root.runes }, unpack(part.root.signs) }) do for _, t in ipairs(list) do if t.shown then return false end end end
    for _, list in ipairs({ part.root.air, part.root.beams, part.root.fire }) do for _, t in ipairs(list) do if t.shown then return false end end end
    for _, flow in ipairs(part.root.flows) do if flow[1].shown or flow[2].shown then return false end end
    for _, bolt in ipairs(part.root.bolts) do if bolt.texture.shown then return false end end
    return streaming() == 0
end
local function some(list) for _, t in ipairs(list) do if (t.texture or t).shown then return true end end return false end
local function free() -- nothing comes near the character in the middle
    for _, p in ipairs(part.root.stream) do local t = p.texture local at = t.points.CENTER if t.shown and math.sqrt(at[2] ^ 2 + (at[3] / 0.62) ^ 2) < 180 then return false end end
    return true
end
local function done(guid) on("UNIT_SPELLCAST_SUCCEEDED", "player", guid or "a", 8690) end

-- Every look has its wreath, its air and its weather, and each class has three
local count = 0
for class, looks in pairs(part.LOOKS) do
    assert(looks[looks.first], class)
    for key, look in pairs(looks) do
        if key ~= "first" then
            count = count + 1
            for _, name in ipairs({ part.SIGN[look[1]], part.AIR[look.air][1], part.AIR[look.air][2], part.WEATHER[look.weather].file, unpack(part.OTHERS) }) do assert(io.open("PythonUI/Media/Shared/" .. name, "rb"), name):close() end
            assert(part.COUNT[look[1]] <= 14 and #look[2] == 3 and #look[3] == 3 and #look.color == 3) for _, kind in ipairs(look.things or {}) do assert(kind >= 1 and kind <= 8) end
        end
    end
end
assert(count == 27)

-- Another spell and a secret one are none of its business
start(5185) assert(not part.root) start(c.secret) assert(not part.root)
-- The whole way, in one calm movement. It starts at once and closes from outside of the screen, below the interface
start() assert(part.root.shown and part.root.strata == "BACKGROUND")
pass(.06) assert(part.root.runes.shown and some(part.root.signs[1]) and streaming() > 10 and not part.root.dark.shown)
pass(1) local before, shone = hole(), part.root.runes.alpha assert(before < 0.48 and before > 0.42 and shone > 0.4 and not part.root.hearth.shown)
for _ = 1, 446 do
    pass(.02) local now_, light = hole(), part.root.runes.alpha
    assert(now_ <= before and before - now_ < 0.002 and math.abs(light - shone) < 0.02 and free()) before, shone = now_, light -- no jump and no flash anywhere
    assert(part.root.runes.h * 0.2 / 768 > now_ - 0.001) -- the frame never lies over what is seen in the opening
end
assert(before > 0.19 and before < 0.22 and streaming() > 20 and part.root.runes.mode == "ADD" and part.root.flows[1][1].mode == nil and part.root.flows[1][2].mode == nil) -- smoke and fog cover what is behind them
assert(part.root.stream[1].texture.path:find("AirThings", 1, true) and part.root.flows[1][1].path:find("AirFog.", 1, true) and part.root.flows[1][2].path:find("AirFogLight", 1, true) and part.root.air[1].path:find("AirDust", 1, true))
for _, list in ipairs({ part.root.air, part.root.beams, part.root.fire }) do for _, t in ipairs(list) do assert(t.masked == 1 and t.mode == "ADD") end end -- no weather on the character
for _, list in ipairs({ part.root.stream, part.root.bolts }) do for _, it in ipairs(list) do assert(it.texture.masked == 1) end end
assert(some(part.root.air) and not some(part.root.fire) and not some(part.root.bolts) and not some(part.root.beams))
assert(part.root.signs[1][1].path:find("SignClaws", 1, true) and part.root.runes.path:find("FoldRunes", 1, true) and part.root.signs[3][14].path:find("SignClaws", 1, true) and part.root.signs[1][13].shown and not part.root.signs[1][14].shown and part.root.hearth.path:find("FoldHearth", 1, true) and part.root.hearth.masked == 1)
done() for _ = 1, 75 do pass(.02) assert(before - hole() < 0.006 and hole() <= before + 1e-6) before = hole() end -- the end is as calm
assert(before < 0.01 and part.root.hearth.shown and part.root.hearth.alpha > 0.7 and part.root.runes.shown and part.root.behind.alpha == 1)
on("LOADING_SCREEN_ENABLED") pass(6) assert(hole() < 0.01 and part.root.hearth.shown and streaming() > 10) -- waits for the end of the loading screen, and goes on
on("LOADING_SCREEN_DISABLED") assert(hole() < 0.02 and part.root.behind.alpha == 1 and part.root.runes.shown)
for _ = 1, 50 do pass(.02) assert(hole() >= before and hole() - before < 0.02) before = hole() end
assert(not part.root.hearth.shown and before > 0.1) pass(.6) assert(hole() > before * 1.3) pass(1.7) assert(not part.root.shown and closed())
-- No loading screen: it opens by itself. One that never ends does not leave it dark either.
start() pass(10) done() pass(2.8) assert(hole() > 0.01 and hole() < 0.2) pass(3) assert(not part.root.shown)
-- The loading screen comes only now: it closes again, waits, and opens after it
start() pass(10) done() pass(3) on("LOADING_SCREEN_ENABLED") pass(3) assert(part.root.behind.shown and hole() < 0.01) on("LOADING_SCREEN_DISABLED") pass(1.5) assert(hole() > 0.1) pass(2) assert(not part.root.shown)
start() pass(10) done() on("LOADING_SCREEN_ENABLED") pass(24) assert(not part.root.shown)
-- Broken off: it opens again. The end of another cast changes nothing.
start() pass(9.3) before = hole() on("UNIT_SPELLCAST_INTERRUPTED", "player", "b") pass(.1) assert(hole() < before)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "b", 8690) pass(.1) assert(not part.root.dark.shown) before = hole()
on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(.2) assert(hole() > before and part.root.runes.alpha < 0.49) pass(1.1) assert(not part.root.shown and closed())
start() pass(.1) on("UNIT_SPELLCAST_INTERRUPTED", "player", "a") pass(1.3) assert(not part.root.shown and closed())
start() pass(12.2) assert(not part.root.shown and closed()) -- the game says nothing at all
-- A fight, death and switching it off end it at once
start() pass(9) on("PLAYER_REGEN_DISABLED") assert(not part.root.shown and closed())
fight = true start() assert(not part.root.shown) fight = false
start() pass(10) done() pass(.9) assert(part.root.shown) on("PLAYER_DEAD") assert(not part.root.shown and not part.root.dark.shown)
start() pass(9) part:SetEnabled(false) assert(not part.root.shown and closed() and not watch.events.UNIT_SPELLCAST_START)
part:Example() assert(said[1] == "off" and not part.root.shown) part:SetEnabled(true)
-- The stone may have another spell, the shamans have their own, and the time may be secret or missing
for _, spell in ipairs({ 777, 556 }) do start(spell) assert(part.root.shown) part:Stop() end
for _, fn in ipairs({ function() return "x", "", "", c.secret, c.secret end, function() end, function() error("no") end }) do UnitCastingInfo = fn start() pass(9) assert(part.root.behind.shown and not part.root.dark.shown) part:Stop() end
UnitCastingInfo = nil start() assert(part.root.shown) part:Stop() UnitCastingInfo = info
-- Without the opening the dark goes by itself. Without the portal it only gets dark. Without both there is nothing.
db.arrive = false start() pass(10) done() pass(1.2) assert(part.root.behind.alpha == 1) pass(1.3) assert(not part.root.shown)
db.fold = false start() pass(9.9) assert(closed()) done() assert(not part.root.shown)
db.arrive = true start() pass(10) assert(closed()) done() pass(.2) assert(part.root.dark.alpha > 0 and part.root.dark.alpha < 0.5) pass(1) assert(part.root.dark.alpha == 1 and closed())
on("LOADING_SCREEN_DISABLED") assert(part.root.behind.shown and not part.root.dark.shown and not part.root.runes.shown and streaming() == 0) pass(1.6) assert(hole() > .3) part:Stop() db.fold = true
for key, get in pairs({ light = function() return part.root.hearth.shown end, sign = function() return part.root.runes.shown or some(part.root.signs[1]) or some(part.root.signs[2]) or some(part.root.signs[3]) end, pieces = function() return streaming() > 0 or some(part.root.air) end }) do
    db[key] = false start() for i = 1, 160 do pass(.1) if i == 100 then done() end assert(not get(), key) end db[key] = true assert(not part.root.shown)
    start() pass(10) done() pass(1.6) assert(get() and part.root.behind.shown, key) part:Stop()
end
-- Less detail when the player wants it or the game runs slowly, but the same way home
local function drawn() local n = 0 for _, t in ipairs(part.root.textures) do if t.shown then n = n + 1 end end return n end
start() pass(8) local rich = drawn() part:Stop() db.rich = false start() pass(8) local poor = drawn() assert(poor < rich * 0.6 and part.root.runes.shown and some(part.root.air) and streaming() > 0) part:Stop() db.rich = true
frames = 25 start() pass(8) assert(drawn() == poor or math.abs(drawn() - poor) < 6) done() pass(5.8) assert(not part.root.shown) frames = c.secret start() pass(8) assert(drawn() > poor + 6) part:Stop() frames = 60
-- The size of the screen may be secret, and it may be very wide
part.root.w = c.secret start() pass(9) assert(part.root.shown and closed()) part:Stop() part.root.w = 1365
part.root.w = 3440 start() pass(.5) assert(part.root.behind.shown and part.root.runes.shown) part:Stop() part.root.w = 1365
-- The example runs by itself to the end, and a real cast takes over
part.actions[1].run() pass(4) assert(part.root.behind.shown) pass(4.4) assert(part.root.hearth.shown) pass(5) assert(not part.root.shown)
part:Example() pass(1) start(8690, "z") part:Example() pass(9) assert(not part.root.hearth.shown) done("z") pass(1.5) assert(part.root.hearth.shown) part:Stop()
-- All 27 play from the start to the end in every size. A character without a specialization borrows a look of its class.
for class, looks in pairs(part.LOOKS) do for key in pairs(looks) do if key ~= "first" then
    part:ApplyTheme(theme, class, key) part:SetScale(count % 2 == 0 and .5 or 2) count = count + 1
    start()
    local struck = false for _ = 1, 99 do pass(.1) struck = struck or some(part.root.bolts) end
    local look = looks[key] assert((streaming() > 0) == (look.things ~= nil) and part.root.behind.shown and some(part.root.air), class .. key)
    assert(some(part.root.fire) == (look.fire ~= nil) and some(part.root.beams) == (look.light ~= nil) and struck == (look.bolts ~= nil), class .. key) on("UNIT_SPELLCAST_SUCCEEDED", "player", "a", 8690) pass(5.8) assert(not part.root.shown, class .. key)
end end end
part:ApplyTheme(theme, "MAGE", "DEFAULT") start() assert(part.root.air[1].path:find("AirSnow", 1, true)) part:Stop()
part:ApplyTheme(theme, "MAGE", "first") start() assert(part.root.air[1].path:find("AirSnow", 1, true)) part:Stop()
part:ApplyTheme(theme, "MAGE", "FIRE") start() pass(3) assert(some(part.root.fire)) part:ApplyTheme(theme, "MAGE", "FROST") assert(not some(part.root.fire)) part:Stop() -- another look while it runs
part.root.w = 3440 part:ApplyTheme(theme, "MAGE", "FIRE") start() pass(2) local far = 0 for _, t in ipairs(part.root.fire) do if t.shown then far = math.max(far, t.points.CENTER[2] + t.w / 2) end end assert(far > 900) part:Stop() part.root.w = 1365
part:ApplyTheme(ns.Neutral, "MAGE", "FROST") start() assert(not part.root.shown)
part:ApplyTheme(theme, nil, nil) start() assert(not part.root.shown)
for name in pairs({ CreateFrame = 1, UIParent = 1, InCombatLockdown = 1, GetTime = 1, UnitCastingInfo = 1, C_Item = 1, GetFramerate = 1 }) do _G[name] = kept[name] end
