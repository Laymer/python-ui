-- Lifts a button off the screen: a soft shadow below it and a brighter rim. Nothing of it covers the icon,
-- and nothing moves. The shadow has no color: tinted light would fill the gaps between the buttons.
--
--   local depth = ns.Depth.New(button, round)
--   depth:Around(anchor, by)              how far the shadow reaches beyond the anchor
--   depth:Paint(border, shown)            border: picture of the button's frame, nil for no rim
--   depth:SetEmpty(empty)                 an empty button stays in the background
local _, ns = ...
local Aura = ns.Aura

local Depth = { REACH = 0.15 } -- of a button's size
Depth.__index = Depth
ns.Depth = Depth

local DROP = 1.5
local SHADOW, RIM = 0.75, 0.3 -- a dark gap keeps the button apart from the art behind it
local EMPTY = 0.3

function Depth.New(button, round)
	-- One level lower: the shadow of a button never lies on its neighbor.
	local holder = CreateFrame("Frame", nil, button)
	holder:EnableMouse(false)
	holder:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
	local self = setmetatable({ holder = holder, round = round }, Depth)
	self.shadow = holder:CreateTexture(nil, "BACKGROUND")
	-- One picture: square on the left, round on the right.
	self.shadow:SetTexCoord(round and 0.5 or 0, round and 1 or 0.5, 0, 1)
	self.rim = button:CreateTexture(nil, "OVERLAY", nil, 0)
	self.rim:SetBlendMode("ADD")
	self.rim:SetAlpha(RIM)
	if round then self.rim:SetTexCoord(0, 0.5, 0, 1) end
	return self
end

function Depth:Around(anchor, by)
	self.shadow:ClearAllPoints()
	self.shadow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -by, by - DROP)
	self.shadow:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", by, -by - DROP)
end

function Depth:Paint(border, shown)
	self.shown, self.border = shown and true or false, border
	self.holder:SetShown(self.shown)
	if self.shown then
		self.shadow:SetTexture(Aura.MEDIA .. "ButtonDepth.tga")
		self.shadow:SetVertexColor(0, 0, 0, SHADOW)
		if border then self.rim:SetTexture(border) end
	end
	self:SetEmpty(self.empty)
end

function Depth:SetEmpty(empty)
	self.empty = empty
	self.holder:SetAlpha(empty and EMPTY or 1)
	self.rim:SetShown(self.shown and self.border ~= nil and not empty)
end
