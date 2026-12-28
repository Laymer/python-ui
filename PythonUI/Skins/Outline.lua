-- The hollow frame of a theme around a window with tabs and buttons, such as the chat: the frame
-- goes around the text, and every tab and button gets a slim frame of its own that runs into it.
-- Only geometry and textures, no knowledge about windows.
--
--   Outline.Layout(parts, width, height, metrics)   where the lines go
--       parts: { tabs = rects, buttons = rects, text = { left, right }, outset = 2.5 }
--   Outline.Pieces(profile, bottom, inner, outer, plain)   pieces of the frame around the text
--   Outline.Cell(cell, metrics)                     pieces of a slim frame
--   Outline.Draw(pool, holder, anchor, path, pieces)   puts them on the screen, reuses the pool
--
-- Units of the frame, x to the right and y upwards from the upper left corner of the box.
-- Rects are { left, bottom, right, top }. metrics:
--   inner, outer   how far the picture of the frame reaches to both sides of its line
--   edge           how far of that is painted on the outer side
--   slim           thickness of a slim line
--   from, to       the painted band in the picture, in pixels from its outer side
local _, ns = ...

local Outline = {}
ns.Outline = Outline

local CUT = 48 / 256      -- corner of the picture; the straight parts between are the same all along
local FAR = 1 - CUT

-- Lines of neighbors that would leave less than a sliver meet in the middle of the gap.
local SLIVER = 1.5
local function Between(low, high, pad)
	if high - low < 2 * pad + SLIVER then return (low + high) / 2, (low + high) / 2 end
	return low + pad, high - pad
end

local LEAST = 6           -- no frame around anything smaller

-- The buttons at the left side, from top to bottom. box: the outer side of the text's frame.
-- Returns the right end of the column if it lies inside the window, and its lower end.
local function Column(cells, buttons, box, metrics)
	table.sort(buttons, function(a, b) return a[4] > b[4] end)
	local pad, inside, right = metrics.pad, false, -math.huge
	for _, button in ipairs(buttons) do
		if button[1] > box[1] then inside = true end
		right = math.max(right, button[3])
	end
	local first = #cells + 1
	for i, button in ipairs(buttons) do
		cells[#cells + 1] = { button[1] - pad, button[2] - pad, button[3] + pad, button[4] + pad, open = "right" }
		if i > 1 then
			local upper, lower = cells[#cells - 1], cells[#cells]
			local gap = buttons[i - 1][2] - button[4]
			if inside or gap < 2 * pad + SLIVER then
				upper[2] = button[4] + gap / 2
				lower[4] = upper[2]
			end
		end
	end
	for i = first, #cells do
		local cell = cells[i]
		if inside then
			cell[1], cell.wall, cell[3] = box[1], cell[3], right + 0.3
		elseif cell[2] >= box[4] then
			cell.open = nil -- hangs above the window
		else
			cell.wall, cell[3] = cell[3], box[1]
		end
	end
	if not inside then return end
	-- A button that only just looks over the edge of the window ends with it.
	local top, last = cells[first], cells[#cells]
	if top[4] < box[4] + metrics.slim then top[4] = box[4] end
	return right + 0.3, last[2], last
end

local function Mirror(rects, width)
	local list = {}
	for i, rect in ipairs(rects) do list[i] = { width - rect[3], rect[2], width - rect[1], rect[4] } end
	return list
end

-- Returns the frame around the text as profile, bottom and plain corners, and the slim frames.
function Outline.Layout(parts, width, height, metrics)
	local inner, outer, edge, outset = metrics.inner, metrics.outer, metrics.edge, parts.outset
	metrics.pad = metrics.slim - 0.3
	local top = #parts.tabs > 0 and 0 or outset -- tabs stand on the box
	local bottom = -height - outset
	local box = { -outset - edge, bottom - edge, width + outset + edge, top + edge }
	local sides, cells = { {}, {} }, {}
	for _, button in ipairs(parts.buttons) do
		if button[3] <= parts.text[1] + 1 then
			table.insert(sides[1], button)
		elseif button[1] >= parts.text[2] - 1 then
			table.insert(sides[2], button)
		end -- a button on top of the text gets no frame
	end

	local rail, foot, columns = { box[1], box[3] }, {}, {}
	for side = 1, 2 do
		if #sides[side] > 0 then
			local from = #cells + 1
			local buttons, area = sides[side], box
			if side == 2 then
				buttons = Mirror(buttons, width)
				area = { width - box[3], box[2], width - box[1], box[4] }
			end
			local right, low, last = Column(cells, buttons, area, metrics)
			if right then
				rail[side] = side == 1 and right or width - right
				-- The text's frame reaches below the last button if there is room for it.
				if low - box[2] >= 2 * (inner + edge) + LEAST then foot[side] = low else last[2] = box[2] end
			end
			for i = from, #cells do
				local cell = cells[i]
				if side == 2 then
					cell[1], cell[3] = width - cell[3], width - cell[1]
					cell.wall = cell.wall and width - cell.wall
					if cell.open then cell.open = "left" end
				end
				columns[#columns + 1] = cell
			end
		end
	end
	-- A button higher than the window needs its last side down to the frame of the text.
	for _, cell in ipairs(columns) do
		if cell.open and cell[4] <= box[4] + metrics.slim then
			cell.wall = nil
		elseif cell.open then
			cell.low = box[4]
		end
	end

	local tabs = {}
	for i, tab in ipairs(parts.tabs) do tabs[i] = tab end
	table.sort(tabs, function(a, b) return a[1] < b[1] end)
	for i, tab in ipairs(tabs) do
		local before = tabs[i - 1]
		local left = tab[1] - metrics.pad
		if before then
			local _, start = Between(before[3], tab[1], metrics.pad)
			left = start
			cells[#cells][3] = Between(before[3], tab[1], metrics.pad)
		end
		cells[#cells + 1] = { left, box[4], tab[3] + metrics.pad, tab[4] + metrics.pad, open = "bottom" }
	end
	local firstTab, lastTab = cells[#columns + 1], cells[#cells]
	if #tabs > 0 then
		for _, cell in ipairs(columns) do
			if cell.wall and cell.open == "right" and cell.wall > firstTab[1] - SLIVER then
				cell.wall = (cell.wall + firstTab[1]) / 2
				firstTab[1] = cell.wall
			elseif cell.wall and cell.open == "left" and cell.wall < lastTab[3] + SLIVER then
				cell.wall = (cell.wall + lastTab[3]) / 2
				lastTab[3] = cell.wall
			end
		end
	end

	local left, right = rail[1] + edge, rail[2] - edge
	local profile, plain = {}, {}
	if foot[1] then
		profile[1] = { -outset, left, foot[1] - edge }
		plain[2] = true
	end
	profile[#profile + 1] = { left, right, top }
	plain[#profile * 2] = rail[1] ~= box[1]
	plain[#profile * 2 + 1] = rail[2] ~= box[3]
	if foot[2] then
		profile[#profile + 1] = { right, width + outset, foot[2] - edge }
		plain[#profile * 2 + 1] = true
	end
	return profile, bottom, plain, cells
end

-- Directions clockwise around the box: 1 up the left side, 2 right, 3 down, 4 left along the bottom.
-- For each the picture's straight part, for the corner after it the picture's corner.
local STRAIGHT = { { 0, CUT, CUT, FAR }, { CUT, FAR, 0, CUT }, { FAR, 1, CUT, FAR }, { CUT, FAR, FAR, 1 } }
local CORNER = { { 0, CUT, 0, CUT }, { FAR, 1, 0, CUT }, { FAR, 1, FAR, 1 }, { 0, CUT, FAR, 1 } }

-- texture corners in the game's order: upper left, lower left, upper right, lower right
local function Coords(c)
	return { c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4] }
end

-- One half of a corner, cut along the diagonal: corner number from is moved onto corner number to,
-- with its place in the picture, so the picture stays straight.
local function Half(piece, from, to, x, y)
	piece.coords[from * 2 - 1], piece.coords[from * 2] = piece.coords[to * 2 - 1], piece.coords[to * 2]
	piece.vertex, piece.dx, piece.dy = from, x, y
	return piece
end

-- An outer corner out of two straight parts. way: the direction before it. strips: like STRAIGHT.
local HALVES = {
	{ { 1, 3, 1, -1, 0 }, { 2, 2, 1, 0, 1 } },  -- upper left: left strip, upper strip
	{ { 2, 4, 3, 0, 1 }, { 3, 1, 3, 1, 0 } },   -- upper right
	{ { 3, 2, 1, 0, 1 }, { 4, 3, 4, 0, -1 } },  -- lower right
	{ { 4, 1, 2, 0, -1 }, { 1, 4, 2, -1, 0 } }, -- lower left
}
local function Miter(Add, way, x, y, size, strips)
	for _, half in ipairs(HALVES[way]) do
		Half(Add(x, y, size, size, strips[half[1]]), half[2], half[3], half[4] * size, half[5] * size)
	end
end

-- plain: numbers of the points whose corner has no ornament
function Outline.Pieces(profile, bottom, inner, outer, plain)
	local size = inner + outer
	local points = { { profile[1][1], bottom } }
	for _, segment in ipairs(profile) do
		points[#points + 1] = { segment[1], segment[3] }
		points[#points + 1] = { segment[2], segment[3] }
	end
	points[#points + 1] = { profile[#profile][2], bottom }

	local function Way(a, b)
		if a[1] == b[1] then return b[2] > a[2] and 1 or 3 end
		return b[1] > a[1] and 2 or 4
	end
	local pieces, count = {}, #points
	local function Add(x, y, w, h, c)
		local piece = { x = x, y = y, w = w, h = h, coords = Coords(c) } -- x, y: upper left corner
		pieces[#pieces + 1] = piece
		return piece
	end
	local spare = {} -- how much of the lines at each point the corner takes
	for i, point in ipairs(points) do
		local before, after = points[(i - 2) % count + 1], points[i % count + 1]
		local come, go = Way(before, point), Way(point, after)
		if go == come % 4 + 1 then
			spare[i] = inner
			local x = (come == 1 or come == 4) and point[1] - outer or point[1] - inner
			local y = (come == 1 or come == 2) and point[2] + outer or point[2] + inner
			if plain and plain[i] then Miter(Add, come, x, y, size, STRAIGHT) else Add(x, y, size, size, CORNER[come]) end
		else
			spare[i] = outer
			local y = point[2] + outer
			if come == 2 then -- right, then up
				local x = point[1] - outer
				Half(Add(x, y, size, size, STRAIGHT[2]), 3, 4, 0, -size)
				Half(Add(x, y, size, size, STRAIGHT[1]), 2, 1, 0, size)
			else -- down, then right
				local x = point[1] - inner
				Half(Add(x, y, size, size, STRAIGHT[3]), 4, 3, 0, size)
				Half(Add(x, y, size, size, STRAIGHT[2]), 1, 2, 0, -size)
			end
		end
	end
	for i, point in ipairs(points) do
		local nextIndex = i % count + 1
		local after = points[nextIndex]
		local way = Way(point, after)
		local length = math.abs(after[1] - point[1]) + math.abs(after[2] - point[2]) - spare[i] - spare[nextIndex]
		if length > 0.01 then
			local c = STRAIGHT[way]
			if way == 1 then
				Add(point[1] - outer, after[2] - spare[nextIndex], size, length, c)
			elseif way == 2 then
				Add(point[1] + spare[i], point[2] + outer, length, size, c)
			elseif way == 3 then
				Add(point[1] - inner, point[2] - spare[i], size, length, c)
			else
				Add(after[1] + spare[nextIndex], point[2] + inner, length, size, c)
			end
		end
	end
	return pieces
end

local SIDE = { left = 1, top = 2, right = 3, bottom = 4 }

-- cell: { left, bottom, right, top }, the outer side of its line. open: the side without a line.
-- wall, low: a side that stands further in than the open one, from the top down to low.
function Outline.Cell(cell, metrics)
	local t, from, to = metrics.slim, metrics.from / 256, metrics.to / 256
	local strips = { { from, to, CUT, FAR }, { CUT, FAR, from, to }, { 1 - to, 1 - from, CUT, FAR }, { CUT, FAR, 1 - to, 1 - from } }
	local pieces, open = {}, cell.open and SIDE[cell.open]
	local function Add(x, y, w, h, c)
		local piece = { x = x, y = y, w = w, h = h, coords = Coords(c) }
		pieces[#pieces + 1] = piece
		return piece
	end
	local left, bottom, right, top = cell[1], cell[2], cell[3], cell[4]
	if right - left < LEAST or top - bottom < LEAST then return pieces end
	-- The upper line may end earlier than the lower one.
	local upperLeft, upperRight = left, right
	local wall = cell.wall and open
	if wall == 3 then upperRight = cell.wall elseif wall == 1 then upperLeft = cell.wall end
	local has = {}
	for side = 1, 4 do has[side] = side ~= open end
	local walls = { has[1] or wall == 1, has[3] or wall == 3 }

	if walls[1] and has[2] then Miter(Add, 1, upperLeft, top, t, strips) end
	if walls[2] and has[2] then Miter(Add, 2, upperRight - t, top, t, strips) end
	if has[3] and has[4] then Miter(Add, 3, right - t, bottom + t, t, strips) end
	if has[4] and has[1] then Miter(Add, 4, left, bottom + t, t, strips) end
	local function Line(x, y, w, h, side)
		if w > 0.01 and h > 0.01 then Add(x, y, w, h, strips[side]) end
	end
	if has[2] then
		local a, b = upperLeft + (walls[1] and t or 0), upperRight - (walls[2] and t or 0)
		Line(a, top, b - a, t, 2)
	end
	if has[4] then
		local a, b = left + (has[1] and t or 0), right - (has[3] and t or 0)
		Line(a, bottom + t, b - a, t, 4)
	end
	local low = bottom + (has[4] and t or 0)
	Line(upperLeft, top - t, t, walls[1] and top - t - (wall == 1 and math.max(low, cell.low) or low) or 0, 1)
	Line(upperRight - t, top - t, t, walls[2] and top - t - (wall == 3 and math.max(low, cell.low) or low) or 0, 3)
	return pieces
end

function Outline.Draw(pool, holder, anchor, path, pieces)
	for i, piece in ipairs(pieces) do
		local texture = pool[i]
		if not texture then
			texture = holder:CreateTexture(nil, "OVERLAY")
			pool[i] = texture
		end
		texture:SetTexture(path)
		texture:SetTexCoord(unpack(piece.coords))
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", anchor, "TOPLEFT", piece.x, piece.y)
		texture:SetSize(piece.w, piece.h)
		for vertex = 1, 4 do
			local moved = piece.vertex == vertex
			texture:SetVertexOffset(vertex, moved and piece.dx or 0, moved and piece.dy or 0)
		end
		texture:SetShown(path ~= nil)
	end
	for i = #pieces + 1, #pool do pool[i]:Hide() end
end
