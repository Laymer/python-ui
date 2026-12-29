-- Component "windows": the art of the theme on the large windows of the game.
--
-- They all share one template of the game (PortraitFrameBaseTemplate): a metal border in eight pieces around the
-- window, a round picture in the upper left corner and a title of 21 units. We hide the eight pieces and draw our
-- own border, title ground, ring and crest in their place. Nothing of the window itself moves, and its texts,
-- buttons and pages stay as they are.
--
-- The pieces are hidden one by one, not their frame: What's Training copies them, with their opacity.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "windows.layout"
local PIECES = {
	"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
	"TopEdge", "BottomEdge", "LeftEdge", "RightEdge",
}

-- frameBorder, as in Aura.lua: 256 pixels, corners of 48, the window's edge at pixel 30.
local CUT, CORNER, EDGE = 48 / 256, 48, 30
local BAND, WIDE_BAND = { 27, 38 }, { 8, 25 } -- the painted band, from the outer side
local SCALE = 0.5

-- The picture: 62 units at -5, 7, cut to a circle of 58 around this point (SharedUIPanelTemplates.xml).
local X, Y = 26, -22
local RING = 120           -- the opening of portraitRing then has the size of the circle
local ROUND = 72           -- the same for the plain ring of padButton
local BODY = 72            -- diameter of the ring without its ornaments
local TOP_START, LEFT_START = 49, 39 -- the border begins below the ring
local TITLE, TITLE_START, LINE_START = 21, 40, 58
local LINE = 0.36          -- the line below the title, compared with the texture
local CREST, CREST_Y = 72, 24 -- a medallion: its rim stands just above the window

-- windowWrap, 512 pixels: the window's edge is WRAP_OUT pixels inside, the corners reach WRAP_IN pixels into the
-- window, the 256 pixels between them repeat (class Window in tools/art/pyart/wrap.py).
-- All of it lies behind the window, so it never covers a tab. Only a narrow band lies on the window's own edge.
local WRAP, WRAP_OUT, WRAP_IN, WRAP_TILE, WRAP_BAND = 512, 80, 48, 256, 6
local FIGURE, FIGURE_X, FIGURE_Y = 60, 10, -5 -- minimapFlanks behind the lower corners

local SLOT_BORDER = 1.16   -- the button frame around a gear slot. Slots are 6 units apart.
local SLOT_LIGHT = 1.4
local SLOTS = {
	"Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet",
	"Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo",
}

-- option -> the windows. border: the child that carries the template
local WINDOWS = {
	{ key = "character", name = "CharacterFrame" },
	{ key = "spellbook", name = "PlayerSpellsFrame" },
	{ key = "map", name = "WorldMapFrame", border = "BorderFrame" },
	{ key = "quest", name = "QuestFrame" },
	{ key = "quest", name = "GossipFrame" },
	{ key = "quest", name = "QuestLogPopupDetailFrame" },
	{ key = "professions", name = "ProfessionsFrame" },
	{ key = "professions", name = "ProfessionsBookFrame" },
	{ key = "legacy", name = "LegacySystemFrame" },
	{ key = "collections", name = "CollectionsJournal" },
}

local Windows = {
	id = "windows",
	title = "Windows",
	defaults = { enabled = true, scale = 1, character = true, spellbook = true, map = true, quest = true, professions = true, legacy = true, collections = true, wrap = true, ring = true, crest = true, slots = true },
	options = {
		{ key = "character", label = "Art on the character window", type = "toggle" },
		{ key = "spellbook", label = "Art on the spellbook and talents", type = "toggle" },
		{ key = "map", label = "Art on the map and quest log", type = "toggle",
			tooltip = "Hidden while the map fills the screen." },
		{ key = "quest", label = "Art on quest and conversation windows", type = "toggle",
			tooltip = "Other addons, such as Dialogue UI, may show their own window instead." },
		{ key = "professions", label = "Art on the professions window", type = "toggle" },
		{ key = "legacy", label = "Art on the legacy window", type = "toggle" },
		{ key = "collections", label = "Art on the collections window", type = "toggle" },
		{ key = "wrap", label = "Large ornaments around the windows", type = "toggle",
			tooltip = "Off: a slim border." },
		{ key = "ring", label = "Ornaments around the round picture", type = "toggle" },
		{ key = "crest", label = "Crest on top of the windows", type = "toggle" },
		{ key = "slots", label = "Frames and quality light on gear slots", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local ledger = Skin.NewLedger()
local entries = {} -- name of the window -> its art
local slots = {}   -- gear button -> its textures

local function Hide(region, hidden)
	if not region then return end
	if hidden then
		ledger:Save(region, "alpha")
		region:SetAlpha(0)
	else
		ledger:Restore(region)
	end
end

local function Layer(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	frame:SetAllPoints(parent)
	return frame
end

---------------------------------------------------------------------------
-- The art of one window
---------------------------------------------------------------------------

local function CreateBorder(entry)
	local holder, edges = Layer(entry.front), {}
	local function Piece(left, right, top, bottom)
		local texture = holder:CreateTexture(nil, "BORDER")
		texture:SetTexCoord(left, right, top, bottom)
		edges[#edges + 1] = texture
		return texture
	end
	local far = 1 - CUT
	local topRight, bottomLeft, bottomRight = Piece(far, 1, 0, CUT), Piece(0, CUT, far, 1), Piece(far, 1, far, 1)
	topRight:SetPoint("TOPRIGHT")
	bottomLeft:SetPoint("BOTTOMLEFT")
	bottomRight:SetPoint("BOTTOMRIGHT")
	entry.top, entry.left = Piece(CUT, far, 0, CUT), Piece(0, CUT, CUT, far)
	entry.top:SetPoint("BOTTOMRIGHT", topRight, "BOTTOMLEFT")
	entry.left:SetPoint("BOTTOMRIGHT", bottomLeft, "TOPRIGHT")
	local right, bottom = Piece(far, 1, CUT, far), Piece(CUT, far, far, 1)
	right:SetPoint("TOPLEFT", topRight, "BOTTOMLEFT")
	right:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT")
	bottom:SetPoint("TOPLEFT", bottomLeft, "TOPRIGHT")
	bottom:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT")
	entry.holder, entry.edges, entry.corners = holder, edges, { topRight, bottomLeft, bottomRight }
end

-- Inside the window, below and to the right of the picture, begin its own buttons: there the ornaments of the
-- ring are cut off. The other three quarters stay whole.
local function CreateRing(entry)
	local quarters = {}
	for i, q in ipairs({ { 0, 0 }, { 0.5, 0 }, { 0, 0.5 }, { 0.5, 0.5 } }) do
		local texture = entry.front:CreateTexture(nil, "ARTWORK")
		texture:SetTexCoord(q[1], q[1] + 0.5, q[2], q[2] + 0.5)
		texture:SetPoint((q[2] == 0 and "BOTTOM" or "TOP") .. (q[1] == 0 and "RIGHT" or "LEFT"), entry.front, "TOPLEFT", X, Y)
		texture:SetSize(RING / 2, RING / 2)
		quarters[i] = texture
	end
	local mask = entry.front:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(BODY, BODY)
	mask:SetPoint("CENTER", entry.front, "TOPLEFT", X, Y)
	quarters[4]:AddMaskTexture(mask)
	entry.quarters = quarters
	entry.round = entry.front:CreateTexture(nil, "ARTWORK")
	entry.round:SetTexCoord(0, 0.5, 0, 1) -- its right half is a glow
	entry.round:SetSize(ROUND, ROUND)
	entry.round:SetPoint("CENTER", entry.front, "TOPLEFT", X, Y)
end

-- The large art: the same picture once behind the window and once, as a narrow band, on its edge.
local function CreateWrap(entry)
	entry.wraps = {
		{ frame = Layer(entry.window), out = WRAP_OUT, top = 0, left = 0, textures = {} },
		{ frame = Layer(entry.front), out = WRAP_BAND, top = TOP_START, left = LEFT_START, textures = {} },
	}
	entry.figures = {}
	for i, point in ipairs({ "BOTTOMLEFT", "BOTTOMRIGHT" }) do
		local texture = entry.wraps[1].frame:CreateTexture(nil, "OVERLAY")
		texture:SetSize(FIGURE, FIGURE)
		texture:SetPoint("CENTER", entry.wraps[1].frame, point, i == 1 and -FIGURE_X or FIGURE_X, FIGURE_Y)
		texture:SetTexCoord((i - 1) / 2, i / 2, 0, 1)
		entry.figures[i] = texture
	end
end

-- Cuts the picture to the size of the window: four corners and as many repeats as fit, slightly stretched.
local function FitWrap(entry)
	local path = db.wrap and Skin.Texture(theme, "windowWrap")
	local width, height = entry.window:GetSize()
	local k = SCALE * artScale
	local corner = WRAP_IN * k
	if not path or width <= 2 * corner or height <= 2 * corner then return end
	if entry.wrapPath == path and entry.wrapWidth == width and entry.wrapHeight == height and entry.wrapScale == k then return end
	entry.wrapPath, entry.wrapWidth, entry.wrapHeight, entry.wrapScale = path, width, height, k
	local first, last = (WRAP_OUT + WRAP_IN) / WRAP, 1 - (WRAP_OUT + WRAP_IN) / WRAP
	for _, wrap in ipairs(entry.wraps) do
		local used, out, deep = 0, wrap.out * k, (wrap.out + WRAP_IN) * k
		local low = (WRAP_OUT - wrap.out) / WRAP
		-- x, y: the upper left corner, right and down from the window's
		local function Piece(x, y, w, h, l, r, t, b)
			used = used + 1
			local texture = wrap.textures[used] or wrap.frame:CreateTexture(nil, "ARTWORK")
			wrap.textures[used] = texture
			texture:SetTexture(path)
			texture:SetTexCoord(l, r, t, b)
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", x, -y)
			texture:SetSize(w, h)
			texture:Show()
		end
		if wrap.top == 0 then Piece(-out, -out, deep, deep, low, first, low, first) end
		Piece(width - corner, -out, deep, deep, last, 1 - low, low, first)
		Piece(-out, height - corner, deep, deep, low, first, last, 1 - low)
		Piece(width - corner, height - corner, deep, deep, last, 1 - low, last, 1 - low)
		-- from: where a side begins, for the picture in the corner
		local function Side(length, from, place)
			local count = math.max(1, math.floor((length - 2 * corner) / (WRAP_TILE * k) + 0.5))
			local size = (length - 2 * corner) / count
			for i = 0, count - 1 do
				local start = corner + i * size
				local cut = math.max(0, from - start)
				if cut < size then place(start + cut, size - cut, first + (last - first) * cut / size) end
			end
		end
		Side(width, wrap.top, function(x, w, l) Piece(x, -out, w, deep, l, last, low, first) end)
		Side(width, 0, function(x, w, l) Piece(x, height - corner, w, deep, l, last, last, 1 - low) end)
		Side(height, wrap.left, function(y, h, t) Piece(-out, y, deep, h, low, first, t, last) end)
		Side(height, 0, function(y, h, t) Piece(width - corner, y, deep, h, last, 1 - low, t, last) end)
		for i = used + 1, #wrap.textures do wrap.textures[i]:Hide() end
	end
end

-- The metal bar between the two halves of the character window
local function FindDivider(window)
	local host = window.RightPaneHost
	for _, child in ipairs(host and { host:GetChildren() } or {}) do
		for _, region in ipairs({ child:GetRegions() }) do
			if region:GetObjectType() == "Texture" and region:GetAtlas() == "common-framedivider" then
				local own = child:CreateTexture(nil, "OVERLAY")
				own:SetPoint("TOP", region, "TOP")
				own:SetPoint("BOTTOM", region, "BOTTOM")
				return region, own
			end
		end
	end
end

local function Create(window, host)
	local entry = { window = window, host = host, nine = host.NineSlice }
	-- The ground of the title lies behind the picture, the rest in front of it, below title and close button.
	entry.back, entry.front = Layer(host), Layer(host)
	entry.title = entry.back:CreateTexture(nil, "BACKGROUND")
	entry.title:SetPoint("TOPLEFT", TITLE_START, -1)
	entry.title:SetPoint("BOTTOMRIGHT", entry.back, "TOPRIGHT", -2, -TITLE)
	entry.title:SetTexCoord(0.25, 0.75, 0.4, 0.5) -- the calm middle of windowPanel
	CreateBorder(entry)
	entry.line = entry.holder:CreateTexture(nil, "BACKGROUND")
	entry.line:SetPoint("LEFT", entry.front, "TOPLEFT", LINE_START, -TITLE)
	entry.line:SetPoint("RIGHT", entry.front, "TOPRIGHT", -2, -TITLE)
	CreateWrap(entry)
	CreateRing(entry)
	entry.crest = entry.front:CreateTexture(nil, "OVERLAY")
	entry.crest:SetSize(CREST, CREST)
	entry.crest:SetPoint("CENTER", entry.front, "TOP", 0, CREST_Y)
	entry.divider, entry.ownDivider = FindDivider(window)
	return entry
end

local function Paint(entry)
	local path, rim = Skin.Texture(theme, "frameBorder"), Skin.Style(theme).rim or 0
	local band, scale = rim > 0 and WIDE_BAND or BAND, SCALE * artScale
	for _, texture in ipairs(entry.edges) do texture:SetTexture(path) end
	for _, texture in ipairs(entry.corners) do texture:SetSize(CORNER * scale, CORNER * scale) end
	local outer = (EDGE - rim) * scale
	entry.holder:ClearAllPoints()
	entry.holder:SetPoint("TOPLEFT", entry.front, "TOPLEFT", -outer, outer)
	entry.holder:SetPoint("BOTTOMRIGHT", entry.front, "BOTTOMRIGHT", outer, -outer)
	entry.top:SetPoint("TOPLEFT", entry.holder, "TOPLEFT", outer + TOP_START, 0)
	entry.left:SetPoint("TOPLEFT", entry.holder, "TOPLEFT", 0, -outer - LEFT_START)

	-- The large ornaments bring their own rail.
	local wrap = db.wrap and Skin.Texture(theme, "windowWrap") and true or false
	for _, texture in ipairs(entry.edges) do texture:SetShown(not wrap) end
	for _, own in ipairs(entry.wraps) do own.frame:SetShown(wrap) end
	local figures = Skin.Texture(theme, "minimapFlanks")
	for _, texture in ipairs(entry.figures) do
		if figures then texture:SetTexture(figures) end
		texture:SetShown(figures and true or false)
	end

	entry.title:SetTexture(Skin.Texture(theme, "windowPanel"))
	entry.line:SetTexture(path)
	entry.line:SetTexCoord(CUT, 1 - CUT, band[1] / 256, band[2] / 256)
	entry.line:SetHeight((band[2] - band[1]) * LINE)
	local ring = db.ring and Skin.Texture(theme, "portraitRing")
	for _, texture in ipairs(entry.quarters) do
		if ring then texture:SetTexture(ring) end
		texture:SetShown(ring and true or false)
	end
	entry.round:SetTexture(Skin.Texture(theme, "padButton"))
	entry.round:SetShown(not ring)
	local crest = db.crest and Skin.Texture(theme, "windowCrest")
	if crest then entry.crest:SetTexture(crest) end
	entry.crest:SetShown(crest and true or false)
	if entry.ownDivider then
		entry.ownDivider:SetTexture(path)
		entry.ownDivider:SetTexCoord(band[1] / 256, band[2] / 256, CUT, 1 - CUT)
		entry.ownDivider:SetWidth((band[2] - band[1]) * scale)
	end
end

-- Shows our art or the game's. Only alpha, levels and frames of our own: fine in combat.
local function Sync(entry)
	local window = entry.window
	local full = entry.key == "map" and window.IsMaximized and window:IsMaximized() -- the spellbook may be wide
	local shown = active and db[entry.key] and not full or false
	if shown then
		-- The game may lift a window that opens above another one.
		local level = entry.nine:GetFrameLevel()
		local picture = entry.host.PortraitContainer and entry.host.PortraitContainer:GetFrameLevel() or level
		entry.back:SetFrameLevel(math.max(0, math.min(level, picture) - 1))
		entry.front:SetFrameLevel(level + 2)
		entry.holder:SetFrameLevel(level + 1)
		entry.wraps[1].frame:SetFrameLevel(math.max(0, window:GetFrameLevel() - 1))
		entry.wraps[2].frame:SetFrameLevel(level + 1)
		FitWrap(entry)
	end
	entry.back:SetShown(shown)
	entry.front:SetShown(shown)
	entry.wraps[1].frame:SetShown(shown and entry.wrapPath ~= nil and db.wrap)
	for _, name in ipairs(PIECES) do Hide(entry.nine[name], shown) end
	Hide(entry.divider, shown)
	if entry.ownDivider then entry.ownDivider:SetShown(shown) end
end

---------------------------------------------------------------------------
-- Gear slots
---------------------------------------------------------------------------

local function PaintSlot(button)
	local own = slots[button]
	if not own then return end
	local path = active and db.character and db.slots and Skin.Texture(theme, "buttonBorder")
	local on = path and true or false
	own.border:SetShown(on)
	for _, region in ipairs(own.hidden) do Hide(region, on) end
	local quality = on and GetInventoryItemQuality("player", button:GetID())
	local color = quality and ns:Readable(quality) and quality > 1 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	own.light:SetShown(color and true or false)
	own.rim:SetShown(color and true or false)
	if on then
		local shade = color and 0.45 or 1
		own.border:SetVertexColor(shade, shade, shade)
		own.border:SetTexture(path)
		own.rim:SetTexture(path)
	end
	if color then
		own.light:SetVertexColor(color.r, color.g, color.b, 0.7)
		own.rim:SetVertexColor(color.r, color.g, color.b, 0.6)
	end
end

local function CreateSlots()
	for _, name in ipairs(SLOTS) do
		local button = _G["Character" .. name .. "Slot"]
		if button and not slots[button] then
			local own, size = { hidden = {} }, button:GetWidth()
			local function New(layer, level, factor)
				local texture = button:CreateTexture(nil, layer, nil, level)
				texture:SetPoint("CENTER")
				texture:SetSize(size * factor, size * factor)
				return texture
			end
			-- The game's own socket and the square line in the color of the quality
			for _, region in ipairs(button.BorderFrame and { button.BorderFrame:GetRegions() } or {}) do
				own.hidden[#own.hidden + 1] = region
			end
			own.hidden[#own.hidden + 1] = button.IconBorder
			own.hidden[#own.hidden + 1] = button:GetNormalTexture()
			own.light = New("BACKGROUND", 2, SLOT_LIGHT)
			own.light:SetTexture(Aura.MEDIA .. "ButtonDepth.tga")
			own.light:SetTexCoord(0, 0.5, 0, 1)
			own.light:SetBlendMode("ADD")
			-- Above the icon, below its numbers
			own.border = New("ARTWORK", 0, SLOT_BORDER)
			own.rim = New("ARTWORK", 1, SLOT_BORDER)
			own.rim:SetBlendMode("ADD")
			own.rim:SetDesaturated(true) -- red art would swallow a green light
			slots[button] = own
		end
	end
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local function Attach()
	for _, item in ipairs(WINDOWS) do
		local window = _G[item.name]
		local host = window and (item.border and window[item.border] or window)
		if host and not entries[item.name] and host.NineSlice then
			local entry = Create(window, host)
			entry.key = item.key
			entries[item.name] = entry
			local function Update() Sync(entry) end
			window:HookScript("OnShow", Update)
			window:HookScript("OnSizeChanged", Update) -- also when the map fills the screen
		end
	end
end

local hooked, watching = false, false
local function InstallHooks()
	if not hooked and type(PaperDollItemSlotButton_Update) == "function" then
		hooked = true
		hooksecurefunc("PaperDollItemSlotButton_Update", PaintSlot)
	end
	if watching then return end
	watching = true
	-- The game loads some windows only when they are first opened.
	local events = CreateFrame("Frame")
	events:RegisterEvent("ADDON_LOADED")
	events:SetScript("OnEvent", function()
		for _, item in ipairs(WINDOWS) do
			if not entries[item.name] and _G[item.name] then return Windows:Request() end
		end
	end)
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if active then
		InstallHooks()
		Attach()
		CreateSlots()
		for _, entry in pairs(entries) do Paint(entry) end
	end
	for _, entry in pairs(entries) do Sync(entry) end
	for button in pairs(slots) do PaintSlot(button) end
end

function Windows:Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Windows:OnInitialize(savedOptions)
	db = savedOptions
end

function Windows:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	self:Request()
end

function Windows:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	self:Request()
end

function Windows:ApplyTheme(newTheme)
	theme = newTheme
	self:Request()
end

ns.Components:Register(Windows)
