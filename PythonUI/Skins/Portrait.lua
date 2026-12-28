-- Component "portrait": the whole player frame. Light, smoke and ornaments around the portrait, a
-- themed frame that joins it around the name, health and mana, and a glowing outline for a dragon that another addon (Olympus, Mytikas and others) puts on it.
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
local DRAGON_RIM = 2       -- width of the glowing outline
local DRAGON_LIGHT = 0.5   -- eight copies add up, more would turn every color white
local DRAGON_FIT = 1.27    -- the art grows by this much, so that it frames the dragon
-- The theme's side piece of the minimap as an emblem in front of the dragon, below the portrait.
-- Name, health and mana. Blizzard's frame around them ends at -24.5, 214.5 and -74.5, measured on the
-- screen. The rim of ours reaches 2.5 units into this rectangle, so it starts just below that edge.
-- The left end lies behind the portrait's art. All of it is part of PlayerFrame and scales with it.
local BARS = { left = 66, top = -22.8, right = 216.2, bottom = -76.2 }
local EMBLEM = { size = 58, x = -3, y = -46 }

local Portrait = {
	id = "portrait",
	title = "Player Frame",
	defaults = { enabled = true, scale = 1, ornament = true, bars = true, motion = true, dragon = true },
	options = {
		{ key = "bars", label = "Art around name, health and mana", type = "toggle" },
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "motion", label = "Moving smoke and light", type = "toggle" },
		{ key = "dragon", label = "Outline and emblem for a portrait dragon", type = "toggle" },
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

local function CreateArt()
	-- Same level as PlayerFrame itself: behind the portrait, its ring, the bars and any dragon.
	local frame = CreateFrame("Frame", nil, PlayerFrame)
	frame:EnableMouse(false)
	frame:SetAllPoints(PlayerFrame)
	frame:SetFrameLevel(PlayerFrame:GetFrameLevel())
	local result = { frame = frame, sized = {}, groups = {}, turns = {}, outline = {} }

	local halo = Centered(frame, "BACKGROUND", -8, HALO_SIZE, "Halo.tga")
	halo:SetBlendMode("ADD")
	result.halo = halo
	result.sized[1] = halo
	result.pulse = Aura.Pulse(halo)

	result.smoke = {}
	for i, style in ipairs(SMOKE) do
		local texture = Centered(frame, "BACKGROUND", i == 1 and -7 or -5, style.size)
		if style.mirrored then texture:SetTexCoord(1, 0, 0, 1) end
		result.smoke[i] = texture
		result.sized[#result.sized + 1] = texture
		result.turns[i] = Aura.Turn(texture, style.seconds)
	end

	result.ring = Centered(frame, "BACKGROUND", -6, ART_SIZE)
	result.sparks = Centered(frame, "BACKGROUND", -4, SPARK_SIZE, "Motes.tga")
	result.sparks:SetBlendMode("ADD")
	result.sized[#result.sized + 1] = result.ring
	result.sized[#result.sized + 1] = result.sparks
	result.groups[#result.groups + 1] = Aura.Turn(result.sparks, -38)

	-- One strata lower: never in front of the portrait's own art or anything of the game.
	local bars = Aura.New(frame, { smoke = 0.4, border = 0.36, flanks = 40, noLeft = true })
	bars.frame:SetFrameStrata(Skin.GROUND)
	bars.frame:SetPoint("TOPLEFT", PlayerFrame, "TOPLEFT", BARS.left, BARS.top)
	bars.frame:SetPoint("BOTTOMRIGHT", PlayerFrame, "TOPLEFT", BARS.right, BARS.bottom)
	result.bars = bars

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

	local front = CreateFrame("Frame", nil, frame)
	front:EnableMouse(false)
	front:SetAllPoints(frame)
	front:SetFrameLevel(PlayerFrame.PlayerFrameContainer:GetFrameLevel() + 1)
	front:Hide()
	result.front = front
	result.emblem = front:CreateTexture(nil, "ARTWORK")
	result.emblem:SetTexCoord(0, 0.5, 0, 1) -- the left one of two
	result.rimPulse = Aura.Pulse(rim)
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

-- Everything sits around the middle of the portrait, wider around a dragon.
local function Size()
	local scale = artScale * (dragon and DRAGON_FIT or 1)
	for _, texture in ipairs(art.sized) do
		texture:SetSize(texture.baseSize * scale, texture.baseSize * scale)
	end
end

local function UpdateDragon(force)
	local found = active and db.dragon and FindDragon() or nil
	if found == dragon and not force then return end
	dragon = found
	art.rim:SetShown(found ~= nil)
	art.front:SetShown(found ~= nil and db.ornament)
	Size()
	if not found then return end
	local r, g, b = Skin.Color(theme, "glow")
	for i, texture in ipairs(art.outline) do
		CopyPicture(found, texture)
		local angle = i * math.pi / 4
		local x, y = math.cos(angle) * DRAGON_RIM, math.sin(angle) * DRAGON_RIM
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", found, "TOPLEFT", x, y)
		texture:SetPoint("BOTTOMRIGHT", found, "BOTTOMRIGHT", x, y)
		texture:SetVertexColor(r, g, b, DRAGON_LIGHT)
	end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Paint()
	local r, g, b = Skin.Color(theme, "glow")
	art.halo:SetVertexColor(r, g, b)
	art.sparks:SetVertexColor(r, g, b)
	local style = Skin.Style(theme)
	art.sparks:SetShown(db.motion and style.motes and true or false)
	art.halo:SetAlpha((style.low + style.high) / 2)
	Aura.SetPulse(art.pulse, style.low, style.high, style.seconds)
	Aura.SetPulse(art.rimPulse, 0.4 + style.low / 2, 1, style.seconds)
	Aura.Play(art.pulse, db.motion)
	Aura.Play(art.rimPulse, db.motion)
	local smoke = Skin.Texture(theme, "minimapSmoke")
	for i, texture in ipairs(art.smoke) do
		texture:SetTexture(smoke)
		texture:SetAlpha(SMOKE[i].alpha * ns.Smoke.OPACITY * style.smoke)
		texture:SetBlendMode(style.add and "ADD" or "BLEND")
		Aura.SetTurn(art.turns[i], SMOKE[i].seconds / style.speed)
		Aura.Play(art.turns[i], db.motion)
		texture:SetShown(smoke ~= nil)
	end
	art.bars.style.smoke = 0.4 * artScale
	art.bars:Paint(theme, { motion = db.motion, flanks = db.ornament })
	art.bars:SetShown(db.bars and Skin.Texture(theme, "frameBorder") ~= nil)
	art.ring:SetTexture(Skin.Texture(theme, "portraitRing"))
	art.ring:SetShown(db.ornament)
	for _, texture in ipairs(art.sized) do
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", PlayerFrame.PlayerFrameContainer, "TOPLEFT", CENTER_X, CENTER_Y)
	end
	art.emblem:SetTexture(Skin.Texture(theme, "minimapFlanks"))
	art.emblem:SetSize(EMBLEM.size * artScale, EMBLEM.size * artScale)
	art.emblem:ClearAllPoints()
	art.emblem:SetPoint("CENTER", PlayerFrame.PlayerFrameContainer, "TOPLEFT",
		CENTER_X + EMBLEM.x * artScale, CENTER_Y + EMBLEM.y * artScale)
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