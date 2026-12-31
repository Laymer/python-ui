-- Component "questGuide": the way to the quests on the minimap. A trail of small arrows leads from the player to the
-- first quest, the numbers 1, 2 and 3 at the edge show where the nearest quests are. A quest within the map gets its
-- mark at its place. In an area with many targets the way ends: only its number stays. The quests come from Core/QuestData.lua; the numbers are the same as in the quest tracker.
--
-- The white area of the game around a quest is hidden, because it covers half of the map. The game has no way to ask
-- for its strength, and once it was changed the areas come back only with a reload.
local _, ns = ...
local Skin, Aura, data = ns.Skin, ns.Aura, ns.QuestData

local guide = {
	id = "questGuide",
	title = "Quest Guide",
	defaults = { enabled = true, scale = 1, ways = true, trail = true, numbers = true, distance = true, mark = true, plain = true },
	options = {
		{ key = "ways", label = "Show the guide on the minimap", type = "toggle", tooltip = "The same as the button in the title of the quest tracker." },
		{ key = "trail", label = "Trail to the nearest quest", type = "toggle", tooltip = "Click a quest in the tracker to be led to that one." },
		{ key = "numbers", label = "Numbers 1, 2, 3 for the nearest quests", type = "toggle" },
		{ key = "distance", label = "Distance on the map", type = "toggle" },
		{ key = "mark", label = "Corners around the place of the quest", type = "toggle", tooltip = "Four corners show the place you are led to, once it is on the minimap. In a large area, such as a camp, they go away when you are inside." },
		{ key = "plain", label = "Hide the white quest area of the game", type = "toggle", tooltip = "To see the area again, turn this off and type /reload." },
	},
}
ns.QuestGuide = guide

-- The measures belong to a map with this radius and grow with it.
local RADIUS = 99
local FROM, TO, EACH = 17, 70, 8.5       -- the trail
local SPARE = 24                         -- it ends this far before a place on the map
local NUMBER, SIZE = 81, 32              -- numbers: way from the middle, size of the picture
local EDGE = 76                          -- a place within this radius is on the map
local TEXT, BESIDE = 60, 22              -- the distance: along the way and beside it
local MARK, PIN = 40, 13                 -- four corners around a place; how high a number stands over it
local CREST, CREST_WIDE = 13, math.rad(28) -- room for the emblem at the top of the ring
local APART = math.rad(13)               -- between two numbers
local STEP = 1 / 30
local TURN = 2 * math.pi

local db, theme
local enabled, plain = false, false
local scale = 1
local last = {}                           -- what the picture was drawn for
local root
local order = {}

local function Create()
	root = CreateFrame("Frame", nil, Minimap)
	root:SetPoint("CENTER", Minimap, "CENTER")
	root:SetSize(2, 2)
	root:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	root:EnableMouse(false)
	root:Hide()
	root.trail, root.numbers = {}, {}
	for i = 1, math.floor((TO - FROM) / EACH) + 1 do
		root.trail[i] = root:CreateTexture(nil, "ARTWORK")
		root.trail[i]:SetTexture(Aura.MEDIA .. "QuestChevron.tga")
	end
	root.mark = root:CreateTexture(nil, "ARTWORK", nil, 1)
	root.mark:SetTexture(Aura.MEDIA .. "QuestMark.tga")
	for i = 1, 3 do
		local disc = root:CreateTexture(nil, "ARTWORK", nil, 5 - i)
		disc:SetTexture(Aura.MEDIA .. "QuestNumber.tga")
		local text = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("CENTER", disc, "CENTER", 0, 0)
		text:SetText(i)
		root.numbers[i] = { disc = disc, text = text }
	end
	root.distance = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	root.sign = root:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	root.sign:SetText("?")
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
	for _, number in ipairs(root.numbers) do
		number.disc:Hide()
		number.text:Hide()
	end
	root.mark:Hide()
	root.sign:Hide()
	root.distance:Hide()
end

-- Two numbers side by side instead of one over the other: the later one gives way.
local function Spread(angle, before)
	for _ = 1, 2 do
		for i = 1, before do
			local off = (angle - order[i] + math.pi) % TURN - math.pi
			if math.abs(off) < APART then angle = order[i] + (off < 0 and -APART or APART) end
		end
	end
	return angle
end

local function Number(i, x, y, turn, s)
	local number = root.numbers[i]
	Put(number.disc, x, y)
	number.disc:SetSize(SIZE * s, SIZE * s)
	number.disc:SetRotation(turn)
	number.disc:Show()
	number.text:Show()
end

function guide:Draw()
	if not root then return end
	local here, near = data.position, data.near
	local heading, view = Heading(), View()
	if not (here and near[1] and heading and view) then
		last.north = nil
		return Clear()
	end
	local north, west, _, world = UnitPosition("player") -- newer than what the list knows
	if Skin.IsSecret(north) or Skin.IsSecret(west) or Skin.IsSecret(world) or not north or not west or world ~= here.world then
		last.north = nil
		return Clear()
	end
	local width = Minimap:GetWidth()
	if Skin.IsSecret(width) then return end
	-- Nothing has moved: nothing to draw.
	if last.north == north and last.west == west and last.heading == heading and last.view == view and last.width == width then return end
	last.north, last.west, last.heading, last.view, last.width = north, west, heading, view, width
	local k = width / 2 / RADIUS -- places
	local s = k * scale          -- sizes
	Clear()
	for i, quest in ipairs(near) do
		local up, right = quest.spot.north - north, west - quest.spot.west
		local yards = math.sqrt(up * up + right * right)
		local angle = math.atan2(right, up) + heading
		local reach = yards / view * RADIUS
		local inside = reach <= EDGE
		order[i] = angle
		local marked = i == 1 and inside and db.mark and not quest.inside
		if i == 1 and not quest.inside then
			if db.trail then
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
			local x, y = math.sin(angle) * reach * k, math.cos(angle) * reach * k
			if marked then
				Put(root.mark, x, y)
				root.mark:SetSize(MARK * s, MARK * s)
				root.mark:Show()
				Put(root.sign, x, y)
				root.sign:SetShown(quest.done and true or false)
			end
			if db.distance then
				root.distance:SetText(data:Yards(yards))
				if inside then
					Put(root.distance, x, y + (y > 0 and -1 or 1) * 24 * k) -- towards the middle: there is always room
				else
					Put(root.distance, (math.sin(angle) * TEXT + math.cos(angle) * BESIDE) * k, (math.cos(angle) * TEXT - math.sin(angle) * BESIDE) * k)
				end
				root.distance:Show()
			end
		end
		if db.numbers then
			if inside then
				if not marked then Number(i, math.sin(angle) * reach * k, math.cos(angle) * reach * k + PIN * s, math.pi, s) end
			else
				angle = Spread(angle, i - 1)
				order[i] = angle
				local top = math.abs((angle + math.pi) % TURN - math.pi)
				local r = NUMBER - CREST * math.max(0, 1 - top / CREST_WIDE)
				Number(i, math.sin(angle) * r * k, math.cos(angle) * r * k, -angle, s)
			end
		end
	end
end

local function Paint()
	local r, g, b = Skin.Color(theme, "glow")
	for _, texture in ipairs(root.trail) do texture:SetVertexColor(r, g, b) end
	for _, number in ipairs(root.numbers) do number.disc:SetVertexColor(r, g, b) end
	root.mark:SetVertexColor(r, g, b)
end

-- Each kind in a call of its own: a client without one of them keeps the others.
local function HideArea()
	if plain or not (enabled and db.plain) or not Minimap then return end
	plain = true
	for _, name in ipairs({ "SetQuestBlobInsideAlpha", "SetQuestBlobOutsideAlpha", "SetQuestBlobRingAlpha" }) do
		if Minimap[name] then pcall(Minimap[name], Minimap, 0) end
	end
end

local function Refresh()
	ns:RunOutOfCombat("questGuide.area", HideArea)
	if not Minimap or not theme then return end
	local on = enabled and db.ways and (db.trail or db.numbers or db.distance or db.mark)
	if not root and not on then return end
	if not root then
		Create()
		local wait = 0
		root:SetScript("OnUpdate", function(_, elapsed)
			wait = wait + elapsed
			if wait < STEP then return end
			wait = 0
			ns:Try("questGuide", guide.Draw, guide)
		end)
	end
	last.north = nil
	Paint()
	data:Watch("guide", on and function()
		last.north = nil
		root:SetShown(data.near[1] ~= nil and data.position ~= nil)
	end or nil)
	if not on then root:Hide() end
end

function guide:OnInitialize(saved) db = saved end

-- For the button in the title of the quest tracker. The white area of the game stays hidden either way.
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
