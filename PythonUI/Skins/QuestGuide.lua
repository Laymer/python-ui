-- Component "questGuide": the quests on the minimap, as the game shows them. Each quest that lies on the map has its sign
-- there, the one that is followed is lit. When that one is off the map, its sign waits at the edge. An arrow at the edge
-- points to it, with the distance beside it, until the player is in the area of the quest. Below
-- the map stands what is to do next and how far it is. The quests come from Core/QuestData.lua.
--
-- The blue areas of the quests belong to the game. The minimap does not load pictures of an addon for them, it paints
-- the whole area bright green instead. So the guide draws areas of its own over the map, see below.
-- The game has one more picture, white, for the quest that is chosen in it, and no way to change that one. So the
-- guide takes such a quest over and lets go of the choice, see data.free in Core/QuestData.lua.
local _, ns = ...
local Skin, Aura, data = ns.Skin, ns.Aura, ns.QuestData

local guide = {
	id = "questGuide",
	title = "Quest Guide",
	defaults = { enabled = true, scale = 1, ways = true, arrow = true, path = false, numbers = true, distance = true, look = true, allAreas = false, hide = false, chosen = true, body = true },
	options = {
		{ key = "ways", label = "Show the guide on the minimap", type = "toggle", tooltip = "The same as the button in the title of the quest tracker." },
		{ key = "arrow", label = "Arrow with the distance", type = "toggle", tooltip = "At the edge of the minimap. It points to the area of the quest you follow and tells how far its edge is. It is gone while you are in that area." },
		{ key = "numbers", label = "Quest signs on the minimap", type = "toggle", tooltip = "The quest you follow is lit. When it is off the map, its sign waits at the edge. Your mouse over a sign tells what is to do, a click follows that quest." },
		{ key = "distance", label = "Goal and distance below the map", type = "toggle", tooltip = "What to do next for the quest you follow, and how far it is." },
		{ key = "path", label = "Trail of arrows to the quest", type = "toggle", tooltip = "Right click a quest in the tracker to be led to that one." },
		{ key = "body", label = "Way to my body", type = "toggle", tooltip = "As a ghost: a skull, a trail and the distance to your body, even while the guide is off. Your quests are back when you live again." },
		{ key = "look", label = "Quest areas in the look of my spec", type = "toggle", tooltip = "The areas where your nearest quests take place, in the color of your specialization instead of blue. To see the blue ones again, turn this off and type /reload." },
		{ key = "allAreas", label = "Areas of all near quests", type = "toggle", tooltip = "Off: only the area of the quest you follow." },
		{ key = "hide", label = "Hide the quest areas of the game", type = "toggle", tooltip = "The blue areas where a quest takes place. To see them again, turn this off and type /reload." },
		{ key = "chosen", label = "No white area for a chosen quest", type = "toggle",
			tooltip = "The game paints a chosen quest white and lets no addon change that. So the choice is taken off in the game, and the guide leads you there instead. Off: the choice stays, with the white area and the marker of the game in the world." },
	},
}
ns.QuestGuide = guide

-- The measures belong to a map with this radius and grow with it.
local RADIUS = 99
local FROM, TO, EACH = 17, 62, 8.5       -- the trail
local SPARE = 18                         -- it ends this far before a place on the map
local SIZE, SMALL = 20, 16               -- the sign that is followed, and the others
local EDGE = 76                          -- a place within this radius is on the map
local HOLD, ARROW = 72, 90               -- at the edge: way from the middle to the sign, and to its arrow
local POINT = 22                         -- size of the arrow
local FAR_IN, FAR_LOW, ROOM = 70, 50, 20 -- its distance: way from the middle, and where it goes if a sign is so near
local ARRIVED = 15                       -- yards: nearer than this it points to nothing
local SKULL = 11
local CREST, CREST_WIDE = 13, math.rad(28) -- room for the emblem at the top of the ring
local TURN = 2 * math.pi
local TOGETHER = 7                       -- nearer than this two quests share one sign
local OWN, LEAST = 8, 9                  -- the middle belongs to the arrow of the player: signs near it get smaller, down to this size
local SIGNS = 10                         -- at most
local BELOW, BESIDE, HEIGHT, WORDS = 5, 8, 20, 170 -- the line below the map: space, edges, height, longest text

local db, theme
local enabled = false
local scale = 1
local last = {}                           -- what the picture was drawn for
local root

local function Tip(sign)
	if not GameTooltip then return end
	GameTooltip:SetOwner(sign, "ANCHOR_LEFT")
	for i, quest in ipairs(sign.quests) do
		if i == 1 then GameTooltip:SetText(quest.title, 1, 0.82, 0.24) else GameTooltip:AddLine(quest.title, 1, 0.82, 0.24) end
		if quest.done then GameTooltip:AddLine(ns.L.questsReady, 0.36, 0.9, 0.4) end
		for _, info in ipairs(not quest.done and quest.objectives or {}) do
			local text = info.text .. (info.need and "  " .. (info.percent and math.floor(info.have) .. "%" or info.have .. "/" .. info.need) or "")
			if info.finished then GameTooltip:AddLine(text, 0.36, 0.9, 0.4) else GameTooltip:AddLine(text, 1, 1, 1) end
		end
		if quest.distance then GameTooltip:AddLine(data:Way(quest), 0.7, 0.7, 0.7) end
	end
	GameTooltip:Show()
end

-- A click follows the quest, as on the world map. Again: the nearest one. Several at one place: one after the other.
local function Click(sign)
	local quests, now = sign.quests, 0
	for i, quest in ipairs(quests) do if quest.kind == "quest" and quest.id == data.focus then now = i end end
	local quest = quests[now + 1] or quests[now]
	if quest and quest.kind == "quest" then data:Focus(quest.id) end
	if GameTooltip then GameTooltip:Hide() end
end

local function Create()
	root = CreateFrame("Frame", nil, Minimap)
	root:SetPoint("CENTER", Minimap, "CENTER")
	root:SetSize(2, 2)
	root:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	root:EnableMouse(false)
	root:Hide()
	root.trail, root.signs, root.count = {}, {}, 0
	for i = 1, math.floor((TO - FROM) / EACH) + 1 do
		root.trail[i] = root:CreateTexture(nil, "ARTWORK")
		root.trail[i]:SetTexture(Aura.MEDIA .. "QuestChevron.tga")
	end
	root.arrow = root:CreateTexture(nil, "OVERLAY")
	root.arrow:SetTexture(Aura.MEDIA .. "QuestChevron.tga")
	root.arrow:Hide()
	root.far = root:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	root.far:Hide()
	-- The line below the map
	local line = CreateFrame("Frame", nil, root)
	root.line = line
	line:EnableMouse(false)
	line:Hide()
	line.ground = line:CreateTexture(nil, "BACKGROUND")
	line.ground:SetAllPoints()
	line.ground:SetTexture(Aura.MEDIA .. "MapPlate.tga")
	line.ground:SetTextureSliceMargins(8, 8, 8, 8)
	line.ground:SetVertexColor(0.04, 0.04, 0.05)
	line.ground:SetAlpha(0.8)
	line.goal = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	line.goal:SetPoint("LEFT", BESIDE, 0)
	line.goal:SetJustifyH("LEFT")
	line.goal:SetWordWrap(false)
	line.goal:SetTextColor(1, 0.82, 0.24)
	line.distance = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	line.distance:SetPoint("RIGHT", -BESIDE, 0)
	line.distance:SetJustifyH("RIGHT")
	line.distance:SetWordWrap(false)
end

local function Put(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("CENTER", root, "CENTER", x, y)
end

-- Clockwise from the top. nil: the game does not tell where the player looks, and the map turns with him.
local function Heading()
	if not GetCVarBool("rotateMinimap") then return 0 end
	local facing = GetPlayerFacing()
	if Skin.IsSecret(facing) or type(facing) ~= "number" then return nil end
	return facing
end

local function View()
	local yards = C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
	if Skin.IsSecret(yards) or type(yards) ~= "number" or yards <= 0 then return nil end
	return yards
end

local function Clear()
	for _, texture in ipairs(root.trail) do texture:Hide() end
	root.arrow:Hide()
	root.far:Hide()
	root.count = 0
end

-- What was used before and is not needed now
local function Finish()
	for i = root.count + 1, #root.signs do root.signs[i]:Hide() end
end

-- A sign always stands at its real place. Near the player it gets smaller instead of covering his arrow.
local function Fit(size, reach)
	size = math.min(size, 2 * (reach - OWN))
	return size >= LEAST and math.floor(size) or nil
end

-- Quests at the same place share one sign, and its tooltip tells about all of them.
local function Sign(quest, lit, x, y, s)
	local size = Fit(lit and SIZE or SMALL, math.sqrt(x * x + y * y) / s)
	if not size then return end
	for i = 1, root.count do
		local other = root.signs[i]
		if (other.x - x) ^ 2 + (other.y - y) ^ 2 < (TOGETHER * s) ^ 2 then
			other.quests[#other.quests + 1] = quest
			return
		end
	end
	if root.count >= SIGNS then return end
	root.count = root.count + 1
	local sign = root.signs[root.count]
	if not sign then
		sign = data:NewIcon(root, "Button")
		sign.quests = {}
		sign.skull = Skin.Sign(sign:CreateTexture(nil, "OVERLAY"), "skull")
		sign.skull:SetPoint("CENTER", 0, 0)
		sign:EnableMouse(true)
		sign:RegisterForClicks("LeftButtonUp")
		sign:SetScript("OnClick", function() ns:Try("questGuide.click", Click, sign) end)
		sign:SetScript("OnEnter", function() ns:Try("questGuide.tip", Tip, sign) end)
		sign:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		root.signs[root.count] = sign
	end
	-- The other buttons still belong to the map. The game allows that only outside of fights.
	if not sign.passes and sign.SetPassThroughButtons and not InCombatLockdown() then
		sign.passes = true
		pcall(sign.SetPassThroughButtons, sign, "RightButton", "MiddleButton")
	end
	for i = #sign.quests, 1, -1 do sign.quests[i] = nil end
	sign.quests[1] = quest
	sign.x, sign.y = x, y
	data:Dress(sign, quest, lit, size * s, Skin.Color(theme, "glow"))
	sign.skull:SetShown(quest.kind == "body")
	sign.skull:SetSize(SKULL * s, SKULL * s)
	sign:SetFrameLevel(root:GetFrameLevel() + (lit and 3 or 1))
	Put(sign, x, y)
	sign:Show()
end

-- What is followed: the body, a place, or a quest
local function Lead()
	if data.body then return data.body end
	return db.ways and (data.goal or data:First()) or nil
end

-- Where its sign stands: in the middle of its area, as on the world map. Somebody who takes it back is known better.
local function Place(quest) return quest.kind == "quest" and not quest.done and quest.game or quest.spot end

local function Goal(quest)
	if quest.kind == "quest" and not quest.done then
		for _, info in ipairs(quest.objectives) do
			if not info.finished then
				return info.text, info.need and (info.percent and math.floor(info.have) .. "%" or info.have .. "/" .. info.need) or nil
			end
		end
	end
	return quest.title
end

-- As wide as the text, in steps, so that it does not jump with each number
local function Wide(text, most)
	local width = text.GetUnboundedStringWidth and text:GetUnboundedStringWidth() or text:GetStringWidth()
	if type(width) ~= "number" or Skin.IsSecret(width) then return most end
	return math.min(most, math.ceil(width / 6) * 6)
end

-- Below the plate with the coordinates, or below the map. Is the quest tracker there, inside the map at its lower edge.
local function PlaceLine(k)
	local line = root.line
	local s = k * scale
	line:SetScale(s)
	line:ClearAllPoints()
	local under = ns.InfoPlate and ns.InfoPlate.Bottom and ns.InfoPlate:Bottom()
	if under then
		line:SetPoint("TOP", under, "BOTTOM", 0, -2 / s)
	else
		local ring = ns.MinimapRing and ns.MinimapRing.IsActive()
		line:SetPoint("TOP", Minimap, "BOTTOM", 0, -((ring and RADIUS * k * (512 / 368 - 1) or 0) + BELOW * k) / s)
	end
	local box = ns.QuestTracker and ns.QuestTracker.Box and ns.QuestTracker:Box()
	local read = ns.Read
	local own, all, whole = read(line.GetEffectiveScale, line), read(UIParent.GetEffectiveScale, UIParent), read(UIParent.GetHeight, UIParent)
	local left, top, wide, high = read(line.GetLeft, line), read(line.GetTop, line), read(line.GetWidth, line), read(line.GetHeight, line)
	if not (own and all and whole and left and top and wide and high) then return end
	local f = own / all
	left, top, wide, high = left * f, whole - top * f, wide * f, high * f
	if top + high > whole or box and left < box[1] + box[3] and left + wide > box[1] and top < box[2] + box[4] and top + high > box[2] then
		line:ClearAllPoints()
		line:SetPoint("CENTER", Minimap, "BOTTOM", 0, 22 * k / s)
	end
end

local function Line(lead, yards, inside, k, all)
	local line = root.line
	if not (lead and (db.distance or all)) then return line:Hide() end
	local goal, count = Goal(lead)
	local far = yards and (inside and ns.L.questsHere or data:Yards(yards)) or lead.spot and ns.L.mapFarShort or ""
	if count then far = far ~= "" and count .. "   " .. far or count end -- never cut off, however long the name is
	if line.said ~= goal or line.far ~= far or line.k ~= k or line.scale ~= scale or line.at + 1 < GetTime() or not line:IsShown() then
		line.said, line.far, line.k, line.scale, line.at = goal, far, k, scale, GetTime()
		line.goal:SetText(goal)
		line.distance:SetText(far)
		local a, b = Wide(line.goal, WORDS), far ~= "" and Wide(line.distance, 150) or 0
		line.goal:SetWidth(a + 1)
		line.distance:SetWidth(b + 1)
		line:SetSize(a + b + 2 * BESIDE + (b > 0 and 10 or 2), HEIGHT)
		line:Show()
		PlaceLine(k)
	end
end

function guide:Draw()
	if not root then return end
	local here, lead = data.position, Lead()
	local heading, view = Heading(), View()
	local north, west, _, world = UnitPosition("player") -- newer than what the list knows
	local width = Minimap:GetWidth()
	if not here or Skin.IsSecret(north) or Skin.IsSecret(west) or Skin.IsSecret(world) or not north or not west or world ~= here.world or Skin.IsSecret(width) then
		last.north = nil
		root.line:Hide()
		Clear()
		return Finish()
	end
	-- Nothing has moved: nothing to draw.
	if last.north == north and last.west == west and last.heading == heading and last.view == view and last.width == width then return end
	last.north, last.west, last.heading, last.view, last.width = north, west, heading, view, width
	local k = width / 2 / RADIUS -- places
	local s = k * scale          -- sizes
	local all = data.body ~= nil -- the way to the body is shown as a whole
	Clear()
	local up, right, yards, arrived
	if lead and lead.spot and lead.spot.world == world then
		local far, within, n, w = data:Reach(lead, north, west, world)
		if far then
			yards, arrived, up, right = far, within, n - north, west - w
		else
			up, right = lead.spot.north - north, west - lead.spot.west
			yards, arrived = math.sqrt(up * up + right * right), lead.inside
		end
	end
	Line(lead, yards, arrived, k, all)
	if not (heading and view) then
		last.north = nil
		return Finish()
	end
	if yards then
		local angle = math.atan2(right, up) + heading
		local reach = yards / view * RADIUS
		local inside = reach <= EDGE
		-- The sign has a place of its own, which may lie in another direction than the nearest edge of the area.
		local place = Place(lead)
		local signUp, signRight = place.north - north, west - place.west
		local signAngle, signReach = math.atan2(signRight, signUp) + heading, math.sqrt(signUp * signUp + signRight * signRight) / view * RADIUS
		local signs = (db.numbers or all) and place.world == world
		if (db.path or all) and not arrived then
			local ends = inside and reach - SPARE or TO
			for n, texture in ipairs(root.trail) do
				local r = FROM + (n - 1) * EACH
				if r <= ends then
					Put(texture, math.sin(angle) * r * k, math.cos(angle) * r * k)
					texture:SetSize(12 * s, 12 * s)
					texture:SetRotation(-angle)
					texture:SetAlpha(0.5 + 0.5 * r / TO)
					texture:Show()
				end
			end
		end
		local top = math.abs((angle + math.pi) % TURN - math.pi)
		local low = CREST * math.max(0, 1 - top / CREST_WIDE)
		if signReach > EDGE then
			signAngle, signReach = angle, HOLD - low
			if arrived then signs = false end
		end
		local signX, signY = math.sin(signAngle) * signReach * k, math.cos(signAngle) * signReach * k
		if (db.arrow or all) and not arrived and yards > ARRIVED then
			Put(root.arrow, math.sin(angle) * (ARROW - low) * k, math.cos(angle) * (ARROW - low) * k)
			root.arrow:SetSize(POINT * s, POINT * s)
			root.arrow:SetRotation(-angle)
			root.arrow:Show()
			-- The distance stands behind the arrow, but never over the sign
			local r = FAR_IN - low - 8 * math.abs(math.sin(angle)) -- beside the arrow the text needs more room than below it
			local x, y = math.sin(angle) * k, math.cos(angle) * k
			if signs and (x * r - signX) ^ 2 + (y * r - signY) ^ 2 < (ROOM * s) ^ 2 then
				r = signReach > 60 and FAR_LOW - low - 12 * math.abs(math.sin(angle)) or signReach - ROOM
			end
			Put(root.far, x * r, y * r)
			local far = data:Yards(yards)
			if root.told ~= far then
				root.told = far
				root.far:SetText(far)
			end
			root.far:Show()
		end
		if signs then Sign(lead, true, signX, signY, s) end
	end
	if db.numbers and db.ways and not all then
		local cos, sin, unit = math.cos(heading), math.sin(heading), RADIUS * k / view
		for _, quest in ipairs(data.list) do
			local spot = Place(quest)
			if quest.kind == "quest" and quest ~= lead and spot and spot.world == world and not quest.failed then
				up, right = (spot.north - north) * unit, (west - spot.west) * unit
				local off = up * up + right * right
				if off <= (EDGE * k) ^ 2 then Sign(quest, false, right * cos + up * sin, up * cos - right * sin, s) end
			end
		end
	end
	Finish()
end

local function Paint()
	local r, g, b = Skin.Color(theme, "glow")
	for _, texture in ipairs(root.trail) do texture:SetVertexColor(r, g, b) end
	root.arrow:SetVertexColor(r, g, b)
end

---------------------------------------------------------------------------
-- The areas of the quests in the colors of the specialization
---------------------------------------------------------------------------
-- The game tells for a point of a map which quest it belongs to (for the tooltips of its world map). Its outline is
-- found with that, once for each quest and a few points in each frame, and drawn with lines and plain colors. The
-- blue areas of the game go away only after a first outline was found: whatever fails, they are still there.
local COARSE_X, COARSE_Y = 96, 64        -- points over the whole map to find an area
local AROUND, FINE = 80, 24              -- yards and points around the place of the quest, for small areas
local CELLS, CELL = 56, 5                -- the outline: cells in each direction, and their smallest size in yards
local HALVES = 6                         -- each point of the outline is found this exactly
local BUDGET, PROBES = 1.5, 250          -- milliseconds in a frame; points in a frame without a clock
local ROUGH = 1.5                        -- yards: a bend smaller than this is left out
local TRIES, AGAIN = 4, 20               -- the game may still be loading the areas after the login
local MOST, FAR = 5, 2500                -- quests, yards
local INNER, ROW = 97.5, 3                 -- the picture ends below the ring; height of a stripe of the ground
local LINE, RIM = 1.6, 3               -- widths of the outline and of its dark edge
local GROUND, DIM = 0.16, 0.76           -- strength of the ground; brightness of the colors
local GLIDE = 1                          -- the finished picture moves along this far before it is drawn anew

local zone, asker, tracer
local areas = {}                         -- by quest: state, loops, tries, at
local wanted = {}
local drawn = {}
local hidden, covered = false, false

local function Looks() return enabled and db.look and theme ~= nil and theme ~= ns.Neutral end

-- Once the strength was changed, the areas come back only with a reload.
local function Cover(kind)
	for _, part in ipairs({ "Inside", "Outside", "Ring" }) do
		local set = Minimap["Set" .. kind .. "Blob" .. part .. "Alpha"]
		-- Each in a call of its own: a client without one of them keeps the others.
		if set then pcall(set, Minimap, 0) end
	end
end

local function HideArea()
	if not Minimap or not enabled then return end
	if db.hide and not hidden then
		hidden, covered = true, true
		Cover("Quest")
		Cover("Task")
	elseif drawn.found and Looks() and not covered then
		covered = true
		Cover("Quest")
	end
end

local function Asker()
	if asker == nil then
		local ok, made = pcall(CreateFrame, "QuestPOIFrame", nil, UIParent)
		asker = ok and made and made.DrawBlob and made.UpdateMouseOverTooltip and made.SetMapID and made or false
		if asker then
			asker:SetPoint("BOTTOMLEFT", UIParent, "TOPRIGHT", 100, 100) -- it is asked, never seen
			asker:SetSize(1002, 668)
			asker:EnableMouse(false)
			pcall(asker.SetFillAlpha, asker, 0)
			pcall(asker.SetBorderAlpha, asker, 0)
		end
	end
	return asker
end

local function Simplify(points, first, last, keep)
	local a, b = points[first], points[last]
	local dx, dy = b[1] - a[1], b[2] - a[2]
	local long = math.sqrt(dx * dx + dy * dy)
	local far, at = ROUGH, nil
	for i = first + 1, last - 1 do
		local px, py = points[i][1] - a[1], points[i][2] - a[2]
		local off = long > 0 and math.abs(px * dy - py * dx) / long or math.sqrt(px * px + py * py)
		if off > far then far, at = off, i end
	end
	if at then
		Simplify(points, first, at, keep)
		keep[#keep + 1] = points[at]
		Simplify(points, at, last, keep)
	end
end

-- The loops around an area in yards { north, west }, or nil. Runs as a coroutine.
local function Trace(id, map, spot)
	local frame = asker
	local corner, other = data:World(map, 0, 0), data:World(map, 1, 1)
	if not corner or not other then return end
	local tall, wide = math.abs(other.north - corner.north), math.abs(other.west - corner.west) -- yards
	if tall == 0 or wide == 0 then return end
	pcall(frame.SetMapID, frame, map)
	frame:Show()
	coroutine.yield() -- it has a place on the screen now
	frame:GetRect()
	pcall(frame.DrawNone, frame)
	if not pcall(frame.DrawBlob, frame, id, true) then return end
	coroutine.yield()

	local clock = debugprofilestop
	local start, count = clock and clock(), 0
	local function Within(x, y)
		count = count + 1
		if count >= PROBES or clock and count % 20 == 0 and clock() - start > BUDGET then
			coroutine.yield()
			start, count = clock and clock(), 0
		end
		local ok, quest = pcall(frame.UpdateMouseOverTooltip, frame, x, y)
		return ok and not Skin.IsSecret(quest) and quest == id
	end
	if Within(-0.5, -0.5) or Within(1.5, 1.5) then return end -- it says yes to everything

	local left, right, top, bottom
	local function Found(x, y)
		left, right = math.min(left or x, x), math.max(right or x, x)
		top, bottom = math.min(top or y, y), math.max(bottom or y, y)
	end
	for j = 1, COARSE_Y do
		for i = 1, COARSE_X do
			local x, y = (i - 0.5) / COARSE_X, (j - 0.5) / COARSE_Y
			if Within(x, y) then Found(x, y) end
		end
	end
	local x0, y0 = data:Point(map, spot)
	if x0 then
		for j = -FINE / 2, FINE / 2 do
			for i = -FINE / 2, FINE / 2 do
				local x, y = x0 + i / FINE * 2 * AROUND / wide, y0 + j / FINE * 2 * AROUND / tall
				if Within(x, y) then Found(x, y) end
			end
		end
	end
	if not left then return end
	local more, moreY = math.max(1 / COARSE_X, 10 / wide), math.max(1 / COARSE_Y, 10 / tall)
	left, right, top, bottom = left - more, right + more, top - moreY, bottom + moreY
	local size = math.max((right - left) * wide / CELLS, (bottom - top) * tall / CELLS, CELL)
	local nx, ny = math.ceil((right - left) * wide / size), math.ceil((bottom - top) * tall / size)
	local sx, sy = size / wide, size / tall
	local node = {}
	for j = 0, ny do
		for i = 0, nx do
			-- Nothing at the rim, so that every loop is closed
			node[j * (nx + 1) + i] = i > 0 and j > 0 and i < nx and j < ny and Within(left + i * sx, top + j * sy)
		end
	end

	-- Where the outline crosses the side of a cell. Sides: an even number to the right, an odd one down.
	local points, links = {}, {}
	local function Side(i, j, down)
		local key = (j * (nx + 1) + i) * 2 + (down and 1 or 0)
		if not points[key] then
			local a = node[j * (nx + 1) + i]
			local low, high = 0, 1
			for _ = 1, HALVES do
				local mid = (low + high) / 2
				if Within(left + (i + (down and 0 or mid)) * sx, top + (j + (down and mid or 0)) * sy) == a then low = mid else high = mid end
			end
			local mid = (low + high) / 2
			local place = data:World(map, left + (i + (down and 0 or mid)) * sx, top + (j + (down and mid or 0)) * sy)
			points[key], links[key] = { place.north, place.west }, {}
		end
		return key
	end
	local function Join(a, b)
		table.insert(links[a], b)
		table.insert(links[b], a)
	end
	for j = 0, ny - 1 do
		for i = 0, nx - 1 do
			local n = j * (nx + 1) + i
			local a, b, c, d = node[n], node[n + 1], node[n + nx + 2], node[n + nx + 1] -- clockwise from the upper left
			local sides = {}
			if a ~= b then sides[#sides + 1] = Side(i, j, false) end
			if b ~= c then sides[#sides + 1] = Side(i + 1, j, true) end
			if c ~= d then sides[#sides + 1] = Side(i, j + 1, false) end
			if d ~= a then sides[#sides + 1] = Side(i, j, true) end
			if #sides == 2 then
				Join(sides[1], sides[2])
			elseif #sides == 4 then
				if Within(left + (i + 0.5) * sx, top + (j + 0.5) * sy) == a then
					Join(sides[1], sides[2])
					Join(sides[3], sides[4])
				else
					Join(sides[1], sides[4])
					Join(sides[2], sides[3])
				end
			end
		end
	end
	local loops, been = {}, {}
	for first in pairs(points) do
		if not been[first] then
			local line, at = {}, first
			while at do
				been[at] = true
				line[#line + 1] = points[at]
				local a, b = links[at][1], links[at][2]
				at = a and not been[a] and a or b and not been[b] and b or nil
			end
			-- Two halves: a closed line has no end to begin with
			local half = math.floor(#line / 2) + 1
			line[#line + 1] = line[1]
			local keep = { line[1] }
			if half > 1 then
				Simplify(line, 1, half, keep)
				keep[#keep + 1] = line[half]
				Simplify(line, half, #line, keep)
			end
			if #keep >= 3 then loops[#loops + 1] = keep end
		end
	end
	return #loops > 0 and loops or nil
end

local function State(quest)
	local text = quest.done and "done" or "open"
	for _, goal in ipairs(quest.objectives or {}) do text = text .. (goal.finished and 1 or 0) end
	return text
end

-- The one that the player has clicked comes first, wherever it is.
local function Nearer(a, b)
	if (a.id == data.focus) ~= (b.id == data.focus) then return a.id == data.focus end
	return (a.distance or FAR) < (b.distance or FAR)
end

-- Which quests have an area on the map, and which of them the game is asked about next
local forMap = false                     -- the world map shows the area of the quest that the player has clicked
local nextLook = 0                       -- between two looks at what is still to do
local IDLE = 0.25
local function Want()
	local list, logged = {}, {}
	local looks = Looks()
	for _, quest in ipairs(data.list) do
		if quest.kind == "quest" then logged[quest.id] = true end
		if quest.kind == "quest" and quest.game and quest.game.map
			and (quest.id == data.focus or looks and quest.distance and quest.distance < FAR) then list[#list + 1] = quest end
	end
	table.sort(list, Nearer)
	for i = #list, MOST + 1, -1 do list[i] = nil end
	local same, shows = #list == #wanted, ""
	for i, quest in ipairs(list) do
		same = same and wanted[i].id == quest.id
		if quest.inside then shows = shows .. quest.id .. " " end
	end
	local first = data:First()
	shows = shows .. "of " .. (first and first.id or 0)
	drawn.first = first and first.id
	if shows ~= drawn.shows then drawn.north, drawn.shows = nil, shows end
	wanted = list
	for id in pairs(areas) do if not logged[id] then areas[id] = nil end end
	if not same then drawn.north, nextLook = nil, 0 end -- otherwise the picture is still right
end

local function NextTrace()
	local now = GetTime()
	for _, quest in ipairs(wanted) do
		local area, state = areas[quest.id], State(quest)
		if not area then
			area = {}
			areas[quest.id] = area
		end
		local map = quest.game.map
		if area.state ~= state or area.map ~= map then
			area.old = area.state ~= nil and area.state ~= state
			area.state, area.map, area.tries, area.at = state, map, 0, 0
		end
		if area.tries < TRIES and now >= area.at then
			area.tries, area.at = area.tries + 1, now + AGAIN
			return quest, area
		end
	end
end

local function TraceStep()
	if not tracer then
		local now = GetTime()
		if asker == false or now < nextLook then return end
		nextLook = now + IDLE
		local quest, area = NextTrace()
		if not quest or not Asker() then return end
		tracer = { area = area, run = coroutine.create(Trace), id = quest.id, map = quest.game.map, spot = quest.game }
	end
	local ok, loops = coroutine.resume(tracer.run, tracer.id, tracer.map, tracer.spot)
	if ok and coroutine.status(tracer.run) ~= "dead" then return end
	local area = tracer.area
	local world = tracer.spot.world
	tracer, nextLook = nil, 0
	pcall(asker.DrawNone, asker)
	asker:Hide()
	if not ok then
		area.tries = TRIES
		error(loops, 0)
	end
	if loops then
		loops.world = world
		area.loops, area.tries = loops, TRIES
		if not drawn.found then
			drawn.found = true
			ns:RunOutOfCombat("questGuide.area", HideArea)
		end
	elseif area.old then
		area.loops = nil -- a part of the quest is done, and its area is gone
	end
	area.old = nil
	drawn.north = nil
end

-- Not to the next whole pixel: that looks like shaking while the player walks.
local function Float(region)
	if region.SetSnapToPixelGrid then region:SetSnapToPixelGrid(false) end
	if region.SetTexelSnappingBias then region:SetTexelSnappingBias(0) end
	return region
end

local rows, sizes = {}, {}
local function Stripe(n)
	local texture = zone.ground[n]
	if not texture then
		texture = Float(zone:CreateTexture(nil, "BACKGROUND"))
		zone.ground[n] = texture
		texture:SetColorTexture(zone.r, zone.g, zone.b, GROUND)
	end
	return texture
end

local function Stroke(n)
	local pair = zone.lines[n]
	if not pair then
		pair = { Float(zone:CreateLine(nil, "BORDER")), Float(zone:CreateLine(nil, "ARTWORK")) }
		zone.lines[n] = pair
		pair[1]:SetColorTexture(0.03, 0.02, 0.02, 1)
		pair[2]:SetColorTexture(zone.r, zone.g, zone.b, 1)
	end
	return pair
end

local function DrawAreas()
	local heading, view, width = Heading(), View(), Minimap:GetWidth()
	local north, west, _, world = UnitPosition("player")
	local lost = not heading or not view or Skin.IsSecret(width) or Skin.IsSecret(north) or Skin.IsSecret(west) or Skin.IsSecret(world) or not north or not west
	if not lost and drawn.north and drawn.heading == heading and drawn.view == view and drawn.width == width then
		if drawn.atNorth == north and drawn.atWest == west then return end
		-- A small step: only the whole picture moves, in each frame and between the pixels.
		local unit = width / 2 / view
		local up, right = (drawn.north - north) * unit, (west - drawn.west) * unit
		if up * up + right * right <= (GLIDE * width / 2 / RADIUS) ^ 2 then
			local cos, sin = math.cos(heading), math.sin(heading)
			drawn.atNorth, drawn.atWest = north, west
			zone:SetPoint("CENTER", Minimap, "CENTER", right * cos + up * sin, up * cos - right * sin)
			return
		end
	end
	zone:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
	local stripes, strokes = 0, 0
	if not lost then
		drawn.north, drawn.west, drawn.heading, drawn.view, drawn.width = north, west, heading, view, width
		drawn.atNorth, drawn.atWest = north, west
		local k = width / 2 / RADIUS
		local radius, step, unit = INNER * k, ROW * k, width / 2 / view
		local half = math.floor(radius / step)
		local cos, sin = math.cos(heading), math.sin(heading)
		for _, quest in ipairs(wanted) do
			local area = areas[quest.id]
			if area and area.loops and quest.game.world == world and (db.allAreas or quest.id == drawn.first) then
				for r = -half, half do sizes[r] = 0 end
				for _, loop in ipairs(area.loops) do
					local before = loop[#loop]
					local up, right = (before[1] - north) * unit, (west - before[2]) * unit
					local x1, y1 = right * cos + up * sin, up * cos - right * sin
					for _, point in ipairs(loop) do
						up, right = (point[1] - north) * unit, (west - point[2]) * unit
						local x2, y2 = right * cos + up * sin, up * cos - right * sin
						-- The ground: where this side crosses the middle of a stripe
						if y1 ~= y2 then
							local low, high = math.min(y1, y2), math.max(y1, y2)
							for r = math.max(-half, math.ceil(low / step)), math.min(half, math.ceil(high / step) - 1) do
								local row = rows[r]
								if not row then
									row = {}
									rows[r] = row
								end
								local n = sizes[r] + 1
								local x = x1 + (r * step - y1) * (x2 - x1) / (y2 - y1)
								while n > 1 and row[n - 1] > x do
									row[n] = row[n - 1]
									n = n - 1
								end
								row[n] = x
								sizes[r] = sizes[r] + 1
							end
						end
						-- The outline: the part of this side within the round map
						local dx, dy = x2 - x1, y2 - y1
						local a, b, c = dx * dx + dy * dy, x1 * dx + y1 * dy, x1 * x1 + y1 * y1 - radius * radius
						local root2 = b * b - a * c
						if a > 0 and root2 > 0 then
							root2 = math.sqrt(root2)
							local from, to = math.max(0, (-b - root2) / a), math.min(1, (-b + root2) / a)
							if from < to then
								strokes = strokes + 1
								local pair = Stroke(strokes)
								local over = 0.3 * LINE * k / math.sqrt(a) -- no gap at a bend
								local s, e = from > 0 and from or -over, to < 1 and to or 1 + over
								for i, line in ipairs(pair) do
									line:SetStartPoint("CENTER", zone, x1 + dx * s, y1 + dy * s)
									line:SetEndPoint("CENTER", zone, x1 + dx * e, y1 + dy * e)
									line:SetThickness((i == 1 and RIM or LINE) * k)
									line:Show()
								end
							end
						end
						x1, y1 = x2, y2
					end
				end
				for r = -half, half do
					local chord = math.sqrt(math.max(0, radius * radius - (r * step) ^ 2))
					for n = 1, sizes[r] - 1, 2 do
						local a, b = math.max(-chord, rows[r][n]), math.min(chord, rows[r][n + 1])
						if b > a then
							stripes = stripes + 1
							local texture = Stripe(stripes)
							texture:SetPoint("LEFT", zone, "CENTER", a, r * step)
							texture:SetSize(b - a, step)
							texture:Show()
						end
					end
				end
			end
		end
	else
		drawn.north = nil
	end
	for i = stripes + 1, zone.stripes do zone.ground[i]:Hide() end
	for i = strokes + 1, zone.strokes do
		zone.lines[i][1]:Hide()
		zone.lines[i][2]:Hide()
	end
	zone.stripes, zone.strokes = stripes, strokes
end
guide.DrawAreas = DrawAreas

local function RefreshAreas()
	local on = Looks()
	if not on then
		if zone then zone:Hide() end
		return false
	end
	if not zone then
		zone = CreateFrame("Frame", nil, Minimap)
		zone:SetPoint("CENTER", Minimap, "CENTER")
		zone:SetSize(2, 2)
		zone:SetFrameLevel(Minimap:GetFrameLevel() + 1)
		zone:EnableMouse(false)
		zone.ground, zone.lines, zone.stripes, zone.strokes = {}, {}, 0, 0
		if not zone.CreateLine then asker = false end
		zone:SetScript("OnUpdate", function()
			ns:Try("questGuide.trace", TraceStep)
			ns:Try("questGuide.areas", DrawAreas)
		end)
	end
	local r, g, b = Skin.Color(theme, "glow")
	zone.r, zone.g, zone.b = r * DIM, g * DIM, b * DIM
	for _, texture in ipairs(zone.ground) do texture:SetColorTexture(zone.r, zone.g, zone.b, GROUND) end
	for _, pair in ipairs(zone.lines) do pair[2]:SetColorTexture(zone.r, zone.g, zone.b, 1) end
	drawn.north = nil
	zone:Show()
	return true
end

-- The outline of an area for the world map, with the continent in loops.world. nil: not known yet, or it has none
function guide:Loops(id) return areas[id] and areas[id].loops or nil end

local pump -- finds outlines while the minimap itself shows none of them
local function Pump(on)
	if not pump then
		if not on then return end
		pump = CreateFrame("Frame")
		if not pump.CreateLine then asker = false end
		pump:SetScript("OnUpdate", function() ns:Try("questGuide.trace", TraceStep) end)
	end
	pump:SetShown(on)
end

local function Refresh()
	ns:RunOutOfCombat("questGuide.area", HideArea)
	data.free = enabled and db.chosen or nil
	data.outline = enabled and function(id) return areas[id] and areas[id].loops end or nil
	if not Minimap or not theme then return end
	local on = enabled and db.ways and (db.arrow or db.path or db.numbers or db.distance)
	local zones = RefreshAreas()
	Pump(forMap and not zones)
	local areasToo = zones or forMap
	local body = enabled and db.body or false
	data.wantsBody = body or nil
	if not root and not on and not body then
		data:Watch("guide", areasToo and Want or data.free and function() end or nil)
		return
	end
	if not root then
		Create()
		root:SetScript("OnUpdate", function() ns:Try("questGuide", guide.Draw, guide) end) -- as smooth as the map
	end
	last.north = nil
	Paint()
	data:Watch("guide", (on or body or areasToo or data.free) and function()
		last.north = nil
		if areasToo then Want() end
		root:SetShown((on or body and data.body ~= nil) and data.position ~= nil and (Lead() ~= nil or #data.list > 0))
	end or nil)
	if not on and not (body and data.body) then root:Hide() end
end

-- The world map wants to show the area of the clicked quest, or no longer.
function guide:ForMap(on)
	on = on and true or false
	if forMap == on then return end
	forMap = on
	if theme then Refresh() end
end

function guide:OnInitialize(saved) db = saved end

-- For the button in the title of the quest tracker. The areas of the quests stay either way.
function guide:IsOn() return enabled and db ~= nil and db.ways end

function guide:Toggle()
	local on = not self:IsOn()
	if on and not enabled then
		ns.Components:Set(self.id, "enabled", true)
		enabled = true
	end
	ns.Components:Set(self.id, "ways", on)
	Refresh() -- at once
end

function guide:ApplyTheme(now)
	theme = now
	Refresh()
end

function guide:SetEnabled(on)
	enabled = on and true or false
	Refresh()
end

function guide:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1) -- of the marks; the ways belong to the map
	last.north = nil
end

ns.Components:Register(guide)
