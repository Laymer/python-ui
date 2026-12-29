-- Lifts a button off the screen: a soft shadow below it, a faint still light in the color of the
-- theme and a brighter rim. Nothing of it covers the icon, and nothing moves.
--
--   local depth = ns.Depth.New(button, round)
--   depth:Around(anchor, by)              how far the light reaches beyond the anchor
--   depth:Paint(theme, border, shown)     border: picture of the button's frame, nil for no rim
--   depth:SetEmpty(empty)                 an empty button stays in the background
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local Depth = { REACH = 0.15 } -- of a button's size
Depth.__index = Depth
ns.Depth = Depth

local DROP = 1.5
local SHADOW, LIGHT, RIM = 0.9, 0.2, 0.3
local EMPTY = 0.3

function Depth.New(button, round)
	-- One level lower: the light of a button never lies on its neighbor.
	local holder = CreateFrame("Frame", nil, button)
	holder:EnableMouse(false)
	holder:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
	local self = setmetatable({ holder = holder, round = round }, Depth)
	for name, layer in pairs({ shadow = "BACKGROUND", light = "BORDER" }) do
		local texture = holder:CreateTexture(nil, layer)
		-- One picture: square on the left, round on the right.
		texture:SetTexCoord(round and 0.5 or 0, round and 1 or 0.5, 0, 1)
		self[name] = texture
	end
	self.light:SetBlendMode("ADD")
	self.rim = button:CreateTexture(nil, "OVERLAY", nil, 0)
	self.rim:SetBlendMode("ADD")
	self.rim:SetAlpha(RIM)
	if round then self.rim:SetTexCoord(0, 0.5, 0, 1) end
	return self
end

function Depth:Around(anchor, by)
	for texture, drop in pairs({ [self.shadow] = DROP, [self.light] = 0 }) do
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", anchor, "TOPLEFT", -by, by - drop)
		texture:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", by, -by - drop)
	end
end

function Depth:Paint(theme, border, shown)
	self.shown, self.border = shown and true or false, border
	self.holder:SetShown(self.shown)
	if self.shown then
		self.shadow:SetTexture(Aura.MEDIA .. "ButtonDepth.tga")
		self.light:SetTexture(Aura.MEDIA .. "ButtonDepth.tga")
		self.shadow:SetVertexColor(0, 0, 0, SHADOW)
		local r, g, b = Skin.Color(theme, "glow")
		self.light:SetVertexColor(r, g, b, LIGHT)
		if border then self.rim:SetTexture(border) end
	end
	self:SetEmpty(self.empty)
end

function Depth:SetEmpty(empty)
	self.empty = empty
	self.holder:SetAlpha(empty and EMPTY or 1)
	self.rim:SetShown(self.shown and self.border ~= nil and not empty)
end
