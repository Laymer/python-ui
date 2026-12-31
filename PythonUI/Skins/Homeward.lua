-- Component "homeward": the end of the cast of the hearthstone. The whole world folds together: rings of blades close from
-- the edge of the screen into the middle, with pieces of the art of the specialization, and snap shut in its own shape.
-- After the arrival the dark opens in that shape again. Nothing is drawn around the character. All of it lies below the
-- interface, and nothing of it takes a click. The art comes from tools/art/homeward.py.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Home = {
	id = "homeward", title = "Hearthstone",
	defaults = { enabled = true, scale = 1, pieces = true, fold = true, arrive = true },
	options = {
		{ key = "fold", label = "The world folds together", type = "toggle", tooltip = "In the last seconds of the cast, blades close from the edge of the screen and pull everything into the middle. Your bars and windows stay in sight." },
		{ key = "pieces", label = "Pieces from the edge", type = "toggle", tooltip = "Leaves, blades, embers or feathers are pulled in with it: each specialization has its own." },
		{ key = "arrive", label = "The dark opens on arrival", type = "toggle", tooltip = "The world gets dark when you leave and opens again in a shape of your specialization. Your bars and windows stay in sight." },
	},
}

local STONE, ITEM = 8690, 6948       -- the spell of the hearthstone and the stone itself
local SPELLS = { [STONE] = true, [556] = true } -- and the Astral Recall of the shamans
local LENGTH = 10                    -- seconds, if the game does not tell
local CELL, SIZE = 0.46, 48          -- half of the part of a cell that is shown (more would show its neighbors), its size
local DARKEN = 0.45                  -- seconds
local AWAY, LONGEST = 1.7, 20        -- without a loading screen the player has arrived after that; and never dark for longer
local LATE = 0.6                     -- so long after its end the game may still say what became of the cast
local DRAW, GROW, OPENED = 0.3, 0.38, 1.6 -- the opening: drawn in, starts to grow, and everything is over
local LIGHT = 0.8                    -- the strength of its edge
local EXAMPLE = 7                    -- seconds of the example in the settings
local FOLDING, PART = 5.6, 0.7       -- the folding takes the last seconds of the cast, but not more than this part of it
local SHUT, REOPEN = 0.32, 0.55      -- after the cast it snaps shut; when it is broken off, everything springs open again
local SHEETS = 4                     -- rings of blades, one behind the other
local HOLE = 0.26                    -- how much of their picture the hole takes (tools/art/homeward.py)
local OUTSIDE, STEP = 1.3, 0.72      -- where they start, in heights of the screen, and how much smaller each next one ends
local ENDS = 0.46                    -- the hole of the first one at the end of the cast
local STREAM = 34                    -- pieces that are torn in from the edge
local KEEP = 0.24                    -- they are gone this far from the middle: that is where the character stands
local TURN = 2 * math.pi
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\"
local SHEET = MEDIA .. "Resources\\Homeward_%s_%s.tga"

-- In which shape it closes and opens, and the kind of the blades. spin: how fast they turn; flip: they show their narrow side in between.
local OPEN = {
	Cut = "OpenCut.tga", Cross = "OpenCross.tga", Shield = "OpenShield.tga", Gate = "OpenGate.tga", Sun = "OpenSun.tga", Star = "OpenStar.tga",
	Arrow = "OpenArrow.tga", Iris = "OpenIris.tga", Jaw = "OpenJaw.tga", Drop = "OpenDrop.tga", Wings = "OpenWings.tga", Eye = "OpenEye.tga",
	Bolt = "OpenBolt.tga", Gust = "OpenGust.tga", Diamond = "OpenDiamond.tga", Flame = "OpenFlame.tga", Flake = "OpenFlake.tga",
	Portal = "OpenPortal.tga", Crack = "OpenCrack.tga", Moon = "OpenMoon.tga", Claws = "OpenClaws.tga", Leaf = "OpenLeaf.tga",
}
local RIM = {
	Cut = "RimCut.tga", Cross = "RimCross.tga", Shield = "RimShield.tga", Gate = "RimGate.tga", Sun = "RimSun.tga", Star = "RimStar.tga",
	Arrow = "RimArrow.tga", Iris = "RimIris.tga", Jaw = "RimJaw.tga", Drop = "RimDrop.tga", Wings = "RimWings.tga", Eye = "RimEye.tga",
	Bolt = "RimBolt.tga", Gust = "RimGust.tga", Diamond = "RimDiamond.tga", Flame = "RimFlame.tga", Flake = "RimFlake.tga",
	Portal = "RimPortal.tga", Crack = "RimCrack.tga", Moon = "RimMoon.tga", Claws = "RimClaws.tga", Leaf = "RimLeaf.tga",
}
local FOLD = { Swirl = "FoldSwirl.tga", Blade = "FoldBlade.tga", Torn = "FoldTorn.tga" }
local BEHIND = "FoldDark.tga"
local LOOKS = {
	WARRIOR = { first = "ARMS", ARMS = { "Cut", fold = "Blade", spin = 0 }, FURY = { "Cross", fold = "Blade", spin = 5 }, PROTECTION = { "Shield", fold = "Blade", spin = 0.4 } },
	PALADIN = { first = "RETRIBUTION", HOLY = { "Gate", spin = 0.6 }, PROTECTION = { "Sun", fold = "Blade", spin = 0, flip = true }, RETRIBUTION = { "Star", fold = "Blade", spin = 1.2 } },
	HUNTER = { first = "BEASTMASTERY", BEASTMASTERY = { "Arrow", fold = "Blade", spin = 1.6, flip = true }, MARKSMANSHIP = { "Iris", fold = "Blade", aim = true }, SURVIVAL = { "Jaw", fold = "Blade", spin = 1.8 } },
	ROGUE = { first = "COMBAT", ASSASSINATION = { "Drop", fold = "Torn", spin = 0.2 }, COMBAT = { "Cut", fold = "Blade", spin = 0, flip = true }, SUBTLETY = { "Wings", fold = "Torn", spin = 0.7 } },
	PRIEST = { first = "HOLY", DISCIPLINE = { "Shield", spin = 0, flip = true }, HOLY = { "Star", spin = 0.3 }, SHADOW = { "Eye", fold = "Torn", spin = 0.9 } },
	SHAMAN = { first = "ENHANCEMENT", ELEMENTAL = { "Bolt", fold = "Torn", spin = 0 }, ENHANCEMENT = { "Gust", spin = 2.4 }, RESTORATION = { "Drop", spin = 0.2 } },
	MAGE = { first = "FROST", ARCANE = { "Diamond", spin = 1 }, FIRE = { "Flame", fold = "Torn", spin = 0.4 }, FROST = { "Flake", spin = 1.4 } },
	WARLOCK = { first = "DESTRUCTION", AFFLICTION = { "Eye", fold = "Torn", spin = 0.3 }, DEMONOLOGY = { "Portal", fold = "Torn", spin = 1.1 }, DESTRUCTION = { "Crack", fold = "Torn", spin = 1.8 } },
	DRUID = { first = "FERAL", BALANCE = { "Moon", spin = 0.5 }, FERAL = { "Claws", fold = "Torn", spin = 2.2, flip = true }, RESTORATION = { "Leaf", spin = 1.5, flip = true } },
}
Home.LOOKS, Home.OPEN, Home.RIM, Home.FOLD, Home.BEHIND = LOOKS, OPEN, RIM, FOLD, BEHIND

local db, theme, look, sheet
local enabled, scale = false, 1
local root
local phase                          -- nil, "cast", "fall", "shut" or "open"
local began, length = 0, LENGTH      -- of the phase, and of the cast
local cast                           -- the one that is shown, as the game names it
local loading, example = false, false
local last = 0
local folded, from = 0, 0             -- how far the world is folded together, 0 to 1, and how far it was when the cast broke off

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
	root.torn = root:CreateTexture(nil, "BACKGROUND", nil, -8)
	root.torn:SetAllPoints(root)
	root.hole = root:CreateMaskTexture()
	root.torn:AddMaskTexture(root.hole)
	root.rim = root:CreateTexture(nil, "BACKGROUND", nil, -7)
	root.sheets = {}
	root.behind = root:CreateTexture(nil, "BACKGROUND", nil, -7)
	root.behind:SetAllPoints(root)
	for i = 1, SHEETS + 2 do -- and the last one in the shape of the specialization, with its edge
		root.sheets[i] = root:CreateTexture(nil, "BACKGROUND", nil, i - 7)
		root.sheets[i]:SetAllPoints(root)
	end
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

local function Hide()
	root.dark:Hide()
	root.torn:Hide()
	root.rim:Hide()
	root.behind:Hide()
	for _, texture in ipairs(root.sheets) do texture:Hide() end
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
	if look.flip then width = size * (0.25 + 0.75 * math.abs(math.cos(piece.sway + time * 2.2 * piece.v))) end
	local angle = look.aim and math.atan2(x, -y) + math.pi or look.spin == 0 and 0 or piece.turn + time * (look.spin or 0) * piece.way
	if look.spin and look.spin > 0 and look.spin < 1 then angle = math.sin(piece.turn + time * look.spin * 2) * 0.6 end
	Turn(texture, -angle, piece.kind)
	Put(texture, x * scale, y * scale, width * scale, size * scale, alpha)
end

---------------------------------------------------------------------------
-- The world folds together
---------------------------------------------------------------------------

-- A picture that fills the screen: around its middle it shows the hole, and its edge goes on over the rest. size: how large
-- the whole picture is on the screen.
local function Spread(texture, angle, size, wide, high)
	local c, s = math.cos(angle) / size, math.sin(angle) / size
	local x, y = wide / 2, high / 2
	local function at(px, py) return 0.5 + px * c - py * s, 0.5 + px * s + py * c end
	local ax, ay = at(-x, -y)
	local bx, by = at(-x, y)
	local cx, cy = at(x, -y)
	local dx, dy = at(x, y)
	texture:SetTexCoord(ax, ay, bx, by, cx, cy, dx, dy)
end

-- how: 0 is open, 1 the end of the cast. shut: 0 to 1, the hole that is left closes. Every sheet shrinks evenly for the eye:
-- the world seems to fall into the middle.
function Home:Fold(how, shut)
	local wide, high = root:GetWidth(), root:GetHeight()
	if how <= 0 or not ns:Readable(wide) or not ns:Readable(high) or type(wide) ~= "number" or type(high) ~= "number" or wide <= 0 or high <= 0 then
		root.behind:Hide()
		for _, texture in ipairs(root.sheets) do texture:Hide() end
		return
	end
	local start = OUTSIDE * math.max(1, wide / high / 1.78) -- also on a very wide screen it begins outside
	local left = math.max(0.004, (1 - shut) ^ 1.6)
	for i = 1, SHEETS do
		local late = (i - 1) * 0.13
		local t = Skin.Clamp((how - late) / (1 - late), 0, 1, 0)
		local texture = root.sheets[i]
		if t <= 0 then texture:Hide() else
			local gone = t ^ 1.7
			local hole = start * (ENDS * STEP ^ (i - 1) / start) ^ gone * left
			if i == 1 then
				Spread(root.behind, 0, hole * 1.35 / HOLE * high, wide, high)
				root.behind:SetAlpha(math.min(1, t * 6))
				root.behind:Show()
			end
			Spread(texture, (gone * 2.4 + shut * 1.6 + i * 0.5) * (1 + i * 0.12), hole / HOLE * high, wide, high)
			texture:SetAlpha(math.min(1, t * 6) * (0.7 + 0.3 * i / SHEETS))
			texture:Show()
		end
	end
	local t = Skin.Clamp((how - 0.88) / 0.12, 0, 1, 0)
	for i = SHEETS + 1, SHEETS + 2 do
		local texture = root.sheets[i]
		if t <= 0 then texture:Hide() else
			Spread(texture, (1 - t) * 0.8, high * (1.3 - 0.45 * t) * left, wide, high)
			texture:SetAlpha(math.min(1, t * 1.6) * (i > SHEETS + 1 and LIGHT or 1))
			texture:Show()
		end
	end
end

-- Pieces from the edge of the screen are torn in and get smaller. They are gone before they reach the character.
local function Torn(how, shut, dt, time)
	if not (db.pieces and sheet) then return end
	local wide = root:GetWidth()
	if not ns:Readable(wide) or type(wide) ~= "number" then return end
	local reach = math.max(wide, 768) * 0.56 / scale
	for i, piece in ipairs(root.stream) do
		piece.t = piece.t + (0.35 + 1.1 * how + 2.5 * shut) * piece.v * dt
		if piece.t >= 1 then Fresh(piece) end
		if i > STREAM * how * 1.3 and piece.t < 0.05 then piece.texture:Hide() else
			local far = 1 - (1 - KEEP) * piece.t ^ 1.6
			local a = piece.a + piece.t * piece.t * 2.6
			local alpha = math.min(1, piece.t / 0.15, (far - KEEP) * 5) * math.min(1, how * 4) * (1 - shut)
			Dress(piece.texture, piece, math.cos(a) * reach * far, math.sin(a) * reach * 0.62 * far, alpha, SIZE * (0.25 + 1.7 * far), time)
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

function Home:Cast(now, dt)
	local time = now - began
	if db.fold then
		local folding = math.min(FOLDING, length * PART)
		folded = Skin.Clamp((time - length + folding) / folding, 0, 1, 0)
		self:Fold(folded, 0)
		if folded > 0 then Torn(folded, 0, dt, time) end
	end
	if example and time >= length then self:Leave() elseif time > length + LATE then self:Break() end
end

local function Unfold()
	root.behind:Hide()
	for _, texture in ipairs(root.sheets) do texture:Hide() end
	for _, piece in ipairs(root.stream) do piece.texture:Hide() end
end

-- Broken off: everything springs open again.
function Home:Break()
	if phase ~= "cast" then return end
	if folded <= 0 then return self:Stop() end
	Unfold()
	Start(GetTime(), "fall")
	cast, from = nil, folded
	self:Fold(from, 0)
end

function Home:Fall(now)
	local t = (now - began) / REOPEN
	if t >= 1 then return self:Stop() end
	self:Fold(from * (1 - t) ^ 1.5, 0)
end

-- The cast is done: it snaps shut in the middle, and stays dark until the arrival.
function Home:Leave()
	if phase ~= "cast" then return end
	if folded <= 0 and not db.arrive then return self:Stop() end
	Start(GetTime(), "shut")
end

function Home:Shut(now, dt)
	local time = now - began
	local alpha
	if folded > 0 then
		local t = math.min(1, time / SHUT)
		if t < 1 then
			self:Fold(math.max(folded, 0.9), t)
			return Torn(1, t, dt, now)
		end
		Unfold()
		alpha = db.arrive and 1 or 1 - (time - SHUT) / DARKEN
	else
		alpha = math.min(1, time / DARKEN) -- without the blades it only gets dark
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
	self:Open(GetTime())
end

function Home:Open(now)
	local time = now - began
	if time >= OPENED then return self:Stop() end
	local height = root:GetHeight()
	if not ns:Readable(height) or type(height) ~= "number" or height <= 0 then return self:Stop() end
	local drawn = math.min(1, time / DRAW)
	drawn = 1 - (1 - drawn) ^ 2
	local grown = math.max(0, time - GROW)
	local size = height * (0.12 + 0.68 * drawn + 5.2 * grown ^ 1.8)
	local alpha = math.min(1, (OPENED - time) / 0.5)
	root.hole:SetSize(size, size)
	root.torn:SetAlpha(alpha)
	root.torn:Show()
	Put(root.rim, 0, 0, size, size, LIGHT * math.max(0, 1 - grown / 0.7))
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
	folded, from = 0, 0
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
	for _, texture in ipairs({ root.dark, root.torn }) do texture:SetColorTexture(0.012 + r * 0.02, 0.012 + g * 0.02, 0.012 + b * 0.02, 1) end
	local shared = MEDIA .. "Shared\\"
	root.hole:SetTexture(shared .. OPEN[look[1]], "CLAMP", "CLAMP")
	root.hole:ClearAllPoints()
	root.hole:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.rim:SetTexture(shared .. RIM[look[1]], "CLAMP", "CLAMP")
	root.rim:SetVertexColor(r, g, b)
	root.behind:SetTexture(shared .. BEHIND, "CLAMP", "CLAMP")
	root.behind:SetVertexColor(0.012 + r * 0.03, 0.012 + g * 0.03, 0.012 + b * 0.03)
	for i, texture in ipairs(root.sheets) do -- CLAMP: the color at the edge of the picture goes on over the whole screen
		texture:SetTexture(shared .. (i <= SHEETS and FOLD[look.fold or "Swirl"] or i == SHEETS + 1 and OPEN[look[1]] or RIM[look[1]]), "CLAMP", "CLAMP")
		if i <= SHEETS then
			local light = 0.34 + 0.09 * i -- the nearer to the middle, the brighter
			texture:SetVertexColor(r * light, g * light, b * light)
		elseif i == SHEETS + 1 then texture:SetVertexColor(0.012 + r * 0.02, 0.012 + g * 0.02, 0.012 + b * 0.02)
		else texture:SetVertexColor(r, g, b) end
	end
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
