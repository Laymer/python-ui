-- Which art belongs to a unit. Players wear their class and specialization, creatures and characters of the
-- game the look of their type (MonsterThemes.lua), with a light that tells friend from foe. Pets have none.
--
--   ns.UnitTheme(unit, { monsters = true, wait = true })   a theme, or nil: keep Blizzard's look
--       A second value comes along where the game hides the class of a player, as with enemies in battlegrounds:
--       that class, secret. Nobody may read it, but the game itself can draw with it, see ns.HiddenArt.
--       The theme is then the plain look of an enemy, for whatever cannot be drawn that way.
--       wait: also nil while the game is about to tell the specialization, so that no wrong art shows
local _, ns = ...
local Skin = ns.Skin

-- The numbers of UnitCreatureType, the same in every language. Totems and anything else: the plain look.
local TYPES = { "BEAST", "DRAGONKIN", "DEMON", "ELEMENTAL", "GIANT", "UNDEAD", "HUMANOID", "CRITTER", "MECHANICAL" }
local NEUTRAL = 4 -- UnitReaction: below are enemies, above are friends
local AMBER, GREEN = { 1, 0.75, 0.28, 1 }, { 0.45, 0.92, 0.4, 1 } -- the light of neutral and friendly ones

function Skin.Yes(value)
	return not Skin.IsSecret(value) and value and true or false
end
local Yes = Skin.Yes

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
local function LightOf(unit)
	local reaction = UnitReaction(unit, "player")
	if not Skin.IsSecret(reaction) and type(reaction) == "number" then
		return reaction == NEUTRAL and AMBER or reaction > NEUTRAL and GREEN or nil
	end
	local fight = UnitCanAttack("player", unit)
	return not Skin.IsSecret(fight) and not fight and GREEN or nil
end

local function ThemeOfMonster(unit)
	if Yes(UnitPlayerControlled(unit)) then return end
	local light = LightOf(unit)
	-- Some fights hide who the target is.
	local _, id = UnitCreatureType(unit)
	local kind = not Skin.IsSecret(id) and TYPES[id] or "DEFAULT"
	local looks = ns.MonsterThemes
	if not light or kind == "CRITTER" then return looks[kind] end
	return Lit(kind == "HUMANOID" and looks.NEUTRAL or looks[kind], light)
end

-- Draws a picture of a class that only the game knows: a secret text can be put together and handed to a texture.
-- If it cannot, the picture that is there stays.
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\"
local function Draw(texture, class, file, ...) texture:SetTexture(MEDIA .. class .. "\\Default\\" .. file .. ".tga", ...) end
function ns.HiddenArt(texture, class, file, ...)
	return (pcall(Draw, texture, class, file, ...))
end

local function Tint(texture, class)
	local color = C_ClassColor.GetClassColor(class)
	texture:SetVertexColor(color.r, color.g, color.b)
end
function ns.HiddenColor(texture, class)
	return (pcall(Tint, texture, class))
end

function ns.UnitTheme(unit, options)
	if not Yes(UnitExists(unit)) then return end
	local player = UnitIsPlayer(unit)
	if Skin.IsSecret(player) then return end
	if not player then return options.monsters and ThemeOfMonster(unit) or nil end
	local _, class = UnitClass(unit)
	if Skin.IsSecret(class) then return ns.MonsterThemes.HUMANOID, class end
	if not ns.Classes[class] then return end
	local own = UnitIsUnit(unit, "player")
	if not Skin.IsSecret(own) and own then return (ns.Themes:GetActive()) end
	if options.wait and ns.Inspect:Pending(unit) then return end
	return ns.Themes:Get(class, ns.Inspect:Spec(unit) or "DEFAULT")
end
