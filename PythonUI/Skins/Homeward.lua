-- Component "homeward": the way home. While the hearthstone is cast, one calm movement from the first moment to the arrival:
-- dusk in the color of the specialization comes in from the edges of the screen, the air of the specialization winds slowly
-- into the middle - smoke, fog, a snowstorm, a fire - and a wreath of its shape turns in it, around the opening that gets
-- smaller. When it has closed, the sign of the hearth lights up warmly in it. After the arrival it opens again, as calmly.
-- Nothing is drawn over the character while it is to be seen. All of it lies below the interface, and nothing of it takes a
-- click. The air comes from tools/art/weather.py, the wreath from tools/art/homeward.py.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Home = {
	id = "homeward", title = "Hearthstone",
	defaults = { enabled = true, scale = 1, pieces = true, fold = true, sign = true, light = true, arrive = true, rich = true },
	options = {
		{ key = "fold", label = "A portal closes around you", type = "toggle", tooltip = "While you cast, smoke, fog or fire winds calmly from the edges of the screen into the middle. Your bars and windows stay in sight." },
		{ key = "sign", label = "Wreath of your specialization", type = "toggle", tooltip = "A wreath of its shape turns slowly around the portal, like a carved circle of runes." },
		{ key = "pieces", label = "Snow, embers and leaves", type = "toggle", tooltip = "Snow, rain, embers, leaves or feathers drift through the air: each specialization has its own." },
		{ key = "light", label = "Warm light of the hearth", type = "toggle", tooltip = "The sign of the hearth lights up in the portal when it has closed." },
		{ key = "arrive", label = "The portal opens on arrival", type = "toggle", tooltip = "The world gets dark when you leave and a portal opens in it when you arrive. Your bars and windows stay in sight." },
		{ key = "rich", label = "Full detail", type = "toggle", tooltip = "Off: fewer layers of smoke, snow and fire, for laptops and slower computers. When the game runs slowly, this happens by itself." },
	},
}

local STONE, ITEM = 8690, 6948       -- the spell of the hearthstone and the stone itself
local SPELLS = { [STONE] = true, [556] = true } -- and the Astral Recall of the shamans
local LENGTH = 10                    -- seconds, if the game does not tell
local CELL, SIZE = 0.49, 70          -- half of the part of a cell that is shown (more would show its neighbors), its size
local DARKEN = 0.9                   -- seconds
local AWAY, LONGEST = 2.4, 20        -- without a loading screen the player has arrived after that; and never dark for longer
local LATE = 0.6                     -- so long after its end the game may still say what became of the cast
local OPENED = 3.2                   -- seconds in which it opens after the arrival
local EXAMPLE = 7                    -- seconds of the example in the settings
local SHUT, REOPEN = 1.1, 1.2        -- after the cast it closes; when it is broken off, it opens again
local FLOWS, FEWER = 5, 3            -- so many layers of smoke or fog, one follows the other, and so many with less detail
local SLOW = 40                      -- pictures in a second: a game that runs slower gets less detail
local HOLES = { dark = 0.26, flow = 0.12, runes = 0.2 } -- how much of their picture the hole takes (tools/art)
local FIRST, FINAL = 0.47, 0.2       -- the opening, in heights of the screen: soon after the start, and at the end
local COMES = 0.9                    -- seconds in which the dusk comes in from outside of the screen; it is to be seen at once
local ROUND = 0.8                    -- so much of the way the opening follows the shape of the screen: it comes from all four edges
local WREATH = 0.98                  -- how large the wreath stays when the opening gets smaller than it
local SPAN = 252 / 190                -- a picture of a shape is so much larger than the shape: it can be turned in it
local STREAM = 26                    -- leaves or feathers that drift in from the edge
local KEEP = 0.3                     -- they are gone this far from the middle: that is where the character stands
local TURN = 2 * math.pi
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\"
local TILES, TIMES, PICTURES = 6, 9, 16 -- of the fire: side by side, pictures in a second, and how many there are
local FLASH = 1.1                    -- seconds in which a stroke of lightning fades

-- The shape of the wreath
local SIGN = {
	Cut = "SignCut.tga", Cross = "SignCross.tga", Shield = "SignShield.tga", Gate = "SignGate.tga", Sun = "SignSun.tga", Star = "SignStar.tga",
	Arrow = "SignArrow.tga", Iris = "SignIris.tga", Jaw = "SignJaw.tga", Drop = "SignDrop.tga", Wings = "SignWings.tga", Eye = "SignEye.tga",
	Bolt = "SignBolt.tga", Gust = "SignGust.tga", Diamond = "SignDiamond.tga", Flame = "SignFlame.tga", Flake = "SignFlake.tga",
	Portal = "SignPortal.tga", Crack = "SignCrack.tga", Moon = "SignMoon.tga", Claws = "SignClaws.tga", Leaf = "SignLeaf.tga",
}
local COUNT = { Cut = 14, Cross = 14, Shield = 14, Gate = 14, Sun = 12, Star = 14, Arrow = 14, Iris = 12, Jaw = 12, Drop = 14, Wings = 12, Eye = 12, -- so many in a wreath
	Bolt = 14, Gust = 12, Diamond = 14, Flame = 14, Flake = 13, Portal = 14, Crack = 12, Moon = 14, Claws = 13, Leaf = 14 }
local ROUNDED = { Iris = true, Moon = true, Flake = true, Sun = true, Portal = true, Star = true, Gust = true, Crack = true } -- as wide as high: a little smaller
-- The wreath, one that shows between its shapes, and a larger, fainter one behind. at: how far from the middle, high: how high a
-- shape is, both in heights of the wreath. turn: how fast it turns; the large one turns against the others.
local WREATHS = {
	{ at = 0.335, high = 0.175, light = 0.5, turn = -0.07, size = 1 },
	{ at = 0.330, high = 0.235, light = 0.16, turn = -0.07, size = 1, between = true },
	{ at = 0.335, high = 0.175, light = 0.13, turn = 0.04, size = 1.72 },
}
local MOST = 14

local AIR = { Smoke = { "AirSmoke.blp", "AirSmokeLight.blp" }, Fog = { "AirFog.blp", "AirFogLight.blp" } } -- what it covers, and its light
local HEARTH, BEHIND, RUNES = "FoldHearth.blp", "FoldDark.tga", "FoldRunes.tga"
local FIRE, LIGHT, BOLTS, THINGS = "AirFire.blp", "AirLight.blp", "AirBolts.blp", "AirThings.blp"
-- What falls or rises, in three depths. fall: heights of the screen in a second, below 0 it rises. sway: from side to side.
local WEATHER = {
	Snow = { file = "AirSnow.blp", fall = 0.10, sway = 0.05, alpha = 1 },
	Rain = { file = "AirRain.blp", fall = 0.85, sway = 0, alpha = 0.5 },
	Embers = { file = "AirEmbers.blp", fall = -0.13, sway = 0.05, alpha = 1 },
	Dust = { file = "AirDust.blp", fall = -0.018, sway = 0.06, alpha = 0.95 },
}
local DEPTH = { { 0.32, 0.45, 0.65 }, { 0.56, 0.7, 0.85 }, { 0.93, 1.05, 1 } } -- far, middle and near: size, speed, light

-- The wreath, the air in two colors, and what is in it. fire: its color, plain: without its own red. things: which of the
-- pictures drift by: 1 green, 2 orange, 3 red and 4 withered leaf, 5 petal, 6 white, 7 golden and 8 black feather.
local LOOKS = {
	WARRIOR = { first = "ARMS",
		ARMS = { "Cut", air = "Smoke", { 0.84, 0.71, 0.56 }, { 0.56, 0.50, 0.46 }, weather = "Embers", color = { 1, 0.72, 0.38 } },
		FURY = { "Cross", air = "Smoke", { 0.42, 0.30, 0.29 }, { 0.80, 0.12, 0.08 }, weather = "Embers", color = { 1, 0.34, 0.16 }, fire = { 1, 0.45, 0.35 } },
		PROTECTION = { "Shield", air = "Fog", { 0.62, 0.70, 0.82 }, { 0.42, 0.47, 0.56 }, weather = "Dust", color = { 0.85, 0.92, 1 }, light = { 0.50, 0.62, 0.85 } } },
	PALADIN = { first = "RETRIBUTION",
		HOLY = { "Gate", air = "Fog", { 1, 0.90, 0.66 }, { 0.78, 0.66, 0.44 }, weather = "Dust", color = { 1, 0.92, 0.66 }, light = { 1, 0.86, 0.52 }, things = { 7 } },
		PROTECTION = { "Sun", air = "Fog", { 0.86, 0.68, 0.36 }, { 0.52, 0.42, 0.28 }, weather = "Dust", color = { 1, 0.82, 0.45 }, light = { 1, 0.72, 0.30 } },
		RETRIBUTION = { "Star", air = "Smoke", { 0.86, 0.66, 0.38 }, { 0.54, 0.40, 0.28 }, weather = "Embers", color = { 1, 0.84, 0.45 }, fire = { 1, 0.78, 0.34 }, plain = true } },
	HUNTER = { first = "BEASTMASTERY",
		BEASTMASTERY = { "Arrow", air = "Fog", { 0.52, 0.64, 0.38 }, { 0.36, 0.42, 0.28 }, weather = "Dust", color = { 0.90, 0.92, 0.60 }, light = { 0.62, 0.66, 0.34 }, things = { 1, 1, 4 } },
		MARKSMANSHIP = { "Iris", air = "Fog", { 0.70, 0.74, 0.76 }, { 0.44, 0.50, 0.54 }, weather = "Rain", color = { 0.78, 0.86, 0.92 }, things = { 4, 3 } },
		SURVIVAL = { "Jaw", air = "Smoke", { 0.70, 0.60, 0.50 }, { 0.52, 0.42, 0.32 }, weather = "Embers", color = { 1, 0.62, 0.26 }, things = { 2, 4 } } },
	ROGUE = { first = "COMBAT",
		ASSASSINATION = { "Drop", air = "Smoke", { 0.36, 0.72, 0.20 }, { 0.24, 0.36, 0.18 }, weather = "Dust", color = { 0.62, 1, 0.32 } },
		COMBAT = { "Cut", air = "Smoke", { 0.80, 0.76, 0.72 }, { 0.58, 0.42, 0.28 }, weather = "Embers", color = { 1, 0.80, 0.42 } },
		SUBTLETY = { "Wings", air = "Smoke", { 0.24, 0.22, 0.26 }, { 0.42, 0.03, 0.05 }, weather = "Dust", color = { 0.80, 0.16, 0.14 }, things = { 8 } } },
	PRIEST = { first = "HOLY",
		DISCIPLINE = { "Shield", air = "Fog", { 0.86, 0.84, 0.94 }, { 0.58, 0.52, 0.76 }, weather = "Dust", color = { 0.92, 0.88, 1 }, light = { 0.70, 0.64, 0.92 }, things = { 6 } },
		HOLY = { "Star", air = "Fog", { 1, 0.96, 0.86 }, { 0.86, 0.76, 0.56 }, weather = "Dust", color = { 1, 0.97, 0.85 }, light = { 1, 0.93, 0.74 }, things = { 6, 7 } },
		SHADOW = { "Eye", air = "Smoke", { 0.38, 0.18, 0.66 }, { 0.20, 0.12, 0.34 }, weather = "Dust", color = { 0.68, 0.42, 1 } } },
	SHAMAN = { first = "ENHANCEMENT",
		ELEMENTAL = { "Bolt", air = "Smoke", { 0.52, 0.62, 0.80 }, { 0.32, 0.37, 0.48 }, weather = "Rain", color = { 0.66, 0.80, 1 }, bolts = { 0.58, 0.76, 1 } },
		ENHANCEMENT = { "Gust", air = "Smoke", { 0.62, 0.69, 0.78 }, { 0.50, 0.36, 0.28 }, weather = "Embers", color = { 1, 0.60, 0.28 }, bolts = { 0.62, 0.80, 1 } },
		RESTORATION = { "Drop", air = "Fog", { 0.42, 0.74, 0.80 }, { 0.26, 0.50, 0.62 }, weather = "Rain", color = { 0.62, 0.92, 1 }, light = { 0.26, 0.56, 0.66 } } },
	MAGE = { first = "FROST",
		ARCANE = { "Diamond", air = "Fog", { 0.74, 0.42, 0.92 }, { 0.42, 0.26, 0.70 }, weather = "Dust", color = { 0.95, 0.72, 1 }, bolts = { 0.86, 0.48, 1 } },
		FIRE = { "Flame", air = "Smoke", { 0.44, 0.35, 0.31 }, { 0.72, 0.26, 0.08 }, weather = "Embers", color = { 1, 0.66, 0.28 }, fire = { 1, 1, 1 } },
		FROST = { "Flake", air = "Fog", { 0.86, 0.94, 1 }, { 0.56, 0.72, 0.90 }, weather = "Snow", color = { 0.95, 0.98, 1 } } },
	WARLOCK = { first = "DESTRUCTION",
		AFFLICTION = { "Eye", air = "Fog", { 0.31, 0.13, 0.39 }, { 0.18, 0.09, 0.23 }, weather = "Dust", color = { 0.72, 0.42, 0.86 } },
		DEMONOLOGY = { "Portal", air = "Smoke", { 0.34, 0.35, 0.30 }, { 0.28, 0.72, 0.12 }, weather = "Embers", color = { 0.55, 1, 0.24 }, fire = { 0.42, 1, 0.18 }, plain = true },
		DESTRUCTION = { "Crack", air = "Smoke", { 0.28, 0.24, 0.24 }, { 0.78, 0.15, 0.05 }, weather = "Embers", color = { 1, 0.42, 0.16 }, fire = { 1, 0.62, 0.45 } } },
	DRUID = { first = "FERAL",
		BALANCE = { "Moon", air = "Fog", { 0.46, 0.56, 0.86 }, { 0.26, 0.28, 0.58 }, weather = "Dust", color = { 0.86, 0.92, 1 }, light = { 0.40, 0.52, 0.90 } },
		FERAL = { "Claws", air = "Fog", { 0.72, 0.52, 0.32 }, { 0.42, 0.36, 0.26 }, weather = "Dust", color = { 1, 0.78, 0.46 }, things = { 2, 3, 3 } },
		RESTORATION = { "Leaf", air = "Fog", { 0.40, 0.76, 0.52 }, { 0.22, 0.48, 0.38 }, weather = "Dust", color = { 0.66, 1, 0.74 }, light = { 0.26, 0.62, 0.38 }, things = { 1, 5, 5 } } },
}
Home.LOOKS, Home.SIGN, Home.AIR, Home.WEATHER, Home.COUNT = LOOKS, SIGN, AIR, WEATHER, COUNT
Home.OTHERS = { BEHIND, HEARTH, RUNES, FIRE, LIGHT, BOLTS, THINGS }

local db, theme, look
local enabled, scale = false, 1
local root
local phase                          -- nil, "cast", "fall", "shut" or "open"
local began, length = 0, LENGTH      -- of the phase, and of the cast
local cast                           -- the one that is shown, as the game names it
local loading, example = false, false
local last, total = 0, 0             -- when it was drawn last, and for how long all of it has been running
local from = 0                       -- how large the opening was when the phase began
local opening, across = 1, 1         -- how large the opening is, in heights of the screen, and how much wider than high
local stream, wreath = 0, 0          -- how far the air has flowed, and how much of the wreath is to be seen
local lean = false                   -- less detail: for a slower computer
local power = 0                      -- how strong the weather is, 0 to 1: it grows until you leave

local function random(from, to) return from + math.random() * (to - from) end

---------------------------------------------------------------------------
-- The parts
---------------------------------------------------------------------------

function Home:Create()
	root = CreateFrame("Frame", nil, UIParent)
	self.root = root
	root:Hide()
	root:SetAllPoints(UIParent)
	root:SetFrameStrata("BACKGROUND") -- below the bars, the windows and all texts
	root:SetFrameLevel(0)
	root:EnableMouse(false)
	root.dark = root:CreateTexture(nil, "BACKGROUND", nil, -8)
	root.dark:SetAllPoints(root)
	root.behind = root:CreateTexture(nil, "BACKGROUND", nil, -8)
	root.behind:SetAllPoints(root)
	root.flows = {} -- each layer covers what is behind it, and its light lies on top of that
	for i = 1, FLOWS do
		local layer = i % 2 == 0 and "ARTWORK" or "BACKGROUND" -- two of them lie in front of the wreath: it stands in the smoke, not on it
		root.flows[i] = {}
		for part = 1, 2 do
			root.flows[i][part] = root:CreateTexture(nil, layer, nil, i * 2 + part - 10)
			root.flows[i][part]:SetAllPoints(root)
		end
	end
	root.free = root:CreateMaskTexture() -- the opening of the portal: no weather is drawn over what is seen in it
	root.free:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.signs = {}
	for ring = 1, #WREATHS do
		root.signs[ring] = {}
		for i = 1, MOST do
			root.signs[ring][i] = root:CreateTexture(nil, "BORDER", nil, 4 - ring)
			root.signs[ring][i]:SetBlendMode("ADD")
		end
	end
	root.runes = root:CreateTexture(nil, "BORDER", nil, 4)
	root.runes:SetBlendMode("ADD")
	root.hearth = root:CreateTexture(nil, "ARTWORK", nil, 1)
	root.hearth:SetBlendMode("ADD")
	root.hearth:AddMaskTexture(root.free)
	-- Light of the weather: it is added to what is behind it, and it is only outside of the opening.
	local function shine(sub, whole)
		local texture = root:CreateTexture(nil, "ARTWORK", nil, sub)
		texture:SetBlendMode("ADD")
		texture:AddMaskTexture(root.free)
		if whole then texture:SetAllPoints(root) end
		return texture
	end
	root.beams, root.bolts, root.air, root.fire = { shine(2, true), shine(2, true) }, {}, {}, {}
	for i = 1, 2 do root.bolts[i] = { texture = shine(2), age = 0, wait = 0 } end
	for i = 1, #DEPTH do root.air[i] = shine(2 + i, true) end
	for i = 1, TILES * 4 do root.fire[i] = shine(7) end -- two rows, and in each of them two pictures that melt into each other
	root.stream = {}
	for i = 1, STREAM do
		root.stream[i] = { texture = root:CreateTexture(nil, "ARTWORK", nil, 6) }
		root.stream[i].texture:AddMaskTexture(root.free)
	end
	root:SetScript("OnUpdate", function() ns:Try("homeward", Home.Update, Home) end)
end

-- One of the leaves and feathers, turned in the picture and not on the screen: nothing of it is cut off.
local function Turn(texture, angle, kind)
	local c, s = math.cos(angle) * CELL, math.sin(angle) * CELL
	local x, y, wide, high = ((kind - 1) % 4 + 0.5) / 4, kind > 4 and 0.75 or 0.25, 0.25, 0.5
	texture:SetTexCoord(x + (-c - s) * wide, y + (s - c) * high, x + (-c + s) * wide, y + (s + c) * high,
		x + (c - s) * wide, y + (-s - c) * high, x + (c + s) * wide, y + (-s + c) * high)
end

-- A picture turned around its middle. What of it lies outside of its frame is empty.
local function Wind(texture, angle)
	local c, s = math.cos(angle) / 2, math.sin(angle) / 2
	texture:SetTexCoord(0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
end

local function Put(texture, x, y, w, h, alpha)
	if alpha < 0.02 or w < 0.5 or h < 0.5 then return texture:Hide() end
	texture:SetSize(w, h)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", root, "CENTER", x, y)
	texture:SetAlpha(math.min(1, alpha))
	texture:Show()
end

local function Hide()
	root.dark:Hide()
	root.behind:Hide()
	root.hearth:Hide()
	root.runes:Hide()
	for _, list in ipairs({ root.beams, root.air, root.fire, unpack(root.signs) }) do
		for _, texture in ipairs(list) do texture:Hide() end
	end
	for _, flow in ipairs(root.flows) do flow[1]:Hide() flow[2]:Hide() end
	for _, bolt in ipairs(root.bolts) do bolt.texture:Hide() end
	for _, piece in ipairs(root.stream) do piece.texture:Hide() end
end

-- A piece starts again somewhere else.
local function Fresh(piece)
	piece.kind = look.things and look.things[math.random(#look.things)] or 1
	piece.a, piece.v = random(0, TURN), random(0.75, 1.25)
	piece.t = 0 -- the way it has gone, 0 to 1
	piece.turn, piece.way = random(0, TURN), math.random(2) == 1 and 1 or -1
	piece.sway = random(0, TURN)
end

-- A leaf tumbles and shows its narrow side in between, a feather rocks from side to side.
local function Dress(texture, piece, x, y, alpha, size, time)
	local feather = piece.kind > 5
	local width = size * (feather and 1 or 0.3 + 0.7 * math.abs(math.cos(piece.sway + time * 0.9 * piece.v)))
	local angle = feather and 1.1 * piece.way + math.sin(piece.turn + time * 0.8 * piece.v) * 0.6 or piece.turn + time * 0.55 * piece.v * piece.way
	Turn(texture, -angle, piece.kind)
	Put(texture, x * scale, y * scale, width * scale, size * scale, alpha)
end

---------------------------------------------------------------------------
-- The portal
---------------------------------------------------------------------------

-- How large the screen is. nil: the game does not tell
local function Screen()
	local wide, high = root:GetWidth(), root:GetHeight()
	if not ns:Readable(wide) or not ns:Readable(high) or type(wide) ~= "number" or type(high) ~= "number" or wide <= 0 or high <= 0 then return end
	return wide, high
end

-- A picture that fills the screen: around its middle it shows the hole, and its edge goes on over the rest. size: how high
-- the whole picture is on the screen.
local function Spread(texture, angle, size, wide, high)
	local c, s = math.cos(angle) / size, math.sin(angle) / size
	local function at(px, py)
		px = px / across
		return 0.5 + px * c - py * s, 0.5 + px * s + py * c
	end
	local ax, ay = at(-wide / 2, -high / 2)
	local bx, by = at(-wide / 2, high / 2)
	local cx, cy = at(wide / 2, -high / 2)
	local dx, dy = at(wide / 2, high / 2)
	texture:SetTexCoord(ax, ay, bx, by, cx, cy, dx, dy)
end

-- Begins and ends slowly
local function Soft(t)
	t = math.max(0, math.min(1, t))
	return t * t * (3 - 2 * t)
end

-- The whole portal as it is now. alpha: of all of it. sign, warm: 0 to 1, how much of the wreath and of the hearth is to be
-- seen. The air winds into the middle without an end: each layer gets smaller and turns with it, and a new one follows.
function Home:Portal(time, alpha, sign, warm)
	local wide, high = Screen()
	if not wide then return Hide() end
	local front = math.max(0.004, opening)
	-- What has a hole larger than the whole screen is not drawn: that would only cost time.
	local corner = math.sqrt((wide / high / 2 / across) ^ 2 + 0.25)
	local function show(texture, part, hole, angle, light)
		local seen = hole < corner and light > 0.01
		if seen then
			Spread(texture, angle, hole / part * high, wide, high)
			texture:SetAlpha(math.min(1, light))
		end
		texture:SetShown(seen)
	end
	show(root.behind, HOLES.dark, front, 0, alpha)
	local clear = math.max(1, front / HOLES.dark * high)
	root.free:SetSize(clear * across, clear)
	local calm = math.max(front, 0.1) -- it stays large when the opening has closed
	local layers = lean and FEWER or FLOWS
	for i = 1, layers do
		local flow = root.flows[i]
		local at = stream + i / layers
		local t = at % 1
		for part = 1, 2 do show(flow[part], HOLES.flow, calm * (0.85 + 1.75 * (1 - t) ^ 1.3), (1 - t) * 1.5 - math.floor(at) * 2.4 - i * 1.3 - time * 0.05,
			math.sin(math.pi * t) ^ 0.8 * 0.95 * alpha) end
	end
	-- The wreath is as large as the opening, but it does not get smaller than the screen
	local size = math.max(front / HOLES.runes, WREATH * (1 + 0.012 * math.sin(time * 0.9))) * high
	local seen = db.sign and sign * alpha or 0
	Wind(root.runes, 0.05 * time)
	Put(root.runes, 0, 0, size * across, size, seen * 0.5)
	local count, small = COUNT[look[1]], ROUNDED[look[1]] and 0.84 or 1
	for ring = 1, lean and 1 or #WREATHS do
		local kind = WREATHS[ring]
		local far, own = kind.at * kind.size * size, kind.high * kind.size * small * SPAN * size
		for i, texture in ipairs(root.signs[ring]) do
			local angle = (i + (kind.between and 0.5 or 0)) / count * TURN - kind.turn * time -- from the top, as the clock goes
			local x, y = math.sin(angle) * far * across, math.cos(angle) * far
			if i > count or math.abs(x) > wide / 2 + own or math.abs(y) > high / 2 + own then texture:Hide() else
				Wind(texture, -angle)
				Put(texture, x, y, own * across, own, seen * kind.light * (0.8 + 0.2 * math.sin(angle * 3 + time * 0.5))) -- the smoke is not the same everywhere
			end
		end
	end
	if not db.light or warm <= 0 then root.hearth:Hide() else
		local own = high * 0.62 * (0.94 + 0.06 * warm + 0.015 * math.sin(time * 1.3))
		Wind(root.hearth, -0.16 * time)
		Put(root.hearth, 0, 0, own, own, warm * alpha * (0.9 + 0.1 * math.sin(time * 1.3)))
	end
end

-- What falls, rises, burns and shines. alpha: of all of it.
local function Weather(dt, time, alpha)
	local wide, high = Screen()
	if not (db.pieces and wide) then return end
	local shape = wide / high
	local kind = WEATHER[look.weather]
	for i = lean and 2 or 1, #DEPTH do
		local texture, far = root.air[i], DEPTH[i]
		local x = (i * 0.37 + kind.sway / far[1] * math.sin(time * 0.35 + i * 2)) % 1
		local y = (i * 0.61 - time * kind.fall * far[2] / far[1]) % 1
		texture:SetTexCoord(x - shape / 2 / far[1], x + shape / 2 / far[1], y, y + 1 / far[1])
		texture:SetAlpha(kind.alpha * far[3] * alpha * (0.6 + 0.4 * power))
		texture:Show()
	end
	if look.light then
		for i = 1, lean and 1 or 2 do -- the second one is turned over, and both get brighter and darker in turn
			local texture = root.beams[i]
			local move = 0.03 * math.sin(time * 0.22 + i)
			texture:SetTexCoord(i == 1 and move or 1 + move, i == 1 and 1 + move or move, 0, 1)
			texture:SetAlpha(alpha * (0.4 + 0.25 * power) * (0.62 + 0.38 * math.sin(time * 0.5 + i * math.pi)))
			texture:Show()
		end
	end
	if look.fire then
		local at = time * TIMES
		local part = at % 1
		for i = 1, TILES * (lean and 2 or 4) do
			local texture = root.fire[i]
			local back, late, n = i > TILES * 2, i % 2, math.floor((i - 1) % (TILES * 2) / 2)
			local size = (back and 0.66 or 0.44) * high
			local picture = (math.floor(at) + late + (back and 7 or 0)) % PICTURES
			local u, v = picture % 4 / 4, math.floor(picture / 4) / 4
			local edge = 0.5 / 2048 -- half a point: nothing of the next picture
			local left, right = u + edge, u + 0.25 - edge
			if back then left, right = right, left end
			texture:SetTexCoord(left, right, v + edge, v + 0.25 - edge)
			local tall = size * (0.55 + 0.45 * power)
			local x = (n - (TILES - 1) / 2) * size
			local own = math.abs(x) - size / 2 > wide / 2 and 0 or alpha * (late == 1 and part or 1 - part) * (back and 0.6 or 1)
			Put(texture, x, tall / 2 - high / 2, size, tall, own)
		end
	end
	if look.bolts then
		for i, bolt in ipairs(root.bolts) do
			bolt.age = bolt.age + dt
			if bolt.age > bolt.wait then
				bolt.age, bolt.wait = 0, random(2.4, 4.6)
				bolt.x, bolt.size = (i == 1 and -1 or 1) * random(0.52, 0.92) * wide / 2, random(0.6, 0.85) * high
				local n = math.random(0, 3) / 4
				local over = math.random(2) == 1
				bolt.texture:SetTexCoord(over and n + 0.25 or n, over and n or n + 0.25, 0, 1)
			end
			local t = bolt.age / FLASH
			if bolt.size then Put(bolt.texture, bolt.x, (high - bolt.size) / 2, bolt.size * 0.4, bolt.size, t < 1 and math.min(1, t / 0.12) * (1 - t) ^ 1.6 * alpha or 0) end
		end
	end
end

-- Leaves and feathers from the edge of the screen drift along with the air and get smaller. They are gone before they reach the character.
-- alpha: of all of them. away: after the arrival they drift back out and sink a little.
local function Drift(dt, time, alpha, away)
	Weather(dt, time, alpha)
	local wide = Screen()
	if not (db.pieces and look.things and wide) then return end
	local reach = math.max(wide, 768) * 0.58 / scale
	for i = 1, lean and STREAM / 2 or STREAM do
		local piece = root.stream[i]
		piece.t = piece.t + (away and -0.2 or 0.105) * piece.v * dt
		if piece.t >= 1 then Fresh(piece) end
		if piece.t <= 0 then piece.texture:Hide() else
			local far = 1.08 - (1.08 - KEEP) * piece.t
			local a = piece.a + piece.t * 1.9
			local own = math.min(1, piece.t / 0.15, (1 - piece.t) / 0.2) * alpha
			local x = math.cos(a) * reach * far + math.sin(piece.sway + time * 0.7) * 9
			local y = math.sin(a) * reach * 0.62 * far + math.cos(piece.sway + time * 0.55) * 9
			if away then y = y - 26 * away * away * piece.v end
			Dress(piece.texture, piece, x, y, own, SIZE * (0.5 + 1.3 * far) * piece.v, time)
		end
	end
end

---------------------------------------------------------------------------
-- What is to be seen at each time
---------------------------------------------------------------------------

local function Start(now, name)
	phase, began = name, now
end

function Home:Stop()
	phase, cast, example = nil, nil, false
	if root then
		Hide()
		root:Hide()
	end
end

-- How much of the wreath and of the hearth there is changes slowly, whatever happens.
local function Toward(value, goal, step)
	if value < goal then return math.min(goal, value + step) end
	return math.max(goal, value - step)
end

function Home:Cast(now, dt)
	local time = now - began
	local how = math.min(1, time / length)
	total = total + dt
	if db.fold then
		local wide, high = Screen()
		local closed = 0.35 * how + 0.65 * Soft(how) -- it never stands still
		opening = FIRST * (FINAL / FIRST) ^ closed * (1 + 0.4 * (1 - math.min(1, time / COMES)) ^ 3)
		across = wide and 1 + (wide / high - 1) * ROUND * (1 - closed) ^ 1.3 or 1
		stream = stream + dt * 0.13
		wreath, power = Soft((time + 0.35) / 1.5), Soft(how)
		self:Portal(total, math.min(1, 0.35 + time / 0.8), wreath, 0)
		Drift(dt, total, math.min(1, time / 0.8))
	end
	if example and time >= length then self:Leave() elseif time > length + LATE then self:Break() end
end

-- Broken off: it opens again.
function Home:Break()
	if phase ~= "cast" then return end
	if not db.fold then return self:Stop() end
	Start(GetTime(), "fall")
	from, cast = opening, nil
end

function Home:Fall(now, dt)
	local t = (now - began) / REOPEN
	if t >= 1 then return self:Stop() end
	total, stream = total + dt, stream - dt * 0.2
	opening = from * (1 + 3 * t * t)
	local alpha = 1 - Soft(t)
	self:Portal(total, alpha, wreath, 0)
	Drift(dt, total, alpha, t)
end

-- The cast is done: the opening closes, the hearth lights up in it, and all of it goes on calmly until the arrival.
function Home:Leave()
	if phase ~= "cast" then return end
	if not db.fold and not db.arrive then return self:Stop() end
	Start(GetTime(), "shut")
	from = opening
end

function Home:Shut(now, dt)
	local time = now - began
	total = total + dt
	local alpha = db.arrive and 1 or 1 - Soft((time - SHUT - 0.3) / 0.9)
	if alpha <= 0 then return self:Stop() end
	if db.fold then
		opening, across = from * (1 - Soft(time / SHUT)), Toward(across, 1, dt)
		stream = stream + dt * 0.13
		wreath, power = Toward(wreath, 1, dt), Toward(power, 1, dt)
		self:Portal(total, alpha, wreath, Soft((time - 0.55) / 0.9))
		Drift(dt, total, alpha)
	else
		root.dark:SetAlpha(math.min(alpha, time / DARKEN)) -- without the portal it only gets dark
		root.dark:Show()
	end
	if time > (loading and LONGEST or AWAY) then self:Arrive() end
end

-- After the loading screen, or a moment after the cast if there was none.
function Home:Arrive()
	if phase ~= "shut" then return end
	cast, loading = nil, false
	if not db.arrive then return self:Stop() end
	root.dark:Hide()
	Start(GetTime(), "open")
	opening = 0
	self:Open(GetTime(), 0)
end

function Home:Open(now, dt)
	local time = now - began
	local wide, high = Screen()
	if time >= OPENED or not wide then return self:Stop() end
	local t = time / OPENED
	total, stream = total + dt, stream - dt * 0.1
	opening = 1.15 * Soft(t * 0.86) ^ 1.25
	across = 1 + (wide / high - 1) * ROUND * Soft(t)
	local alpha = 1 - Soft((t - 0.5) / 0.5)
	self:Portal(total, alpha, db.fold and 1 - Soft((t - 0.25) / 0.6) or 0, db.fold and 1 - Soft(t / 0.28) or 0)
	if db.fold then Drift(dt, total, alpha, t) end
end

local SHOW = { cast = Home.Cast, fall = Home.Fall, shut = Home.Shut, open = Home.Open }
function Home:Update()
	local now = GetTime()
	local dt = math.min(0.1, math.max(0, now - last)) -- after a loading screen a lot of time has gone by
	last = now
	if not phase then return root:Hide() end
	SHOW[phase](self, now, dt)
end

---------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------

local function Fighting() return InCombatLockdown() and true or false end

-- Whether this computer gets less detail: the player wants that, or the game runs slowly now.
local function Lean()
	if not db.rich then return true end
	local ok, frames = pcall(GetFramerate)
	return ok and ns:Readable(frames) and type(frames) == "number" and frames > 0 and frames < SLOW
end

function Home:Begin(seconds)
	if not enabled or not look or Fighting() then return end
	if not root then self:Create() end
	self:Paint()
	Hide()
	lean = Lean()
	for i, piece in ipairs(root.stream) do
		Fresh(piece)
		piece.t = i / STREAM * 0.7 -- they are everywhere along the way from the start
	end
	for i, bolt in ipairs(root.bolts) do bolt.age, bolt.wait, bolt.size = 0, i * 1.3, nil end -- the first stroke comes a moment later
	opening, across, stream, wreath, total, power = 1, 1, 0, 0, 0, 0
	loading, example, length, last = false, false, seconds, GetTime()
	Start(last, "cast")
	root:Show()
	return true
end

-- How long the cast takes, as the game tells it
local function Length()
	if type(UnitCastingInfo) ~= "function" then return LENGTH end
	local ok, _, _, _, from, to = pcall(UnitCastingInfo, "player")
	if not ok or not ns:Readable(from) or not ns:Readable(to) or type(from) ~= "number" or type(to) ~= "number" then return LENGTH end
	return Skin.Clamp((to - from) / 1000, 0.5, 30, LENGTH)
end

-- The stone of this version of the game may have another spell.
local function IsHome(spell)
	if not ns:Readable(spell) or type(spell) ~= "number" then return false end
	if SPELLS[spell] then return true end
	if not (C_Item and C_Item.GetItemSpell) then return false end
	local ok, _, own = pcall(C_Item.GetItemSpell, ITEM)
	return ok and ns:Readable(own) and own == spell
end

local function Same(guid) return cast == nil or not ns:Readable(guid) or guid == cast end

local handlers = {
	UNIT_SPELLCAST_START = function(self, _, guid, spell)
		if not IsHome(spell) then
			if phase == "cast" then self:Stop() end
			return
		end
		if self:Begin(Length()) then cast = ns:Readable(guid) and guid or nil end
	end,
	UNIT_SPELLCAST_SUCCEEDED = function(self, _, guid, spell)
		if phase == "cast" and not example and IsHome(spell) and Same(guid) then self:Leave() end
	end,
	UNIT_SPELLCAST_INTERRUPTED = function(self, _, guid)
		if not example and Same(guid) then self:Break() end
	end,
	LOADING_SCREEN_ENABLED = function()
		if phase == "open" and not example then -- it comes late: the arrival is still ahead
			Start(GetTime() - SHUT - 1, "shut")
			from = 0
		end
		if phase == "shut" then loading = true end
	end,
	LOADING_SCREEN_DISABLED = function(self)
		if phase == "shut" and not example then self:Arrive() elseif phase then self:Stop() end
	end,
	PLAYER_REGEN_DISABLED = function(self) if phase then self:Stop() end end, -- nothing may be in the way in a fight
	PLAYER_DEAD = function(self) if phase then self:Stop() end end,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...) ns:Try("homeward", handlers[event], Home, ...) end)

function Home:Example()
	if not enabled then return ns:Report(L.homewardOff) end
	if phase and not example then return end -- a real one is running
	if self:Begin(EXAMPLE) then example = true end
end
Home.actions = { { title = Home.title, label = L.battlePreview, run = function() Home:Example() end } }

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function Home:Paint()
	if not (root and look) then return end
	local r, g, b = Skin.Color(theme, "glow")
	root.dark:SetColorTexture(0.015 + r * 0.05, 0.015 + g * 0.05, 0.015 + b * 0.05, 1)
	local shared = MEDIA .. "Shared\\"
	root.behind:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP") -- CLAMP: the color at the edge of the picture goes on over the whole screen
	root.free:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP")
	root.behind:SetVertexColor(0.015 + r * 0.05, 0.015 + g * 0.05, 0.015 + b * 0.05)
	local function paint(texture, file, color, wrap)
		texture:SetTexture(shared .. file, wrap or "CLAMP", wrap or "CLAMP")
		texture:SetVertexColor(color[1], color[2], color[3])
	end
	for i, flow in ipairs(root.flows) do
		local own = look[i > 2 and i % 2 == 1 and 3 or 2] -- the second color shows behind the first one
		paint(flow[1], AIR[look.air][1], { own[1] * 0.1, own[2] * 0.1, own[3] * 0.1 })
		paint(flow[2], AIR[look.air][2], own)
	end
	for _, texture in ipairs(root.air) do paint(texture, WEATHER[look.weather].file, look.color, "REPEAT") end
	for _, texture in ipairs(root.beams) do paint(texture, LIGHT, look.light or look.color) end
	for _, bolt in ipairs(root.bolts) do paint(bolt.texture, BOLTS, look.bolts or look.color) end
	for _, texture in ipairs(root.fire) do
		paint(texture, FIRE, look.fire or look.color)
		texture:SetDesaturated(look.plain or false)
	end
	for _, piece in ipairs(root.stream) do piece.texture:SetTexture(shared .. THINGS, "CLAMP", "CLAMP") end
	local function pale(k) return { k + r * (1 - k), k + g * (1 - k), k + b * (1 - k) } end
	paint(root.runes, RUNES, pale(0.3))
	for ring, list in ipairs(root.signs) do
		for _, texture in ipairs(list) do paint(texture, SIGN[look[1]], pale(ring < 3 and 0.3 or 0.1)) end
	end
	root.hearth:SetTexture(shared .. HEARTH, "CLAMP", "CLAMP")
	root.hearth:SetVertexColor(1, 0.74, 0.4) -- the fire at home has the same color for everybody
end

function Home:OnInitialize(saved) db = saved end

function Home:SetScale(value) scale = Skin.Clamp(value, 0.5, 2, 1) end

function Home:SetEnabled(on)
	enabled = on and true or false
	for event in pairs(handlers) do
		if not enabled then events:UnregisterEvent(event)
		elseif event:find("^UNIT_") then pcall(events.RegisterUnitEvent, events, event, "player")
		else pcall(events.RegisterEvent, events, event) end
	end
	if not enabled then self:Stop() end
end

-- Below level 10 there is no specialization yet: the best known one of the class then lends its look.
local function LookOf(now, class, key)
	local own = now ~= ns.Neutral and class and LOOKS[class]
	key = own and (own[key] and key ~= "first" and key or own.first)
	return key and own[key] or nil
end

-- For the air around the action bars (BarAir.lua)
Home.LookOf = LookOf
ns.Homeward = Home

function Home:ApplyTheme(now, class, key)
	theme = now
	look = LookOf(now, class, key)
	if not look then self:Stop() elseif phase then
		Hide() -- the next look may have less in the air
		self:Paint()
	end
end

ns.Components:Register(Home)
