-- Smoke that flows clockwise around a rectangle in two layers.
--
--   local smoke = ns.Smoke.New(frame)     frame: one of our own, its size is the outline
--   smoke:Place(width, height, scale)     fits the strips around the outline
--   smoke:SetTexture(path)                a theme's barSmoke
--   smoke:Draw(time)                      seconds
local _, ns = ...

local Smoke = {}
Smoke.__index = Smoke
ns.Smoke = Smoke

local PX = 2.2            -- texture pixels per unit (tools/art/pyart/wrap.py)
-- Smoke: two rows in one texture, seamless along the bar. Units, seconds.
local SMOKE_PERIOD = 5 * 47
local SMOKE_OUT, SMOKE_IN = 50, 8
local SMOKE_ENDS = 34     -- how far a strip reaches around the corner while it fades out
local SMOKE = {
	-- body behind the art
	{ row = 0, layer = "BACKGROUND", speed = 11, sway = 7, swayTime = 7.3, billow = 1.6, billowTime = 5.1 },
	-- wisps over the back layer
	{ row = 1, layer = "ARTWORK", speed = 21, sway = 13, swayTime = 5.7, billow = 2.2, billowTime = 3.9 },
}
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

function Smoke.New(frame)
	local pieces = {}
	for _, style in ipairs(SMOKE) do
		for edge = 1, 4 do
			for part = 1, 3 do
				pieces[#pieces + 1] = {
					texture = frame:CreateTexture(nil, style.layer, nil, 0),
					style = style, edge = EDGES[edge], number = edge, part = part,
				}
			end
		end
	end
	return setmetatable({ pieces = pieces, frame = frame }, Smoke)
end

local function Fade(piece)
	local from, to = piece.part == 1 and 0 or 1, piece.part == 3 and 0 or 1
	if piece.edge.flipped then from, to = to, from end
	piece.texture:SetGradient(piece.edge.gradient, CreateColor(1, 1, 1, from), CreateColor(1, 1, 1, to))
end

function Smoke:Place(width, height, scale)
	local out, inside, ends = SMOKE_OUT * scale, SMOKE_IN * scale, SMOKE_ENDS * scale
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
			Fade(piece)
			-- The pattern goes on from edge to edge.
			local before = (piece.number > 1 and width or 0) + (piece.number > 2 and height or 0)
				+ (piece.number > 3 and width or 0)
			piece.from, piece.to = (before + from) / (SMOKE_PERIOD * scale), (before + to) / (SMOKE_PERIOD * scale)
		end
	end
end

function Smoke:SetTexture(path)
	for _, piece in ipairs(self.pieces) do piece.texture:SetTexture(path, "REPEAT", "CLAMP") end
end

function Smoke:Hide()
	for _, piece in ipairs(self.pieces) do piece.texture:Hide() end
end

local TAU = 2 * math.pi

function Smoke:Draw(time)
	for _, piece in ipairs(self.pieces) do
		if piece.used then
			local style = piece.style
			local shift = (time * style.speed / SMOKE_PERIOD) % 1
			local phase = piece.number * 1.7
			-- Outer end leans over and back, the whole strip swells a little.
			local lean = style.sway / SMOKE_PERIOD * math.sin(TAU * time / style.swayTime + phase)
			local swell = style.billow * PX / 256 * math.sin(TAU * time / style.billowTime + phase)
			local top = style.row / 2 + GUARD + swell
			local bottom = (style.row + 1) / 2 - GUARD + swell
			local from, to = piece.from - shift, piece.to - shift
			local corners = { { from - lean, top }, { from, bottom }, { to - lean, top }, { to, bottom } }
			local order = piece.edge.order
			local a, b, c, d = corners[order[1]], corners[order[2]], corners[order[3]], corners[order[4]]
			piece.texture:SetTexCoord(a[1], a[2], b[1], b[2], c[1], c[2], d[1], d[2])
		end
	end
end
