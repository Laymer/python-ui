-- Glow, moving smoke and a themed border around any rectangle of the interface.
--
--   local aura = ns.Aura.New(parent, { smoke = 0.6, border = 0.4, plate = true })
--       smoke: size of the smoke, border: size of the hollow frame (nil: none),
--       plate: dark ground inside
--   aura.frame            our own frame: anchor it, its rectangle is the outline
--   aura:Paint(theme, { motion = true, plate = true })
--   aura:SetShown(shown)
local _, ns = ...
local Skin = ns.Skin

local Aura = {}
Aura.__index = Aura
ns.Aura = Aura

Aura.MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Shared\\"

local GLOW_OUT, GLOW_SLICE = 20, 26 -- bars from 12 units on keep the glow whole
local BORDER_SLICE, BORDER_RIM = 48, 30 -- the rim of the hollow frame starts 27 px inside
local PLATE_SCALE, PLATE_SLICE, PLATE_RIM = 0.5, 32, 16
local STEP = 1 / 20       -- small, slow smoke does not need more pictures than this

-- A soft light that breathes.
function Aura.Pulse(region, low, high, seconds)
	local group = region:CreateAnimationGroup()
	group:SetLooping("BOUNCE")
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetFromAlpha(low)
	alpha:SetToAlpha(high)
	alpha:SetDuration(seconds)
	alpha:SetSmoothing("IN_OUT")
	return group
end

function Aura.Play(group, on)
	if not on then
		group:Stop()
	elseif not group:IsPlaying() then
		group:Play()
	end
end

local function Slice(texture, margin)
	texture:SetTextureSliceMargins(margin, margin, margin, margin)
	texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
end

-- A nine-slice picture draws its margins one unit per pixel, so its size is set by a scale.
local function CreateSliced(parent, scale, rim, margin, layer)
	local holder = CreateFrame("Frame", nil, parent)
	holder:EnableMouse(false)
	holder:SetScale(scale)
	holder:SetFrameLevel(parent:GetFrameLevel())
	holder:SetPoint("TOPLEFT", parent, "TOPLEFT", -rim, rim)
	holder:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", rim, -rim)
	local texture = holder:CreateTexture(nil, layer)
	texture:SetAllPoints(holder)
	return { holder = holder, texture = texture, margin = margin }
end

local function PaintSliced(sliced, path)
	sliced.texture:SetShown(path ~= nil)
	if path then
		sliced.texture:SetTexture(path)
		Slice(sliced.texture, sliced.margin)
	end
end

function Aura.New(parent, style)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	frame:Hide()
	local self = setmetatable({ frame = frame, style = style, time = math.random() * 60, wait = math.random() * STEP }, Aura)

	local glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -GLOW_OUT, GLOW_OUT)
	glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", GLOW_OUT, -GLOW_OUT)
	glow:SetTexture(Aura.MEDIA .. "Glow.tga")
	Slice(glow, GLOW_SLICE)
	self.glow, self.pulse = glow, Aura.Pulse(glow, 0.55, 1, 2.6)

	self.smoke = ns.Smoke.New(frame)
	if style.plate then self.plate = CreateSliced(frame, PLATE_SCALE, PLATE_RIM, PLATE_SLICE, "BORDER") end
	if style.border then self.border = CreateSliced(frame, style.border, BORDER_RIM, BORDER_SLICE, "OVERLAY") end

	frame:SetScript("OnSizeChanged", function() self:Fit() end)
	frame:SetScript("OnShow", function() self:Fit() end)
	return self
end

function Aura:Fit()
	local width, height = self.frame:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) then return end
	self.fitted = width > 1 and height > 1
	if self.fitted and self.smokePath then
		self.smoke:Place(width, height, self.style.smoke)
		self.smoke:Draw(self.time)
	else
		self.smoke:Hide()
	end
end

function Aura:Paint(theme, options)
	self.smokePath = Skin.Texture(theme, "barSmoke")
	if self.smokePath then self.smoke:SetTexture(self.smokePath) end
	local r, g, b = Skin.Color(theme, "glow")
	self.glow:SetVertexColor(r, g, b)
	if self.plate then PaintSliced(self.plate, options.plate and Skin.Texture(theme, "barPlate") or nil) end
	if self.border then PaintSliced(self.border, Skin.Texture(theme, "frameBorder")) end

	Aura.Play(self.pulse, options.motion)
	self.frame:SetScript("OnUpdate", options.motion and self.smokePath and function(_, elapsed)
		self.time, self.wait = self.time + elapsed, self.wait + elapsed
		if self.wait >= STEP and self.fitted then
			self.wait = self.wait % STEP -- so that the auras keep taking turns
			self.smoke:Draw(self.time)
		end
	end or nil)
	self:Fit()
end

-- Lifts only the hollow frame, so that it stays whole next to tabs and buttons.
function Aura:RaiseBorder(strata, level)
	self.border.holder:SetFrameStrata(strata)
	self.border.holder:SetFrameLevel(level)
end

function Aura:SetShown(shown)
	self.frame:SetShown(shown and true or false)
end