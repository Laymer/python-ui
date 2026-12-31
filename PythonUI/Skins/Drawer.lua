-- Component "drawer": the minimap buttons of other addons (LibDBIcon) in a small window that opens from one emblem on
-- the ring. The buttons keep doing what they do. Where each of them belongs is not changed: without the drawer they
-- are back on the ring.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local drawer = {
	id = "drawer",
	title = "Button Drawer",
	defaults = { enabled = true, scale = 1, close = true, list = true },
	options = {
		{ key = "close", label = "Close it by itself", type = "toggle", tooltip = "A few seconds after your mouse has left it. Off: it stays open until you click the emblem again." },
		{ key = "list", label = "Also the addon list of the game", type = "toggle", tooltip = "The small box with a number below the calendar." },
	},
}
ns.Drawer = drawer

local LIBRARY = "LibDBIcon-1.0"
local ANGLE, RING = math.rad(-128), 512 / 368 -- clockwise from the top, as part of the map: where the emblem stands
local EMBLEM, CELL, EDGE = 36, 34, 11
local COLUMNS, MANY = 3, 12        -- more buttons than this: one more column
local PANEL = 0.42
local BESIDE, DOWN = 12, 12        -- room to the ornament at the side of the ring
local STAY = 4                     -- seconds without the mouse

local db, theme
local enabled, scale, active = false, 1, false
local opener, panel
local taken = {}                   -- button -> what it was like
local box                          -- the addon list of the game: where it was
local hooked = setmetatable({}, { __mode = "k" })
local placing, registered = false, false
local Soon

local function Library() return LibStub and LibStub(LIBRARY, true) end

---------------------------------------------------------------------------
-- The buttons
---------------------------------------------------------------------------

local function Put(button)
	local spot = taken[button]
	if not (spot and spot.x) then return end
	placing = true
	button:ClearAllPoints()
	button:SetPoint("CENTER", panel, "TOPLEFT", spot.x, spot.y)
	placing = false
end

-- The library sets a place and the scripts for dragging whenever an addon shows its button again.
local function Hook(button)
	if hooked[button] then return end
	hooked[button] = true
	hooksecurefunc(button, "SetPoint", function(self)
		if placing or not taken[self] then return end
		if not (box and box.list == self) then self:SetScript("OnDragStart", nil) end
		Put(self)
	end)
	button:HookScript("OnShow", function(self) if taken[self] then Soon() end end)
	button:HookScript("OnHide", function(self) if taken[self] and not self:IsShown() then Soon() end end)
end

local function Take(library, name)
	local button = library:GetMinimapButton(name)
	if not button or taken[button] or button:IsProtected() then return end
	local spot = { name = name, parent = button:GetParent(), strata = button:GetFrameStrata(), level = button:GetFrameLevel(),
		drag = button:GetScript("OnDragStart"), over = button.showOnMouseover }
	Hook(button)
	taken[button] = spot
	if spot.over then library:ShowOnEnter(name, false) end
	button:SetScript("OnDragStart", nil)
	button:SetParent(panel)
	button:SetFrameStrata(panel:GetFrameStrata())
	button:SetFrameLevel(panel:GetFrameLevel() + 5)
end

-- The game lists addons without a button of their own in a box below the calendar.
local function TakeList()
	local list = AddonCompartmentFrame
	if not (list and db.list) or taken[list] or list:IsProtected() then return end
	box = { list = list }
	for i = 1, list:GetNumPoints() do box[i] = { list:GetPoint(i) } end
	Hook(list)
	taken[list] = { last = true, parent = list:GetParent(), strata = list:GetFrameStrata(), level = list:GetFrameLevel() }
	list:SetParent(panel)
	list:SetFrameStrata(panel:GetFrameStrata())
	list:SetFrameLevel(panel:GetFrameLevel() + 5)
end

local function ReturnList()
	local spot = box and taken[box.list]
	if not spot then return end
	local list, points = box.list, box
	taken[list], box = nil, nil
	list:SetParent(spot.parent)
	list:SetFrameStrata(spot.strata)
	list:SetFrameLevel(spot.level)
	list:ClearAllPoints()
	for _, point in ipairs(points) do list:SetPoint(unpack(point)) end
end

local function GiveBack()
	ReturnList()
	local library = Library()
	for button, spot in pairs(taken) do
		taken[button] = nil
		button:SetParent(spot.parent)
		button:SetFrameStrata(spot.strata)
		button:SetFrameLevel(spot.level)
		button:SetScript("OnDragStart", spot.drag)
		button:ClearAllPoints()
		if library and spot.over then library:ShowOnEnter(spot.name, true) end
	end
	-- That puts all of them in their places.
	if library then library:SetButtonRadius(library.radius) end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function Side()
	local x, middle = Minimap:GetCenter(), UIParent:GetCenter()
	if Skin.IsSecret(x) or Skin.IsSecret(middle) or not x or not middle then return 1 end
	return x * Minimap:GetEffectiveScale() > middle * UIParent:GetEffectiveScale() and -1 or 1
end

-- The library fixes the layer of its buttons: they do not go along when the window comes to the front, and would lie
-- behind it, where they get no clicks.
local raised
local function Raise()
	raised = panel:GetFrameLevel()
	for button in pairs(taken) do
		button:SetFrameStrata(panel:GetFrameStrata())
		button:SetFrameLevel(raised + 5)
	end
end

local function Arrange()
	local list = {}
	for button, spot in pairs(taken) do
		spot.x = nil
		if button:IsShown() then list[#list + 1] = button end
	end
	table.sort(list, function(a, b)
		if taken[a].last or taken[b].last then return not taken[a].last end
		return taken[a].name:lower() < taken[b].name:lower()
	end)
	local columns = math.min(#list, #list > MANY and COLUMNS + 1 or COLUMNS)
	local rows = math.ceil(#list / math.max(1, columns))
	for i, button in ipairs(list) do
		local spot = taken[button]
		spot.x = EDGE + ((i - 1) % columns + 0.5) * CELL
		spot.y = -EDGE - (math.floor((i - 1) / columns) + 0.5) * CELL
		Put(button)
	end
	drawer.count = #list
	panel:SetSize(2 * EDGE + math.max(1, columns) * CELL, 2 * EDGE + math.max(1, rows) * CELL)
	local width = Minimap:GetWidth()
	if Skin.IsSecret(width) then return end
	local radius = ns.MinimapRing and ns.MinimapRing.IsActive() and width / 4 * (1 + RING) or width / 2 -- in the middle of the ring
	local side = Side()
	opener:SetScale(scale)
	opener:ClearAllPoints()
	opener:SetPoint("CENTER", Minimap, "CENTER", -math.sin(ANGLE) * radius * side / scale, math.cos(ANGLE) * radius / scale)
	opener:SetFrameLevel(Minimap:GetFrameLevel() + 9)
	-- Beside the emblem, away from the map, and lower than the ornament at the side of the ring
	panel:ClearAllPoints()
	panel:SetPoint(side < 0 and "RIGHT" or "LEFT", opener, side < 0 and "LEFT" or "RIGHT", side * BESIDE, -DOWN)
	opener:SetShown(#list > 0)
	if #list == 0 then panel:Hide() end
	Raise()
end

local function Paint()
	opener.crest:SetTexture(Skin.Texture(theme, "windowCrest") or Skin.SIGNS)
	if not Skin.Texture(theme, "windowCrest") then Skin.Sign(opener.crest, "bag") else opener.crest:SetTexCoord(0, 1, 0, 1) end
	panel.surface:SetTexture(Skin.Texture(theme, "windowPanel"))
	if theme == ns.Neutral then
		panel.surface:ClearTextureSlice()
		panel.surface:SetVertexColor(Skin.Color(theme, "secondary"))
	else
		panel.surface:SetTextureSliceMargins(48, 48, 48, 48)
		panel.surface:SetVertexColor(1, 1, 1, 1)
	end
end

local function Tip()
	if not GameTooltip then return end
	GameTooltip:SetOwner(opener, "ANCHOR_LEFT")
	GameTooltip:SetText(L.drawerTitle, Skin.Color(theme, "glow"))
	GameTooltip:AddLine(panel:IsShown() and L.drawerClose or L.drawerOpen:format(drawer.count or 0), 1, 1, 1, true)
	GameTooltip:Show()
end

local function Create()
	opener = CreateFrame("Button", nil, Minimap)
	opener:Hide()
	opener:SetSize(EMBLEM, EMBLEM)
	opener.crest = opener:CreateTexture(nil, "ARTWORK")
	opener.crest:SetAllPoints()
	opener:SetScript("OnClick", function()
		panel:SetShown(not panel:IsShown())
		if GameTooltip then GameTooltip:Hide() end
	end)
	opener:SetScript("OnEnter", function()
		opener.crest:SetVertexColor(1, 1, 1)
		ns:Try("drawer.tip", Tip)
	end)
	opener:SetScript("OnLeave", function()
		opener.crest:SetVertexColor(0.86, 0.86, 0.86)
		if GameTooltip then GameTooltip:Hide() end
	end)
	opener.crest:SetVertexColor(0.86, 0.86, 0.86)
	panel = CreateFrame("Frame", nil, opener)
	panel:Hide()
	panel:SetFrameStrata("HIGH")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	local back = CreateFrame("Frame", nil, panel)
	back:SetScale(PANEL)
	back:SetPoint("TOPLEFT", panel, "TOPLEFT", -5 / PANEL, 5 / PANEL)
	back:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 5 / PANEL, -5 / PANEL)
	back:EnableMouse(false)
	panel.surface = back:CreateTexture(nil, "BACKGROUND")
	panel.surface:SetAllPoints()
	panel:SetScript("OnShow", function()
		panel.away = 0
		Raise()
	end)
	panel:SetScript("OnUpdate", function(_, elapsed)
		if panel:GetFrameLevel() ~= raised then Raise() end
		local menu = box and box.list.IsMenuOpen and box.list:IsMenuOpen()
		if not db.close or menu or panel:IsMouseOver() or opener:IsMouseOver() then
			panel.away = 0
			return
		end
		panel.away = panel.away + elapsed
		if panel.away > STAY then panel:Hide() end
	end)
end

---------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------

local function Collect()
	if not active then return end
	if db.list then TakeList() else ReturnList() end
	local library = Library()
	if not library then return Arrange() end
	if not registered then
		registered = true
		library.RegisterCallback(drawer, "LibDBIcon_IconCreated", function() if active then Soon() end end)
	end
	for _, name in ipairs(library:GetButtonList()) do Take(library, name) end
	Arrange()
end

Soon = Skin.Debounce(function() ns:RunOutOfCombat("drawer", Collect) end)

local events
local function Sync()
	local wanted = enabled and theme ~= nil and Minimap ~= nil
	if not wanted and not active then return end
	if not opener then Create() end
	if wanted and not active then
		active = true
		ns.MinimapButtonSkin.Suspend(true) -- in the drawer they do not fade
		if not events then
			events = CreateFrame("Frame")
			events:SetScript("OnEvent", function() if active then Soon() end end)
		end
		events:RegisterEvent("ADDON_LOADED") -- the library may come with an addon that loads later
		events:RegisterEvent("PLAYER_ENTERING_WORLD")
	elseif active and not wanted then
		active = false
		events:UnregisterAllEvents()
		GiveBack()
		ns.MinimapButtonSkin.Suspend(false)
		opener:Hide()
		panel:Hide()
	end
	if active then
		Paint()
		Collect()
	end
end

local function Refresh() ns:RunOutOfCombat("drawer.sync", Sync) end

-- After the ring got another size (Minimap.lua)
function drawer:Follow() if active then Soon() end end

function drawer:OnInitialize(saved) db = saved end

function drawer:ApplyTheme(now)
	theme = now
	Refresh()
end

function drawer:SetEnabled(on)
	enabled = on and true or false
	Refresh()
end

function drawer:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1)
	if active then Soon() end
end

ns.Components:Register(drawer)
