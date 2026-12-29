-- The controller bars, with a small stand-in for Blizzard's groups and buttons.
local object = {}
object.__index = object
local function new(parent)
    return setmetatable({parent=parent, shown=true, level=parent and parent.level + 1 or 1, w=40, h=40, alpha=1, points={}, scripts={}, hooks={}}, object)
end
for name in ("EnableMouse ClearAllPoints SetPoint SetAllPoints SetColorTexture AddMaskTexture SetBlendMode SetLooping SetSmoothing SetFromAlpha SetToAlpha SetDuration SetGradient"):gmatch("%S+") do
    object[name] = function() end
end
function object:CreateTexture() return new(self) end
function object:CreateAnimationGroup() return new(self) end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:IsShown() return self.shown end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetFrameLevel() return self.level end
function object:SetFrameStrata(v) self.strata = v end
function object:SetFixedFrameStrata(v) self.fixed = v end
function object:GetSize() return self.w, self.h end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:SetAlpha(v) self.alpha = v end
function object:SetTexture(v) self.path = v end
function object:GetTexture() return self.path end
function object:SetAtlas(v) self.atlas, self.path = v, nil end
function object:GetAtlas() return not self.path and self.atlas or nil end
function object:SetTexCoord(...) self.coords = {...} end
function object:SetDesaturated(v) self.grey = v end
function object:SetVertexColor(...) self.color = {...} end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:HookScript(name, fn) self.hooks[name] = fn end
function object:GetNormalTexture() return self.NormalTexture end

local kept = {}
for _, name in ipairs({"CreateFrame", "hooksecurefunc", "InputUtil", "ActionButtonSpellAlertManager", "GamepadMainActionBarFrame"}) do kept[name] = _G[name] end
CreateFrame = function(_, _, parent) return new(parent) end
hooksecurefunc = function(target, method, hook)
    local original = target[method]
    assert(original, method .. " does not exist")
    target[method] = function(...) original(...); hook(...) end
end
local controller, procs, SECRET = false, {}, {}
InputUtil = {IsGamepadUIEnabled=function() return controller end}
ActionButtonSpellAlertManager = {SpellAlertType={Default=1}, ShowAlert=function(_, b) procs[b] = 1 end, HideAlert=function(_, b) procs[b] = nil end,
    HasAlert=function(_, b) return procs[b] ~= nil, procs[b] end}

local PARTS = {"icon", "NormalTexture", "HighlightTexture", "PushedTexture", "CheckedTexture", "SquareMask", "CircleMask", "SpecialActionIcon", "SpellActivationAlert"}
local function group()
    local bar = new()
    bar.level, bar.w, bar.h, bar.actionButtons, bar.BackgroundFocus = 4, 208, 68, {}, new(bar)
    for i = 1, 8 do
        local b = new(bar)
        for _, key in ipairs(PARTS) do b[key] = new(b) end
        b.icon.path = 5
        b.SpecialActionIcon.shown = false
        for _, method in ipairs({"SetShapeToSquare", "SetShapeToCircle", "Update", "UpdateState", "RefreshRange"}) do b[method] = function() end end
        bar.actionButtons[i] = b
    end
    return bar
end
local bottom, main = group(), new()
main.PageUnit = {actionBars={bottomBar=bottom, topBar=group(), odd={}}}

local created = {}
local ns = {Aura={MEDIA="", Pulse=function(r) return new(r) end, SetPulse=function() end, Play=function(g, on) g.playing = on end},
    ButtonSkin={RANGE={.6, .06, .06, .3}, HasDefaultAlert=function(b) return ActionButtonSpellAlertManager:HasAlert(b) end},
    Skin={NewLedger=function() return {RestoreAll=function() end} end, GROUND="BACKGROUND", IsSecret=function(v) return v == SECRET end, Texture=function(t, k) return t.textures[k] end, Color=function() return .5, .2, .1 end,
        ToGround=function(f) f:SetFrameStrata("BACKGROUND"); f:SetFixedFrameStrata(true) end}}
function ns.Aura.New(parent)
    local aura = {frame=new(parent), Paint=function(self, _, o) self.motion = o.motion end, SetShown=function(self, v) self.shown = v and true or false end,
        SetCalm=function(self, light, smoke) self.light, self.haze = light, smoke end}
    created[#created + 1] = aura
    return aura
end
assert(loadfile("PythonUI/Skins/Depth.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/Gamepad.lua"))("PythonUI", ns)
local skin = ns.GamepadSkin
local theme = {textures={padWrap="wrap", padButton="round", buttonBorder="square", buttonGlow="glow"}}
local db = {wrap=true, sideArt=true, motion=true, depth=true, glow=true, rangeTint=true, hideGround=false}

-- Without the frames or without a controller, nothing happens.
GamepadMainActionBarFrame = nil
skin.Layout(theme, db, function() end)
GamepadMainActionBarFrame = main
local asked = 0
skin.Layout(theme, db, function() asked = asked + 1 end)
assert(#created == 0 and main.hooks.OnShow, "art without a controller")
main.hooks.OnShow(main)
assert(asked == 1)

controller = true
local textures, createTexture = {}, object.CreateTexture
function object:CreateTexture(name, layer, x, sub) local t = createTexture(self); t.layer, t.sub = layer, sub; textures[#textures + 1] = t; return t end
skin.Layout(theme, db, function() end)
assert(#created == 2, "one art for each group")
local function find(parent, layer, sub)
    for _, t in ipairs(textures) do if t.parent == parent and t.layer == layer and t.sub == sub then return t end end
end
local square, round = bottom.actionButtons[4], bottom.actionButtons[5]
local border = function(b) return find(b, "OVERLAY", -1) end
assert(border(square).path == "square" and border(square).coords[2] == 1)
assert(border(round).path == "round" and border(round).coords[2] == .5)
assert(square.NormalTexture.alpha == 0 and square.HighlightTexture.grey)

-- Mouseover: only the frame lights up, also after Blizzard chose its own art again.
theme.textures.buttonHover = "hover"
square.HighlightTexture.atlas, round.HighlightTexture.atlas = "blizzard square", "blizzard round"
skin.Layout(theme, db, function() end)
assert(square.HighlightTexture.path == "hover" and not square.HighlightTexture.grey)
assert(round.HighlightTexture.path == "round" and round.HighlightTexture.coords[2] == .5 and round.HighlightTexture.grey)
square.HighlightTexture:SetAtlas("blizzard new")
square:SetShapeToSquare()
assert(square.HighlightTexture.path == "hover")

-- Shadow and rim: below the button, in its shape, quiet on an empty one, and optional. No tinted light: it
-- would color the gaps between the buttons.
local rim = function(b) return find(b, "OVERLAY", 0) end
local function shade(b)
    local found
    for _, t in ipairs(textures) do
        if t.parent.parent == b and t.path == "ButtonDepth.tga" then assert(not found); found = t end
    end
    return found
end
for _, b in ipairs({square, round}) do
    local shadow = shade(b)
    assert(shadow.layer == "BACKGROUND" and shadow.parent.level == b.level - 1 and shadow.parent.shown)
    assert(shadow.color[1] == 0 and shadow.color[2] == 0 and shadow.color[3] == 0)
    assert(shadow.coords[1] == (b == round and .5 or 0) and rim(b).shown and rim(b).alpha < .5)
end
assert(rim(round).path == "round" and rim(round).coords[2] == .5)
db.depth = false
skin.Layout(theme, db, function() end)
assert(not rim(square).shown and not shade(square).parent.shown)
db.depth = true
skin.Layout(theme, db, function() end)
assert(rim(square).shown and shade(square).parent.shown)

-- The art lies below the buttons of every group and grows with its group.
local wraps = {}
for _, t in ipairs(textures) do if t.path == "wrap" then wraps[t.parent.parent] = t end end
local wrap = wraps[bottom]
assert(wrap.parent.strata == "BACKGROUND" and wrap.parent.fixed and wrap.path == "wrap" and wrap.parent.level == 2 and wrap.parent.level < square.level)
wrap.parent.w, wrap.parent.h = 266, 86
wrap.parent.scripts.OnSizeChanged()
assert(math.abs(wrap.w - 320) < .01 and math.abs(wrap.h - 160) < .01)
wrap.parent.w = SECRET
wrap.parent.scripts.OnSizeChanged()
assert(math.abs(wrap.w - 320) < .01, "a secret size must be ignored")
wrap.parent.w = 266

-- In a fight the art gets darker, the frames of the buttons a little. A pressed button has no color of its own.
skin.SetCalm(.5, .4, .65)
assert(wrap.color[1] == .5 and created[1].light == .5 and created[1].haze == .4 and border(square).color[1] == .65 and rim(round).color[1] == .65)
assert(not square.icon.color, "icons keep their light")
skin.Paint(theme, db)
assert(wrap.color[1] == .5)
skin.SetCalm(1, 1, 1)
assert(border(square).color[1] == 1 and wrap.color[1] == 1 and created[1].light == 1)
assert(square.PushedTexture.grey and square.PushedTexture.color[1] == square.PushedTexture.color[2])

-- Blizzard resets its art; empty slots, range and procs.
square.NormalTexture.alpha = 1
square:SetShapeToSquare()
assert(square.NormalTexture.alpha == 0)
round.icon.shown = false
round:Update()
assert(border(round).alpha < 1 and not rim(round).shown and shade(round).parent.alpha < 1)
round.SpecialActionIcon.shown = true
round:Update()
assert(rim(round).shown)
assert(border(round).alpha == 1, "jump and interact are not empty")
local range = find(square, "ARTWORK", 0)
square:RefreshRange(true, false)
assert(range.shown)
square:RefreshRange(SECRET, SECRET)
assert(not range.shown)
local glow = find(round, "OVERLAY", 6)
ActionButtonSpellAlertManager:ShowAlert(round)
assert(glow.shown and glow.path == "round" and glow.coords[1] == .5 and round.SpellActivationAlert.alpha == 0)
ActionButtonSpellAlertManager:HideAlert(round)
assert(not glow.shown and round.SpellActivationAlert.alpha == 1)

-- Options, a second layout creates nothing new, and Blizzard's look comes back.
local count = #textures
db.wrap, db.sideArt, db.hideGround = false, false, true
skin.Layout(theme, db, function() end)
assert(#textures == count and #created == 2)
assert(not wrap.shown and not created[1].shown and not find(wrap.parent, "BACKGROUND", -8).shown)
ActionButtonSpellAlertManager:ShowAlert(square)
skin.Restore()
assert(not wrap.parent.shown and not border(square).shown and square.NormalTexture.alpha == 1)
assert(not rim(square).shown and not shade(square).parent.shown)
assert(square.HighlightTexture.atlas == "blizzard new" and square.HighlightTexture.path == nil and round.HighlightTexture.atlas == "blizzard round")
assert(square.SpellActivationAlert.alpha == 1 and square.HighlightTexture.grey == false)
square:SetShapeToSquare()
assert(square.NormalTexture.alpha == 1, "hooks must rest after Restore")
db.wrap = true
skin.Layout(theme, db, function() end)
assert(wrap.shown and wrap.parent.shown and border(square).shown)

-- Repaint the same groups with the three real Warrior texture sets.
local _, addon = ...
assert(loadfile("PythonUI/Themes/Warrior.lua"))("PythonUI", addon)
for _, key in ipairs({"ARMS", "FURY", "PROTECTION"}) do
    local warrior = addon.Themes:Get("WARRIOR", key)
    skin.Paint(warrior, db)
    for bar, art in pairs(wraps) do
        assert(art.path == warrior.textures.padWrap)
        for i, button in ipairs(bar.actionButtons) do
            local edge = border(button)
            assert(edge.path == (i <= 4 and warrior.textures.buttonBorder or warrior.textures.padButton))
            assert(edge.coords[2] == (i <= 4 and 1 or .5))
        end
    end
    ActionButtonSpellAlertManager:ShowAlert(round)
    assert(glow.shown and glow.path == warrior.textures.padButton and glow.coords[1] == .5)
    ActionButtonSpellAlertManager:HideAlert(round)
end
assert(#textures == count)

object.CreateTexture = createTexture
for _, name in ipairs({"CreateFrame", "hooksecurefunc", "InputUtil", "ActionButtonSpellAlertManager", "GamepadMainActionBarFrame"}) do _G[name] = kept[name] end
