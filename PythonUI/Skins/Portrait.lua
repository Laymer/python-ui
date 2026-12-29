-- Component "portrait": the whole player frame. Light, smoke and ornaments around the portrait, a
-- themed frame that joins it around the name, health and mana, and a glowing outline for a dragon that another addon (Olympus, Mytikas and others) puts on it.
local _, ns = ...
local Skin, Aura, UnitArt = ns.Skin, ns.Aura, ns.UnitArt

local LAYOUT_KEY = "portrait.layout"

-- The portrait is 60 x 60 at 24, -19 inside PlayerFrameContainer (PlayerFrame.xml).
local CENTER_X, CENTER_Y = 54, -49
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

local function CreateArt()
	local result = UnitArt.New(PlayerFrame, { x = CENTER_X, y = CENTER_Y, bars = BARS })
	local frame = result.frame
	result.outline = {}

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
	art:Resize(artScale * (dragon and DRAGON_FIT or 1))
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
	art:Paint(theme, db, artScale)
	local style = Skin.Style(theme)
	Aura.SetPulse(art.rimPulse, 0.4 + style.low / 2, 1, style.seconds)
	Aura.Play(art.rimPulse, db.motion)
	art.emblem:SetTexture(Skin.Texture(theme, "minimapFlanks"))
	art.emblem:SetSize(EMBLEM.size * artScale, EMBLEM.size * artScale)
	art.emblem:ClearAllPoints()
	art.emblem:SetPoint("CENTER", PlayerFrame.PlayerFrameContainer, "TOPLEFT",
		CENTER_X + EMBLEM.x * artScale, CENTER_Y + EMBLEM.y * artScale)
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