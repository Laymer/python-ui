-- Component "questGuide": the way to the quests on the minimap. A trail of small arrows leads from the player to the
-- first quest, the numbers 1, 2 and 3 at the edge show where the nearest quests are. A quest within the map has its
-- number at its place. In an area with many targets the way ends: only its number stays. The quests come from Core/QuestData.lua; the numbers are the same as in the quest tracker.
--
-- The area of a quest is drawn by the game, which knows its shape. It gets pictures of ours: an outline and a ground in
-- the look of the specialization. Only the pictures change, never the strength: the game does not tell what it was.
-- The game has one more picture, white, for the quest that is chosen in it, and no way to change that one. So the
-- guide takes such a quest over and lets go of the choice, see data.free in Core/QuestData.lua.
local _, ns = ...
local Skin, Aura, data = ns.Skin, ns.Aura, ns.QuestData

local guide = {
	id = "questGuide",
	title = "Quest Guide",
	defaults = { enabled = true, scale = 1, ways = true, trail = true, numbers = true, distance = true, area = "spec", chosen = true },
	options = {
		{ key = "ways", label = "Show the guide on the minimap", type = "toggle", tooltip = "The same as the button in the title of the quest tracker." },
		{ key = "trail", label = "Trail to the nearest quest", type = "toggle", tooltip = "Click a quest in the tracker to be led to that one." },
		{ key = "numbers", label = "Numbers 1, 2, 3 for the nearest quests", type = "toggle" },
		{ key = "distance", label = "Distance on the map", type = "toggle" },
		{ key = "area", label = "Quest areas on the minimap", type = "select", choices = {
			{ value = "spec", label = "In the look of my spec" }, { value = "game", label = "As the game has them" }, { value = "none", label = "Hidden" },
		}, tooltip = "The whole area where a quest takes place." },
		{ key = "chosen", label = "Also for the quest chosen in the game", type = "toggle",
			tooltip = "The game paints a chosen quest white and lets no addon change that. So the choice is taken off in the game, and the guide leads you there instead. Off: the choice stays, with the white area and the marker of the game in the world." },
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
local PIN = 13                           -- how high a number stands over its place
local CREST, CREST_WIDE = 13, math.rad(28) -- room for the emblem at the top of the ring
local APART = math.rad(13)               -- between two numbers
local STEP = 1 / 30
local TURN = 2 * math.pi

local db, theme
local enabled = false
local class, key
local scale = 1
local last = {}                           -- what the picture was drawn for
local root
local order = {}
local Styled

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
	for i = 1, 3 do
		local disc = root:CreateTexture(nil, "ARTWORK", nil, 5 - i)
		disc:SetTexture(Aura.MEDIA .. "QuestNumber.tga")
		local text = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("CENTER", disc, "CENTER", 0, 0)
		text:SetText(i)
		root.numbers[i] = { disc = disc, text = text }
	end
	root.distance = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
				Number(i, math.sin(angle) * reach * k, math.cos(angle) * reach * k + PIN * s, math.pi, s)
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
end

-- The pictures of the game: ground, outline, and the ring around the player while he is inside.
local AREAS = {
	Quest = { Inside = "UI-QuestBlobMinimap-Inside", Outside = "UI-QuestBlobMinimap-Outside", Ring = "UI-QuestBlob-MinimapRing" },
	Task = { Inside = "UI-BonusObjectiveBlob-Inside", Outside = "UI-BonusObjectiveBlob-Outside", Ring = "UI-BonusObjectiveBlob-MinimapRing" },
}
local OWN = "Interface\\AddOns\\PythonUI\\Media\\Resources\\"
local NONE = OWN .. "AreaNone.tga"
local AREA, GROUND = OWN .. "Area_%s_%s.tga", OWN .. "Fill_%s_%s.tga"
local painted -- nil: nothing was changed yet

function Styled()
	return enabled and db.area == "spec" and class and key and key ~= "DEFAULT" and theme ~= nil and theme ~= ns.Neutral
end

local function PaintArea()
	if not Minimap then return end
	local look = Styled() and class .. "_" .. key or enabled and db.area == "none" and "none" or nil
	if look == painted then return end
	painted = look
	for kind, pictures in pairs(AREAS) do
		for part, picture in pairs(pictures) do
			picture = "Interface\\Minimap\\" .. picture
			if look == "none" or look and part == "Ring" then picture = NONE
			elseif look then picture = (part == "Inside" and GROUND or AREA):format(class, key) end
			local set = Minimap["Set" .. kind .. "Blob" .. part .. "Texture"]
			-- Each in a call of its own: a client without one of them keeps the others.
			if set then pcall(set, Minimap, picture) end
		end
	end
end

local function Refresh()
	ns:RunOutOfCombat("questGuide.area", PaintArea)
	data.free = Styled() and db.chosen or nil
	if not Minimap or not theme then return end
	local on = enabled and db.ways and (db.trail or db.numbers or db.distance)
	if not root and not on then
		data:Watch("guide", data.free and function() end or nil)
		return
	end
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
	data:Watch("guide", (on or data.free) and function()
		last.north = nil
		root:SetShown(on and data.near[1] ~= nil and data.position ~= nil)
	end or nil)
	if not on then root:Hide() end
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

function guide:ApplyTheme(now, newClass, newKey)
	theme, class, key = now, newClass, newKey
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
