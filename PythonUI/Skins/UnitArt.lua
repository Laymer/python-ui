-- Art around one of Blizzard's unit frames: light, smoke and ornaments around the portrait, and a themed
-- frame that joins it around name, health and mana. Only textures of our own, fine in combat.
--
--   local art = ns.UnitArt.New(PlayerFrame, place)   out of combat only
--       place.x, place.y   middle of the portrait from the upper left corner
--       place.size         the portrait's size compared with the player's
--       place.bars         { left =, top =, right =, bottom = } around name, health and mana
--       place.mirrored     the portrait is at the right end
--   art:Paint(theme, { bars =, ornament =, motion = }, scale)
--   art:Resize(scale)      without the frame around the bars, which always fits
--   art.frame              all of it
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local UnitArt = {}
UnitArt.__index = UnitArt
ns.UnitArt = UnitArt

local ART_SIZE = 136       -- portraitRing: opening for the round frame in the middle
local HALO_SIZE = 170
local SPARK_SIZE = 150
local SMOKE = {
	{ size = 116, seconds = 46, alpha = 1 },
	{ size = 134, seconds = 29, alpha = 0.6, mirrored = true },
}
local BAR_SMOKE = 0.4

function UnitArt.New(host, place)
	-- Same level as the unit frame itself: behind the portrait, its ring, the bars and any dragon.
	local frame = CreateFrame("Frame", nil, host)
	frame:EnableMouse(false)
	frame:SetAllPoints(host)
	frame:SetFrameLevel(host:GetFrameLevel())
	local self = setmetatable({ frame = frame, host = host, place = place, sized = {}, smoke = {}, turns = {} }, UnitArt)

	local function Centered(level, size, file)
		local texture = frame:CreateTexture(nil, "BACKGROUND", nil, level)
		texture.baseSize = size * (place.size or 1)
		if file then texture:SetTexture(Aura.MEDIA .. file) end
		self.sized[#self.sized + 1] = texture
		return texture
	end
	self.halo = Centered(-8, HALO_SIZE, "Halo.tga")
	self.halo:SetBlendMode("ADD")
	self.pulse = Aura.Pulse(self.halo)
	for i, style in ipairs(SMOKE) do
		local texture = Centered(i == 1 and -7 or -5, style.size)
		if style.mirrored then texture:SetTexCoord(1, 0, 0, 1) end
		self.smoke[i] = texture
		self.turns[i] = Aura.Turn(texture, style.seconds)
	end
	self.ring = Centered(-6, ART_SIZE)
	if place.mirrored then self.ring:SetTexCoord(1, 0, 0, 1) end
	self.sparks = Centered(-4, SPARK_SIZE, "Motes.tga")
	self.sparks:SetBlendMode("ADD")
	self.sparkTurn = Aura.Turn(self.sparks, -38)

	-- One strata lower: never in front of the portrait's own art or anything of the game.
	local bars, box = Aura.New(frame, {
		smoke = BAR_SMOKE, border = 0.36, flanks = 40, noLeft = not place.mirrored, noRight = place.mirrored,
	}), place.bars
	bars.frame:SetFrameStrata(Skin.GROUND)
	bars.frame:SetPoint("TOPLEFT", host, "TOPLEFT", box.left, box.top)
	bars.frame:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", box.right, box.bottom)
	self.bars = bars
	return self
end

function UnitArt:Resize(scale)
	for _, texture in ipairs(self.sized) do
		texture:SetSize(texture.baseSize * scale, texture.baseSize * scale)
	end
end

function UnitArt:Paint(theme, options, scale)
	local style = Skin.Style(theme)
	local r, g, b = Skin.Color(theme, "glow")
	self.halo:SetVertexColor(r, g, b)
	self.halo:SetAlpha((style.low + style.high) / 2)
	Aura.SetPulse(self.pulse, style.low, style.high, style.seconds)
	Aura.Play(self.pulse, options.motion)
	self.sparks:SetVertexColor(r, g, b)
	self.sparks:SetShown(options.motion and style.motes and true or false)
	Aura.Play(self.sparkTurn, options.motion)
	local smoke = Skin.Texture(theme, "minimapSmoke")
	for i, texture in ipairs(self.smoke) do
		texture:SetTexture(smoke)
		texture:SetAlpha(SMOKE[i].alpha * ns.Smoke.OPACITY * style.smoke)
		texture:SetBlendMode(style.add and "ADD" or "BLEND")
		Aura.SetTurn(self.turns[i], SMOKE[i].seconds / style.speed)
		Aura.Play(self.turns[i], options.motion)
		texture:SetShown(smoke ~= nil)
	end
	self.bars.style.smoke = BAR_SMOKE * scale
	self.bars:Paint(theme, { motion = options.motion, flanks = options.ornament })
	self.bars:SetShown(options.bars and Skin.Texture(theme, "frameBorder") ~= nil)
	self.ring:SetTexture(Skin.Texture(theme, "portraitRing"))
	self.ring:SetShown(options.ornament)
	for _, texture in ipairs(self.sized) do
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", self.host, "TOPLEFT", self.place.x, self.place.y)
	end
	self:Resize(scale)
end
