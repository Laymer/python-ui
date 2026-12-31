-- Eyes and movement: one blink at a time, open eyes and stillness in combat, sleep while away, and everything
-- follows the picture that it lies on.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame C_Timer InCombatLockdown hooksecurefunc UnitIsAFK]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ("SetEndDelay SetStartDelay"):gmatch("%S+") do object[name] = function(_, v) assert(v >= 0) end end
function object:SetToAlpha(v) self.to = v end
function object:SetOffset(x, y) self.offset = {x, y} end
function object:SetDuration(v) assert(v > 0) self.seconds = v end
function object:SetDesaturated(v) assert(type(v) == "boolean") self.gray = v end
function object:RegisterUnitEvent(event) self.events[event] = true end

local now, timers, made, combat, afk = 0, {}, {}, false, false
CreateFrame = function(kind, _, parent) local f = new(parent, kind) made[#made + 1] = f return f end
C_Timer = {After=function(seconds, fn) timers[#timers + 1] = {now + seconds, fn} end}
InCombatLockdown = function() return combat end
UnitIsAFK = function() return afk end
hooksecurefunc = function(t, name, fn) local old = t[name] t[name] = function(...) old(...) fn(...) end end
local part, watch
local function run(seconds)
    local till = now + seconds
    while true do
        local first
        for i, timer in ipairs(timers) do if timer[1] <= till and (not first or timer[1] < timers[first][1]) then first = i end end
        if not first then break end
        local timer = table.remove(timers, first)
        now = timer[1]
        timer[2]()
        if watch then watch() end
    end
    now = till
end
local ns = {Components={Register=function(_, it) part = it end}, Readable=function(_, v) return not rawequal(v, c.secret) end}
for _, file in ipairs({"Util", "LivingData", "Living"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local function fire(event, ...) for _, f in ipairs(made) do if f.events[event] then f.scripts.OnEvent(f, event, ...) end end end

-- The data: 13 specializations move, 13 have eyes, and nothing leaves its picture.
local moves, eyes = 0, {}
for path, data in pairs(ns.LivingData) do
    if data.picture then moves = moves + 1 assert(#data >= 1 and #data <= 6 and not data.light, path) end
    if data.lids then
        eyes[data.lids] = true
        assert(data.x >= 0 and data.y >= 0 and data.x + data.size <= 1.0001 and data.y + data.size <= 1.0001, path)
    end
    for _, info in ipairs(data) do
        assert(info.time > 0 and (info.wait or 0) >= 0 and info.peak > 0 and info.peak <= 1 and info.w > 0 and info.h > 0)
        assert(info.left >= 0 and info.right <= 1 and info.up >= 0 and info.down <= 1 and info.left < info.right and info.up < info.down)
    end
end
local count = 0 for _ in pairs(eyes) do count = count + 1 end
assert(moves == 13 and count == 13)

-- The frames around the portrait: 27 specializations at four steps of growth. In all something drifts, two have an eye.
local before = {} for path in pairs(ns.LivingData) do before[path] = true end
assert(loadfile("PythonUI/Skins/LivingPortraits.lua"))("PythonUI", ns)
local figures, swings, eyes = 0, 0, 0
for path, data in pairs(ns.LivingData) do
    if not before[path] then
        figures = figures + 1
        assert(path:find("/PortraitRing%d*%.tga$") and data.picture and #data >= 4, path)
        for _, info in ipairs(data) do assert(info.time > 0 and info.peak <= 1 and info.w > 0 and info.right <= 1, path) end
        if data.lids then eyes = eyes + 1 assert(data.x >= 0 and data.y >= 0 and data.x + data.size <= 1.0001 and data.y + data.size <= 1.0001, path) end
        if data.sway then swings = swings + 1 assert(data.sway.picture and data.sway.down <= 1 and data.sway.degrees < 12 and data.sway.time > 0, path) end
    end
end
assert(figures == 27 * 4 and eyes == 2 * 4 and swings % 4 == 0 and swings > 0)

local root = new(nil, "Frame")
local function art(mirrored) local t = root:CreateTexture() ns.Living.Attach(t, "OVERLAY", 1, mirrored) return t end
local left, right, crest = art(), art(true), art()
local db = {} for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db) part:SetEnabled(true) part:ApplyTheme()
local M = "Interface/AddOns/PythonUI/Media/"
local function show(spec) for _, t in ipairs({left, right}) do t:SetSize(100, 100) t:SetTexture(M .. spec .. "/BarCaps.tga") t:SetShown(true) end end
local function lids(owner)
    local list = {}
    for _, t in ipairs(root.textures) do
        for _, p in pairs(t.points) do if p[1] == owner and t.path and t.path:find("EyeLids") and t.shown then list[#list + 1] = t end end
    end
    return list
end
local function layers(owner)
    local list = {}
    for _, t in ipairs(root.textures) do
        for _, p in pairs(t.points) do if p[1] == owner and t.path and t.path:find("Living") and t.shown then list[#list + 1] = t end end
    end
    return list
end
show("Druid/Feral") crest:SetSize(200, 200) crest:SetTexture(M .. "Druid/Feral/MinimapCrest.tga")
assert(#lids(left) == 0)

-- Every eye blinks, never two at once, and each of them is open nearly all the time.
local blinks, last = {[left]=0, [right]=0, [crest]=0}, nil
watch = function()
    local closed
    for _, owner in ipairs({left, right, crest}) do
        if #lids(owner) > 0 then
            assert(not closed, "two at once")
            closed = owner
            if last ~= owner then blinks[owner] = blinks[owner] + 1 end
        end
    end
    last = closed
end
run(600)
for _, n in pairs(blinks) do assert(n > 25 and n < 180, n) end
watch = nil run(0.3)

-- The movement: both sides, mirrored, and off in combat, with open eyes.
assert(#layers(left) == 2 and #layers(right) == 2 and #layers(crest) == 0)
fire("PLAYER_REGEN_DISABLED")
assert(#layers(left) == 0 and #layers(right) == 0)
watch = function() assert(#lids(left) + #lids(right) + #lids(crest) == 0 and #layers(left) == 0, "in combat") end
run(120) watch = nil
afk = true fire("PLAYER_FLAGS_CHANGED") run(3) assert(#lids(left) == 0)

-- Away: they close slowly and stay closed until the player returns.
fire("PLAYER_REGEN_ENABLED") run(0.5) assert(#lids(left) >= 1 and lids(left)[1].alpha <= 1) run(2)
assert(#lids(left) == 2 and #lids(crest) == 2 and lids(left)[2].alpha == 1) run(60) assert(#lids(right) == 2)
fire("PLAYER_REGEN_DISABLED") assert(#lids(left) == 0) fire("PLAYER_REGEN_ENABLED") run(3) assert(#lids(left) == 2)
afk = false fire("PLAYER_FLAGS_CHANGED") run(1.6) assert(#lids(left) == 0)
afk = c.secret fire("PLAYER_FLAGS_CHANGED") assert(#lids(left) == 0) afk = false
fire("PLAYER_ENTERING_WORLD", true, false) assert(#lids(left) == 2) run(5) db.blink = false part:ApplyTheme() assert(#lids(left) == 0)
fire("PLAYER_ENTERING_WORLD", false, false) assert(#lids(left) == 0)

-- Another picture: what belonged to the old one is gone. A hidden, secret or unknown picture has nothing.
show("Mage/Frost") run(20) assert(#lids(left) == 0 and #layers(left) == 4 and layers(left)[1].path:find("Mage/Frost"))
local x = {} for i, t in ipairs(layers(left)) do x[i] = t.coords[1] end
for i, t in ipairs(layers(right)) do assert(t.coords[2] == x[i] and t.points.TOPRIGHT) end
left:SetShown(false) assert(#layers(left) == 0) left:SetShown(true) run(20) assert(#layers(left) == 4)
left:SetVertexColor(1, 1, 1, 0.5) run(20) assert(#layers(left) == 4)
right:SetTexture(c.secret) assert(#layers(right) == 0) right:SetTexture(nil)
-- What flows around the map: closed, and never inside of the map.
assert(loadfile("PythonUI/Skins/Smoke.lua"))("PythonUI", ns)
function object:SetVertexOffset(i, x, y) self.corners = self.corners or {} self.corners[i] = {x, y} end
local map = new(nil, "Frame") local flow = ns.Smoke.NewRing(map, 0, 2)
flow:Place(70, 100) flow:SetTexture("x") flow:SetStyle({smoke = 1, speed = 1, sway = 1}) flow:Draw(3)
assert(#map.textures == 72)
for i, t in ipairs(map.textures) do
    local at = {} for n, base in ipairs({{-1, 1}, {-1, -1}, {1, 1}, {1, -1}}) do at[n] = {t.corners[n][1] + base[1], t.corners[n][2] + base[2]} end
    for n, r in ipairs({100, 70, 100, 70}) do assert(math.abs(math.sqrt(at[n][1] ^ 2 + at[n][2] ^ 2) - r) < 0.01) end
    t.at = at
    local before = map.textures[(i - 1) % 36 == 0 and i + 35 or i - 1]
    if before.at then for n = 1, 2 do assert(math.abs(before.at[n + 2][1] - at[n][1]) < 0.01 and math.abs(before.at[n + 2][2] - at[n][2]) < 0.01) end end
    assert(#t.coords == 8 and t.shown and t.alpha <= 1)
end
flow:SetTexture(nil) flow:Draw(4) assert(not map.textures[1].shown)
-- What swings under the frame: always there with its picture, moves in peace, rests in combat and when it is switched off.
local ring = art() ring:SetSize(180, 180) ring:SetTexture(M .. "Druid/Feral/PortraitRing.tga") ring:SetShown(true)
local function tail() for _, t in ipairs(root.textures) do for _, p in pairs(t.points) do if p[1] == ring and t.path and t.path:find("PortraitSway") then return t end end end end
assert(tail().shown and tail().sub == 0 and tail().w > 50)
ring:SetVertexColor(0.5, 0.5, 0.5, 1) assert(tail().color[1] == 0.5) ring:SetDesaturated(true) assert(tail().gray)
fire("PLAYER_REGEN_DISABLED") assert(tail().shown) fire("PLAYER_REGEN_ENABLED")
-- It turns around its hook, which itself stays where it is, and nothing ever leaves the frame: at every level, on both sides.
local function clock(t) for _, f in ipairs(made) do if f.part and f.part.texture == t then return f end end end
local function corners(t, info, size, flip)
    local l, r, at = flip and info.ox - info.w or -info.ox, flip and info.ox or info.w - info.ox, {}
    for i, p in ipairs({ { l, info.oy }, { l, info.oy - info.h }, { r, info.oy }, { r, info.oy - info.h } }) do
        at[i] = { p[1] * size + t.corners[i][1], p[2] * size + t.corners[i][2], math.sqrt(p[1] ^ 2 + p[2] ^ 2) * size }
    end
    return at
end
local seen, twin = 0, art(true)
twin:SetSize(180, 180) twin:SetShown(true)
for path, data in pairs(ns.LivingData) do
    if data.sway then
        seen = seen + 1
        for _, owner in ipairs({ ring, twin }) do
            owner:SetTexture(path)
            local t
            for _, f in ipairs(made) do if f.part and f.part.texture.points[owner == twin and "TOPRIGHT" or "TOPLEFT"] and f.part.texture.points[owner == twin and "TOPRIGHT" or "TOPLEFT"][1] == owner then t = f.part.texture end end
            local f, far, info = clock(t), 0, data.sway
            for _ = 1, 400 do
                f.scripts.OnUpdate(f, 0.03)
                for i, p in ipairs(corners(t, info, 180, owner == twin)) do
                    assert(math.abs(math.sqrt(p[1] ^ 2 + p[2] ^ 2) - p[3]) < 0.01, path) -- as far from the hook as ever
                    local o = t.corners[i] far = math.max(far, math.sqrt(o[1] ^ 2 + o[2] ^ 2))
                end
            end
            assert(far > 1 and far < 180 * 0.12, path .. far) -- it was the whole screen once
            assert(math.abs(f.part.time) < info.time)
        end
    end
end
assert(seen == swings) twin:SetShown(false)
ring:SetTexture(M .. "Druid/Feral/PortraitRing.tga")
fire("PLAYER_REGEN_DISABLED") assert(not clock(tail()).scripts.OnUpdate) for i = 1, 4 do assert(tail().corners[i][1] == 0 and tail().corners[i][2] == 0) end
fire("PLAYER_REGEN_ENABLED") assert(clock(tail()).scripts.OnUpdate)
ring:SetTexture(M .. "Druid/Restoration/PortraitRing.tga") assert(not tail() or not tail().shown)
ring:SetTexture(M .. "Druid/Feral/PortraitRing40.tga") assert(tail().shown and tail().coords[3] == 0.25) ring:SetTexture(c.secret) assert(not (tail() and tail().shown))
db.motion = false part:ApplyTheme() run(20) assert(#layers(left) == 0)
db.motion, db.blink = true, true part:SetEnabled(false) run(60) assert(#layers(left) == 0 and #lids(left) == 0)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
