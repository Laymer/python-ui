-- Component "infoPlate": one slim plate below the minimap with the place of the player, the state of the gear and the
-- free room in the bags. It takes the place of the coordinates of the game, which are only made invisible.
--
-- The plate belongs to the minimap: it moves and grows with it.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local plate = {
	id = "infoPlate",
	title = "Info Plate",
	defaults = { enabled = true, scale = 1, coords = true, goal = true, gear = true, bags = true },
	options = {
		{ key = "coords", label = "Coordinates", type = "toggle" },
		{ key = "goal", label = "Next quest goal in dungeons", type = "toggle", tooltip = "Instead of the coordinates, which the game does not tell inside. It changes as soon as one is finished. Your mouse over the plate shows all of them." },
		{ key = "gear", label = "State of my gear", type = "toggle", tooltip = "In percent. The shield turns yellow below 50 percent and red below 25 percent or when a piece is broken." },
		{ key = "bags", label = "Free room in my bags", type = "toggle", tooltip = "Without bags for special things, such as a quiver. Red: three places or fewer." },
	},
}
ns.InfoPlate = plate

-- The measures belong to a map with this radius and grow with it.
local RADIUS = 99
local RING = 512 / 368           -- outer side of the ring compared with the map (Minimap.lua)
local BELOW, BARE = 5, 8         -- under the ring, and under a map without it
local HEIGHT, ENDS, GAP = 26, 20, 11
local SIGN, BESIDE = 13, 4       -- a sign and the space to its number
local GOAL = 146                 -- at most, for the next goal in a dungeon
local COORDS, GEAR, BAGS = 74, 33, 16 -- room for the texts: it stays the same, so that nothing jumps
local EACH = 0.2                 -- seconds between two looks at the place
local SLOTS = 18
local FINE, WORN, BAD = { 0.45, 0.82, 0.45 }, { 1, 0.84, 0.3 }, { 1, 0.35, 0.3 }
local SACK = { 0.8, 0.64, 0.42 }
local WHITE, GRAY = { 1, 1, 1 }, { 0.72, 0.72, 0.72 }
local FEW = 3

local db, theme
local enabled, scale = false, 1
local root, events
local here = {}
local state = { total = nil, worst = nil, name = nil, free = nil }
local coordsAlpha

local function Read(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, a, b = pcall(fn, ...)
	if ok and ns:Readable(a) and ns:Readable(b) then return a, b end
end

---------------------------------------------------------------------------
-- What it tells
---------------------------------------------------------------------------

local function Gear()
	local have, whole, worst, slot = 0, 0, nil, nil
	for i = 1, SLOTS do
		local now, most = Read(GetInventoryItemDurability, i)
		if type(now) == "number" and type(most) == "number" and most > 0 then
			have, whole = have + now, whole + most
			if not worst or now / most < worst then worst, slot = now / most, i end
		end
	end
	state.total, state.worst, state.slot = whole > 0 and have / whole or nil, worst, slot
end

local function Bags()
	local free
	for bag = 0, NUM_BAG_SLOTS or 4 do
		local count, kind = Read(C_Container and C_Container.GetContainerNumFreeSlots, bag)
		if type(count) == "number" and (kind == nil or kind == 0) then free = (free or 0) + count end
	end
	state.free = free
end

-- Without a new table each time: this runs while the player walks.
local function Place()
	local map = Read(C_Map and C_Map.GetBestMapForUnit, "player")
	if type(map) ~= "number" then return end
	local north, west, _, world = UnitPosition("player")
	if ns:Readable(north) and ns:Readable(west) and ns:Readable(world) and north and west then
		here.north, here.west, here.world = north, west, world
		local x, y = ns.QuestData:Point(map, here)
		if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
	end
	local spot = Read(C_Map.GetPlayerMapPosition, map, "player")
	if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" and ns:Readable(spot.x) and ns:Readable(spot.y) then return spot.x, spot.y end
end

---------------------------------------------------------------------------
-- The plate
---------------------------------------------------------------------------

local function Tint(region, color) region:SetVertexColor(color[1], color[2], color[3]) end

local Arrange

-- In a dungeon there is no place to tell, but a goal. It is only worked out again after news.
local known = {}
local function Goal()
	local run = db.goal and ns.Dungeon and ns.Dungeon.run
	if not run then
		known.run = nil
		return
	end
	local stamp, focus, killed = ns.DungeonQuests.stamp, ns.QuestData.focus, 0
	for _, boss in ipairs(run.bosses) do if boss.killed then killed = killed + 1 end end
	if known.run ~= run or known.stamp ~= stamp or known.focus ~= focus or known.killed ~= killed or known.bosses ~= #run.bosses then
		known.run, known.stamp, known.focus, known.killed, known.bosses = run, stamp, focus, killed, #run.bosses
		local goal = ns.DungeonQuests:Next()
		known.text = goal and goal.text
		known.value = goal and goal.need and (goal.percent and math.floor(goal.have) .. "%" or goal.have .. "/" .. goal.need) or nil
	end
	return known.text, known.value
end

local function Coords()
	local text, value = Goal()
	local goal = text and (value and text .. "  " .. value or text) or nil
	if goal ~= root.goal then
		root.goal, root.told = goal, nil
		root.count:SetText(value or "")
		if goal then
			root.coords:SetText(text)
			root.coords:SetTextColor(1, 0.82, 0.24)
		else
			root.coords:SetTextColor(1, 1, 1)
		end
		Arrange()
	end
	if goal then return end
	local x, y = Place()
	if x then x, y = math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5) end
	if root.x == x and root.y == y and root.told then return end
	root.x, root.y, root.told = x, y, true
	root.coords:SetText(x and ("%.1f, %.1f"):format(x / 10, y / 10) or L.infoNoPlace)
end

local function Numbers()
	local total, worst, free = state.total, state.worst, state.free
	root.gear:SetText(total and math.floor(total * 100 + 0.5) .. "%" or "-")
	Tint(root.shield, not total and FINE or (worst == 0 or total < 0.25) and BAD or total < 0.5 and WORN or FINE)
	root.bags:SetText(free or "-")
	Tint(root.sack, free and free <= FEW and BAD or SACK)
end

local function Tip()
	if not GameTooltip then return end
	GameTooltip:SetOwner(root, "ANCHOR_BOTTOM")
	GameTooltip:SetText(L.infoTitle, Skin.Color(theme, "glow"))
	local run = db.goal and ns.Dungeon and ns.Dungeon.run
	if run then
		for _, quest in ipairs(ns.DungeonQuests:List(run.id, run.name)) do
			GameTooltip:AddLine(quest.title, 1, 0.82, 0.24)
			for _, line in ipairs(ns.DungeonQuests:Lines(quest)) do
				local tone = line.done and FINE or line.group and GRAY or WHITE
				GameTooltip:AddLine("  " .. line.text .. (line.value and "  " .. line.value or ""), tone[1], tone[2], tone[3])
			end
		end
	end
	if db.gear and state.total then
		GameTooltip:AddLine(L.infoGear:format(math.floor(state.total * 100 + 0.5)), 1, 1, 1)
		local link = state.slot and Read(GetInventoryItemLink, "player", state.slot)
		if type(link) == "string" and state.worst < 1 then
			GameTooltip:AddLine(L.infoWorst:format(link, math.floor(state.worst * 100 + 0.5)), 1, 1, 1)
		end
	end
	if db.bags and state.free then GameTooltip:AddLine(L.infoBags:format(state.free), 1, 1, 1) end
	GameTooltip:Show()
end

local function Create()
	root = CreateFrame("Frame", nil, Minimap)
	root:Hide()
	root:SetClampedToScreen(true)
	root.strip = Skin.NewStrip(root)
	local front = CreateFrame("Frame", nil, root)
	front:SetAllPoints(root)
	front:EnableMouse(false)
	for _, name in ipairs({ "coords", "count", "gear", "bags" }) do
		local text = front:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		root[name] = text
	end
	root.shield = Skin.Sign(front:CreateTexture(nil, "ARTWORK"), "shield")
	root.sack = Skin.Sign(front:CreateTexture(nil, "ARTWORK"), "bag")
	root:EnableMouse(true)
	if root.SetMouseClickEnabled then root:SetMouseClickEnabled(false) end -- clicks go through to the world
	root:SetScript("OnEnter", function() ns:Try("infoPlate.tip", Tip) end)
	root:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	root.wait = 0
end

-- As wide as the text, in steps, so that it does not jump with each letter
local function Wide(text, most)
	local width = text.GetUnboundedStringWidth and text:GetUnboundedStringWidth() or text:GetStringWidth()
	if type(width) ~= "number" or Skin.IsSecret(width) then return most end
	return math.min(most, math.ceil(width / 6) * 6)
end

function Arrange()
	local width = Minimap:GetWidth()
	if Skin.IsSecret(width) or width <= 0 then return end
	local k = width / 2 / RADIUS
	local parts = {}
	if db.coords and root.goal then
		local count = root.count:GetText()
		parts[#parts + 1] = { root.coords, nil, math.max(30, Wide(root.coords, GOAL)) }
		if count and count ~= "" then parts[#parts + 1] = { root.count, nil, Wide(root.count, 40) } end
	elseif db.coords then
		parts[#parts + 1] = { root.coords, nil, COORDS }
	end
	if db.gear then parts[#parts + 1] = { root.gear, root.shield, GEAR } end
	if db.bags then parts[#parts + 1] = { root.bags, root.sack, BAGS } end
	local whole = 2 * ENDS + GAP * (#parts - 1)
	for _, part in ipairs(parts) do whole = whole + part[3] + (part[2] and SIGN + BESIDE or 0) end
	for _, name in ipairs({ "coords", "count", "gear", "bags", "shield", "sack" }) do root[name]:Hide() end
	local x = ENDS
	for _, part in ipairs(parts) do
		if part[2] then
			part[2]:ClearAllPoints()
			part[2]:SetPoint("LEFT", root, "LEFT", x, 0)
			part[2]:SetSize(SIGN, SIGN)
			part[2]:Show()
			x = x + SIGN + BESIDE
		end
		part[1]:ClearAllPoints()
		part[1]:SetPoint("LEFT", root, "LEFT", x, 0)
		part[1]:SetWidth(part[3] + GAP / 2)
		part[1]:Show()
		x = x + part[3] + GAP
	end
	local s = k * scale
	root:SetScale(s)
	root:SetSize(whole, HEIGHT)
	root.strip:Fit(whole, HEIGHT)
	root:SetFrameLevel(Minimap:GetFrameLevel() + 5)
	root:ClearAllPoints()
	local ring = ns.MinimapRing and ns.MinimapRing.IsActive()
	root:SetPoint("TOP", Minimap, "BOTTOM", 0, -((ring and width / 2 * (RING - 1) + BELOW * k or BARE * k) / s))
end

-- The text of the game stands in the same place.
local function Cover(on)
	local coords = MinimapCluster and MinimapCluster.MinimapContainer and MinimapCluster.MinimapContainer.PlayerCoords
	if not coords then return end
	if on then
		coordsAlpha = coordsAlpha or coords:GetAlpha()
		coords:SetAlpha(0)
	elseif coordsAlpha then
		coords:SetAlpha(coordsAlpha)
		coordsAlpha = nil
	end
end

local handlers = {
	UPDATE_INVENTORY_DURABILITY = Gear,
	PLAYER_EQUIPMENT_CHANGED = Gear,
	BAG_UPDATE_DELAYED = Bags,
	PLAYER_ENTERING_WORLD = function() Gear() Bags() end,
}

local function Refresh()
	local on = enabled and theme ~= nil and Minimap ~= nil and (db.coords or db.gear or db.bags)
	if not on and not root then return end
	if not root then
		Create()
		events = CreateFrame("Frame")
		events:SetScript("OnEvent", function(_, event) ns:Try("infoPlate", function() handlers[event]() Numbers() end) end)
	end
	for event in pairs(handlers) do
		if on then pcall(events.RegisterEvent, events, event) else events:UnregisterEvent(event) end
	end
	Cover(on and db.coords)
	if on then
		Arrange()
		root.strip:Paint(theme)
		root.told = nil
		Gear()
		Bags()
		Numbers()
		Coords()
	end
	root:SetScript("OnUpdate", on and db.coords and function(_, elapsed)
		root.wait = root.wait + elapsed
		if root.wait < EACH then return end
		root.wait = 0
		ns:Try("infoPlate", Coords)
	end or nil)
	root:SetShown(on and true or false)
end

-- After the ring got another size or was switched on or off (Minimap.lua)
function plate:Follow() if root and root:IsShown() then Arrange() end end

-- For what stands below it (QuestGuide.lua). nil: there is no plate
function plate:Bottom() return root and root:IsShown() and root or nil end

function plate:OnInitialize(saved) db = saved end

function plate:ApplyTheme(now)
	theme = now
	Refresh()
end

function plate:SetEnabled(on)
	enabled = on and true or false
	Refresh()
end

function plate:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1)
	if root and root:IsShown() then Arrange() end
end

ns.Components:Register(plate)
