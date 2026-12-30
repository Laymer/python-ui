-- The player's cast bar, the main menu wheel of the controller interface and the text on the buttons.
local c = ...
local object, frames = {}, {}
object.__index = object
local function new(parent, kind)
    return setmetatable({parent=parent, kind=kind, shown=true, level=parent and parent.level + 1 or 3, w=208, h=11, alpha=1, color={1, 1, 1, 1}, grey=false,
        points={}, scripts={}, textures={}, font={"font", 12, ""}, shadow={0, 0}, shade={0, 0, 0, 0}, coords={0, 1, 0, 1}, blend="BLEND"}, object)
end
for name in ([[EnableMouse SetLooping SetSmoothing SetFromAlpha SetToAlpha SetDuration SetOrigin SetDegrees SetTextureSliceMargins
    SetTextureSliceMode SetGradient SetScale RemoveMaskTexture AddMaskTexture]]):gmatch("%S+") do object[name] = function() end end
function object:CreateTexture(_, layer, _, sub) local t = new(self); t.layer, t.sub = layer, sub; self.textures[#self.textures+1] = t; return t end
function object:CreateAnimationGroup() return new(self) end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:IsShown() return self.shown end
function object:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function object:GetParent() return self.parent end
function object:SetFrameStrata(v) self.strata = v end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetFrameLevel() return self.level end
function object:GetSize() return self.w, self.h end
function object:GetWidth() return self.w end
function object:SetWidth(v) self.w = v end
function object:SetHeight(v) self.h = v end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:SetAlpha(v) self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:SetTexture(v) self.path = v end
function object:GetTexture() return self.path end
function object:GetAtlas() return self.atlas end
function object:SetColorTexture(...) self.color = {...} end
function object:SetTexCoord(...) self.coords = {...} end
function object:GetTexCoord() return unpack(self.coords) end
function object:SetBlendMode(v) self.blend = v end
function object:GetBlendMode() return self.blend end
function object:SetVertexColor(r, g, b, a) self.color = {r, g, b, a} end
function object:GetVertexColor() return unpack(self.color, 1, 4) end
function object:SetDesaturated(v) assert(type(v) == "boolean"); self.grey = v end
function object:IsDesaturated() return self.grey end
function object:SetFont(...) self.font = {...} end
function object:GetFont() return unpack(self.font) end
function object:SetShadowOffset(...) self.shadow = {...} end
function object:GetShadowOffset() return unpack(self.shadow) end
function object:SetShadowColor(...) self.shade = {...} end
function object:GetShadowColor() return unpack(self.shade) end
function object:GetText() return self.text end function object:SetText(v) self.text = v end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:ClearAllPoints() self.points = {} end
function object:SetAllPoints(to) self.points = {{"ALL", to}} end
function object:SetPoint(...) self.points[#self.points+1] = {...} end
function object:GetNumPoints() return #self.points end
function object:GetPoint(i) return unpack(self.points[i], 1, 5) end
function object:GetStatusBarTexture() return self.fill end
function object:SetStatusBarTexture(v) local file = v:find("\\", 1, true); self.fill.path, self.fill.atlas = file and v or nil, not file and v or nil end
function object:SetStatusBarColor(...) self.fill.color = {...} end
function object:GetNormalTexture() return self.normal end
object.GetHighlightTexture, object.GetPushedTexture = object.GetNormalTexture, object.GetNormalTexture

local names = {"CreateFrame", "CreateColor", "hooksecurefunc", "Enum", "InCombatLockdown", "PlayerCastingBarFrame", "OverlayPlayerCastingBarFrame", "GamepadRadial", "TargetFrame", "FocusFrame"}
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
CreateColor = function(...) return {...} end
CreateFrame = function(_, _, parent) local f = new(parent, "frame"); frames[#frames+1] = f; return f end
hooksecurefunc = function(target, method, hook)
    local original = assert(target[method])
    target[method] = function(...) original(...); hook(...) end
end
Enum, InCombatLockdown = {UITextureSliceMode={Stretched=0}}, function() return false end
local parts, ns = {}, {Components={}}
function ns.Components:Register(part) parts[part.id] = part end
function ns:RunOutOfCombat(_, fn) fn() end
for _, file in ipairs({"Util", "Smoke", "Outline", "Aura", "Depth", "Buttons", "BarWrap", "CastBar", "TargetCast", "Wheel"}) do
    assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns)
end
local theme = {colors={glow={.9, .1, .2, 1}, primary={.2, .2, .2, 1}, text={.8, .7, .6, 1}, accent={.5, .5, .1, 1}}, textures={}}
for _, key in ipairs({"frameBorder", "barSmoke", "barPlate", "minimapFlanks", "minimapSmoke", "minimapRing", "minimapOrnament", "minimapCrown",
    "buttonBorder", "buttonHover", "buttonPressed", "buttonBackdrop"}) do theme.textures[key] = key end
local function start(part)
    local db = {}
    for key, value in pairs(part.defaults) do db[key] = value end
    for _, option in ipairs(part.options) do assert(db[option.key] ~= nil, option.key .. " has no default") end
    part:OnInitialize(db)
    part:SetScale(1)
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    return db
end
local function find(root, path)
    for _, f in ipairs(frames) do
        local parent = f
        while parent and parent ~= root do parent = parent.parent end
        if parent then for _, t in ipairs(f.textures) do if t.path == path then return t, f end end end
    end
end
local function visible(t) return t and t:IsVisible() or false end

-- Cast bar. Without the frames nothing happens.
PlayerCastingBarFrame, OverlayPlayerCastingBarFrame, GamepadRadial = nil, nil, nil
local db = start(parts.castBar)
assert(#frames == 0)
local function castbar()
    local bar = new()
    bar.fill = new(bar)
    for _, key in ipairs({"Border", "TextBorder", "Flash", "CastTimeText"}) do bar[key] = new(bar) end
    bar.CastTimeText.points = {{"LEFT", bar, "RIGHT", 10, 0}}
    function bar:SetLook(look) self.look = look end
    function bar:UpdateBarFillTexture() self:SetStatusBarTexture("game") self.fill.color = {1, 1, 1} end
    return bar
end
local bar, over = castbar(), castbar()
PlayerCastingBarFrame, OverlayPlayerCastingBarFrame = bar, over
over.look = "OVERLAY"
parts.castBar:ApplyTheme(theme)
local border, holder = find(bar, "frameBorder")
local frame = holder.parent
assert(visible(border) and frame.parent == bar and frame.level < bar.level, "the art covers the bar")
assert(bar.Border.alpha == 0 and bar.TextBorder.alpha == 0)
local function bottom(b) local _, h = find(b, "frameBorder"); return h.parent.points[2][5] end
assert(bottom(bar) == -15 and bottom(over) == -3, "room for the name only where it is")
assert(bar.fill.grey and bar.fill.color[1] == .9 and bar.Flash.color[1] == .9)
local emblem = find(bar, "minimapFlanks")
assert(visible(emblem) and bar.CastTimeText.points[1][4] == 39)

-- Attached to the player frame: the name lies on the bar, and the icon needs the place of the emblem.
bar:SetLook("UNITFRAME")
assert(bottom(bar) == -3 and not visible(emblem) and bar.CastTimeText.points[1][4] == 10)
bar:SetLook("CLASSIC")
assert(bottom(bar) == -15 and visible(emblem))
-- Every new cast is colored again. Interrupted casts and secret kinds keep Blizzard's color.
bar.barType = "interrupted"
bar:UpdateBarFillTexture()
assert(not bar.fill.grey and bar.fill.color[2] == 1)
bar.barType = "channel"
bar:UpdateBarFillTexture()
assert(bar.fill.grey and bar.fill.color[2] == .1)
bar.barType = c.secret
bar:UpdateBarFillTexture()
assert(not bar.fill.grey and bar.fill.color[2] == 1)
bar.barType = "standard"
bar:UpdateBarFillTexture()

-- The material of the specialization, and the picture of the game again without it
parts.castBar:ApplyTheme(theme, "MAGE", "FIRE")
local path = "Interface\\AddOns\\PythonUI\\Media\\Resources\\Cast_MAGE_FIRE.tga"
assert(bar.fill.path == path and not bar.fill.grey and bar.fill.color[2] == 1)
bar:UpdateBarFillTexture() assert(bar.fill.path == path)
bar.barType = "interrupted"
bar:UpdateBarFillTexture() assert(bar.fill.atlas == "game" and not bar.fill.path)
bar.barType = "standard"
bar:UpdateBarFillTexture() assert(bar.fill.path == path)
db.fill = false parts.castBar:ApplyTheme(theme, "MAGE", "FIRE") assert(bar.fill.atlas == "game" and not bar.fill.path)
db.fill = true parts.castBar:ApplyTheme(theme, "MAGE", "FIRE") assert(bar.fill.path == path)
parts.castBar:SetEnabled(false) assert(bar.fill.atlas == "game" and bar.fill.color[1] == 1)
parts.castBar:SetEnabled(true)
parts.castBar:ApplyTheme(theme, "MAGE", "DEFAULT")
bar:UpdateBarFillTexture() assert(bar.fill.atlas == "game" and bar.fill.grey and bar.fill.color[2] == .1)

local count = #frames
db.emblems, db.smoke, db.fill = false, false, false
parts.castBar:ApplyTheme(theme)
bar:UpdateBarFillTexture()
assert(not visible(emblem) and not bar.fill.grey and bar.Flash.color[1] == 1 and not visible((find(bar, "barSmoke"))))
db.emblems, db.smoke, db.fill = true, true, true
parts.castBar:SetScale(1.5)
assert(emblem.w == 60 and bar.CastTimeText.points[1][4] == 49 and #frames == count, "a second pass creates nothing")
parts.castBar:SetEnabled(false)
assert(not visible(border) and bar.Border.alpha == 1 and bar.TextBorder.alpha == 1 and not bar.fill.grey)
assert(bar.Flash.color[1] == 1 and not bar.Flash.grey and bar.CastTimeText.points[1][4] == 10)
bar:SetLook("CLASSIC")
bar:UpdateBarFillTexture()
assert(bar.CastTimeText.points[1][4] == 10 and not bar.fill.grey, "hooks must rest while it is off")
parts.castBar:SetEnabled(true)
assert(visible(border))
parts.castBar:ApplyTheme({colors={}, textures={}})
assert(not visible(border) and bar.Border.alpha == 1)

-- The cast bars of the target and the focus: the art of whoever is in the frame.
local watching, seen, asked = {}, {}, nil
ns.Inspect = {Watch=function(_, fn) watching[#watching+1] = fn end}
function ns:Try(_, fn, ...) return fn(...) end
ns.UnitTheme = function(unit, options) asked = options; return seen[unit] end
TargetFrame, FocusFrame = nil, nil
count = #frames
db = start(parts.targetCast)
assert(#frames == count, "nothing to dress")
local function host()
    local h = new()
    h.spellbar = castbar()
    h.spellbar.w, h.spellbar.h = c.secret, c.secret -- the game hides the size
    function h:CheckClassification() end
    function h:CheckFaction() end
    return h
end
TargetFrame, FocusFrame = host(), host()
parts.targetCast:ApplyTheme(theme)
local cast, second = TargetFrame.spellbar, FocusFrame.spellbar
border, holder = find(cast, "frameBorder")
assert(not visible(border) and cast.Border.alpha == 1, "nobody is there")
seen.target = theme
TargetFrame:CheckClassification()
border, holder = find(cast, "frameBorder")
frame = holder.parent
assert(visible(border) and frame.level < cast.level and cast.Border.alpha == 0 and cast.TextBorder.alpha == 0 and second.Border.alpha == 1)
assert(frame.w == 156 and frame.h == 28 and #frame.points == 1 and visible((find(cast, "barSmoke"))))
assert(asked.monsters and asked.wait and not cast.fill.grey, "the fill stays as the game draws it")
emblem = find(cast, "minimapFlanks")
assert(visible(emblem) and emblem.points[1][3] == "RIGHT")
-- Another player: other pictures, no new frames. Nobody, or a specialization that is not known yet: the plain bar.
count = #frames
local dress = {colors=theme.colors, textures=setmetatable({frameBorder="other"}, {__index=theme.textures})}
seen.target = dress
TargetFrame:CheckFaction()
assert(visible((find(cast, "other"))) and not find(cast, "frameBorder") and #frames == count and cast.Border.alpha == 0)
seen.target = nil
watching[1]()
assert(not visible((find(cast, "other"))) and cast.Border.alpha == 1 and cast.TextBorder.alpha == 1)
seen.target, seen.focus = theme, dress
for _, fn in ipairs(watching) do fn() end
assert(visible((find(cast, "frameBorder"))) and visible((find(second, "other"))))
-- A class that the game hides is drawn anew for every enemy, and nothing of it stays.
do
    local old, hidden, drawn = ns.UnitTheme, nil, 0
    ns.UnitTheme = function() return theme, hidden end
    ns.HiddenArt = function(texture, class, file, wrap) assert(class == c.secret and (wrap == "REPEAT") == (file == "BarSmoke")); texture:SetTexture("hidden") drawn = drawn + 1 end
    hidden = c.secret TargetFrame:CheckFaction() local first = drawn
    assert(first >= 8 and find(cast, "hidden") and not find(cast, "frameBorder") and cast.Border.alpha == 0)
    TargetFrame:CheckFaction() assert(drawn == 2 * first)
    hidden = nil TargetFrame:CheckFaction() assert(drawn == 2 * first and not find(cast, "hidden") and visible((find(cast, "frameBorder"))))
    ns.UnitTheme = old
end
-- Settings
db.focus, db.emblem, db.smoke, db.monsters = false, false, false, false
parts.targetCast:ApplyTheme(theme)
assert(not visible((find(second, "other"))) and second.Border.alpha == 1 and not visible(emblem) and not visible((find(cast, "barSmoke"))) and not asked.monsters)
db.focus, db.emblem, db.smoke = true, true, true
parts.targetCast:SetScale(1.5)
assert(frame.w > 156 and emblem.w == 48 and visible((find(second, "other"))) and #frames == count)
parts.targetCast:SetEnabled(false)
TargetFrame:CheckClassification()
assert(not visible((find(cast, "frameBorder"))) and cast.Border.alpha == 1 and second.Border.alpha == 1 and cast.level == TargetFrame.level - 1, "hooks rest while it is off")
parts.targetCast:SetEnabled(true)
assert(visible((find(cast, "frameBorder"))) and cast.Border.alpha == 0 and cast.level > TargetFrame.level)

-- The wheel.
db = start(parts.wheel)
local wheel = new()
wheel.shown = false
for _, key in ipairs({"Background", "HeaderText", "SegmentHighlight"}) do wheel[key] = new(wheel) end
local usable = {true, false}
wheel.currentIndex, wheel.SegmentList = 0, {}
for i = 1, 2 do wheel.SegmentList[i] = {IsEnabled=function() return usable[i] end} end
function wheel:BeginSelection(i) self.currentIndex = i; self.SegmentHighlight:SetDesaturated(not usable[i]) end
GamepadRadial = wheel
parts.wheel:ApplyTheme(theme)
local ring, art = find(wheel, "minimapRing")
assert(ring and art.parent == wheel and art.shown and not visible(ring) and art.level < wheel.level)
wheel.shown = true
assert(visible(ring) and ring.w * 368 / 512 < 466, "the ring starts below the slices")
assert(visible((find(wheel, "minimapCrown"))) and visible((find(wheel, "barPlate"))) and wheel.HeaderText.color[1] == .8)
wheel:BeginSelection(1)
assert(wheel.SegmentHighlight.grey and wheel.SegmentHighlight.color[1] == .9)
wheel:BeginSelection(2)
assert(wheel.SegmentHighlight.grey and wheel.SegmentHighlight.color[1] == 1, "a choice that is not available stays gray")
wheel:BeginSelection(1)
count = #frames
db.crown, db.emblems, db.smoke, db.highlight, db.motion = false, false, false, false, false
parts.wheel:ApplyTheme(theme)
assert(#frames == count and not visible((find(wheel, "minimapCrown"))) and not visible((find(wheel, "minimapFlanks"))) and not visible((find(wheel, "minimapSmoke"))))
assert(wheel.SegmentHighlight.color[1] == 1 and not wheel.SegmentHighlight.grey)
db.highlight = true
parts.wheel:SetEnabled(false)
wheel:BeginSelection(1)
assert(not visible(ring) and wheel.HeaderText.color[1] == 1 and wheel.SegmentHighlight.color[1] == 1 and not wheel.SegmentHighlight.grey)
parts.wheel:SetEnabled(true)
assert(visible(ring))

-- Text on the buttons.
local function button(key, size)
    local b = new()
    b.w, b.h = size, size
    for _, name in ipairs({"icon", "HotKey", "Count", "Name", "CheckedTexture"}) do b[name] = new(b) end
    b.icon.path, b.HotKey.text, b.HotKey.color, b.normal = 5, key, {.6, .6, .6, 1}, nil
    function b:UpdateHotkeys() self.HotKey:SetSize(30, 10); self.HotKey:SetVertexColor(.6, .6, .6) end
    function b:Update() end
    return b
end
local skin, options = ns.ButtonSkin, {clearText=true, macroNames=true}
skin.Configure(theme, options, 1)
local short, long, small = button("1", 45), button("c-1", 45), button("1", 30)
for _, b in ipairs({short, long, small}) do skin.Attach(b) end
assert(short.HotKey.font[2] == 12 and short.HotKey.font[3] == "OUTLINE" and short.HotKey.shade[4] == 1 and short.Count.font[2] == 13)
assert(long.HotKey.font[2] == 10 and small.HotKey.font[2] >= 8 and small.HotKey.font[2] < 12)
assert(short.HotKey.h >= 12 and short.HotKey.color[1] == 1)
short:UpdateHotkeys()
assert(short.HotKey.h >= 12 and short.HotKey.color[1] == 1 and short.HotKey.font[2] == 12)
for size, wanted in pairs({[1.5]=18, [.7]=8, [1]=12}) do -- the player's own size, both ways
    options.textSize = size
    skin.Attach(short)
    assert(short.HotKey.font[2] == wanted and short.HotKey.h == wanted + 2)
end
options.textSize = 1
skin.Attach(short)
short.HotKey:SetVertexColor(1, .1, .1) -- out of range
short:Update()
assert(short.HotKey.color[2] == .1, "a key out of range stays red")
short.HotKey:SetVertexColor(c.secret, c.secret, c.secret)
short:Update()
skin.DetachAll()
assert(short.HotKey.font[2] == 12 and short.HotKey.shade[4] == 0 and long.HotKey.color[1] == .6 and short.Count.font[3] == "")
-- Short names, hidden names and the color of the specialization. Off again, everything is the game's.
KEY_BUTTON4, KEY_SPACE, RANGE_INDICATOR = "Mouse Button 4", "Spacebar", "*"
for key, wanted in pairs({["c-1"]="C1", ["a-c-s-F12"]="ACSF12", ["s-Mouse Button 4"]="SM4", Spacebar="SP", ["c--"]="C-", ["-"]="-", ["*"]="*", ["|Apad|a"]="|Apad|a", ["7"]="7"}) do
    assert(skin.Shorten(key) == wanted, key .. " " .. skin.Shorten(key))
end
options.shortKeys, options.keyColor = true, "theme"
skin.Attach(long)
assert(long.HotKey.text == "C1" and long.HotKey.font[2] == 10)
local r = theme.colors.accent[1]
assert(math.abs(long.HotKey.color[1] - (1 + r) / 2) < .001)
skin.Attach(long) assert(long.HotKey.text == "C1")
long.HotKey:SetVertexColor(1, .1, .1) long:Update() assert(long.HotKey.color[2] == .1, "out of range")
long.HotKey:SetVertexColor(.6, .6, .6) long:Update() assert(math.abs(long.HotKey.color[1] - (1 + r) / 2) < .001)
local other = setmetatable({colors=setmetatable({accent={0, 0, 1, 1}}, {__index=theme.colors})}, {__index=theme})
skin.Configure(other, options, 1) skin.ThemeAll()
assert(long.HotKey.color[1] == .5 and long.HotKey.color[3] == 1, "a new specialization changes the color")
skin.Configure(theme, options, 1)
long.HotKey.text = "s-2" long:UpdateHotkeys() assert(long.HotKey.text == "S2") -- the player binds another key
options.hideKeys = true skin.Attach(long) assert(long.HotKey.alpha == 0)
skin.DetachAll()
assert(long.HotKey.text == "s-2" and long.HotKey.alpha ~= 0 and long.HotKey.color[1] == .6 and long.HotKey.color[3] == .6)
long.HotKey.text = "c-1"
options.shortKeys, options.keyColor, options.hideKeys = false, "white", false
KEY_BUTTON4, KEY_SPACE, RANGE_INDICATOR = nil, nil, nil
options.clearText = false
skin.Attach(long)
assert(long.HotKey.font[2] == 12 and long.HotKey.font[3] == "" and long.HotKey.color[1] == .6)
for _, name in ipairs(names) do _G[name] = kept[name] end
