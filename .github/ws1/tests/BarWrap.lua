-- Geometry and option handling of the wraparound bar art, with its own small frame stub.
local c = ...
local function near(a, b) return math.abs(a - b) < 0.01 end

local object = {}
object.__index = object
local function new(parent)
    return setmetatable({parent=parent, level=parent and parent.level or 1, scripts={}, textures={}}, object)
end
for method in ("EnableMouse ClearAllPoints SetAllPoints SetLooping SetFromAlpha SetToAlpha SetDuration SetSmoothing SetOffset"):gmatch("%S+") do
    object[method] = function() end
end
function object:CreateTexture() local t = new(self); self.textures[#self.textures+1] = t; return t end
function object:CreateAnimationGroup() local g = new(); g.playing = false; return g end
function object:CreateAnimation() return new() end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:SetAlpha(v) self.alpha = v end
function object:SetFrameLevel(v) self.level = v end
function object:GetFrameLevel() return self.level end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:GetSize() return self.w or 562, self.h or 45 end
function object:SetSize(w, h) self.w, self.h = w, h end
function object:SetPoint(_, _, _, x, y) self.x, self.y = x, y end
function object:SetTexCoord(a, b, u, v) self.coords = {a, b, u, v} end
function object:SetTexture(path) self.path = path end
function object:SetBlendMode(mode) self.blend = mode end

local frames, original = {}, CreateFrame
CreateFrame = function(_, _, parent) local f = new(parent); frames[#frames+1] = f; return f end
local ns = {}
assert(loadfile("PythonUI/Skins/Util.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/BarWrap.lua"))("PythonUI", ns)
local wrap = ns.BarWrap

-- One axis: pieces join without gaps, and the middle repeats the same part of the texture.
local function check(length, outset, margin, inner, period, size, expected)
    local parts = wrap.Split(length, outset, margin, inner, period, size)
    assert(#parts == expected, #parts)
    for i = 2, #parts do assert(near(parts[i-1][1] + parts[i-1][2], parts[i][1])) end
    for i = 3, #parts - 1 do assert(parts[i][3] == parts[2][3] and parts[i][4] == parts[2][4]) end
    assert(near(parts[1][1], -outset - margin) and near(parts[#parts][1] + parts[#parts][2], length + outset + margin))
    for _, part in ipairs(parts) do assert(part[3] >= 0 and part[4] <= 1 and part[3] < part[4]) end
end
check(564, 0, 68.2, 1, 5, 1024, 4)   -- 12 buttons: corners and two repeats
check(282, 0, 68.2, 1, 5, 1024, 3)   -- 6 buttons
check(45, 0, 68.2, 1, 5, 1024, 2)    -- a standing bar
check(47, 0, 69.4, 0.5, 1, 512, 2)   -- one row
check(188, 0, 69.4, 0.5, 1, 512, 5)  -- four rows
check(564, 5, 68.2, 1, 5, 1024, 4)

wrap.SetShown(true) -- nothing to show yet
assert(not wrap.IsActive())
local bar, container, button = new(), new(), new()
container.level, button.level = 3, 4
local theme = {motion="BLEND", textures={barBack="b", barFront="f", barMotion="m", barCaps="c"}}
local db = {wrap=true, motion=true, endCaps=true}
wrap.Layout(bar, container, button, 1)
wrap.Paint(theme, db)
assert(wrap.IsActive() and #frames == 3)
local by = {}
for _, f in ipairs(frames) do by[f.textures[#f.textures].path] = f; assert(f.shown and f.parent == container) end
assert(by.b.level == 3 and by.f.level > button.level and by.m.level > by.f.level and wrap.TopLevel() == by.m.level)
assert(by.m.textures[1].blend == "BLEND")
local caps = {}
for _, f in ipairs(frames) do for _, t in ipairs(f.textures) do if t.path == "c" then caps[#caps+1] = t end end end
assert(#caps == 2 and caps[1].shown and caps[2].shown)
assert(near(caps[1].x + caps[2].x + caps[1].w, 562)) -- mirrored around the middle of the bar

db.endCaps, db.motion = false, false
wrap.Paint(theme, db)
assert(not caps[1].shown and by.m.shown and by.m.alpha > 0 and by.m.alpha < 1)
db.endCaps = true
by.b.w, by.b.h = 45, 562 -- standing bar: no end pieces
by.b.scripts.OnSizeChanged()
assert(not caps[1].shown)
by.b.w, by.b.h = c.secret, c.secret -- restricted sizes keep the last layout
by.b.scripts.OnSizeChanged()
db.wrap = false
wrap.Paint(theme, db)
assert(not wrap.IsActive() and not by.b.shown and not by.f.shown and not by.m.shown)
db.wrap = true
wrap.Paint({textures={barBack="b"}}, db) -- a theme without all four textures
assert(not wrap.IsActive())
CreateFrame = original
