-- Component "targetFrame": the target frame in the art of whoever is targeted, the mirror image of the
-- player frame. Other players wear their class and specialization. While the game is about to tell the latter
-- (ns.Inspect) Blizzard's plain frame shows, never the wrong art; if it does not, the art of the class. Creatures and characters of the game wear the look of their type
-- (MonsterThemes.lua), with a light that tells friend from foe, and a dragon around them glows by rank.
-- Pets keep Blizzard's look.
local _, ns = ...
local Skin, UnitArt = ns.Skin, ns.UnitArt

local LAYOUT_KEY = "targetFrame.layout"

-- TargetFrame is 232 x 100. Everything fits Blizzard's metal frame, measured on the screen: its ring has the
-- center 181.25, -50 and the radius 32.5. That is not the center of the portrait picture in TargetFrame.xml.
-- The box around name, health and mana reaches from 19, -25 to the ring and down to -73.5.
local PLACE = {
	x = 181.25, y = -50, size = 58 / 60, mirrored = true,
	bars = { left = 16.8, top = -22.6, right = 170, bottom = -75.3 },
}

-- The smallest creatures ("minus") have no mana bar: name and health end 20 units higher.
local SMALL_BOTTOM = -55.3

local Target = {
	id = "targetFrame",
	title = "Target Frame",
	defaults = { enabled = true, scale = 1, monsters = true, dragon = true, ornament = true, bars = true, smoke = true, motion = true },
	options = {
		{ key = "monsters", label = "Art for creatures and NPCs, friendly ones too", type = "toggle" },
		{ key = "dragon", label = "Glowing dragon: silver rare, gold elite, red boss", type = "toggle" },
		{ key = "bars", label = "Art around name, health and mana", type = "toggle" },
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke and light", type = "toggle" },
	},
}

local db
local enabled, active = false, false
local artScale = 1
local art, painted
local fit = 1

-- The numbers of UnitCreatureType, the same in every language. Totems and anything else: the plain look.
local TYPES = { "BEAST", "DRAGONKIN", "DEMON", "ELEMENTAL", "GIANT", "UNDEAD", "HUMANOID", "CRITTER", "MECHANICAL" }
local NEUTRAL = 4 -- UnitReaction: below are enemies, above are friends
local AMBER, GREEN = { 1, 0.75, 0.28, 1 }, { 0.45, 0.92, 0.4, 1 } -- the light of neutral and friendly ones
local RANKS = { rare = { 0.72, 0.84, 1 }, elite = { 1, 0.72, 0.2 }, boss = { 1, 0.14, 0.08 } }

local function Yes(value)
	return not Skin.IsSecret(value) and value and true or false
end

-- The look of a type in another light
local lit = { [AMBER] = {}, [GREEN] = {} }
local function Lit(theme, light)
	local copy = lit[light][theme]
	if not copy then
		copy = setmetatable({ colors = setmetatable({ glow = light }, { __index = theme.colors }) }, { __index = theme })
		lit[light][theme] = copy
	end
	return copy
end

-- The light of whoever is no enemy, nil for enemies and when the game does not tell
local function LightOfTarget()
	local reaction = UnitReaction("target", "player")
	if not Skin.IsSecret(reaction) and type(reaction) == "number" then
		return reaction == NEUTRAL and AMBER or reaction > NEUTRAL and GREEN or nil
	end
	local fight = UnitCanAttack("player", "target")
	return not Skin.IsSecret(fight) and not fight and GREEN or nil
end

local function ThemeOfMonster()
	if not db.monsters or Yes(UnitPlayerControlled("target")) then return end
	local light = LightOfTarget()
	-- Some fights hide who the target is.
	local _, id = UnitCreatureType("target")
	local kind = not Skin.IsSecret(id) and TYPES[id] or "DEFAULT"
	local looks = ns.MonsterThemes
	if not light or kind == "CRITTER" then return looks[kind] end
	return Lit(kind == "HUMANOID" and looks.NEUTRAL or looks[kind], light)
end

local function ThemeOfTarget()
	if not Yes(UnitExists("target")) then return end
	local player = UnitIsPlayer("target")
	if Skin.IsSecret(player) then return end
	if not player then return ThemeOfMonster() end
	local _, class = UnitClass("target")
	if Skin.IsSecret(class) or not ns.Classes[class] then return end
	local own = UnitIsUnit("target", "player")
	if not Skin.IsSecret(own) and own then return (ns.Themes:GetActive()) end
	if ns.Inspect:Pending("target") then return end
	return ns.Themes:Get(class, ns.Inspect:Spec("target") or "DEFAULT")
end

-- The same questions as Blizzard's GetBossPortraitFrameData, which chooses the dragon.
local function Rank()
	if Yes(UnitIsBossMob("target")) then return "boss" end
	local rank = UnitClassification("target")
	if Skin.IsSecret(rank) then return end
	if rank == "worldboss" then return "boss" end
	return (rank == "rare" or rank == "rareelite") and "rare" or rank == "elite" and "elite" or nil
end

local function UpdateDragon()
	local dragon = TargetFrame.TargetFrameContainer.BossPortraitFrameTexture
	local shown = dragon and Yes(dragon:IsShown())
	local color = shown and db.dragon and RANKS[Rank() or ""]
	if color then art:Outline(dragon, unpack(color)) else art:Outline(nil) end
	local size = shown and UnitArt.DRAGON_FIT or 1
	if size ~= fit then
		fit = size
		art:Resize(artScale * fit)
	end
end

-- Textures of our own only: a new target may come in combat.
local function Update()
	if not art then return end
	local theme = active and ThemeOfTarget() or nil
	local shown = Skin.Texture(theme, "portraitRing") ~= nil
	if shown and theme ~= painted then
		painted = theme
		art:Paint(theme, db, artScale)
		fit = 1
	end
	if shown then
		UpdateDragon()
		local rank = UnitClassification("target")
		art:SetBottom(not Skin.IsSecret(rank) and rank == "minus" and SMALL_BOTTOM or nil)
	end
	art.frame:SetShown(shown)
end

local function Layout()
	active = enabled and TargetFrame ~= nil and TargetFrame.TargetFrameContainer ~= nil
	if active and not art then
		art = UnitArt.New(TargetFrame, PLACE)
		art.frame:Hide()
		ns.Inspect:Watch(Update)
		-- Blizzard's frame has just chosen its dragon, or a neutral creature has become an enemy.
		for _, method in ipairs({ "CheckClassification", "CheckFaction" }) do
			if type(TargetFrame[method]) == "function" then hooksecurefunc(TargetFrame, method, Update) end
		end
	end
	painted = nil
	Update()
end

function Target:OnInitialize(savedOptions)
	db = savedOptions
end

function Target:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Target:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Target:ApplyTheme()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Target)
