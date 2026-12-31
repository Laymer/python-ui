-- Component "homeward": the cast of the hearthstone. A portal closes over the whole screen, from the first moment on: energy
-- in the colors of the specialization winds in from all four edges and flows into the middle without an end, with streaks
-- of light and pieces of its art. It closes beat by beat, falls shut, and the shape of the specialization bursts out of it
-- as light. After the arrival the portal opens again. Nothing is drawn around the character. All of it lies below the
-- interface, and nothing of it takes a click. The art comes from tools/art/homeward.py.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Home = {
	id = "homeward", title = "Hearthstone",
	defaults = { enabled = true, scale = 1, pieces = true, fold = true, light = true, arrive = true },
	options = {
		{ key = "fold", label = "A portal closes around you", type = "toggle", tooltip = "While you cast, energy flows in from all edges of the screen and pulls everything into the middle. Your bars and windows stay in sight." },
		{ key = "pieces", label = "Pieces from the edge", type = "toggle", tooltip = "Leaves, blades, embers or feathers are pulled in with it: each specialization has its own." },
		{ key = "light", label = "Flash and streaks of light", type = "toggle", tooltip = "Streaks of light rush in with the energy, and a flash and a wave follow when the portal falls shut." },
		{ key = "arrive", label = "The portal opens on arrival", type = "toggle", tooltip = "The world gets dark when you leave and a portal opens in it when you arrive. Your bars and windows stay in sight." },
	},
}

local STONE, ITEM = 8690, 6948       -- the spell of the hearthstone and the stone itself
local SPELLS = { [STONE] = true, [556] = true } -- and the Astral Recall of the shamans
local LENGTH = 10                    -- seconds, if the game does not tell
local CELL, SIZE = 0.46, 48          -- half of the part of a cell that is shown (more would show its neighbors), its size
local DARKEN = 0.45                  -- seconds
local AWAY, LONGEST = 1.75, 20       -- without a loading screen the player has arrived after that; and never dark for longer
local LATE = 0.6                     -- so long after its end the game may still say what became of the cast
local DRAW, OPENED = 0.35, 2.3         -- the opening: drawn in, and everything is over
local EXAMPLE = 7                    -- seconds of the example in the settings
local SHUT, REOPEN = 0.35, 0.6       -- after the cast it falls shut; when it is broken off, it opens again
local FLOWS, RINGS = 5, 2            -- so many layers of energy, one follows the other; and the bright edge, twice
local HOLES = { dark = 0.26, flow = 0.12, ring = 0.3 } -- how much of their picture the hole takes (tools/art/homeward.py)
local FIRST, FINAL = 0.45, 0.165     -- the opening, in heights of the screen: right after the start, and at the end
local STRIKE, OUTSIDE = 0.38, 1.7    -- seconds in which it comes in from outside of the screen, and how far outside that is
local BEATS, FASTER = 7, 0.62        -- so many times it closes further, faster and faster
local ROUND = 0.8                    -- so much of the way the opening follows the shape of the screen: all four edges close at once
local BURST = 1.3                    -- seconds of the flash and the wave after it has fallen shut
local WAVES = 2
local TAKES = 0.72                   -- from this part of the cast on the shape of the specialization takes over the screen
local INTRO = 0.5                    -- seconds of the arrival in which it stands in the dark, before the portal opens
local STREAM = 60                    -- pieces that are torn in from the edge
local KEEP = 0.24                    -- they are gone this far from the middle: that is where the character stands
local TURN = 2 * math.pi
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\"
local SHEET = MEDIA .. "Resources\\Homeward_%s_%s.tga"

-- The shape that bursts out of the portal, and the kind of its energy. spin: how fast the pieces turn; flip: they show their
-- narrow side in between.
local FULL = {
	Cut = "BurstCut.tga", Cross = "BurstCross.tga", Shield = "BurstShield.tga", Gate = "BurstGate.tga", Sun = "BurstSun.tga", Star = "BurstStar.tga",
	Arrow = "BurstArrow.tga", Iris = "BurstIris.tga", Jaw = "BurstJaw.tga", Drop = "BurstDrop.tga", Wings = "BurstWings.tga", Eye = "BurstEye.tga",
	Bolt = "BurstBolt.tga", Gust = "BurstGust.tga", Diamond = "BurstDiamond.tga", Flame = "BurstFlame.tga", Flake = "BurstFlake.tga",
	Portal = "BurstPortal.tga", Crack = "BurstCrack.tga", Moon = "BurstMoon.tga", Claws = "BurstClaws.tga", Leaf = "BurstLeaf.tga",
}
local FOLD = { Flow = "FoldFlow.tga", Wild = "FoldWild.tga" }
local BEHIND, RING, RAYS = "FoldDark.tga", "FoldRing.tga", "FoldRays.tga"
local LOOKS = {
	WARRIOR = { first = "ARMS", ARMS = { "Cut", spin = 0 }, FURY = { "Cross", spin = 5 }, PROTECTION = { "Shield", spin = 0.4 } },
	PALADIN = { first = "RETRIBUTION", HOLY = { "Gate", spin = 0.6 }, PROTECTION = { "Sun", spin = 0, flip = true }, RETRIBUTION = { "Star", spin = 1.2 } },
	HUNTER = { first = "BEASTMASTERY", BEASTMASTERY = { "Arrow", spin = 1.6, flip = true }, MARKSMANSHIP = { "Iris", aim = true }, SURVIVAL = { "Jaw", spin = 1.8 } },
	ROGUE = { first = "COMBAT", ASSASSINATION = { "Drop", fold = "Wild", spin = 0.2 }, COMBAT = { "Cut", spin = 0, flip = true }, SUBTLETY = { "Wings", fold = "Wild", spin = 0.7 } },
	PRIEST = { first = "HOLY", DISCIPLINE = { "Shield", spin = 0, flip = true }, HOLY = { "Star", spin = 0.3 }, SHADOW = { "Eye", fold = "Wild", spin = 0.9 } },
	SHAMAN = { first = "ENHANCEMENT", ELEMENTAL = { "Bolt", fold = "Wild", spin = 0 }, ENHANCEMENT = { "Gust", spin = 2.4 }, RESTORATION = { "Drop", spin = 0.2 } },
	MAGE = { first = "FROST", ARCANE = { "Diamond", spin = 1 }, FIRE = { "Flame", fold = "Wild", spin = 0.4 }, FROST = { "Flake", spin = 1.4 } },
	WARLOCK = { first = "DESTRUCTION", AFFLICTION = { "Eye", fold = "Wild", spin = 0.3 }, DEMONOLOGY = { "Portal", fold = "Wild", spin = 1.1 }, DESTRUCTION = { "Crack", fold = "Wild", spin = 1.8 } },
	DRUID = { first = "FERAL", BALANCE = { "Moon", spin = 0.5 }, FERAL = { "Claws", fold = "Wild", spin = 2.2, flip = true }, RESTORATION = { "Leaf", spin = 1.5, flip = true } },
}
Home.LOOKS, Home.FULL, Home.FOLD, Home.OTHERS = LOOKS, FULL, FOLD, { BEHIND, RING, RAYS }

local db, theme, look, sheet
local enabled, scale = false, 1
local root
local phase                          -- nil, "cast", "fall", "shut" or "open"
local began, length = 0, LENGTH      -- of the phase, and of the cast
local cast                           -- the one that is shown, as the game names it
local loading, example = false, false
local last = 0
local folded, stream = 0, 0           -- how much of the cast is done, 0 to 1, and how far the energy has flowed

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
	root.flows, root.rings = {}, {}
	for i = 1, FLOWS + RINGS do
		local texture = root:CreateTexture(nil, "BACKGROUND", nil, i - 8)
		texture:SetAllPoints(root)
		texture:SetBlendMode("ADD")
		if i <= FLOWS then root.flows[i] = texture else root.rings[i - FLOWS] = texture end
	end
	root.free = root:CreateMaskTexture() -- the opening of the portal: no shape is drawn over what is seen in it
	root.free:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.rays = {}
	for i = 1, 2 do
		root.rays[i] = root:CreateTexture(nil, "BORDER", nil, 1)
		root.rays[i]:SetAllPoints(root)
		root.rays[i]:SetBlendMode("ADD")
	end
	root.waves = {}
	for i = 1, WAVES do
		root.waves[i] = root:CreateTexture(nil, "BORDER", nil, 2)
		root.waves[i]:SetBlendMode("ADD")
		root.waves[i]:AddMaskTexture(root.free)
	end
	root.closing = {} -- the shape of the specialization while it closes, one behind the other
	for i = 1, 2 do
		root.closing[i] = root:CreateTexture(nil, "BORDER", nil, 2)
		root.closing[i]:SetBlendMode("ADD")
		root.closing[i]:AddMaskTexture(root.free)
	end
	root.full = root:CreateTexture(nil, "BORDER", nil, 4)
	root.full:SetBlendMode("ADD")
	root.flash = root:CreateTexture(nil, "BORDER", nil, 3)
	root.flash:SetAllPoints(root)
	root.flash:SetBlendMode("ADD")
	root.stream = {}
	for i = 1, STREAM do root.stream[i] = { texture = root:CreateTexture(nil, "ARTWORK", nil, 1) } end
	root:SetScript("OnUpdate", function() ns:Try("homeward", Home.Update, Home) end)
end

-- One of the four pieces, turned in the picture and not on the screen: nothing of it is cut off.
local function Turn(texture, angle, kind)
	local c, s = math.cos(angle) * CELL, math.sin(angle) * CELL
	local middle, wide = (kind - 0.5) / 4, 0.25
	texture:SetTexCoord(middle + (-c - s) * wide, 0.5 + (s - c), middle + (-c + s) * wide, 0.5 + (s + c),
		middle + (c - s) * wide, 0.5 + (-s - c), middle + (c + s) * wide, 0.5 + (-s + c))
end

local function Put(texture, x, y, w, h, alpha)
	if alpha < 0.02 or w < 0.5 or h < 0.5 then return texture:Hide() end
	texture:SetSize(w, h)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", root, "CENTER", x, y)
	texture:SetAlpha(math.min(1, alpha))
	texture:Show()
end

local function Unfold()
	root.behind:Hide()
	for _, list in ipairs({ root.flows, root.rings, root.rays }) do
		for _, texture in ipairs(list) do texture:Hide() end
	end
	for _, piece in ipairs(root.stream) do piece.texture:Hide() end
end

local function Hide()
	Unfold()
	root.dark:Hide()
	root.flash:Hide()
	for _, texture in ipairs(root.waves) do texture:Hide() end
	for _, texture in ipairs(root.closing) do texture:Hide() end
	root.full:Hide()
end

-- A piece starts again somewhere else.
local function Fresh(piece)
	piece.kind = math.random(4)
	piece.a, piece.v = random(0, TURN), random(0.75, 1.25)
	piece.t = 0 -- the way it has gone, 0 to 1
	piece.turn, piece.way = random(0, TURN), math.random(2) == 1 and 1 or -1
	piece.sway = random(0, TURN)
end

local function Dress(texture, piece, x, y, alpha, size, time)
	local width = size
	if look.flip then width = size * (0.25 + 0.75 * math.abs(math.cos(piece.sway + time * 2.2 * piece.v))) end
	local angle = look.aim and math.atan2(x, -y) + math.pi or look.spin == 0 and 0 or piece.turn + time * (look.spin or 0) * piece.way
	if look.spin and look.spin > 0 and look.spin < 1 then angle = math.sin(piece.turn + time * look.spin * 2) * 0.6 end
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
-- the whole picture is on the screen, across: how much wider than high. x, y: where its middle is.
local function Spread(texture, angle, size, wide, high, across, x, y)
	local c, s = math.cos(angle) / size, math.sin(angle) / size
	local function at(px, py)
		px, py = (px - x) / across, py + y
		return 0.5 + px * c - py * s, 0.5 + px * s + py * c
	end
	local ax, ay = at(-wide / 2, -high / 2)
	local bx, by = at(-wide / 2, high / 2)
	local cx, cy = at(wide / 2, -high / 2)
	local dx, dy = at(wide / 2, high / 2)
	texture:SetTexCoord(ax, ay, bx, by, cx, cy, dx, dy)
end

-- The beats. how: 0 to 1, how much of the cast is done. Returns how far it is closed, and how strong the last beat still is.
local function Beat(how)
	local at = BEATS * how ^ (1 / FASTER)
	local n = math.min(BEATS - 1, math.floor(at))
	local part = at - n
	return (n + 0.6 * (1 - (1 - part) ^ 3) + 0.4 * part) / BEATS, math.max(0, 1 - part * 1.5) ^ 2
end

-- light: how bright the energy is beside the rest.
-- front: how large the opening is, in heights of the screen. across: how much wider than high. strength: 0 to 1, how bright.
-- The energy winds into the middle: each layer gets smaller and turns with it, and a new one follows from outside.
function Home:Portal(front, across, strength, alpha, outward, light)
	local wide, high = Screen()
	if not wide then return Unfold() end
	front = math.max(0.004, front)
	-- What has a hole larger than the whole screen is not drawn: that would only cost time.
	local corner = math.sqrt((wide / high / 2 / across) ^ 2 + 0.25)
	local function show(texture, part, hole, angle, light)
		local seen = hole < corner and light > 0.01
		if seen then
			Spread(texture, angle, hole / part * high, wide, high, across, 0, 0)
			texture:SetAlpha(math.min(1, light))
		end
		texture:SetShown(seen)
	end
	show(root.behind, HOLES.dark, front, 0, alpha)
	local clear = math.max(1, front * 1.05 / HOLES.dark * high)
	root.free:SetSize(clear * across, clear)
	for i, texture in ipairs(root.flows) do
		local at = stream + i / FLOWS
		local t = at % 1
		local far = outward and t or 1 - t
		show(texture, HOLES.flow, front * (0.9 + 3 * far ^ 1.5), far * 1.6 - math.floor(at) * 2.4 - i * 1.3 - stream * 0.8,
			math.sin(math.pi * t) ^ 0.7 * (0.7 + 0.3 * strength) * alpha * (light or 1))
	end
	for i, texture in ipairs(root.rings) do
		show(texture, HOLES.ring, front * (0.94 + 0.07 * i), i * 2 - stream * (i == 1 and 2.1 or 3.4), (i == 1 and 0.75 + 0.25 * strength or 0.3 + 0.7 * strength) * alpha)
	end
end

-- While it closes: the opening after how much of the cast, and how strong the last beat still is
local function Closing(how, time)
	local closed, strength = Beat(how)
	local wide, high = Screen()
	local across = wide and 1 + (wide / high - 1) * ROUND * (1 - closed) ^ 0.8 or 1
	return FIRST * (FINAL / FIRST) ^ closed * (1 + 0.012 * math.sin(time * 4)), across, strength
end

-- The end of the cast: the shape of the specialization comes in from outside of the screen, larger than it, and closes around
-- the character with the beats. how: how much of the cast is done; shut: 0 to 1, at last it falls into the middle.
local function Closes(how, strength, shut)
	local _, high = Screen()
	local t = (how - TAKES) / (1 - TAKES)
	for i, texture in ipairs(root.closing) do
		local own = t - (i - 1) * 0.16
		if not high or own <= 0 then texture:Hide() else
			local size = high * (1.65 + (i - 1) * 0.75 + 2.6 * (1 - math.min(1, own / 0.6)) ^ 2) * (1 - shut * shut) ^ 1.5
			Put(texture, 0, 0, size, size, math.min(1, own * 5) * (0.7 + 0.3 * strength) * (i == 1 and 1 or 0.55))
		end
	end
end

-- The shape filled with energy, over the whole screen, where it is dark. t: 0 to 1
local function Full(t)
	local _, high = Screen()
	if not high or t <= 0 or t >= 1 then return root.full:Hide() end
	local pop = 1 - (1 - math.min(1, t / 0.22)) ^ 3
	local size = high * (0.1 + 1.3 * pop + 0.12 * t + 4.5 * math.max(0, t - 0.6) ^ 1.6)
	Put(root.full, 0, 0, size, size, math.min(1, (1 - t) / 0.4))
end

-- Streaks of light, inward or outward. strength: 0 to 1
local function Rays(time, speed, strength, outward)
	local wide, high = Screen()
	if not (db.light and wide) or strength <= 0 then
		for _, texture in ipairs(root.rays) do texture:Hide() end
		return
	end
	for i, texture in ipairs(root.rays) do
		local t = (time * speed + i / 2) % 1
		local far = outward and t or 1 - t
		Spread(texture, i * 1.7 + math.floor(time * speed + i / 2) * 2.4, high * (1.9 + 3.2 * far ^ 1.5), wide, high, 1.2, 0, 0) -- never so small that they reach the character
		texture:SetAlpha(math.min(1, math.sin(math.pi * t) * strength))
		texture:Show()
	end
end

-- Pieces from the edge of the screen are torn in and get smaller. They are gone before they reach the character.
local function Torn(how, shut, dt, time)
	local wide = Screen()
	if not (db.pieces and sheet and wide) then return end
	local reach = math.max(wide, 768) * 0.56 / scale
	for i, piece in ipairs(root.stream) do
		piece.t = piece.t + (0.35 + 0.9 * how + 2.5 * shut) * piece.v * dt
		if piece.t >= 1 then Fresh(piece) end
		if i > STREAM * (0.35 + how) and piece.t < 0.05 then piece.texture:Hide() else
			local far = 1 - (1 - KEEP) * piece.t ^ 1.6
			local a = piece.a + piece.t * piece.t * 2.6
			local alpha = math.min(1, piece.t / 0.12, (far - KEEP) * 5) * (1 - shut)
			Dress(piece.texture, piece, math.cos(a) * reach * far, math.sin(a) * reach * 0.62 * far, alpha, SIZE * (0.25 + 2.3 * far) * (1 + 0.9 * math.max(0, how - TAKES) / (1 - TAKES)), time) -- at the end they are huge
		end
	end
end

-- And away again to the edge, all at once
local function Scatter(t, time)
	local wide = Screen()
	if not (db.pieces and sheet and wide) then return end
	local reach = math.max(wide, 768) * 0.62 / scale
	for i, piece in ipairs(root.stream) do
		local far = KEEP + (1 - KEEP) * (1 - (1 - math.min(1, t * piece.v)) ^ 2.5)
		local a = i / STREAM * TURN + piece.v * 3
		Dress(piece.texture, piece, math.cos(a) * reach * far, math.sin(a) * reach * 0.62 * far, math.min(1, t * 8, (1 - t) * 2.5), SIZE * (0.6 + 3.6 * far), time)
	end
end

-- The wave: the shape of the specialization in light, one after the other, over the whole screen. from: how large it begins
local function Waves(t, from)
	local _, high = Screen()
	for i, texture in ipairs(root.waves) do
		local own = (t - (i - 1) * 0.13) / 0.74
		if not (db.light and high) or own <= 0 or own >= 1 then texture:Hide() else
			local size = high * (from + 3.6 * own ^ 1.4)
			Put(texture, 0, 0, size, size, (1 - own) ^ 1.3 * (1.1 - i * 0.2))
		end
	end
end

local function Flash(alpha)
	if not db.light or alpha <= 0.01 then return root.flash:Hide() end
	root.flash:SetAlpha(math.min(1, alpha))
	root.flash:Show()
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

function Home:Cast(now, dt)
	local time = now - began
	local how = math.min(1, time / length)
	if db.fold then
		-- At once: it comes in from outside of the screen
		local out = 1 + (OUTSIDE - 1) * (1 - math.min(1, time / STRIKE)) ^ 3
		local front, across, strength = Closing(how, time)
		folded = how
		stream = stream + dt * (0.35 + 0.5 * how + 0.35 * strength)
		self:Portal(front * out, across, strength, 1, false, 1 - 0.68 * math.max(0, math.min(1, (how - TAKES) / 0.1))) -- its shape outshines the energy
		Rays(time, 0.75 + 0.9 * how, 0.25 + 0.3 * how + 0.35 * strength)
		Torn(how, 0, dt, time)
		Closes(how, strength, 0)
		Flash(0.3 * (1 - time / STRIKE))
	end
	if example and time >= length then self:Leave() elseif time > length + LATE then self:Break() end
end

-- Broken off: it opens again.
function Home:Break()
	if phase ~= "cast" then return end
	if not db.fold then return self:Stop() end
	Hide()
	Start(GetTime(), "fall")
	cast = nil
	self:Fall(GetTime(), 0)
end

function Home:Fall(now, dt)
	local t = (now - began) / REOPEN
	if t >= 1 then return self:Stop() end
	local front, across = Closing(folded, 0)
	stream = stream + dt * 1.2
	self:Portal(front * (1 + 6 * t ^ 1.6), across, 0, 1 - t ^ 3, true)
end

-- The cast is done: it falls shut in the middle, with a flash and a wave, and stays dark until the arrival.
function Home:Leave()
	if phase ~= "cast" then return end
	if not db.fold and not db.arrive then return self:Stop() end
	Start(GetTime(), "shut")
end

function Home:Shut(now, dt)
	local time = now - began
	local alpha
	if db.fold then
		local t = math.min(1, time / SHUT)
		if t < 1 then
			local front, across = Closing(1, 0)
			stream = stream + dt * 2
			self:Portal(front * (1 - t * t) ^ 1.5, across, 1, 1, false, 0.32)
			Rays(length + time, 2.2, 1)
			Closes(1, 1, t)
			return Torn(1, t, dt, now)
		end
		Unfold()
		local after = (time - SHUT) / BURST
		alpha = db.arrive and 1 or math.min(1, (1 - after) / 0.35)
		for _, texture in ipairs(root.closing) do texture:Hide() end
		Full(after)
		Waves(after, 0.15)
		Flash(0.8 * (1 - after * 2.2) ^ 2 * (after < 0.45 and 1 or 0))
		if after < 1 then
			Scatter(after, now)
			Rays(after * BURST, 1.1, 1.2 * (1 - after), true)
		end
	else
		alpha = math.min(1, time / DARKEN) -- without the portal it only gets dark
	end
	if alpha <= 0 and time > SHUT then return self:Stop() end
	root.dark:SetAlpha(alpha)
	root.dark:Show()
	if time > (loading and LONGEST or AWAY) then self:Arrive() end
end

-- After the loading screen, or a moment after the cast if there was none.
function Home:Arrive()
	if phase ~= "shut" then return end
	cast, loading = nil, false
	if not db.arrive then return self:Stop() end
	Hide()
	Start(GetTime(), "open")
	self:Open(GetTime(), 0)
end

function Home:Open(now, dt)
	local time = now - began
	local wide, high = Screen()
	if time >= OPENED or not wide then return self:Stop() end
	-- First its shape stands in the dark once more, and the portal opens out of it
	local intro = db.fold and INTRO or 0
	local open = math.max(0, time - intro)
	local drawn = 1 - (1 - math.min(1, open / DRAW)) ^ 3
	local grown = math.max(0, open - DRAW) / (OPENED - intro - DRAW)
	stream = stream + dt * 1.1
	self:Portal(0.01 + 0.36 * drawn + 1.5 * grown ^ 1.7, 1 + (wide / high - 1) * ROUND * grown, 1 - grown, math.min(1, (OPENED - time) / 0.45), true)
	if not db.fold then return end
	if open <= 0 then Full(0.6 * time / INTRO) else root.full:Hide() end
	Waves(open / 1.1, 1.3) -- around the character, not over him
	Flash(0.5 * math.max(0, 1 - time / 0.35) ^ 2)
	local t = open / 1.4
	Rays(time, 0.9, 1 - t, true)
	if open > 0 and t < 1 then Scatter(t, now) else for _, piece in ipairs(root.stream) do piece.texture:Hide() end end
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

function Home:Begin(seconds)
	if not enabled or not look or Fighting() then return end
	if not root then self:Create() end
	self:Paint()
	Hide()
	for _, piece in ipairs(root.stream) do Fresh(piece) end
	folded, stream = 0, 0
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
	LOADING_SCREEN_ENABLED = function() if phase == "shut" then loading = true end end,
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
	for _, piece in ipairs(root.stream) do piece.texture:SetTexture(sheet, "CLAMP", "CLAMP") end
	local r, g, b = Skin.Color(theme, "glow")
	root.dark:SetColorTexture(0.012 + r * 0.02, 0.012 + g * 0.02, 0.012 + b * 0.02, 1)
	local shared = MEDIA .. "Shared\\"
	root.behind:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP") -- CLAMP: the color at the edge of the picture goes on over the whole screen
	root.free:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP")
	root.behind:SetVertexColor(0.012 + r * 0.05, 0.012 + g * 0.05, 0.012 + b * 0.05)
	local bright = theme.colors and theme.colors.accent and { Skin.Color(theme, "accent") } or { r, g, b }
	for i, texture in ipairs(root.flows) do
		texture:SetTexture(shared .. FOLD[look.fold or "Flow"], "CLAMP", "CLAMP")
		local own = i % 2 == 0 and bright or { r, g, b } -- two colors, one layer after the other
		texture:SetVertexColor(own[1], own[2], own[3])
	end
	for i, texture in ipairs(root.rings) do
		texture:SetTexture(shared .. RING, "CLAMP", "CLAMP")
		local white = i == 1 and 0.28 or 0.05 -- the inner one is hotter
		texture:SetVertexColor(white + r * (1 - white), white + g * (1 - white), white + b * (1 - white))
	end
	for _, texture in ipairs(root.rays) do
		texture:SetTexture(shared .. RAYS, "CLAMP", "CLAMP")
		texture:SetVertexColor(0.35 + bright[1] * 0.65, 0.35 + bright[2] * 0.65, 0.35 + bright[3] * 0.65)
	end
	for _, texture in ipairs(root.waves) do
		texture:SetTexture(shared .. FULL[look[1]], "CLAMP", "CLAMP")
		texture:SetVertexColor(0.25 + r * 0.75, 0.25 + g * 0.75, 0.25 + b * 0.75)
	end
	for i, texture in ipairs(root.closing) do
		texture:SetTexture(shared .. FULL[look[1]], "CLAMP", "CLAMP")
		local own = i == 2 and bright or { r, g, b }
		texture:SetVertexColor(0.12 + own[1] * 0.88, 0.12 + own[2] * 0.88, 0.12 + own[3] * 0.88)
	end
	root.full:SetTexture(shared .. FULL[look[1]], "CLAMP", "CLAMP")
	root.full:SetVertexColor(0.12 + r * 0.88, 0.12 + g * 0.88, 0.12 + b * 0.88)
	root.flash:SetColorTexture(r, g, b, 1)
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
function Home:ApplyTheme(now, class, key)
	theme = now
	local own = theme ~= ns.Neutral and class and LOOKS[class]
	key = own and (own[key] and key ~= "first" and key or own.first)
	look = key and own[key] or nil
	sheet = key and SHEET:format(class, key) or nil
	if not look then self:Stop() elseif phase then self:Paint() end
end

ns.Components:Register(Home)
