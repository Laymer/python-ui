-- Component "homeward": the way home. While the hearthstone is cast, one calm movement from the first moment to the arrival:
-- dusk in the color of the specialization comes in from the edges of the screen, light winds slowly into the middle, and a
-- wreath of the shape of the specialization, like a carved circle of runes, turns around the opening that gets smaller.
-- When it has closed, the sign of the hearth lights up warmly in it. After the arrival it opens again, as calmly. There
-- are no beats and no flashes, and nothing is drawn over the character while it is to be seen. All of it lies below the
-- interface, and nothing of it takes a click. The art comes from tools/art/homeward.py.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Home = {
	id = "homeward", title = "Hearthstone",
	defaults = { enabled = true, scale = 1, pieces = true, fold = true, sign = true, light = true, arrive = true },
	options = {
		{ key = "fold", label = "A portal closes around you", type = "toggle", tooltip = "While you cast, light winds calmly from the edges of the screen into the middle. Your bars and windows stay in sight." },
		{ key = "sign", label = "Wreath of your specialization", type = "toggle", tooltip = "A wreath of its shape turns slowly around the portal, like a carved circle of runes." },
		{ key = "pieces", label = "Pieces from the edge", type = "toggle", tooltip = "Leaves, blades, embers or feathers drift along with the light: each specialization has its own." },
		{ key = "light", label = "Warm light of the hearth", type = "toggle", tooltip = "The sign of the hearth lights up in the portal when it has closed." },
		{ key = "arrive", label = "The portal opens on arrival", type = "toggle", tooltip = "The world gets dark when you leave and a portal opens in it when you arrive. Your bars and windows stay in sight." },
	},
}

local STONE, ITEM = 8690, 6948       -- the spell of the hearthstone and the stone itself
local SPELLS = { [STONE] = true, [556] = true } -- and the Astral Recall of the shamans
local LENGTH = 10                    -- seconds, if the game does not tell
local CELL, SIZE = 0.46, 48          -- half of the part of a cell that is shown (more would show its neighbors), its size
local DARKEN = 0.9                   -- seconds
local AWAY, LONGEST = 2.4, 20        -- without a loading screen the player has arrived after that; and never dark for longer
local LATE = 0.6                     -- so long after its end the game may still say what became of the cast
local OPENED = 3.2                   -- seconds in which it opens after the arrival
local EXAMPLE = 7                    -- seconds of the example in the settings
local SHUT, REOPEN = 1.1, 1.2        -- after the cast it closes; when it is broken off, it opens again
local FLOWS = 5                      -- so many layers of light, one follows the other
local HOLES = { dark = 0.26, flow = 0.12, sign = 0.2 } -- how much of their picture the hole takes (tools/art/homeward.py)
local FIRST, FINAL = 0.47, 0.2       -- the opening, in heights of the screen: soon after the start, and at the end
local COMES = 0.9                    -- seconds in which the dusk comes in from outside of the screen; it is to be seen at once
local ROUND = 0.8                    -- so much of the way the opening follows the shape of the screen: it comes from all four edges
local WREATH = 0.98                  -- how large the wreath stays when the opening gets smaller than it
local STREAM = 34                    -- pieces that drift in from the edge
local KEEP = 0.3                     -- they are gone this far from the middle: that is where the character stands
local TURN = 2 * math.pi
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\"
local SHEET = MEDIA .. "Resources\\Homeward_%s_%s.tga"

-- The shape of the wreath, and the kind of the light. spin: how fast the pieces turn; flip: they show their narrow side in
-- between.
local SIGN = {
	Cut = "SignCut.tga", Cross = "SignCross.tga", Shield = "SignShield.tga", Gate = "SignGate.tga", Sun = "SignSun.tga", Star = "SignStar.tga",
	Arrow = "SignArrow.tga", Iris = "SignIris.tga", Jaw = "SignJaw.tga", Drop = "SignDrop.tga", Wings = "SignWings.tga", Eye = "SignEye.tga",
	Bolt = "SignBolt.tga", Gust = "SignGust.tga", Diamond = "SignDiamond.tga", Flame = "SignFlame.tga", Flake = "SignFlake.tga",
	Portal = "SignPortal.tga", Crack = "SignCrack.tga", Moon = "SignMoon.tga", Claws = "SignClaws.tga", Leaf = "SignLeaf.tga",
}
local FOLD = { Flow = "FoldFlow.tga", Wild = "FoldWild.tga" }
local BEHIND, HEARTH = "FoldDark.tga", "FoldHearth.tga"
local RUNES = "FoldRunes.tga"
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
Home.LOOKS, Home.SIGN, Home.FOLD, Home.OTHERS = LOOKS, SIGN, FOLD, { BEHIND, HEARTH, RUNES }

local db, theme, look, sheet
local enabled, scale = false, 1
local root
local phase                          -- nil, "cast", "fall", "shut" or "open"
local began, length = 0, LENGTH      -- of the phase, and of the cast
local cast                           -- the one that is shown, as the game names it
local loading, example = false, false
local last, total = 0, 0             -- when it was drawn last, and for how long all of it has been running
local from = 0                       -- how large the opening was when the phase began
local opening, across = 1, 1         -- how large the opening is, in heights of the screen, and how much wider than high
local stream, wreath = 0, 0          -- how far the light has flowed, and how much of the wreath is to be seen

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
	root.flows = {}
	for i = 1, FLOWS do
		root.flows[i] = root:CreateTexture(nil, "BACKGROUND", nil, i - 8)
		root.flows[i]:SetAllPoints(root)
		root.flows[i]:SetBlendMode("ADD")
	end
	root.free = root:CreateMaskTexture() -- the opening of the portal: the hearth is not drawn over what is seen in it
	root.free:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.signs = {} -- the wreath, the runes inside of it, and a larger, fainter wreath behind; each turns against the next one
	for i = 1, 3 do
		root.signs[i] = root:CreateTexture(nil, "BORDER", nil, 4 - i)
		root.signs[i]:SetBlendMode("ADD")
	end
	root.hearth = root:CreateTexture(nil, "BORDER", nil, 4)
	root.hearth:SetBlendMode("ADD")
	root.hearth:AddMaskTexture(root.free)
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
	for _, texture in ipairs(root.flows) do texture:Hide() end
	for _, texture in ipairs(root.signs) do texture:Hide() end
	for _, piece in ipairs(root.stream) do piece.texture:Hide() end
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
	if look.flip then width = size * (0.25 + 0.75 * math.abs(math.cos(piece.sway + time * 1.1 * piece.v))) end
	local angle = look.aim and math.atan2(x, -y) + math.pi or look.spin == 0 and 0 or piece.turn + time * (look.spin or 0) * 0.45 * piece.way
	if look.spin and look.spin > 0 and look.spin < 1 then angle = math.sin(piece.turn + time * look.spin * 1.2) * 0.5 end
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
-- seen. The light winds into the middle without an end: each layer gets smaller and turns with it, and a new one follows.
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
	local calm = math.max(front, 0.1) -- the light stays large when the opening has closed
	for i, texture in ipairs(root.flows) do
		local at = stream + i / FLOWS
		local t = at % 1
		show(texture, HOLES.flow, calm * (0.85 + 3 * (1 - t) ^ 1.4), (1 - t) * 1.5 - math.floor(at) * 2.4 - i * 1.3 - time * 0.05,
			math.sin(math.pi * t) ^ 1.2 * 0.62 * alpha)
	end
	-- The wreath is as large as the opening, but it does not get smaller than the screen
	local size = math.max(front / HOLES.sign, WREATH * (1 + 0.012 * math.sin(time * 0.9))) * high
	for i, texture in ipairs(root.signs) do
		if not db.sign or sign <= 0 then texture:Hide() else
			local own = size * (i < 3 and 1 or 1.72)
			Wind(texture, (i == 1 and -0.07 or i == 2 and 0.05 or 0.04) * time)
			Put(texture, 0, 0, own * across, own, sign * alpha * (i < 3 and 0.9 or 0.28))
		end
	end
	if not db.light or warm <= 0 then root.hearth:Hide() else
		local own = high * 0.62 * (0.94 + 0.06 * warm + 0.015 * math.sin(time * 1.3))
		Wind(root.hearth, -0.16 * time)
		Put(root.hearth, 0, 0, own, own, warm * alpha * (0.9 + 0.1 * math.sin(time * 1.3)))
	end
end

-- Pieces from the edge of the screen drift along with the light and get smaller. They are gone before they reach the character.
-- alpha: of all of them. away: after the arrival they drift back out and sink a little.
local function Drift(dt, time, alpha, away)
	local wide = Screen()
	if not (db.pieces and sheet and wide) then return end
	local reach = math.max(wide, 768) * 0.58 / scale
	for _, piece in ipairs(root.stream) do
		piece.t = piece.t + (away and -0.2 or 0.105) * piece.v * dt
		if piece.t >= 1 then Fresh(piece) end
		if piece.t <= 0 then piece.texture:Hide() else
			local far = 1.08 - (1.08 - KEEP) * piece.t
			local a = piece.a + piece.t * 1.9
			local own = math.min(1, piece.t / 0.15, (1 - piece.t) / 0.2) * alpha
			local x = math.cos(a) * reach * far + math.sin(piece.sway + time * 0.7) * 9
			local y = math.sin(a) * reach * 0.62 * far + math.cos(piece.sway + time * 0.55) * 9
			if away then y = y - 26 * away * away * piece.v end
			Dress(piece.texture, piece, x, y, own, SIZE * (0.5 + 1.4 * far), time)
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
		wreath = Soft((time + 0.35) / 1.5)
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
		wreath = Toward(wreath, 1, dt)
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

function Home:Begin(seconds)
	if not enabled or not look or Fighting() then return end
	if not root then self:Create() end
	self:Paint()
	Hide()
	for i, piece in ipairs(root.stream) do
		Fresh(piece)
		piece.t = i / STREAM * 0.7 -- they are everywhere along the way from the start
	end
	opening, across, stream, wreath, total = 1, 1, 0, 0, 0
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
	for _, piece in ipairs(root.stream) do piece.texture:SetTexture(sheet, "CLAMP", "CLAMP") end
	local r, g, b = Skin.Color(theme, "glow")
	root.dark:SetColorTexture(0.015 + r * 0.05, 0.015 + g * 0.05, 0.015 + b * 0.05, 1)
	local shared = MEDIA .. "Shared\\"
	root.behind:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP") -- CLAMP: the color at the edge of the picture goes on over the whole screen
	root.free:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP")
	root.behind:SetVertexColor(0.015 + r * 0.05, 0.015 + g * 0.05, 0.015 + b * 0.05)
	local bright = theme.colors and theme.colors.accent and { Skin.Color(theme, "accent") } or { r, g, b }
	for i, texture in ipairs(root.flows) do
		texture:SetTexture(shared .. FOLD[look.fold or "Flow"], "CLAMP", "CLAMP")
		local own = i % 2 == 0 and bright or { r, g, b } -- two colors, one layer after the other
		texture:SetVertexColor(own[1] * 0.85, own[2] * 0.85, own[3] * 0.85)
	end
	for i, texture in ipairs(root.signs) do
		texture:SetTexture(shared .. (i == 2 and RUNES or SIGN[look[1]]), "CLAMP", "CLAMP")
		local pale = i < 3 and 0.3 or 0.1
		texture:SetVertexColor(pale + r * (1 - pale), pale + g * (1 - pale), pale + b * (1 - pale))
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
function Home:ApplyTheme(now, class, key)
	theme = now
	local own = theme ~= ns.Neutral and class and LOOKS[class]
	key = own and (own[key] and key ~= "first" and key or own.first)
	look = key and own[key] or nil
	sheet = key and SHEET:format(class, key) or nil
	if not look then self:Stop() elseif phase then self:Paint() end
end

ns.Components:Register(Home)
