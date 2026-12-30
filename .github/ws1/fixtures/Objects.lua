-- Frames, textures and texts that remember what was done to them.
local object, frames = {}, {}
object.__index = object
local function new(parent, kind)
    return setmetatable({parent=parent, kind=kind, shown=true, level=parent and parent.level + 1 or 3, w=0, h=0, alpha=1, color={1, 1, 1, 1},
        points={}, scripts={}, events={}, textures={}, coords={0, 1, 0, 1}}, object)
end
for name in ([[EnableMouse SetLooping SetSmoothing SetFromAlpha SetToAlpha SetDuration SetOrigin SetDegrees SetOrder SetTextureSliceMargins SetScale
    SetTextureSliceMode SetBlendMode SetDesaturated SetFrameStrata SetFixedFrameStrata]]):gmatch("%S+") do object[name] = function() end end
function object:CreateTexture(_, layer, _, sub) local t = new(self, "texture"); t.layer, t.sub = layer, sub; self.textures[#self.textures+1] = t; return t end
-- The game paints a gradient white once its own texture is animated or faded.
function object:SetGradient() assert(not self.animated and self.alpha == 1, "an animated gradient turns white"); self.gradient = true end
function object:CreateAnimationGroup()
    assert(not self.gradient, "an animated gradient turns white")
    self.animated = true
    return new(self)
end
function object:CreateMaskTexture() self.masks = (self.masks or 0) + 1 return new() end
function object:AddMaskTexture() self.masked = (self.masked or 0) + 1 end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing or false end
function object:RegisterEvent(event) self.events[event] = true end
function object:UnregisterEvent(event) self.events[event] = nil end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:HookScript(name, fn)
    local old = self.scripts[name]
    self.scripts[name] = old and function(...) old(...); fn(...) end or fn
end
function object:SetShown(v)
    assert(type(v) == "boolean")
    local changed = v ~= self.shown
    self.shown = v
    local script = self.scripts[v and "OnShow" or "OnHide"]
    if changed and script then script(self) end
end
function object:Show() self:SetShown(true) end
function object:Hide() self:SetShown(false) end
function object:IsShown() return self.shown end
function object:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function object:GetParent() return self.parent end
function object:GetName() return self.name end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetFrameLevel() return self.level end
function object:GetEffectiveScale() return 1 end
function object:SetSize(w, h) assert(w > 0 and h > 0, "a size of nothing"); self.w, self.h = w, h end
function object:GetSize() return self.w, self.h end
function object:GetWidth() return self.w end
function object:SetAlpha(v) assert(not self.gradient, "a faded gradient turns white"); self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:SetTexture(v) self.path = v end
function object:SetColorTexture(...) self.path, self.plain = "plain", {...} end
function object:SetTexCoord(...) self.coords = {...} end
function object:SetVertexColor(r, g, b, a) self.color = {r, g, b, a} end
function object:SetFont(...) self.font = {...} end
function object:GetFont() if self.font then return unpack(self.font) end end
function object:SetTextColor(...) self.ink = {...} end
function object:GetTextColor() return unpack(self.ink) end
function object:ClearAllPoints() self.points = {} end
function object:SetAllPoints(to) self.points = {ALL={to}} end
function object:SetPoint(point, to, _, x, y) self.points[point] = {to, x, y} end
return object, new, frames
