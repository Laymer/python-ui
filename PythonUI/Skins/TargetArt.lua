-- Component "targetFrame": the target frame of other players in the art of their own class and
-- specialization, the mirror image of the player frame. Until the game tells the specialization
-- (ns.Inspect) the art of the class shows. Everything that is not a player keeps Blizzard's look.
local _, ns = ...
local Skin, UnitArt = ns.Skin, ns.UnitArt

local LAYOUT_KEY = "targetFrame.layout"

-- TargetFrame is 232 x 100, its portrait 58 x 58 at -26, -19 from the right (TargetFrame.xml). The box
-- around name, health and mana mirrors the player's and sits two units higher, measured on the screen.
local PLACE = {
	x = 177, y = -48, size = 58 / 60, mirrored = true,
	bars = { left = 15.8, top = -20.8, right = 166, bottom = -74.2 },
}

local Target = {
	id = "targetFrame",
	title = "Target Frame of Players",
	defaults = { enabled = true, scale = 1, ornament = true, bars = true, motion = true },
	options = {
		{ key = "bars", label = "Art around name, health and mana", type = "toggle" },
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "motion", label = "Moving smoke and light", type = "toggle" },
	},
}

local db
local enabled, active = false, false
local artScale = 1
local art, painted

local function ThemeOfTarget()
	local player = UnitIsPlayer("target")
	if Skin.IsSecret(player) or not player then return end
	local _, class = UnitClass("target")
	if Skin.IsSecret(class) or not ns.Classes[class] then return end
	local own = UnitIsUnit("target", "player")
	if not Skin.IsSecret(own) and own then return (ns.Themes:GetActive()) end
	return ns.Themes:Get(class, ns.Inspect:Spec("target") or "DEFAULT")
end

-- Textures of our own only: a new target may come in combat.
local function Update()
	if not art then return end
	local theme = active and ThemeOfTarget() or nil
	local shown = Skin.Texture(theme, "portraitRing") ~= nil
	if shown and theme ~= painted then
		painted = theme
		art:Paint(theme, db, artScale)
	end
	art.frame:SetShown(shown)
end

local function Layout()
	active = enabled and TargetFrame ~= nil and TargetFrame.TargetFrameContainer ~= nil
	if active and not art then
		art = UnitArt.New(TargetFrame, PLACE)
		art.frame:Hide()
		ns.Inspect:Watch(Update)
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
