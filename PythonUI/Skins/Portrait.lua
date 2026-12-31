-- Component "portrait": the whole player frame. Light, smoke and ornaments around the portrait, a
-- themed frame that joins it around the name, health and mana. A dragon that another addon (Olympus, Mytikas
-- and others) puts on it gets an emblem, and the one of Mytikas wears decorations of the spec.
local _, ns = ...
local Skin, UnitArt = ns.Skin, ns.UnitArt

local LAYOUT_KEY = "portrait.layout"

-- The portrait is 60 x 60 at 24, -19 inside PlayerFrameContainer (PlayerFrame.xml).
local CENTER_X, CENTER_Y = 54, -49
local DRAGON_CHECK = 0.5
local DRAGON_MIN = 60      -- anything smaller is a badge, not a dragon
-- The theme's side piece of the minimap as an emblem in front of the dragon, below the portrait.
-- Name, health and mana. Blizzard's frame around them ends at -24.5, 214.5 and -74.5, measured on the
-- screen. The rim of ours reaches 2.5 units into this rectangle, so it starts just below that edge.
-- The left end lies behind the portrait's art. All of it is part of PlayerFrame and scales with it.
local BARS = { left = 66, top = -22.8, right = 216.2, bottom = -76.2 }
local EMBLEM = { size = 58, x = -3, y = -46 }
-- portraitDress is drawn for the dragon of Mytikas: as large as its picture, and this part of the size
-- further up and left (OFFSET in tools/art/pyart/dress.py).
local DRESS_SHIFT = 28 / 256
local GLOW, GLOW_PAD = "DragonGlow.tga", 56 / 256 -- light in the shape of that dragon, see dragon_glow() there
local DRESSED_FIT = 1.06 -- smoke ends just outside of a decorated dragon
local MELD_FIT = 1.12    -- the ornaments rise behind the dragon, close enough that their crest and boss hold it from the front
local CLASP_SHADE = 0.5  -- of the shadow that these throw on the dragon

local Portrait = {
	id = "portrait",
	title = "Player Frame",
	defaults = { enabled = true, scale = 1, ornament = true, bars = true, smoke = true, motion = true, aggro = true, dragon = true, dress = true },
	options = {
		{ key = "bars", label = "Art around name, health and mana", type = "toggle" },
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "aggro", label = "Flash when you have aggro", type = "toggle", tooltip = "While a creature is attacking you. At all other times there is no light." },
		{ key = "dragon", label = "Emblem for a portrait dragon", type = "toggle" },
		{ key = "dress", label = "Class and spec decorations on a Mytikas dragon", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local art
local dragon -- the picture that was found
local dressed = false -- it wears our decorations

local function CreateArt()
	local result = UnitArt.New(PlayerFrame, { x = CENTER_X, y = CENTER_Y, bars = BARS })
	local frame = result.frame
	local front = CreateFrame("Frame", nil, frame)
	front:EnableMouse(false)
	front:SetAllPoints(frame)
	front:SetFrameLevel(PlayerFrame.PlayerFrameContainer:GetFrameLevel() + 1)
	front:Hide()
	result.front = front
	result.emblem = front:CreateTexture(nil, "ARTWORK")
	result.emblem:SetTexCoord(0, 0.5, 0, 1) -- the left one of two
	-- Below the overlays of the level, the rest and the PvP badge, which are on the same level.
	result.dress = front:CreateTexture(nil, "ARTWORK", nil, 1)
	result.dress:Hide()
	-- The crest at the top and the boss at the bottom belong to the ring, but lie over the dragon: the same picture
	-- once more, and a mask that leaves only them (tools/art/sources/2.0/frames/meld.py).
	local mask, gap = front:CreateMaskTexture(), front:CreateMaskTexture()
	mask:SetAllPoints(result.ring)
	gap:SetTexture(ns.Aura.MEDIA .. "BarsGap.tga", "CLAMP", "CLAMP")
	gap:SetAllPoints(result.bars.frame)
	result.claspMask = mask
	result.claspShade = front:CreateTexture(nil, "ARTWORK", nil, 2)
	result.claspShade:SetVertexColor(0, 0, 0)
	result.claspShade:SetAlpha(CLASP_SHADE)
	result.claspShade:SetPoint("TOPLEFT", result.ring, "TOPLEFT", 0.8, -1.6)
	result.claspShade:SetPoint("BOTTOMRIGHT", result.ring, "BOTTOMRIGHT", 0.8, -1.6)
	result.claspShade:AddMaskTexture(gap)
	result.clasp = front:CreateTexture(nil, "ARTWORK", nil, 3)
	result.clasp:SetAllPoints(result.ring)
	result.clasp:AddMaskTexture(mask)
	result.clasp:AddMaskTexture(gap)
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

-- Its four dragons (gold, silver, bronze, red) have the same shape and place.
local function IsMytikas(texture)
	local path = texture.GetTextureFilePath and texture:GetTextureFilePath() or texture:GetTexture()
	if type(path) == "string" and not Skin.IsSecret(path) and path:find("[/\\]") then
		return path:lower():find("rank-dragon", 1, true) ~= nil
	end
	-- Without a path: Mytikas is loaded, and its picture is a square file.
	return Mytikas ~= nil and not texture:GetAtlas() and math.abs(texture:GetWidth() - texture:GetHeight()) < 1
end

local function Dress(found)
	local file = found and db.dress and IsMytikas(found) and Skin.Texture(theme, "portraitDress")
	art.dress:SetShown(file and true or false)
	if not file then return false end
	local width, height = found:GetWidth(), found:GetHeight()
	art.dress:SetTexture(file)
	art.dress:SetSize(width, height)
	art.dress:ClearAllPoints()
	art.dress:SetPoint("TOPLEFT", found, "TOPLEFT", -DRESS_SHIFT * width, DRESS_SHIFT * height)
	return true
end

-- Only the art of a specialization has a mask for it.
local function Clasp()
	local ring = dressed and db.ornament and theme.textures.minimapCrest and Skin.Texture(theme, "portraitRing") or nil
	local file, found = (ring or ""):gsub("PortraitRing", "PortraitClasp")
	local on = found == 1
	art.clasp:SetShown(on)
	art.claspShade:SetShown(on)
	if not on then return end
	art.claspMask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	art.claspShade:SetTexture(file)
	art.clasp:SetTexture(ring)
end

-- Everything sits around the middle of the portrait, wider around a dragon.
local function Size()
	art:Resize(artScale * (dressed and (db.ornament and MELD_FIT or DRESSED_FIT) or dragon and UnitArt.DRAGON_FIT or 1))
end

local function UpdateDragon(force)
	local found = active and (db.dragon or db.dress) and FindDragon() or nil
	if found == dragon and not force then return end
	dragon = found
	dressed = Dress(found)
	Clasp()
	local emblem = found ~= nil and db.dragon and db.ornament and not dressed -- the decorations have their own
	art.emblem:SetShown(emblem)
	art.front:SetShown(emblem or dressed)
	local file = dressed and ns.Aura.MEDIA .. GLOW or nil
	art:Glow(not db.ornament and file or nil, found, GLOW_PAD) -- the ornaments need the round light
	art:Shade(db.ornament and file or nil, found, GLOW_PAD)
	Size()
	art:Outline(db.dragon and found or nil, Skin.Color(theme, "glow"))
end

---------------------------------------------------------------------------
-- Aggro
---------------------------------------------------------------------------

local function UpdateAggro()
	art:SetAlarm(active and db.aggro and UnitArt.HasAggro("player"))
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Paint()
	art:Paint(theme, db, artScale)
	art.emblem:SetTexture(Skin.Texture(theme, "minimapFlanks"))
	art.emblem:SetSize(EMBLEM.size * artScale, EMBLEM.size * artScale)
	art.emblem:ClearAllPoints()
	art.emblem:SetPoint("CENTER", PlayerFrame.PlayerFrameContainer, "TOPLEFT",
		CENTER_X + EMBLEM.x * artScale, CENTER_Y + EMBLEM.y * artScale)
	UpdateDragon(true)
	UpdateAggro()
end

local function Layout()
	active = enabled and Skin.Has(theme, "portraitRing") ~= nil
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
		pcall(art.frame.RegisterUnitEvent, art.frame, "UNIT_THREAT_SITUATION_UPDATE", "player")
		for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
			art.frame:RegisterEvent(event)
		end
		art.frame:SetScript("OnEvent", UpdateAggro)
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