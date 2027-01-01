-- Stacking, geometry, smoke and options of the wraparound bar art, with its own frame stub.
local c = ...
local function near(a, b) return math.abs(a - b) < 0.01 end

local object = {}
object.__index = object
local function new(parent)
    return setmetatable({parent=parent, level=parent and parent.level or 1, scale=1, scripts={}, textures={}, points={}}, object)
end
function object:EnableMouse() end
function object:CreateMaskTexture() return new(self) end
function object:AddMaskTexture(m) self.mask = m end
function object:SetAlpha(v) self.alpha = v end
function object:CreateTexture(_, layer) local t = new(self); t.layer = layer; self.textures[#self.textures+1] = t; return t end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:SetFrameLevel(v) self.level = v end
function object:SetFrameStrata(v) self.strata = v end
function object:SetFixedFrameStrata(v) self.fixed = v end
function object:IsVisible() return self.shown ~= false end
function object:GetFrameLevel() return self.level end
function object:GetEffectiveScale() return self.scale end
function object:GetRect() return unpack(self.rect, 1, 4) end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:ClearAllPoints() self.points = {} end
function object:SetPoint(point, _, _, x, y) self.points[point] = {x, y} end
function object:SetTexCoord(...) self.coords = {...} end
function object:SetTexture(path, mode) self.path, self.wrapMode = path, mode end
function object:SetBlendMode() end
function object:SetVertexColor(r) self.light = r end
function object:SetGradient(way, from, to) self.fade, self.tone = {way, from.a, to.a}, from.r end

local frames, originalFrame, originalColor = {}, CreateFrame, CreateColor
CreateFrame = function(_, _, parent) local f = new(parent); frames[#frames+1] = f; return f end
CreateColor = function(r, g, b, a) return {r=r, g=g, b=b, a=a} end
local ns = {}
assert(loadfile("PythonUI/Skins/Util.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/Smoke.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/BarAir.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/BarWrap.lua"))("PythonUI", ns)
local wrap = ns.BarWrap

-- One axis: pieces join without gaps, and the middle repeats the same part of the texture.
local function split(length, margin, inner, period, size, expected)
    local parts = wrap.Split(length, margin, inner, period, size)
    assert(#parts == expected, #parts)
    for i = 2, #parts do assert(near(parts[i-1][1] + parts[i-1][2], parts[i][1])) end
    for i = 3, #parts - 1 do assert(parts[i][3] == parts[2][3] and parts[i][4] == parts[2][4]) end
    assert(near(parts[1][1], -margin) and near(parts[#parts][1] + parts[#parts][2], length + margin))
    for _, part in ipairs(parts) do assert(part[3] >= 0 and part[4] <= 1 and part[3] < part[4]) end
end
split(562, 68.2, 1, 5, 1024, 4)   -- 12 buttons: corners and two repeats
do -- 6 buttons: too short for a whole repeat, so two parts of it in their own size
    local parts = wrap.Split(280, 68.2, 1, 5, 1024)
    assert(#parts == 4 and near(parts[2][1] + parts[2][2], parts[3][1]) and near(parts[2][2], parts[3][2]))
    local corner = parts[1][2] / (parts[1][4] - parts[1][3])
    assert(math.abs(parts[2][2] / (parts[2][4] - parts[2][3]) / corner - 1) < 0.02, "pressed together")
    assert(near(parts[1][4], parts[2][3]) and near(parts[3][4], parts[4][3]) and near(parts[4][1] + parts[4][2], 280 + 68.2))
end
split(45, 68.2, 1, 5, 1024, 2)    -- a standing bar
split(45, 69.4, 0.5, 1, 512, 2)   -- one row
split(147, 69.4, 0.5, 1, 512, 4)  -- three bars

-- Which bars join. Rectangles: left, bottom, right, top.
local function join(expected, ...)
    local outline, set = wrap.Join({...}, 47)
    local n = 0
    for _ in pairs(set) do n = n + 1 end
    assert(n == expected, n)
    return outline
end
local main = {0, 0, 562, 45}
local outline = join(3, main, {0, 102, 562, 147}, {0, 51, 562, 96}) -- in any order
assert(outline[1] == 0 and outline[2] == 0 and outline[3] == 562 and outline[4] == 147)
assert(main[4] == 45) -- input is unchanged
join(1, main, {0, 120, 562, 165})             -- too far away
join(1, main, {0, 51, 327, 81})               -- short pet bar
join(1, main, {900, 0, 945, 562})             -- standing bar at the side of the screen
join(1, main, {564, 0, 609, 562})             -- standing bar that touches the end
join(2, main, {30, 51, 532, 91})              -- slightly smaller bar
join(2, main, {565, 0, 1127, 45})             -- next to each other
join(1, main, {400, 51, 962, 96})             -- shifted
join(2, {0, 0, 45, 562}, {47, 0, 92, 562})    -- two standing bars

-- The frame around real bars.
assert(next(wrap.Stack({})) == nil and not wrap.IsActive()) -- nothing exists yet
local function bar(x, y, level)
    local entry = {bar=new(), container=new()}
    entry.bar.rect, entry.container.level = {x, y, 562, 45}, level
    return entry
end
local one, two, three = bar(100, 20, 6), bar(100, 71, 3), bar(100, 122, 4)
local theme = {textures={barBack="b", barFront="f", barSmoke="s", barCaps="c"}}
local db = {wrap=true, motion=true, endCaps=true}
wrap.Layout(one.bar, one.container, 1)
wrap.Paint(theme, db)
local frame = frames[1]
assert(#frames == 1 and not frame.shown and frame.parent == one.container)

local joined = wrap.Stack({three, two, one})
assert(joined[one.bar] and joined[two.bar] and joined[three.bar] and frame.shown)
assert(frame.level == 3)
assert(frame.strata == "BACKGROUND" and frame.fixed) -- below the buttons, and below an experience bar between them (LOW)
assert(near(frame.points.TOPLEFT[1], 0) and near(frame.points.TOPLEFT[2], 102))
assert(near(frame.points.BOTTOMRIGHT[1], 0) and near(frame.points.BOTTOMRIGHT[2], 0))
local function shown(path)
    local list = {}
    for _, t in ipairs(frame.textures) do if t.path == path and t.shown then list[#list+1] = t end end
    return list
end
assert(#shown("b") == 16 and #shown("f") == 16 and #shown("c") == 2)
local caps = shown("c")
local tall = caps[1].h
assert(near(tall / caps[1].w, 1) and near(caps[1].points.TOPLEFT[1], -tall * 236 / 256)) -- however large, attached to the bar
assert(near(caps[1].points.TOPLEFT[1] + caps[2].points.TOPLEFT[1] + caps[1].w, 562)) -- mirrored

-- Smoke moves, stays inside its row of the texture and fades out at the ends of each strip.
local smoke = shown("s")
assert(#smoke >= 20 and frame.scripts.OnUpdate)
local before = {}
for i, t in ipairs(smoke) do
    assert(t.wrapMode == "REPEAT" and #t.coords == 8)
    before[i] = t.coords[1]
end
for step = 1, 200 do
    frame.scripts.OnUpdate(frame, 0.13)
    for _, t in ipairs(smoke) do
        local low, high = math.huge, -math.huge
        for i = 2, 8, 2 do low, high = math.min(low, t.coords[i]), math.max(high, t.coords[i]) end
        assert(low >= 0 and high <= 1 and (high <= 0.5 or low >= 0.5), low .. " " .. high)
    end
end
for i, t in ipairs(smoke) do assert(math.abs(t.coords[1] - before[i]) < .1, "it stays where it is") end
-- The light behind the bars beats, the designs with it, and the body stays as it is. Without movement: all of it steady.
do
    local lit = {}
    for _, t in ipairs(frame.textures) do if t.shown and t.path and t.path:find("BarGlow") then lit[#lit+1] = t end end
    assert(#lit * 2 == #smoke and lit[1].wrapMode == "REPEAT")
    local bare = ns.Smoke.New(new(), true)
    bare:SetTexture("s") bare:SetGlow(.3, .4, .5) bare:Place(562, 147, 1)
    local function peak(layer, light)
        local v = 0
        for _, p in ipairs(bare.pieces) do
            if p.used and p.texture.layer == layer and (p.style.light or false) == light then v = math.max(v, p.texture.fade[2], p.texture.fade[3]) end
        end
        return v
    end
    for _, pulse in ipairs({"breath", "heart", "flicker", "storm"}) do
        bare:SetStyle({smoke=1, speed=1, sway=1, pulse=pulse, beat=4})
        local low, high, least, most, body = 9, 0, 9, 0, nil
        for i = 0, 400 do
            bare:Draw(i / 20)
            local a, b, c = peak("BACKGROUND", true), peak("ARTWORK", false), peak("BACKGROUND", false)
            low, high, least, most = math.min(low, a), math.max(high, a), math.min(least, b), math.max(most, b)
            assert(not body or near(body, c)) body = c
        end
        assert(high <= ns.Smoke.OPACITY and high > low * 1.6 and most > least * 1.15 and least > 0, pulse)
    end
    assert(bare.pieces[#bare.pieces].texture.tone == .3)
    bare.still = true
    bare:Draw(1) local one = peak("BACKGROUND", true) bare:Draw(2.7) assert(near(one, peak("BACKGROUND", true)) and one > .4)
    bare:SetGlow(.4, 0, 0) bare:Draw(1) one = peak("BACKGROUND", true)
    bare:SetGlow(1, .95, .8) bare:Draw(1) assert(near(peak("BACKGROUND", true), one * .8), "bright colors shine less")
    bare:SetVeil(0) assert(peak("BACKGROUND", true) == 0) bare:SetVeil(1)
end
-- At most 30 pictures per second, whatever the frame rate, and no garbage.
do
	local old, drawn = ns.Smoke.Draw, 0
	ns.Smoke.Draw = function(...) drawn = drawn + 1; return old(...) end
	for _ = 1, 200 do frame.scripts.OnUpdate(frame, 1 / 200) end
	ns.Smoke.Draw = old
	assert(drawn >= 28 and drawn <= 31, "smoke is drawn " .. drawn .. " times a second")
	local texture = { SetTexCoord = function() end, SetGradient = function() end }
	local piece = { texture = texture, used = true, number = 1, from = 0, to = 1, level = 1, first = {}, last = {},
		style = { sway = 1, swayTime = 1, billow = 1, billowTime = 1, row = 1 }, edge = { order = { 1, 2, 3, 4 } } }
	local bare = setmetatable({ pieces = { piece, piece, piece } }, ns.Smoke)
	bare:Draw(0)
	collectgarbage() collectgarbage("stop")
	local kb = collectgarbage("count")
	for i = 1, 1000 do bare:Draw(i) end
	kb = collectgarbage("count") - kb
	collectgarbage("restart")
	assert(kb < 1, "smoke makes garbage: " .. kb .. " KB")
end

-- The air behind the bars: two layers of smoke and the weather, one layer on a slow computer, nothing without its option.
do
    local read, frames = GetFramerate, 60
    ns.Readable = function() return true end
    GetFramerate = function() return frames end
    local look = { air = "Smoke", weather = "Embers", color = {1, .5, .2}, {.1, .1, .1}, {.2, .2, .2}, {.3, .3, .3} }
    ns.Homeward = { LookOf = function() return look end, WEATHER = { Embers = { file = "AirEmbers.blp" } } }
    local themes = ns.Themes
    ns.Themes = { GetActive = function() return theme, "MAGE", "FIRE" end }
    local air = ns.BarAir.New(new())
    air:Draw(1) -- before it has a place or a look
    air:Paint(theme, true, true) air:Place(562, 147, 1)
    local first, second, weather = air.smoke[1], air.smoke[2], air.weather
    local function seen() return (first.shown and 1 or 0) + (second.shown and 1 or 0) + (weather.shown and 1 or 0) end
    assert(seen() == 3 and first.mask == air.mask and weather.wrapMode == "REPEAT" and near(first.w, 562 + 184))
    air:Draw(10) local x = first.coords[1]
    air:Draw(11) assert(first.coords[1] ~= x and math.abs(first.coords[1] - x) < .02, "it drifts slowly")
    frames = 25 air:Draw(20) assert(seen() == 1 and air.lean)
    frames = 45 air:Draw(30) assert(seen() == 1) -- not back and forth
    frames = 70 air:Draw(40) assert(seen() == 3)
    air:SetCalm(.4) local calm = first.alpha air:SetCalm(1) assert(near(calm, first.alpha * .4))
    air:SetVeil(0) assert(first.alpha == 0) air:SetVeil(1)
    air:Paint(theme, true, false) frames = 200 air:Draw(50) assert(seen() == 1, "without full detail it stays light")
    air:Paint(theme, false, true) assert(seen() == 0)
    look = nil air:Paint(theme, true, true) assert(seen() == 0)
    ns.Homeward, ns.Themes, GetFramerate = nil, themes, read
end

-- In a fight: darker art, fainter smoke, also after a new layout. Then all of it comes back.
do
    local full = 0
    for _, t in ipairs(smoke) do full = math.max(full, t.fade[2], t.fade[3]) end
    wrap.SetCalm(.5, .4)
    wrap.Stack({one, two, three})
    wrap.Paint(theme, db)
    for _, path in ipairs({"b", "f", "c"}) do for _, t in ipairs(shown(path)) do assert(t.light == .5) end end
    for _, t in ipairs(shown("s")) do assert(math.max(t.fade[2], t.fade[3]) <= full * .4 + .001) end
    wrap.SetCalm(1, 1)
    local again = 0
    for _, t in ipairs(shown("s")) do again = math.max(again, t.fade[2], t.fade[3]) end
    assert(near(again, full) and shown("b")[1].light == 1)
end

-- Bars come and go, also in combat.
joined = wrap.Stack({one})
assert(joined[one.bar] and not joined[two.bar] and frame.level == 6 and near(frame.points.TOPLEFT[2], 0))
assert(#shown("b") == 8 and shown("c")[1].h < tall)
local used = #frame.textures
wrap.Stack({one, two, three})
assert(#frame.textures == used) -- reused
one.bar.rect = {c.secret, c.secret, c.secret, c.secret} -- unreadable: keeps the last layout
joined = wrap.Stack({one, two, three})
assert(joined[three.bar] and frame.shown)
one.bar.rect = {100, 20, 562, 45}
two.bar.rect = {} -- no position yet
joined = wrap.Stack({one, two})
assert(joined[one.bar] and not joined[two.bar])
two.bar.rect = {100, 71, 562, 45}
joined = wrap.Stack({two, three}) -- hidden main bar
assert(next(joined) == nil and not frame.shown and not frame.scripts.OnUpdate)

-- Screen scale: bars compare in screen units, the art is placed in its own.
for _, entry in ipairs({one, two, three}) do entry.bar.scale = 0.5 end
frame.scale = 0.5
wrap.Stack({one, two, three})
assert(near(frame.points.TOPLEFT[2], 102))

-- Without the ground: the rim stays, the space behind the buttons is open.
db.hideGround = true
wrap.Paint(theme, db)
wrap.Stack({one, two, three})
local width, height = 562, 147
for _, path in ipairs({"b", "f"}) do
    assert(#shown(path) == 20) -- 6 x 6 pieces without the 4 x 4 in the middle
    for _, t in ipairs(shown(path)) do
        local x, y = t.points.TOPLEFT[1], -t.points.TOPLEFT[2]
        assert(x + t.w <= 4.6 or x >= width - 4.6 or y + t.h <= 4.6 or y >= height - 4.6)
    end
end
db.hideGround = false
wrap.Paint(theme, db)
wrap.Stack({one, two, three})
assert(#shown("b") == 16)

-- Blizzard's own layout, measured on the screen: two bars, a third one beside them, menu and bags.
local function fill(expected, right, left, outline, ...)
    local wide, found = wrap.Extend(outline, {...}, 47)
    local n = 0
    for _ in pairs(found) do n = n + 1 end
    assert(n == expected, n)
    assert(near(wide[3], right) and near(wide[1], left) and wide[2] == outline[2] and wide[4] == outline[4])
end
local block = {0, 0, 578, 108}
local beside, menu, bags = {603, 69, 1163, 108}, {566, 3, 856, 35}, {870, 0, 1184, 39}
fill(3, 1184, 0, block, beside, menu, bags)
fill(3, 1184, 0, block, bags, menu, beside, {1500, 0, 1545, 562}) -- in any order, without a side bar
fill(0, 578, 0, block, menu, bags)                  -- only one row: it would leave a hole
fill(0, 578, 0, block, {603, 69, 1163, 108})        -- too far away and too low
fill(2, 1184, 0, {0, 0, 578, 39}, menu, bags)       -- a single main bar
fill(2, 578, -606, block, {-606, 0, -10, 50}, {-606, 60, -10, 108}) -- on the left
do
    local menuFrame, bagsFrame, calls, asked = new(), new(), 0, 0
    local changed = function() calls = calls + 1 end
    wrap.OnNeighbor = function() asked = asked + 1 end
    local third = bar(675, 71, 2)
    menuFrame.rect, bagsFrame.rect = {665, 22, 270, 40}, {940, 20, 300, 45}
    wrap.SetNeighbor(menuFrame, true, changed)
    wrap.SetNeighbor(bagsFrame, true, changed)
    wrap.SetNeighbor(bagsFrame, true, changed)
    assert(asked == 2)
    for _, frame in ipairs({menuFrame, bagsFrame}) do frame.scale = 0.5 end
    third.bar.scale = 0.5
    joined = wrap.Stack({one, two, third})
    assert(joined[third.bar] and wrap.Embraces(menuFrame) and wrap.Embraces(bagsFrame) and calls == 2)
    assert(near(frame.points.BOTTOMRIGHT[1], 578) and frame.level == 2)
    wrap.Stack({one, two, third})
    assert(calls == 2) -- nothing new
    bagsFrame.shown = false
    joined = wrap.Stack({one, two, third})
    assert(joined[third.bar] and not wrap.Embraces(bagsFrame))
    wrap.Stack({}) -- art is off: menu and bags get their own frames back
    assert(not wrap.Embraces(menuFrame) and calls == 4)
    wrap.SetNeighbor(menuFrame, false, changed)
    wrap.SetNeighbor(bagsFrame, false, changed)
    wrap.OnNeighbor = nil
    wrap.Stack({one, two, three})
end

-- Options.
db.motion, db.endCaps = false, false
wrap.Paint(theme, db)
assert(frame.shown and not frame.scripts.OnUpdate and #shown("c") == 0 and #shown("s") >= 20)
db.endCaps = true
one.bar.rect = {100, 20, 45, 562}
wrap.Stack({one})
assert(#shown("c") == 0) -- standing bar
db.wrap = false
wrap.Paint(theme, db)
assert(not wrap.IsActive() and not frame.shown and next(wrap.Stack({one})) == nil)
db.wrap = true
wrap.Paint({textures={barBack="b"}}, db) -- a theme without all four textures
assert(not wrap.IsActive())
CreateFrame, CreateColor = originalFrame, originalColor
