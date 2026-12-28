-- The hollow frame of a theme, bent around a box with steps on its upper side, such as a chat
-- window with its tabs and buttons. Only geometry and textures, no knowledge about windows.
--
--   Outline.Profile(left, right, humps, inner, outer)   humps: { left, right, height above the box }
--       returns the upper side as a list of { left, right, height }, without steps too small to draw
--   Outline.Pieces(profile, bottom, inner, outer)       the pieces of the frame picture
--   Outline.Draw(pool, holder, anchor, path, pieces)    puts them on the screen, reuses the pool
--
-- Units of the frame, y upwards, 0 is the upper side of the box. inner and outer: how far the
-- picture of the frame reaches to both sides of the line.
local _, ns = ...

local Outline = {}
ns.Outline = Outline

local CUT = 48 / 256      -- corner of the picture; the straight parts between are the same all along
local FAR = 1 - CUT
local TIGHT = 0.85        -- corners may share the soft outer part of the picture

-- Space that a piece of the upper side needs at an end: an outer corner lies inside of it, an
-- inner corner in front of the higher neighbor.
local function Need(segment, neighbor, inner, outer)
	return neighbor and neighbor[3] > segment[3] and outer or inner
end

function Outline.Profile(left, right, humps, inner, outer)
	local least = inner + outer
	local cuts, list = { left, right }, {}
	for _, hump in ipairs(humps) do
		local from, to = math.max(left, hump[1]), math.min(right, hump[2])
		if to > from then
			list[#list + 1] = { from, to, math.max(least, hump[3]) }
			cuts[#cuts + 1], cuts[#cuts + 2] = from, to
		end
	end
	table.sort(cuts)
	local segments = {}
	for i = 2, #cuts do
		if cuts[i] - cuts[i - 1] > 0.01 then
			local middle, height = (cuts[i] + cuts[i - 1]) / 2, 0
			for _, hump in ipairs(list) do
				if hump[1] < middle and middle < hump[2] then height = math.max(height, hump[3]) end
			end
			segments[#segments + 1] = { cuts[i - 1], cuts[i], height }
		end
	end
	-- Every change raises a piece or joins two, so this comes to an end.
	local changed = true
	while changed do
		changed = false
		for i = #segments, 2, -1 do
			local a, b = segments[i - 1], segments[i]
			if math.abs(a[3] - b[3]) < least - 0.01 then
				a[2], a[3] = b[2], math.max(a[3], b[3])
				table.remove(segments, i)
				changed = true
			end
		end
		for i, segment in ipairs(segments) do
			local before, after = segments[i - 1], segments[i + 1]
			local need = Need(segment, before, inner, outer) + Need(segment, after, inner, outer)
			if segment[2] - segment[1] < need * TIGHT then
				local height
				for _, neighbor in ipairs({ before or segment, after or segment }) do
					if neighbor[3] > segment[3] then height = math.min(height or neighbor[3], neighbor[3]) end
				end
				if height then
					segment[3], changed = height, true
					break
				end
			end
		end
	end
	return segments
end

-- Directions clockwise around the box: 1 up the left side, 2 right, 3 down, 4 left along the bottom.
-- For each the picture's straight part, for the corner after it the picture's corner.
local STRAIGHT = { { 0, CUT, CUT, FAR }, { CUT, FAR, 0, CUT }, { FAR, 1, CUT, FAR }, { CUT, FAR, FAR, 1 } }
local CORNER = { { 0, CUT, 0, CUT }, { FAR, 1, 0, CUT }, { FAR, 1, FAR, 1 }, { 0, CUT, FAR, 1 } }

-- texture corners in the game's order: upper left, lower left, upper right, lower right
local function Coords(c)
	return { c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4] }
end

-- One half of an inner corner, cut along the diagonal: corner number from is moved onto corner
-- number to, with its place in the picture, so the picture stays straight.
local function Half(piece, from, to, x, y)
	piece.coords[from * 2 - 1], piece.coords[from * 2] = piece.coords[to * 2 - 1], piece.coords[to * 2]
	piece.vertex, piece.dx, piece.dy = from, x, y
	return piece
end

function Outline.Pieces(profile, bottom, inner, outer)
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
			Add(x, y, size, size, CORNER[come])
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
