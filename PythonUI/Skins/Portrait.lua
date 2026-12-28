-- Component "portrait": light, smoke and ornaments around the player portrait, and a glowing
-- outline for a dragon that another addon (Olympus, Mytikas and others) puts on it.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "portrait.layout"

-- The portrait is 60 x 60 at 24, -19 inside PlayerFrameContainer (PlayerFrame.xml).
local CENTER_X, CENTER_Y = 54, -49
local ART_SIZE = 136       -- portraitRing: opening for the round frame in the middle
local HALO_SIZE = 170
local SPARK_SIZE = 150
local SMOKE = {
	{ size = 116, seconds = 46, alpha = 1 },
	{ size = 134, seconds = 29, alpha = 0.6, mirrored = true },
}
local DRAGON_CHECK = 0.5
local DRAGON_MIN = 60      -- anything smaller is a badge, not a dragon
local DRAGON_RIM = 2.5     -- width of the glowing outline

local Portrait = {
	id = "portrait",
	title = "Player Portrait",
	defaults = { enabled = true, scale = 1, ornament = true, motion = true, dragon = true },
	options = {
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "motion", label = "Moving smoke and light", type = "toggle" },
		{ key = "dragon", label = "Glowing outline for a portrait dragon", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local art
local dragon -- the texture that is being outlined

local function Centered(parent, layer, level, size, file)
	local texture = parent:CreateTexture(nil, layer, nil, level)
	texture.baseSize = size
	if file then texture:SetTexture(Aura.MEDIA .. file) end
	return texture
end

local function Turning(texture, seconds)
	local group = texture:CreateAnimationGroup()
	group:SetLooping("REPEAT")
	local rotation = group:CreateAnimation("Rotation")
	rotation:SetOrigin("CENTER", 0, 0)
	rotation:SetDegrees(seconds > 0 and -360 or 360)
	rotation:SetDuration(math.abs(seconds))
	return group
end

local function CreateArt()
	-- Same level as PlayerFrame itself: behind the portrait, its ring, the bars and any dragon.
	local frame = CreateFrame("Frame", nil, PlayerFrame)
	frame:EnableMouse(false)
	frame:SetAllPoints(PlayerFrame)
	frame:SetFrameLevel(PlayerFrame:GetFrameLevel())
	local result = { frame = frame, sized = {}, groups = {}, outline = {} }

	local halo = Centered(frame, "BACKGROUND", -8, HALO_SIZE, "Halo.tga")
	halo:SetBlendMode("ADD")
	result.halo = halo
	result.sized[1] = halo
	result.groups[1] = Aura.Pulse(halo, 0.5, 0.95, 2.2)

	result.smoke = {}
	for i, style in ipairs(SMOKE) do
		local texture = Centered(frame, "BACKGROUND", i == 1 and -7 or -5, style.size)
		texture:SetAlpha(style.alpha)
		if style.mirrored then texture:SetTexCoord(1, 0, 0, 1) end
		result.smoke[i] = texture
		result.sized[#result.sized + 1] = texture
		result.groups[#result.groups + 1] = Turning(texture, style.seconds)
	end

	result.ring = Centered(frame, "BACKGROUND", -6, ART_SIZE)
	result.sparks = Centered(frame, "BACKGROUND", -4, SPARK_SIZE, "Sparks.tga")
	result.sparks:SetBlendMode("ADD")
	result.sized[#result.sized + 1] = result.ring
	result.sized[#result.sized + 1] = result.sparks
	result.groups[#result.groups + 1] = Turning(result.sparks, -38)

	-- The dragon's own shape, shifted in eight directions, forms the outline.
	local rim = CreateFrame("Frame", nil, frame)
	rim:EnableMouse(false)
	rim:SetAllPoints(frame)
	rim:SetFrameLevel(frame:GetFrameLevel())
	rim:Hide()
	for i = 1, 8 do
		local texture = rim:CreateTexture(nil, "BORDER", nil, 0)
		texture:SetBlendMode("ADD")
		texture:SetDesaturated(true)
		result.outline[i] = texture
	end
	result.rim = rim
	result.groups[#result.groups + 1] = Aura.Pulse(rim, 0.6, 1, 1.4)
	return result
end

---------------------------------------------------------------------------
-- Dragon
---------------------------------------------------------------------------

local OWN = {
	"PlayerPortrait", "PlayerPortraitMask", "VehicleFrameTexture", "FrameTexture",
	"AlternatePowerFrameTexture", "FrameFlash",
}

-- Blizzard has no dragon for the player. Any other large picture in the portrait's frame is one.
local function FindDragon()
	local container = PlayerFrame.PlayerFrameContainer
	local own = {}
	for _, key in ipairs(OWN) do
		if container[key] then own[container[key]] = true end
	end
	for _, region in ipairs({ container:GetRegions() }) do
		if not own[region] and region:GetObjectType() == "Texture" and region:IsShown() then
			local width, height, alpha = region:GetWidth(), region:GetHeight(), region:GetAlpha()
			if not (Skin.IsSecret(width) or Skin.IsSecret(height) or Skin.IsSecret(alpha))
				and width >= DRAGON_MIN and height >= DRAGON_MIN and alpha > 0.1 then
				return region
			end
		end
	end
end

local function CopyPicture(from, to)
	local atlas = from:GetAtlas()
	if atlas then to:SetAtlas(atlas) else to:SetTexture(from:GetTexture()) end
	to:SetTexCoord(from:GetTexCoord()) -- may be mirrored
end

local function UpdateDragon(force)
	local found = active and db.dragon and FindDragon() or nil
	if found == dragon and not force then return end
	dragon = found
	art.rim:SetShown(found ~= nil)
	-- With a dragon the light behind it gets stronger and wider.
	local size = HALO_SIZE * artScale * (found and 1.25 or 1)
	art.halo:SetSize(size, size)
	if not found then return end
	local r, g, b = Skin.Color(theme, "glow")
	for i, texture in ipairs(art.outline) do
		CopyPicture(found, texture)
		local angle = i * math.pi / 4
		local x, y = math.cos(angle) * DRAGON_RIM, math.sin(angle) * DRAGON_RIM
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", found, "TOPLEFT", x, y)
		texture:SetPoint("BOTTOMRIGHT", found, "BOTTOMRIGHT", x, y)
		texture:SetVertexColor(r, g, b)
	end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Paint()
	local r, g, b = Skin.Color(theme, "glow")
	art.halo:SetVertexColor(r, g, b)
	art.sparks:SetVertexColor(r, g, b)
	art.sparks:SetShown(db.motion)
	local smoke = Skin.Texture(theme, "minimapSmoke")
	for _, texture in ipairs(art.smoke) do
		texture:SetTexture(smoke)
		texture:SetShown(smoke ~= nil)
	end
	art.ring:SetTexture(Skin.Texture(theme, "portraitRing"))
	art.ring:SetShown(db.ornament)
	for _, texture in ipairs(art.sized) do
		local size = texture.baseSize * artScale
		texture:SetSize(size, size)
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", PlayerFrame.PlayerFrameContainer, "TOPLEFT", CENTER_X, CENTER_Y)
	end
	for _, group in ipairs(art.groups) do Aura.Play(group, db.motion) end
	UpdateDragon(true)
end

local function Layout()
	active = enabled and Skin.Texture(theme, "portraitRing") ~= nil
		and PlayerFrame ~= nil and PlayerFrame.PlayerFrameContainer ~= nil
	if active and not art then
		art = CreateArt()
		local wait = 0
		art.frame:SetScript("OnUpdate", function(_, elapsed)
			wait = wait + elapsed
			if wait < DRAGON_CHECK then return end
			wait = 0
			UpdateDragon()
		end)
	end
	if not art then return end
	art.frame:SetShown(active)
	if active then Paint() end
end

function Portrait:OnInitialize(savedOptions)
	db = savedOptions
end

function Portrait:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Portrait:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Portrait:ApplyTheme(newTheme)
	theme = newTheme
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Portrait)