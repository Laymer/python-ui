-- The inside of the settings window of the game, for its own pages and those of all addons: ground, medallion and
-- border of the theme, and a plate behind every title. The switch is "system" of the component "menus".
--
-- The rows belong to the game and are shared by all pages. Code or fields of an addon on them stop the controller
-- navigation, so nothing here touches them: the plates are ours, lie below the rows and are only anchored to them.
local _, ns = ...
local Skin, Art = ns.Skin, ns.WindowArt

local TOP, LEFT, RIGHT, BOTTOM = -21, 7, -3, 3 -- the ground of the window, below its title
local BOX = { -4, 10, 6, -4 }     -- the border around the page, from the container of the game
local BORDER_OUT, CUT, CORNER = 11, 48 / 256, 24
local SHADE = 0.22                -- the page is this much darker than the list beside it
local MEDALLION = 330
local TITLE, TITLE_Y, TITLE_LEFT = 36, -14, 4    -- windowHeader behind the name of the page
local PLATE, PLATE_Y, PLATE_LEFT, PLATE_RIGHT = 30, -9, -6, -6 -- the same behind a heading
local LINE, RAIL = 0.65, 0.75      -- the straight lines step back behind the texts
local EMBLEM = 1 / 8              -- the part of windowHeader with the emblem

local look

-- The emblem stands at the right end, because the titles of the game begin at the left. The bar comes out of the
-- border of the page and has no end of its own there.
local function CreatePlate(parent, size)
	local emblem, bar = parent:CreateTexture(nil, "ARTWORK", nil, 1), parent:CreateTexture(nil, "ARTWORK")
	emblem:SetTexCoord(EMBLEM, 0, 0, 1)
	emblem:SetSize(size, size)
	bar:SetTexCoord(1 - EMBLEM, EMBLEM, 0, 1)
	bar:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMLEFT")
	bar:SetAlpha(LINE)
	return { emblem = emblem, bar = bar }
end

local function PlacePlate(plate, frame, left, right, y)
	plate.emblem:ClearAllPoints()
	plate.emblem:SetPoint("TOPRIGHT", frame, "TOPRIGHT", right, y)
	plate.bar:SetPoint("TOPLEFT", frame, "TOPLEFT", left, y)
end

local function PaintPlate(plate)
	local path = Skin.Texture(Art.theme, "windowHeader")
	plate.emblem:SetTexture(path)
	plate.bar:SetTexture(path)
end

local function ShowPlate(plate, shown)
	plate.emblem:SetShown(shown)
	plate.bar:SetShown(shown)
end

local function Layer(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	return frame
end

-- The list takes the same few rows again and again. A plate that is anchored to a row moves along with it.
local function Follow()
	local own, list, used = look, look.list, 0
	local shown = list:IsVisible() and true or false -- pages of some addons are no list
	own.titles:SetShown(shown)
	own.rows:SetShown(shown)
	if not shown then return end
	local frames = list.ScrollBox:GetFrames()
	for i = 1, #frames do
		local row = frames[i]
		if row.Title and row:IsShown() then
			used = used + 1
			local plate = own.plates[used]
			if not plate then
				plate = CreatePlate(own.rows, PLATE)
				PaintPlate(plate)
				own.plates[used] = plate
			end
			if plate.row ~= row then
				plate.row = row
				PlacePlate(plate, row, PLATE_LEFT, PLATE_RIGHT, PLATE_Y)
			end
			if not plate.shown then
				plate.shown = true
				ShowPlate(plate, true)
			end
		end
	end
	for i = used + 1, #own.plates do
		local plate = own.plates[i]
		if plate.shown then
			plate.shown = false
			ShowPlate(plate, false)
		end
	end
end

-- Another version of the game may build the window in another way: then the plates stay away, without an error.
local function Update()
	if look.broken or pcall(Follow) then return end
	look.broken = true
	look.titles:Hide()
	look.rows:Hide()
end

local function Levels()
	local level = look.panel:GetFrameLevel()
	look.ground:SetFrameLevel(level)
	look.titles:SetFrameLevel(level + 1)
	look.rows:SetFrameLevel(level + 1)
end

local function Create(panel)
	local container = panel.Container
	local list = container and container.SettingsList
	if not (list and list.ScrollBox and list.ScrollBox.GetFrames and list.Header) then return end
	local own = { panel = panel, list = list, plates = {}, hidden = {} }
	for _, frame in ipairs({ panel, list.Header }) do
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == "Texture" then own.hidden[#own.hidden + 1] = region end
		end
	end
	own.hidden[#own.hidden + 1] = panel.Bg

	local ground = Layer(panel)
	ground:SetPoint("TOPLEFT", LEFT, TOP)
	ground:SetPoint("BOTTOMRIGHT", RIGHT, BOTTOM)
	own.ground = ground
	own.pane = Art.CreatePane(ground, { 0, 0, 0, 0 }, { open = true, calm = true })
	own.pane.crest:ClearAllPoints()
	own.pane.crest:SetPoint("CENTER", container, "CENTER", 0, -14)
	own.pane.crest:SetSize(MEDALLION, MEDALLION)
	local box = ground:CreateTexture(nil, "BACKGROUND", nil, 6)
	box:SetPoint("TOPLEFT", container, "TOPLEFT", BOX[1], BOX[2])
	box:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", BOX[3], BOX[4])
	box:SetColorTexture(0, 0, 0, SHADE)
	own.edges = Art.Nine(ground, "BORDER", 1, box, BORDER_OUT, CUT, CUT, CORNER)
	for _, texture in ipairs(own.edges) do texture:SetAlpha(RAIL) end

	own.titles = Layer(panel)
	own.titles:SetAllPoints(list.Header)
	own.title = CreatePlate(own.titles, TITLE)
	PlacePlate(own.title, list.Header, TITLE_LEFT, -2, TITLE_Y)
	own.rows = Layer(panel)
	own.rows:SetAllPoints(list.ScrollBox)
	own.rows:SetClipsChildren(true)

	look = own
	ground:SetScript("OnUpdate", Update) -- only while the window is open
	panel:HookScript("OnShow", Levels)
	return own
end

table.insert(Art.parts, function()
	local owner, panel = Art.menus, SettingsPanel
	local on = panel and owner and owner.on and owner.db.system and Skin.Texture(Art.theme, "frameBorder")
		and Skin.Texture(Art.theme, "windowHeader") and true or false
	if not look and not (on and Create(panel)) then return end
	for _, region in ipairs(look.hidden) do Art.Hide(region, on) end
	look.ground:SetShown(on)
	Art.PaintPane(look.pane, on)
	Art.PaintNine(look.edges, on and Skin.Texture(Art.theme, "frameBorder"))
	look.titles:SetShown(on and not look.broken)
	look.rows:SetShown(on and not look.broken)
	if not on then return end
	Levels()
	PaintPlate(look.title)
	for _, plate in ipairs(look.plates) do PaintPlate(plate) end
end)
