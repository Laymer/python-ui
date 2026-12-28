-- Art that wraps around the main action bar and every bar stacked against it: a back
-- and a front layer, two end pieces and smoke that flows around the outline. Everything
-- lies below the buttons, so it never covers an icon.
--
--   BarWrap.Layout(bar, container, scale)   creates the frame, out of combat only
--   BarWrap.Stack(bars)                     bars: { { bar, container }, ... } on screen.
--                                           Fits the art, returns the set of joined bars.
--   BarWrap.Paint(theme, db)                textures and options
--   BarWrap.IsActive()                      true if theme and options allow the art
--
-- Stack and Paint are safe in combat: the frame is our own.
local _, ns = ...
local Skin = ns.Skin

local BarWrap = {}
ns.BarWrap = BarWrap

-- The texture shows a bar of 7 x 2 buttons (tools/art/pyart/wrap.py). The middle
-- 5 x 1 buttons repeat without a seam, so any bar size can be put together from it.
local PX = 2.2            -- texture pixels per unit
local PITCH = 47          -- button plus gap
local TEX_W, TEX_H = 1024, 512
local MARGIN_X = (TEX_W / PX - 7 * PITCH) / 2
local MARGIN_Y = (TEX_H / PX - 2 * PITCH) / 2
local CAP = 256 / PX
local CAP_EDGE = 236 / PX -- the bar's end inside the left end piece
local CAP_GROWTH, CAP_MAX = 0.2, 1.5 -- larger end pieces for more rows

-- Stacking, in button sizes of the main bar.
local MAX_GAP, MAX_OVERLAP = 0.8, 0.5
local MIN_LENGTH = 0.7    -- a shorter bar would leave a hole in the picture

-- Smoke: two rows in one texture, seamless along the bar. Units, seconds.
local SMOKE_PERIOD = 5 * PITCH
local SMOKE_OUT, SMOKE_IN = 50, 8
local SMOKE_ENDS = 34     -- how far a strip reaches around the corner while it fades out
local SMOKE = {
	-- body behind the art
	{ row = 0, layer = "BACKGROUND", speed = 11, sway = 7, swayTime = 7.3, billow = 1.6, billowTime = 5.1 },
	-- wisps over the back layer
	{ row = 1, layer = "ARTWORK", speed = 21, sway = 13, swayTime = 5.7, billow = 2.2, billowTime = 3.9 },
}
local GUARD = 6 / 256     -- empty border of each row, room for the billowing

local wrap                -- { frame, back, front, caps, smoke }
local main
local scale = 1
local joined = {}
local painted, placed, wanted, moving = false, false, false, false
local capsFit = false
local time = 0
local paint = {}

---------------------------------------------------------------------------
-- Which bars belong together
---------------------------------------------------------------------------

local function ScreenRect(bar)
	local left, bottom, width, height = bar:GetRect()
	local s = bar:GetEffectiveScale()
	if Skin.IsSecret(left) or Skin.IsSecret(bottom) or Skin.IsSecret(width)
		or Skin.IsSecret(height) or Skin.IsSecret(s) then return end
	if not (left and bottom and width and height) or width <= 0 or height <= 0 then return end
	return { left * s, bottom * s, (left + width) * s, (bottom + height) * s }
end

-- axis 1: next to each other, axis 2: above each other
local function Touches(a, b, axis, unit)
	local across = 3 - axis
	local gap = math.max(a[axis], b[axis]) - math.min(a[axis + 2], b[axis + 2])
	if gap > MAX_GAP * unit or gap < -MAX_OVERLAP * unit then return false end
	local lengthA, lengthB = a[across + 2] - a[across], b[across + 2] - b[across]
	local shared = math.min(a[across + 2], b[across + 2]) - math.max(a[across], b[across])
	return shared >= MIN_LENGTH * math.max(lengthA, lengthB)
end

-- rects[1] is the main bar. Returns the outline and the set of joined indices.
local function Join(rects, unit)
	local outline = { unpack(rects[1]) }
	local set, changed = { true }, true
	while changed do
		changed = false
		for i = 2, #rects do
			local rect = rects[i]
			if not set[i] and (Touches(outline, rect, 2, unit) or Touches(outline, rect, 1, unit)) then
				set[i], changed = true, true
				for side = 1, 2 do
					outline[side] = math.min(outline[side], rect[side])
					outline[side + 2] = math.max(outline[side + 2], rect[side + 2])
				end
			end
		end
	end
	return outline, set
end
BarWrap.Join = Join

---------------------------------------------------------------------------
-- Back, front and end pieces
---------------------------------------------------------------------------

-- Splits one axis into { offset, length, texture start, texture end }.
-- inner: buttons in a corner piece, period: buttons in the repeating middle.
local function Split(length, margin, inner, period, textureSize)
	local corner = math.min(inner * PITCH * scale, length / 2)
	local edge = (margin + corner / scale) * PX / textureSize
	local size = margin * scale + corner
	local parts = { { -margin * scale, size, 0, edge } }
	local middle = length - 2 * corner
	if middle > 0.5 then
		local count = math.max(1, math.floor(middle / (period * PITCH * scale) + 0.5))
		local step = middle / count
		for i = 1, count do
			parts[#parts + 1] = { corner + (i - 1) * step, step, edge, 1 - edge }
		end
	end
	parts[#parts + 1] = { length - corner, size, 1 - edge, 1 }
	return parts
end
BarWrap.Split = Split

local LAYERS = { back = { "BORDER", 0 }, front = { "ARTWORK", 2 } }

local function PlacePieces(layer, columns, rows)
	local pool = wrap[layer]
	local used = 0
	for _, row in ipairs(rows) do
		for _, column in ipairs(columns) do
			used = used + 1
			local texture = pool[used]
			if not texture then
				texture = wrap.frame:CreateTexture(nil, LAYERS[layer][1], nil, LAYERS[layer][2])
				texture:SetTexture(paint[layer])
				pool[used] = texture
			end
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", wrap.frame, "TOPLEFT", column[1], -row[1])
			texture:SetSize(column[2], row[2])
			texture:SetTexCoord(column[3], column[4], row[3], row[4])
			texture:Show()
		end
	end
	for i = used + 1, #pool do pool[i]:Hide() end
end

local function PlaceCaps(width, height)
	local rows = height / (PITCH * scale)
	local grown = scale * math.max(1, math.min(CAP_MAX, 1 + CAP_GROWTH * (rows - 1)))
	local size = CAP * grown
	for side, texture in ipairs(wrap.caps) do
		local x = side == 1 and -CAP_EDGE * grown or width - (CAP - CAP_EDGE) * grown
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", wrap.frame, "TOPLEFT", x, (size - height) / 2)
		texture:SetSize(size, size)
		texture:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
	end
	-- A standing bar has no room for them.
	capsFit = width >= height
end

local function UpdateCaps()
	for _, texture in ipairs(wrap.caps) do
		texture:SetShown(paint.showCaps and capsFit and true or false)
	end
end

---------------------------------------------------------------------------
-- Smoke
---------------------------------------------------------------------------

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

local function CreateSmoke(frame)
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
	return pieces
end

local function Fade(piece)
	local from, to = piece.part == 1 and 0 or 1, piece.part == 3 and 0 or 1
	if piece.edge.flipped then from, to = to, from end
	piece.texture:SetGradient(piece.edge.gradient, CreateColor(1, 1, 1, from), CreateColor(1, 1, 1, to))
end

local function PlaceSmoke(width, height)
	local out, inside, ends = SMOKE_OUT * scale, SMOKE_IN * scale, SMOKE_ENDS * scale
	for _, piece in ipairs(wrap.smoke) do
		local length = piece.number % 2 == 1 and width or height
		local inner = math.min(ends, length / 2)
		local stops = { -ends, inner, length - inner, length + ends }
		local from, to = stops[piece.part], stops[piece.part + 1]
		piece.used = to - from > 0.5
		piece.texture:SetShown(piece.used)
		if piece.used then
			local x, y, w, h = piece.edge.place(from, to, width, height, out, inside)
			piece.texture:ClearAllPoints()
			piece.texture:SetPoint("TOPLEFT", wrap.frame, "TOPLEFT", x, -y)
			piece.texture:SetSize(w, h)
			Fade(piece)
			-- The pattern goes on from edge to edge.
			local before = (piece.number > 1 and width or 0) + (piece.number > 2 and height or 0)
				+ (piece.number > 3 and width or 0)
			piece.from, piece.to = (before + from) / (SMOKE_PERIOD * scale), (before + to) / (SMOKE_PERIOD * scale)
		end
	end
end

local TAU = 2 * math.pi

local function DrawSmoke()
	for _, piece in ipairs(wrap.smoke) do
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

local function OnUpdate(_, elapsed)
	time = time + elapsed
	DrawSmoke()
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

local function UpdateShown()
	if not wrap then return end
	local shown = painted and placed and wanted
	wrap.frame:SetShown(shown)
	wrap.frame:SetScript("OnUpdate", shown and moving and OnUpdate or nil)
end

-- container is a plain frame that Edit Mode scales. The bar itself measures its children.
function BarWrap.Layout(bar, container, artScale)
	if not container then return end
	main, scale = bar, artScale
	if wrap then return end
	local frame = CreateFrame("Frame", nil, container)
	frame:EnableMouse(false)
	frame:Hide()
	wrap = { frame = frame, back = {}, front = {}, caps = {}, smoke = CreateSmoke(frame) }
	for side = 1, 2 do wrap.caps[side] = frame:CreateTexture(nil, "OVERLAY") end
end

local function Place(outline, own, level)
	local frame = wrap.frame
	local s = frame:GetEffectiveScale()
	if Skin.IsSecret(s) or s <= 0 then return end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", main, "TOPLEFT", (outline[1] - own[1]) / s, (outline[4] - own[4]) / s)
	frame:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", (outline[3] - own[3]) / s, (outline[2] - own[2]) / s)
	frame:SetFrameLevel(level)
	local width, height = (outline[3] - outline[1]) / s, (outline[4] - outline[2]) / s
	local columns = Split(width, MARGIN_X, 1, 5, TEX_W)
	local rows = Split(height, MARGIN_Y, 0.5, 1, TEX_H)
	for layer in pairs(LAYERS) do PlacePieces(layer, columns, rows) end
	PlaceCaps(width, height)
	PlaceSmoke(width, height)
	UpdateCaps()
	DrawSmoke()
	placed = true
end

function BarWrap.Stack(bars)
	wanted = false
	local own
	local rects, found = {}, {}
	if wrap and BarWrap.IsActive() then
		for _, entry in ipairs(bars) do
			if entry.bar == main then
				wanted = true
				own = ScreenRect(main)
				if own then
					table.insert(rects, 1, own)
					table.insert(found, 1, entry)
				end
			else
				local rect = ScreenRect(entry.bar)
				if rect then
					rects[#rects + 1] = rect
					found[#found + 1] = entry
				end
			end
		end
	end
	if not wanted then
		joined = {}
	elseif own then
		-- The short side of a bar is a whole number of rows, one row being the smallest.
		local unit = PITCH * wrap.frame:GetEffectiveScale()
		local outline, set = Join(rects, unit)
		local level
		joined = {}
		for i in pairs(set) do
			joined[found[i].bar] = true
			-- Below the buttons of every joined bar.
			local own = found[i].container:GetFrameLevel()
			level = math.min(level or own, own)
		end
		Place(outline, own, level)
	end
	-- Without readable positions the last layout stays.
	UpdateShown()
	return joined
end

function BarWrap.Paint(theme, db)
	paint.back, paint.front = Skin.Texture(theme, "barBack"), Skin.Texture(theme, "barFront")
	paint.smoke, paint.caps = Skin.Texture(theme, "barSmoke"), Skin.Texture(theme, "barCaps")
	paint.showCaps = db.endCaps
	moving = db.motion and true or false
	painted = db.wrap and paint.back and paint.front and paint.smoke and paint.caps and true or false
	if not wrap then return end
	if painted then
		for layer in pairs(LAYERS) do
			for _, texture in ipairs(wrap[layer]) do texture:SetTexture(paint[layer]) end
		end
		for _, texture in ipairs(wrap.caps) do texture:SetTexture(paint.caps) end
		for _, piece in ipairs(wrap.smoke) do piece.texture:SetTexture(paint.smoke, "REPEAT", "CLAMP") end
		UpdateCaps()
	end
	UpdateShown()
end

function BarWrap.IsActive()
	return wrap ~= nil and painted
end
