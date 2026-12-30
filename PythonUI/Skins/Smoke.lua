-- The design of a specialization around a rectangle in two layers: smoke, leaves, runes. It stays where it is, sways a
-- little and comes and goes in the rhythm of the specialization. Behind the action bars also a light that beats with it.
--
--   local smoke = ns.Smoke.New(frame, glow)   frame: one of our own, its size is the outline. glow: with the light
--   smoke:SetGlow(r, g, b)                its color
--   smoke:Place(width, height, scale)     fits the strips around the outline
--   smoke.outside = true                  none of it lies inside the outline, where text may be
--   smoke:SetTexture(path)                a theme's barSmoke
--   smoke:SetStyle(style)                 strength and movement, see Skin.Style
--   smoke:SetCalm(part)                   1: full strength, less: fainter, as in a fight
--   smoke:SetVeil(alpha)                  0: gone, for as long as the borders are hidden
--   smoke.still = true                    it does not move: all of it at full strength
--   smoke:Draw(time)                      seconds
--
--   local ring = ns.Smoke.NewRing(frame, behind, over)   the same around a circle in the middle of the frame, with
--                                         the sublevels of its two rows in ARTWORK. ring:Place(inner, outer): radius;
--                                         ring:SetTexture(path), ring:SetStyle(style), ring:Draw(time) as above
local _, ns = ...

local Smoke = {}
Smoke.__index = Smoke
ns.Smoke = Smoke

Smoke.OPACITY = 0.62       -- of all smoke: bars, frames, minimap and portrait
Smoke.opacity, Smoke.sway = Smoke.OPACITY, 1 -- of one piece of smoke, see SetStyle

local PX = 2.2            -- texture pixels per unit (tools/art/pyart/wrap.py)
-- Smoke: two rows in one texture, seamless along the bar. Units, seconds.
local SMOKE_PERIOD = 5 * 47
local SMOKE_OUT, SMOKE_IN = 36, 8 -- how far it reaches away from the bar, and behind it
local SMOKE_ENDS = 26     -- how far a strip reaches around the corner while it fades out
local SMOKE = {
	-- body behind the art
	{ row = 0, layer = "BACKGROUND", sway = 5, swayTime = 7.3, billow = 1.6, billowTime = 5.1 },
	-- wisps over the back layer
	{ row = 1, layer = "ARTWORK", sway = 8, swayTime = 5.7, billow = 2.2, billowTime = 3.9 },
}
local LIGHT = { row = 0, layer = "BACKGROUND", sub = 1, light = true, sway = 0, swayTime = 7, billow = 0, billowTime = 5 }
local LIGHT_FILE, LIGHT_LOW, LIGHT_HIGH = "Interface\\AddOns\\PythonUI\\Media\\Shared\\BarGlow.tga", 0.25, 1 -- of its strength, between two beats and at one
local DESIGN_LOW, STORM_LOW = 0.6, 0.25 -- the same for the designs, and for lightning
local GUARD = 6 / 256     -- empty border of each row, room for the billowing

-- The outline is followed clockwise. from, to: position along an edge.
-- place: offset and size on the frame. coords: (from, out), (from, in), (to, out), (to, in)
-- in the order upper left, lower left, upper right, lower right.
local EDGES = {
	{ -- top
		place = function(from, to, _, _, out, inside) return from, -out, to - from, out + inside end,
		order = { 1, 2, 3, 4 }, gradient = "HORIZONTAL",
	},
	{ -- right
		place = function(from, to, width, _, out, inside) return width - inside, from, out + inside, to - from end,
		order = { 2, 4, 1, 3 }, gradient = "VERTICAL", flipped = true,
	},
	{ -- bottom
		place = function(from, to, width, height, out, inside) return width - to, height - inside, to - from, out + inside end,
		order = { 4, 3, 2, 1 }, gradient = "HORIZONTAL", flipped = true,
	},
	{ -- left
		place = function(from, to, _, height, out, inside) return -out, height - to, out + inside, to - from end,
		order = { 3, 1, 4, 2 }, gradient = "VERTICAL",
	},
}

local PLAIN, LIT = { SMOKE[1], SMOKE[2] }, { SMOKE[1], SMOKE[2], LIGHT }

function Smoke.New(frame, glow)
	local pieces = {}
	for _, style in ipairs(glow and LIT or PLAIN) do
		for edge = 1, 4 do
			for part = 1, 3 do
				pieces[#pieces + 1] = {
					texture = frame:CreateTexture(nil, style.layer, nil, style.sub or 0),
					style = style, edge = EDGES[edge], number = edge, part = part,
					first = CreateColor(1, 1, 1, 1), last = CreateColor(1, 1, 1, 1), -- reused, see Fade
					level = style.light and LIGHT_LOW or 1, -- how bright it is just now
				}
				if style.light then pieces[#pieces].texture:SetTexture(LIGHT_FILE, "REPEAT", "CLAMP") end
			end
		end
	end
	return setmetatable({ pieces = pieces, frame = frame }, Smoke)
end

local function Fade(piece, opacity)
	opacity = opacity * piece.level
	local from, to = piece.part == 1 and 0 or opacity, piece.part == 3 and 0 or opacity
	if piece.edge.flipped then from, to = to, from end
	piece.first.a, piece.last.a = from, to
	piece.texture:SetGradient(piece.edge.gradient, piece.first, piece.last)
end

function Smoke:Place(width, height, scale)
	local out, inside, ends = SMOKE_OUT * scale, SMOKE_IN * scale, SMOKE_ENDS * scale
	if self.outside then out, inside = out + inside, 0 end
	for _, piece in ipairs(self.pieces) do
		local length = piece.number % 2 == 1 and width or height
		local inner = math.min(ends, length / 2)
		local stops = { -ends, inner, length - inner, length + ends }
		local from, to = stops[piece.part], stops[piece.part + 1]
		piece.used = to - from > 0.5
		piece.texture:SetShown(piece.used)
		if piece.used then
			local x, y, w, h = piece.edge.place(from, to, width, height, out, inside)
			piece.texture:ClearAllPoints()
			piece.texture:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
			piece.texture:SetSize(w, h)
			Fade(piece, self.opacity)
			-- The pattern goes on from edge to edge.
			local before = (piece.number > 1 and width or 0) + (piece.number > 2 and height or 0)
				+ (piece.number > 3 and width or 0)
			piece.from, piece.to = (before + from) / (SMOKE_PERIOD * scale), (before + to) / (SMOKE_PERIOD * scale)
		end
	end
end

function Smoke:SetTexture(path)
	for _, piece in ipairs(self.pieces) do
		if not piece.style.light then piece.texture:SetTexture(path, "REPEAT", "CLAMP") end
	end
end

-- A bright color shines a fifth less than a dark one: white and gold would outshine red and purple.
function Smoke:SetGlow(r, g, b)
	self.shine = 1 - 0.2 * math.min(1, math.max(0, (0.2126 * r + 0.7152 * g + 0.0722 * b - 0.25) / 0.35))
	for _, piece in ipairs(self.pieces) do
		if piece.style.light then
			for _, color in ipairs({ piece.first, piece.last }) do color.r, color.g, color.b = r, g, b end
			Fade(piece, self.opacity)
		end
	end
end

function Smoke:SetStyle(style)
	self.strength, self.sway, self.pulse, self.beat = Smoke.OPACITY * style.smoke, style.sway, style.pulse, style.beat
	self.opacity = self.strength * (self.calm or 1) * (self.veil or 1)
	for _, piece in ipairs(self.pieces) do
		piece.texture:SetBlendMode(style.add and "ADD" or "BLEND")
		Fade(piece, self.opacity)
	end
end

function Smoke:SetCalm(part)
	self.calm = part
	self.opacity = (self.strength or Smoke.OPACITY) * part * (self.veil or 1)
	for _, piece in ipairs(self.pieces) do Fade(piece, self.opacity) end
end

function Smoke:SetVeil(alpha)
	self.veil = alpha
	self:SetCalm(self.calm or 1)
end

function Smoke:Hide()
	for _, piece in ipairs(self.pieces) do piece.texture:Hide() end
end

local TAU = 2 * math.pi
local sin, exp, floor, min = math.sin, math.exp, math.floor, math.min
local us, vs = { 0, 0, 0, 0 }, { 0, 0, 0, 0 } -- reused: this runs all the time and must not make garbage

-- How bright it is at this time, 0 to 1. pulse: "breath" slow and even, "heart" two beats and a rest, "flicker" uneven
-- like fire, "storm" two flashes that fade.
local function Beat(pulse, beat, time)
	local at = time / beat % 1
	if pulse == "heart" then
		local a, b = (at - 0.14) / 0.09, (at - 0.38) / 0.13
		return min(1, exp(-a * a) + 0.75 * exp(-b * b))
	elseif pulse == "flicker" then
		return 0.5 + 0.28 * sin(TAU * time / beat) + 0.14 * sin(TAU * time / (beat * 0.41) + 1) + 0.08 * sin(TAU * time / (beat * 0.17) + 2)
	elseif pulse == "storm" then
		return min(1, exp(-at * 7) + (at > 0.16 and 0.7 * exp(-(at - 0.16) * 5) or 0))
	end
	return 0.5 - 0.5 * math.cos(TAU * at)
end

-- Every flash of lightning is at another place.
local function Spot(pulse, beat, row, time)
	return pulse == "storm" and row == 1 and floor(time / beat) * 0.382 % 1 or 0
end

local function Strength(style, pulse, light)
	if style.light then return LIGHT_LOW + (LIGHT_HIGH - LIGHT_LOW) * light end
	if style.row == 0 then return 1 end
	local low = pulse == "storm" and STORM_LOW or DESIGN_LOW
	return low + (1 - low) * min(1, light)
end

function Smoke:Draw(time)
	if self.opacity <= 0 then return end -- hidden together with the borders
	local pieces, sway, pulse, beat = self.pieces, self.sway, self.pulse, self.beat or 5
	local light = self.still and 1 or Beat(pulse, beat, time)
	for i = 1, #pieces do
		local piece = pieces[i]
		if piece.used then
			local style = piece.style
			if style.row == 1 or style.light then
				piece.level = Strength(style, pulse, light) * (style.light and self.shine or 1)
				Fade(piece, self.opacity)
			end
			local shift = Spot(pulse, beat, style.row, time)
			local phase = piece.number * 1.7
			-- Outer end leans over and back, the whole strip swells a little.
			local lean = style.sway * sway / SMOKE_PERIOD * sin(TAU * time / style.swayTime + phase)
			local swell = style.billow * PX / 256 * sin(TAU * time / style.billowTime + phase)
			local top = style.row / 2 + GUARD + swell
			local bottom = (style.row + 1) / 2 - GUARD + swell
			if style.light then top, bottom = 0, 1 end
			local from, to = piece.from - shift, piece.to - shift
			us[1], us[2], us[3], us[4] = from - lean, from, to - lean, to
			vs[1], vs[2], vs[3], vs[4] = top, bottom, top, bottom
			local order = piece.edge.order
			local a, b, c, d = order[1], order[2], order[3], order[4]
			piece.texture:SetTexCoord(us[a], vs[a], us[b], vs[b], us[c], vs[c], us[d], vs[d])
		end
	end
end

---------------------------------------------------------------------------
-- Around a circle: the strips are bent, piece by piece
---------------------------------------------------------------------------

local Ring = {}
Ring.__index = Ring

local PARTS = 36     -- pieces of one row
local TURNS = 4      -- so often the picture lies around the circle, a whole number: no seam
local BOLD = 1.45    -- around so small a circle it has to be stronger to be seen

function Smoke.NewRing(frame, behind, over)
	local pieces = {}
	for i, style in ipairs(SMOKE) do
		for part = 1, PARTS do
			local texture = frame:CreateTexture(nil, "ARTWORK", nil, i == 1 and behind or over)
			texture:SetSize(2, 2)
			texture:SetPoint("CENTER")
			pieces[#pieces + 1] = {
				texture = texture, style = style,
				from = (part - 1) / PARTS * TURNS, to = part / PARTS * TURNS,
			}
		end
	end
	return setmetatable({ pieces = pieces }, Ring)
end

-- Clockwise from the top. The corners of a small square are moved to where the piece has its own.
function Ring:Place(inner, outer)
	for _, piece in ipairs(self.pieces) do
		local a, b = TAU * piece.from / TURNS, TAU * piece.to / TURNS
		local texture = piece.texture
		texture:SetVertexOffset(1, sin(a) * outer + 1, math.cos(a) * outer - 1)
		texture:SetVertexOffset(2, sin(a) * inner + 1, math.cos(a) * inner + 1)
		texture:SetVertexOffset(3, sin(b) * outer - 1, math.cos(b) * outer - 1)
		texture:SetVertexOffset(4, sin(b) * inner - 1, math.cos(b) * inner + 1)
	end
end

function Ring:SetTexture(path)
	self.shown = path ~= nil
	for _, piece in ipairs(self.pieces) do
		if path then piece.texture:SetTexture(path, "REPEAT", "CLAMP") end
		piece.texture:SetShown(self.shown)
	end
end

function Ring:SetStyle(style)
	self.sway, self.pulse, self.beat = style.sway, style.pulse, style.beat
	self.alpha = math.min(1, Smoke.OPACITY * style.smoke * BOLD)
	for _, piece in ipairs(self.pieces) do
		piece.texture:SetBlendMode(style.add and "ADD" or "BLEND")
		piece.texture:SetAlpha(self.alpha)
	end
end

function Ring:Draw(time)
	if not self.shown then return end
	local pieces, sway, pulse, beat = self.pieces, self.sway, self.pulse, self.beat or 5
	local alpha = self.alpha * Strength(SMOKE[2], pulse, self.still and 1 or Beat(pulse, beat, time))
	for i = 1, #pieces do
		local piece = pieces[i]
		local style = piece.style
		if style.row == 1 then piece.texture:SetAlpha(alpha) end
		local shift = Spot(pulse, beat, style.row, time)
		local lean = style.sway * sway / SMOKE_PERIOD * sin(TAU * time / style.swayTime)
		local from, to = piece.from - shift, piece.to - shift
		local top, bottom = style.row / 2 + GUARD, (style.row + 1) / 2 - GUARD
		piece.texture:SetTexCoord(from - lean, top, from, bottom, to - lean, top, to, bottom)
	end
end
