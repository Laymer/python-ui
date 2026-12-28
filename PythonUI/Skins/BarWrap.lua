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
local RIM = 4.5           -- the art reaches this far into the outline
local MARGIN_X = (TEX_W / PX - 7 * PITCH) / 2
local MARGIN_Y = (TEX_H / PX - 2 * PITCH) / 2
local CAP = 256 / PX
local CAP_EDGE = 236 / PX -- the bar's end inside the left end piece
local CAP_GROWTH, CAP_MAX = 0.2, 1.5 -- larger end pieces for more rows

-- Stacking, in button sizes of the main bar.
local MAX_GAP, MAX_OVERLAP = 0.8, 0.5
local MIN_LENGTH = 0.7    -- a shorter bar would leave a hole in the picture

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

function BarWrap.ScreenRect(bar)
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
-- open: cut the ground behind the buttons off the rim. Those pieces have a fifth value.
-- size: of the art, that of the main bar if missing.
local function Split(length, margin, inner, period, textureSize, open, size)
	local scale = size or scale
	local corner = math.min(inner * PITCH * scale, length / 2)
	local edge = (margin + corner / scale) * PX / textureSize
	local rim = open and math.min(RIM * scale, corner) or corner
	local rimEdge = (margin + rim / scale) * PX / textureSize
	local outer = margin * scale + rim
	local parts = { { -margin * scale, outer, 0, rimEdge } }
	if corner > rim then parts[2] = { rim, corner - rim, rimEdge, edge, true } end
	local middle = length - 2 * corner
	if middle > 0.5 then
		local count = math.max(1, math.floor(middle / (period * PITCH * scale) + 0.5))
		local step = middle / count
		for i = 1, count do
			parts[#parts + 1] = { corner + (i - 1) * step, step, edge, 1 - edge, true }
		end
	end
	if corner > rim then parts[#parts + 1] = { length - corner, corner - rim, 1 - edge, 1 - rimEdge, true } end
	parts[#parts + 1] = { length - rim, outer, 1 - rimEdge, 1 }
	return parts
end
BarWrap.Split = Split
BarWrap.MARGIN_X, BarWrap.MARGIN_Y, BarWrap.TEX_W, BarWrap.TEX_H = MARGIN_X, MARGIN_Y, TEX_W, TEX_H

local LAYERS = { back = { "BORDER", 0 }, front = { "ARTWORK", 2 } }

-- pool: textures of the frame for this layer, reused
local function PlacePieces(frame, pool, layer, path, columns, rows, open)
	local used = 0
	for _, row in ipairs(rows) do
		for _, column in ipairs(columns) do
			if not (open and row[5] and column[5]) then
				used = used + 1
				local texture = pool[used]
				if not texture then
					texture = frame:CreateTexture(nil, LAYERS[layer][1], nil, LAYERS[layer][2])
					pool[used] = texture
				end
				texture:SetTexture(path)
				texture:ClearAllPoints()
				texture:SetPoint("TOPLEFT", frame, "TOPLEFT", column[1], -row[1])
				texture:SetSize(column[2], row[2])
				texture:SetTexCoord(column[3], column[4], row[3], row[4])
				texture:Show()
			end
		end
	end
	for i = used + 1, #pool do pool[i]:Hide() end
end
BarWrap.PlacePieces = PlacePieces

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

local STEP = 1 / 30 -- smoke pictures per second, however fast the game runs
local wait = 0
local function OnUpdate(_, elapsed)
	time, wait = time + elapsed, wait + elapsed
	if wait < STEP then return end
	wait = wait % STEP
	wrap.smoke:Draw(time)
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
	frame:SetFrameStrata(Skin.GROUND)
	frame:Hide()
	wrap = { frame = frame, back = {}, front = {}, caps = {}, smoke = ns.Smoke.New(frame) }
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
	local columns = Split(width, MARGIN_X, 1, 5, TEX_W, paint.open)
	local rows = Split(height, MARGIN_Y, 0.5, 1, TEX_H, paint.open)
	for layer in pairs(LAYERS) do
		PlacePieces(frame, wrap[layer], layer, paint[layer], columns, rows, paint.open)
	end
	PlaceCaps(width, height)
	wrap.smoke:Place(width, height, scale)
	UpdateCaps()
	wrap.smoke:Draw(time)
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
				own = BarWrap.ScreenRect(main)
				if own then
					table.insert(rects, 1, own)
					table.insert(found, 1, entry)
				end
			else
				local rect = BarWrap.ScreenRect(entry.bar)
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
			-- Below the art of every joined bar.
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
	paint.open = db.hideGround -- used by the next Stack
	moving = db.motion and true or false
	painted = db.wrap and paint.back and paint.front and paint.smoke and paint.caps and true or false
	if not wrap then return end
	if painted then
		for layer in pairs(LAYERS) do
			for _, texture in ipairs(wrap[layer]) do texture:SetTexture(paint[layer]) end
		end
		for _, texture in ipairs(wrap.caps) do texture:SetTexture(paint.caps) end
		wrap.smoke:SetTexture(paint.smoke)
		wrap.smoke:SetStyle(Skin.Style(theme))
		UpdateCaps()
	end
	UpdateShown()
end

function BarWrap.IsActive()
	return wrap ~= nil and painted
end
