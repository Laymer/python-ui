-- Art around one of Blizzard's unit frames: smoke and ornaments around the portrait, and a themed
-- frame that joins it around name, health and mana. Only textures of our own, fine in combat.
--
--   local art = ns.UnitArt.New(PlayerFrame, place)   out of combat only
--       place.x, place.y   middle of the portrait from the upper left corner
--       place.size         the portrait's size compared with the player's
--       place.bars         { left =, top =, right =, bottom = } around name, health and mana
--       place.mirrored     the portrait is at the right end
--       place.small        for a small frame: thinner border, no dragon, no motes. Its portrait lies in the
--                          unit frame itself, so the art is one level lower
--   art:Paint(theme, { bars =, ornament =, smoke =, motion = }, scale)
--       small frames also: emblem (as ornament, for the end of the bars), halo (size of the flash, 1),
--       border (thickness, 1), gray (dead or offline)
--   art:Dress(class)       after Paint: the art of a class that the game keeps secret
--   art:SetBottom(y)       another lower end of the frame around the bars, nil: as in place.bars
--   art:Resize(scale)      without the frame around the bars, which always fits
--   art:Glow(file, dragon, pad)    the flash in the shape of a dragon: a picture that is larger than the
--                          dragon's by pad of its size on every side. nil: round
--   art:Shade(file, dragon, pad)   a soft shadow of the dragon on the art behind it, nil: none
--   art:Outline(dragon, r, g, b, always)   an outline around a picture of the frame, nil: none. It shows with
--                          the flash only, or always
--   art:SetAlarm(on)       a light behind the portrait flashes. At all other times there is no light
--   UnitArt.HasAggro(unit) whether a creature is attacking this unit
--   art.frame              all of it
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local UnitArt = {}
UnitArt.__index = UnitArt
ns.UnitArt = UnitArt

local ART_SIZE = 136       -- portraitRing: opening for the round frame in the middle. style.ring: larger art, same opening
local SMALL_RING = 1.324 * 288 / 512 -- portraitSmall: only the middle of the larger art
local HALO_SIZE = 130      -- the light begins behind the ring, at a quarter of this, and ends where its thorns do
local SMOKE = { -- it begins at 0.36 of the size: behind the ring, too
	{ size = 98, seconds = 46, alpha = 1 },
	{ size = 110, seconds = 29, alpha = 0.6, mirrored = true },
}
local BAR_SMOKE = 0.4
local DRAGON_RIM = 2       -- width of the glowing outline
local DRAGON_LIGHT = 0.5   -- eight copies add up, more would turn every color white
local ALARM_LOW, ALARM_SECONDS = 0.15, 0.45 -- the flash goes from this part of the full light up to it and back
local REACH, BEYOND = 38, 60  -- from here on ornaments above and below the bars fade out (BarsFade.tga): they would float there. style.reach: art with a wide figure
local WIDE_HALO = 1.36     -- the flash is larger behind a wide figure, so that its light shows all around it
local SHADE = 0.6          -- of the shadow under a dragon
local GRAY = 0.7           -- strength of the art around somebody who is dead or offline
UnitArt.DRAGON_FIT = 1.27  -- the art grows by this much, so that it frames the dragon

function UnitArt.New(host, place)
	-- Same level as the unit frame itself: behind the portrait, its ring, the bars and any dragon.
	local frame = CreateFrame("Frame", nil, host)
	frame:EnableMouse(false)
	frame:SetAllPoints(host)
	frame:SetFrameLevel(math.max(0, host:GetFrameLevel() - (place.small and 1 or 0)))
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
	if ns.Living and not place.small then ns.Living.Attach(self.ring, "BACKGROUND", -6) end

	if not place.small then -- what a dragon throws on the art behind it
		self.shade = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
		self.shade:SetVertexColor(0, 0, 0)
		self.shade:Hide()
	end

	-- One strata lower: never in front of the portrait's own art or anything of the game.
	local bars, box = Aura.New(frame, {
		smoke = BAR_SMOKE, border = place.small and 0.32 or 0.36, flanks = place.small and 26 or 40, noLeft = not place.mirrored, noRight = place.mirrored,
	}), place.bars
	Skin.ToGround(bars.frame)
	bars.frame:SetPoint("TOPLEFT", host, "TOPLEFT", box.left, box.top)
	bars.frame:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", box.right, box.bottom)
	self.bars = bars
	-- Nothing of the ring or the smoke runs over name, health and mana. The picture is clear inside and solid
	-- at its edge, and that edge goes on outside of it.
	local gap = frame:CreateMaskTexture()
	gap:SetTexture(Aura.MEDIA .. "BarsGap.tga", "CLAMP", "CLAMP")
	gap:SetAllPoints(bars.frame)
	self.ring:AddMaskTexture(gap)
	for _, texture in ipairs(self.smoke) do texture:AddMaskTexture(gap) end
	if self.shade then self.shade:AddMaskTexture(gap) end
	self.reach = frame:CreateMaskTexture()
	self.reach:SetTexture(Aura.MEDIA .. "BarsFade.tga", "CLAMP", "CLAMP")
	self.ring:AddMaskTexture(self.reach)
	if ns.Borders then ns.Borders:Watch(self) end
	if place.small then return self end

	-- The dragon's own shape, shifted in eight directions, forms the outline.
	local rim = CreateFrame("Frame", nil, frame)
	rim:EnableMouse(false)
	rim:SetAllPoints(frame)
	rim:SetFrameLevel(frame:GetFrameLevel())
	rim:Hide()
	self.rim, self.outline = rim, {}
	for i = 1, 8 do
		local texture = rim:CreateTexture(nil, "BORDER", nil, 0)
		texture:SetBlendMode("ADD")
		texture:SetDesaturated(true)
		self.outline[i] = texture
	end
	self.rimPulse = Aura.Pulse(rim)
	return self
end

function UnitArt:Outline(dragon, r, g, b, always)
	self.outlined, self.always = dragon ~= nil, always and true or false
	self.rim:SetShown(self.outlined and (self.always or self.alarm) or false)
	if not dragon then return end
	local atlas = dragon:GetAtlas()
	for i, texture in ipairs(self.outline) do
		if atlas then texture:SetAtlas(atlas) else texture:SetTexture(dragon:GetTexture()) end
		texture:SetTexCoord(dragon:GetTexCoord()) -- may be mirrored
		local angle = i * math.pi / 4
		local x, y = math.cos(angle) * DRAGON_RIM, math.sin(angle) * DRAGON_RIM
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", dragon, "TOPLEFT", x, y)
		texture:SetPoint("BOTTOMRIGHT", dragon, "BOTTOMRIGHT", x, y)
		texture:SetVertexColor(r, g, b, DRAGON_LIGHT)
	end
end

local function Round(self, texture)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", self.host, "TOPLEFT", self.place.x, self.place.y)
end

function UnitArt:Glow(file, dragon, pad)
	local halo = self.halo
	self.shaped = file ~= nil
	halo:SetTexture(file or Aura.MEDIA .. "Halo.tga")
	if not file then return Round(self, halo) end -- Resize sets its size
	local width, height = dragon:GetWidth(), dragon:GetHeight()
	halo:SetSize(width * (1 + 2 * pad), height * (1 + 2 * pad))
	halo:ClearAllPoints()
	halo:SetPoint("TOPLEFT", dragon, "TOPLEFT", -pad * width, pad * height)
end

-- file, pad: as for Glow. nil: no shadow
function UnitArt:Shade(file, dragon, pad)
	self.shade:SetShown(file ~= nil)
	if not file then return end
	local width, height = dragon:GetWidth(), dragon:GetHeight()
	self.shade:SetTexture(file)
	self.shade:SetAlpha(SHADE)
	self.shade:SetSize(width * (1 + 2 * pad), height * (1 + 2 * pad))
	self.shade:ClearAllPoints()
	self.shade:SetPoint("TOPLEFT", dragon, "TOPLEFT", -pad * width, pad * height - 1.5)
end

-- 2 and 3: a creature is attacking the unit. The game may keep it secret; then nothing flashes.
function UnitArt.HasAggro(unit)
	local status = UnitThreatSituation and UnitThreatSituation(unit) or nil
	return status ~= nil and not Skin.IsSecret(status) and status >= 2
end

function UnitArt:SetAlarm(on)
	self.alarm = on and true or false
	self.halo:SetShown(self.alarm)
	Aura.Play(self.pulse, self.alarm)
	if self.rim then
		self.rim:SetShown(self.outlined and (self.always or self.alarm) or false)
		Aura.Play(self.rimPulse, self.alarm)
	end
end

function UnitArt:SetBorderAlpha(alpha)
	self.borderAlpha = alpha
	self.frame:SetAlpha((self.strength or 1) * alpha)
end

function UnitArt:SetBottom(y)
	local box = self.place.bars
	self.bars.frame:SetPoint("BOTTOMRIGHT", self.host, "TOPLEFT", box.right, y or box.bottom)
end

function UnitArt:Resize(scale)
	self.lastScale = scale
	local place, box = self.place, self.place.bars
	local near = place.x + (place.mirrored and -1 or 1) * (self.reachFrom or REACH) * (place.size or 1) * scale
	local far = place.mirrored and box.left - BEYOND or box.right + BEYOND
	self.reach:ClearAllPoints()
	self.reach:SetPoint("TOPLEFT", self.host, "TOPLEFT", math.min(near, far), box.top + BEYOND)
	self.reach:SetPoint("BOTTOMRIGHT", self.host, "TOPLEFT", math.max(near, far), box.bottom - BEYOND)
	for _, texture in ipairs(self.sized) do
		if texture ~= self.halo or not self.shaped then
			local size = texture.baseSize * scale * (texture == self.halo and self.haloFit or texture == self.ring and self.ringFit or 1)
			texture:SetSize(size, size)
		end
	end
end

-- After Paint: the pictures and the color of a class that the game hides, see UnitThemes.lua
function UnitArt:Dress(class)
	self.ringFit = 1 -- that ring is drawn for the size of 1
	self:Resize(self.lastScale or 1)
	ns.HiddenArt(self.ring, class, "PortraitRing")
	for _, texture in ipairs(self.smoke) do ns.HiddenArt(texture, class, "MinimapSmoke") end
	ns.HiddenColor(self.halo, class)
	self.bars:Dress(class)
end

function UnitArt:Paint(theme, options, scale)
	local style = Skin.Style(theme)
	local r, g, b = Skin.Color(theme, "glow")
	self.halo:SetVertexColor(r, g, b)
	local gray = options.gray and true or false
	-- Small frames stand close together: a ring without a figure, which ends before the next frame begins.
	local compact = self.place.small and Skin.Texture(theme, "portraitSmall") or nil
	self.haloFit, self.ringFit = options.halo or style.reach and not compact and WIDE_HALO or 1, compact and SMALL_RING or style.ring
	self.reachFrom = style.reach
	Aura.SetPulse(self.pulse, Skin.Light(ALARM_LOW), Skin.Light(1), ALARM_SECONDS)
	if self.rim then
		self.rim:SetAlpha(Skin.Light(1))
		Aura.SetPulse(self.rimPulse, Skin.Light(ALARM_LOW), Skin.Light(1), ALARM_SECONDS)
	end
	self:SetAlarm(self.alarm)
	local smoke = options.smoke ~= false and Skin.Texture(theme, "minimapSmoke") or nil
	for i, texture in ipairs(self.smoke) do
		texture:SetTexture(smoke)
		texture:SetAlpha(SMOKE[i].alpha * ns.Smoke.OPACITY * style.smoke)
		texture:SetBlendMode(style.add and "ADD" or "BLEND")
		Aura.SetTurn(self.turns[i], SMOKE[i].seconds / style.speed)
		Aura.Play(self.turns[i], options.motion)
		texture:SetShown(smoke ~= nil)
		texture:SetDesaturated(gray)
	end
	self.bars:SetScale(options.border or 1)
	self.bars.style.smoke = BAR_SMOKE * scale
	self.bars:Paint(theme, { motion = options.motion, smoke = options.smoke, flanks = options.emblem == nil and options.ornament or options.emblem })
	self.bars:SetGray(gray)
	self.bars:SetShown(options.bars and Skin.Texture(theme, "frameBorder") ~= nil)
	self.ring:SetTexture(compact or Skin.Texture(theme, "portraitRing"))
	self.ring:SetShown(options.ornament)
	self.ring:SetDesaturated(gray)
	self.strength = gray and GRAY or 1
	self.frame:SetAlpha(self.strength * (self.borderAlpha or 1))
	for _, texture in ipairs(self.sized) do
		if texture ~= self.halo or not self.shaped then Round(self, texture) end
	end
	self:Resize(scale)
end
