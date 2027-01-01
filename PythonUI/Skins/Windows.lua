-- Component "windows": the art of the theme on the large windows of the game.
--
-- They all share one template of the game (PortraitFrameBaseTemplate): a metal border in eight pieces around the
-- window, a round picture in the upper left corner and a title of 21 units. We hide the eight pieces and draw our
-- own border, title ground, ring and crest in their place. Nothing of the window itself moves, and its texts,
-- buttons and pages stay as they are.
--
-- The pieces are hidden one by one, not their frame: What's Training copies them, with their opacity.
--
-- Pages.lua and Bags.lua belong to this component. They use the pieces in ns.WindowArt.
-- Menus.lua is a component of its own with more windows: they are in the same list, with its switches as owner.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura
local Art = { parts = {}, extra = {}, late = {}, owners = {} } -- owners: of the windows of other components
ns.WindowArt = Art

local LAYOUT_KEY = "windows.layout"
local PIECES = {
	"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
	"TopEdge", "BottomEdge", "LeftEdge", "RightEdge",
}
-- An older template of the game (BasicFrameTemplate) has them on the window itself, under other names.
local BASIC = {
	"TopLeftCorner", "TopRightCorner", "BotLeftCorner", "BotRightCorner",
	"TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "TitleBg",
}

-- frameBorder, as in Aura.lua: 256 pixels, corners of 48, the window's edge at pixel 30.
local CUT, CORNER, EDGE = 48 / 256, 48, 30
local BAND, WIDE_BAND = { 27, 38 }, { 8, 25 } -- the painted band, from the outer side
local SCALE = 0.5

-- The picture: 62 units at -5, 7, cut to a circle of 58 around this point (SharedUIPanelTemplates.xml).
-- A bag has a smaller one: 36 units at -4, 1 (ContainerFrame.lua). Other addons may have none.
local PICTURE, BAG_PICTURE, NO_PICTURE = { 26, -22, 1 }, { 14, -17, 36 / 62 }, { 0, 0, 0 }
local RING = 120           -- the opening of portraitRing then has the size of the circle
local ROUND = 72           -- the same for the plain ring of padButton
local BODY = 62            -- diameter of the ring without its ornaments
local TOP_START, LEFT_START = 23, 17 -- the border begins below the ring, this far from the middle of the picture
local TITLE, TITLE_START, LINE_START = 21, 14, 32
local LINE = 0.36          -- the line below the title, compared with the texture
local CREST, CREST_Y = 72, 24 -- a medallion: its rim stands just above the window

-- windowWrap, 512 pixels: the window's edge is WRAP_OUT pixels inside, the corners reach WRAP_IN pixels into the
-- window, the 256 pixels between them repeat (class Window in tools/art/pyart/wrap.py).
-- All of it lies behind the window, so it never covers a tab. Only a narrow band lies on the window's own edge.
local WRAP, WRAP_OUT, WRAP_IN, WRAP_TILE, WRAP_BAND = 512, 80, 48, 256, 6
local FIGURE, FIGURE_X, FIGURE_Y = 60, 10, -5 -- minimapFlanks behind the lower corners

-- slotFrame: 256 pixels around an opening of 148 (class Slot in tools/art/pyart/wrap.py). Its ornaments are flat
-- above and below, because spells and tabs stand close together, and large to both sides.
local FRAME = 256 / 148
local RIM = 128 / 104      -- buttonHover, the line of light on its inner edge
-- Gear slots are 37 units large and 6 units apart. They carry buttonBorder, the slim frame of the action buttons,
-- small enough that two neighbours never touch. The quality is one thin line inside the frame.
local GEAR, GEAR_LINE = 1.14, 1.06
-- A side tab (common-sidetab-c60) is 55 units large. What can be seen of its icon is 44 units, a little left of the
-- middle. The frame begins at the window's edge.
local TAB, TAB_X, TAB_CUT, TAB_SHADE = 45, -3.25, 13, 0.72
local MARK, MARK_CUT = 32, 8 -- the bookmarks at the side of the guild window
local MARKS = {
	"ChatTab", "RosterTab", "GuildBenefitsTab", "GuildInfoTab", "GuildPreferredPlaySettingsTab",
	"ClubFinderSearchTab", "ClubFinderPendingTab",
}
local TRIM = 6             -- the metal of a dialog begins at its edge, its ground this far inside
local SPELL, SPELL_TEXT = 36, 13 -- the spells of a profession; their name moves away from the ornaments
local PROFESSIONS = { "PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1", "SecondaryProfession2", "SecondaryProfession3" }
local HEADER = 38          -- windowHeader behind the titles of the stats
local HEADER_BACK = 17     -- height of the bar in it
local PANE_OUT, PANE_CREST = 11, 186
local PLATE_U, PLATE_V = 32 / 512, 32 / 128 -- the corners of barPlate
local PLATE_CORNER = 8
local SLOTS = {
	"Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet",
	"Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo",
}

-- option -> the windows. border: the child that carries the template. owner: the component with the option
-- child: a window that belongs to the one of that name
-- dialog: a box with a border on all sides (DialogBorderTemplate), without a title line. clear: keeps its own ground
-- basic: the older template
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
	-- plain: these stand close together, so they have no large ornaments. ground: our own behind the items
	{ key = "bags", name = "ContainerFrameCombinedBags", picture = BAG_PICTURE, ground = true },
	{ key = "bags", name = "ContainerFrame1", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame2", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame3", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame4", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame5", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame6", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "ContainerFrame7", picture = BAG_PICTURE, plain = true, ground = true },
	{ key = "bags", name = "BankFrame", ground = true },
}

local Windows = {
	id = "windows",
	title = "Windows",
	defaults = { enabled = true, scale = 1, character = true, spellbook = true, map = true, quest = true, professions = true, legacy = true, collections = true, wrap = true, ring = true, crest = true, slots = true, tabs = true, stats = true, pages = true, crafting = true, bags = true, bagSlots = true },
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
		{ key = "slots", label = "Frames on gear slots and profession spells", type = "toggle",
			tooltip = "Gear slots also show the color of the item's quality." },
		{ key = "tabs", label = "Frames on the side tabs", type = "toggle" },
		{ key = "stats", label = "Class look for the character stats", type = "toggle" },
		{ key = "pages", label = "Class look for the other character pages", type = "toggle",
			tooltip = "Reputation, skills, PvP, currency, statistics, titles and equipment sets." },
		{ key = "crafting", label = "Class look for the profession pages", type = "toggle" },
		{ key = "bags", label = "Art on the open bags and the bank", type = "toggle",
			tooltip = "Also on the windows of Baganator, while it uses its Blizzard look." },
		{ key = "bagSlots", label = "Frames on the items in the bags", type = "toggle" },
	},
}

local db, theme
local enabled, active, themed = false, false, false
local OWN = { on = false, scale = 1 } -- on, scale, db: the same three for the windows of another component
local ledger = Skin.NewLedger()
local entries = {} -- name of the window -> its art
local slots = {}   -- gear button -> its textures
local tabs, spells = {}, {} -- the same for side tabs and profession spells
local panes, rows, statsOn = {}, {}, false -- the stats and their lines
local texts = {}   -- text -> the color of the game and ours

local function Hide(region, hidden) ledger:Hide(region, hidden and true or false) end

-- Gives a text the color of the theme, mixed with white. The game may color it again at any time: that color
-- is then the one to bring back. golden: any other color of the game stays, because it means something.
local function PaintText(text, on, white, golden)
	if not text then return end
	local own, r, g, b = texts[text], text:GetTextColor()
	local ours = own and math.abs(r - own[1]) + math.abs(g - own[2]) + math.abs(b - own[3]) < 0.01
	if on then
		if golden and not ours and not (r > 0.95 and g > 0.75 and g < 0.9 and b < 0.1) then
			texts[text] = nil
			return
		end
		if not ours then own = { r, g, b, r, g, b } end
		r, g, b = Skin.Color(theme, "glow")
		own[1], own[2], own[3] = r + (1 - r) * white, g + (1 - g) * white, b + (1 - b) * white
		texts[text] = own
		text:SetTextColor(own[1], own[2], own[3])
	elseif own then
		if ours then text:SetTextColor(own[4], own[5], own[6]) end
		texts[text] = nil
	end
end

-- inset: some windows are drawn this much narrower on the left. trim: on all sides
local function Layer(parent, inset, trim)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	if inset or trim then
		trim = trim or 0
		frame:SetPoint("TOPLEFT", (inset or 0) + trim, -trim)
		frame:SetPoint("BOTTOMRIGHT", -trim, trim)
	else
		frame:SetAllPoints(parent)
	end
	return frame
end

-- Eight pieces around a region, nine with the middle. u, v: size of a corner in the texture
local function Nine(parent, layer, level, around, out, u, v, corner, middle)
	local list, farU, farV = {}, 1 - u, 1 - v
	local function Piece(left, right, top, bottom)
		local texture = parent:CreateTexture(nil, layer, nil, level)
		texture:SetTexCoord(left, right, top, bottom)
		texture:SetSize(corner, corner)
		list[#list + 1] = texture
		return texture
	end
	local a, b, c, d = Piece(0, u, 0, v), Piece(farU, 1, 0, v), Piece(0, u, farV, 1), Piece(farU, 1, farV, 1)
	a:SetPoint("TOPLEFT", around, "TOPLEFT", -out, out)
	b:SetPoint("TOPRIGHT", around, "TOPRIGHT", out, out)
	c:SetPoint("BOTTOMLEFT", around, "BOTTOMLEFT", -out, -out)
	d:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", out, -out)
	local function Side(texture, from, p1, to, p2)
		texture:SetPoint("TOPLEFT", from, p1)
		texture:SetPoint("BOTTOMRIGHT", to, p2)
	end
	Side(Piece(u, farU, 0, v), a, "TOPRIGHT", b, "BOTTOMLEFT")
	Side(Piece(u, farU, farV, 1), c, "TOPRIGHT", d, "BOTTOMLEFT")
	Side(Piece(0, u, v, farV), a, "BOTTOMLEFT", c, "TOPRIGHT")
	Side(Piece(farU, 1, v, farV), b, "BOTTOMLEFT", d, "TOPRIGHT")
	if middle then Side(Piece(u, farU, v, farV), a, "BOTTOMRIGHT", d, "TOPLEFT") end
	return list
end

local function PaintNine(list, path)
	for _, texture in ipairs(list) do
		if path then texture:SetTexture(path) end
		texture:SetShown(path and true or false)
	end
end

-- A panel: ground, a faint medallion, a shine from above and a border, all of them textures of the parent.
-- box: distances of its four sides from the parent's (left, top, right, bottom)
-- options: level (of the ground), layer (of the border), frame (a box of its own for the border),
--   bare (no ground), open (no border), centered (the medallion), calm (half the shine)
local function CreatePane(parent, box, options)
	options = options or {}
	local own, level, frame = { bare = options.bare, light = options.calm and 0.07 or 0.16 }, options.level or 0, options.frame
	own.ground = parent:CreateTexture(nil, "BACKGROUND", nil, level + 1)
	own.ground:SetPoint("TOPLEFT", box[1], box[2])
	own.ground:SetPoint("BOTTOMRIGHT", box[3], box[4])
	own.ground:SetTexCoord(0.25, 0.75, 0.25, 0.75) -- the calm middle of windowPanel
	own.crest = parent:CreateTexture(nil, "BACKGROUND", nil, level + 2)
	own.crest:SetSize(PANE_CREST, PANE_CREST)
	if options.centered then
		own.crest:SetPoint("CENTER", own.ground, "CENTER")
	else
		own.crest:SetPoint("BOTTOM", own.ground, "BOTTOM", -2, 2)
	end
	own.crest:SetAlpha(0.22)
	own.shine = parent:CreateTexture(nil, "BACKGROUND", nil, level + 3)
	own.shine:SetAllPoints(own.ground)
	own.shine:SetTexture("Interface\\Buttons\\WHITE8X8")
	own.shine:SetBlendMode("ADD")
	local around = own.ground
	if frame then -- a region without a picture
		around = parent:CreateTexture(nil, "BACKGROUND", nil, level + 1)
		around:SetPoint("TOPLEFT", frame[1], frame[2])
		around:SetPoint("BOTTOMRIGHT", frame[3], frame[4])
	end
	own.edges = options.open and {}
		or Nine(parent, options.layer or "BORDER", options.layer and level + 4 or 1, around, PANE_OUT, CUT, CUT, CORNER * SCALE)
	return own
end

local function PaintPane(own, on)
	local crest = Skin.Texture(theme, "windowCrest")
	own.ground:SetShown(on and not own.bare)
	own.shine:SetShown(on)
	own.crest:SetShown(on and not own.bare and crest ~= nil)
	PaintNine(own.edges, on and Skin.Texture(theme, "frameBorder"))
	if not on then return end
	own.ground:SetTexture(Skin.Texture(theme, "windowPanel"))
	if crest then own.crest:SetTexture(crest) end
	local r, g, b = Skin.Color(theme, "glow")
	own.shine:SetGradient("VERTICAL", CreateColor(r, g, b, 0), CreateColor(r, g, b, own.light))
end

-- The plate behind a bar: barPlate in the place of the game's own
local function CreatePlate(parent, layer, level, around, out)
	return Nine(parent, layer, level, around, out, PLATE_U, PLATE_V, PLATE_CORNER, true)
end

-- The plate behind a title: emblem, bar and end. inset: room on both sides
local function CreateHeader(parent, size, inset)
	local pieces = {}
	for i, piece in ipairs({ { 0, 1 / 8 }, { 1 / 8, 7 / 8 }, { 7 / 8, 1 } }) do
		local texture = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
		texture:SetTexCoord(piece[1], piece[2], 0, 1)
		texture:SetSize(size, size)
		pieces[i] = texture
	end
	pieces[1]:SetPoint("LEFT", inset or 0, 0)
	pieces[3]:SetPoint("RIGHT", -(inset or 0), 0)
	pieces[2]:SetPoint("TOPLEFT", pieces[1], "TOPRIGHT")
	pieces[2]:SetPoint("BOTTOMRIGHT", pieces[3], "BOTTOMLEFT")
	return pieces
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
	if entry.k == 0 then -- no picture in this corner
		entry.corner = Piece(0, CUT, 0, CUT)
		entry.corner:SetPoint("TOPLEFT")
	end
	entry.top:SetPoint("BOTTOMRIGHT", topRight, "BOTTOMLEFT")
	entry.left:SetPoint("BOTTOMRIGHT", bottomLeft, "TOPRIGHT")
	local right, bottom = Piece(far, 1, CUT, far), Piece(CUT, far, far, 1)
	right:SetPoint("TOPLEFT", topRight, "BOTTOMLEFT")
	right:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT")
	bottom:SetPoint("TOPLEFT", bottomLeft, "TOPRIGHT")
	bottom:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT")
	entry.holder, entry.edges, entry.corners = holder, edges, { topRight, bottomLeft, bottomRight, entry.corner }
end

-- Inside the window, below and to the right of the picture, begin its own buttons: there the ornaments of the
-- ring are cut off. The other three quarters stay whole.
local function CreateRing(entry)
	local quarters, x, y, k = {}, entry.x, entry.y, entry.k
	entry.quarters = quarters
	if k == 0 then return end
	for i, q in ipairs({ { 0, 0 }, { 0.5, 0 }, { 0, 0.5 }, { 0.5, 0.5 } }) do
		local texture = entry.front:CreateTexture(nil, "ARTWORK")
		texture:SetTexCoord(q[1], q[1] + 0.5, q[2], q[2] + 0.5)
		texture:SetPoint((q[2] == 0 and "BOTTOM" or "TOP") .. (q[1] == 0 and "RIGHT" or "LEFT"), entry.front, "TOPLEFT", x, y)
		texture:SetSize(RING / 2 * k, RING / 2 * k)
		quarters[i] = texture
	end
	local mask = entry.front:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(BODY * k, BODY * k)
	mask:SetPoint("CENTER", entry.front, "TOPLEFT", x, y)
	quarters[4]:AddMaskTexture(mask)
	-- Beside that quarter the ornaments end softly. The ring itself is drawn there once more, so that it stays whole.
	local fade = entry.front:CreateMaskTexture()
	fade:SetTexture("Interface\\AddOns\\PythonUI\\Media\\Shared\\RingFade.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	fade:SetPoint("CENTER", entry.front, "TOPLEFT", x, y)
	entry.fade, entry.body = fade, mask
	for i = 1, 3 do quarters[i]:AddMaskTexture(fade) end
	for i, q in ipairs({ { 0.5, 0 }, { 0, 0.5 } }) do
		local texture = entry.front:CreateTexture(nil, "ARTWORK")
		texture:SetTexCoord(q[1], q[1] + 0.5, q[2], q[2] + 0.5)
		texture:SetPoint((q[2] == 0 and "BOTTOM" or "TOP") .. (q[1] == 0 and "RIGHT" or "LEFT"), entry.front, "TOPLEFT", x, y)
		texture:AddMaskTexture(mask)
		quarters[4 + i] = texture
	end
	entry.round = entry.front:CreateTexture(nil, "ARTWORK")
	entry.round:SetTexCoord(0, 0.5, 0, 1) -- its right half is a glow
	entry.round:SetSize(ROUND * k, ROUND * k)
	entry.round:SetPoint("CENTER", entry.front, "TOPLEFT", x, y)
end

-- The large art: the same picture once behind the window and once, as a narrow band, on its edge.
local function CreateWrap(entry)
	entry.wraps = {
		{ frame = Layer(entry.dialog and entry.host or entry.window, entry.inset, entry.trim), out = WRAP_OUT, top = 0, left = 0, textures = {} },
		{ frame = Layer(entry.front), out = WRAP_BAND, top = entry.topStart, left = entry.leftStart, textures = {} },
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
	local path = db.wrap and not entry.plain and Skin.Texture(theme, "windowWrap")
	local width, height = entry.window:GetSize()
	width, height = width - (entry.inset or 0) - 2 * entry.trim, height - 2 * entry.trim
	local k = SCALE * entry.owner.scale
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

local function Create(window, host, item)
	local picture = item.dialog and NO_PICTURE or item.picture or PICTURE
	local x, y, k = picture[1], picture[2], picture[3]
	local dialog = item.dialog
	local entry = { window = window, host = host, nine = item.basic and window or dialog and host or host.NineSlice,
		pieces = item.pieces or item.basic and BASIC or PIECES, owner = item.owner or OWN, dialog = dialog, trim = dialog and TRIM or 0,
		key = item.key, plain = item.plain, inset = item.inset, loose = item.loose, x = x, y = y, k = k, topStart = x + TOP_START * k, leftStart = LEFT_START * k - y }
	-- The ground of the title lies behind the picture, the rest in front of it, below title and close button.
	-- A dialog measures itself by its children, so ours belong to its border.
	entry.back, entry.front = Layer(host, item.inset, entry.trim), Layer(host, item.inset, entry.trim)
	entry.title = entry.back:CreateTexture(nil, "BACKGROUND")
	entry.title:SetPoint("TOPLEFT", math.max(1, x + TITLE_START * k), -1)
	entry.title:SetPoint("BOTTOMRIGHT", entry.back, "TOPRIGHT", -2, -TITLE)
	entry.title:SetTexCoord(0.25, 0.75, 0.4, 0.5) -- the calm middle of windowPanel
	CreateBorder(entry)
	entry.line = entry.holder:CreateTexture(nil, "BACKGROUND")
	entry.line:SetPoint("LEFT", entry.front, "TOPLEFT", math.max(1, x + LINE_START * k), -TITLE)
	entry.line:SetPoint("RIGHT", entry.front, "TOPRIGHT", -2, -TITLE)
	CreateWrap(entry)
	CreateRing(entry)
	entry.crest = entry.front:CreateTexture(nil, "OVERLAY")
	if ns.Living then ns.Living.Attach(entry.crest, "OVERLAY", 0) end
	entry.crest:SetSize(CREST, CREST)
	entry.crest:SetPoint("CENTER", entry.front, "TOP", 0, CREST_Y)
	entry.divider, entry.ownDivider = FindDivider(window)
	if dialog and not item.clear then
		entry.pane = CreatePane(host, { TRIM, -TRIM, -TRIM, TRIM }, { open = true, centered = true, calm = true })
		entry.grounds = { host.Bg or false, host.Bottom or false }
	elseif item.ground then
		entry.pane = CreatePane(host, { (item.inset or 0) + 1, -TITLE, -2, 2 }, { open = true, centered = true, calm = true })
		entry.grounds = { host.Bg or false, host.TopTileStreaks or false, host.Background or false }
	end
	local header = dialog and window.Header
	if header and header.CenterBG then
		entry.headerGrounds = { header.LeftBG, header.CenterBG, header.RightBG }
		entry.header = CreateHeader(header, HEADER)
		-- The plate is hollow: behind it the ornaments of the border would run through the title.
		entry.headerBack = header:CreateTexture(nil, "BACKGROUND", nil, 0)
		entry.headerBack:SetPoint("TOPLEFT", entry.header[1], "LEFT", HEADER / 2, HEADER_BACK / 2)
		entry.headerBack:SetPoint("BOTTOMRIGHT", entry.header[3], "LEFT", HEADER / 3, -HEADER_BACK / 2)
		entry.headerBack:SetTexCoord(0.25, 0.75, 0.4, 0.5)
	end
	return entry
end

local function Paint(entry)
	local path, rim = Skin.Texture(theme, "frameBorder"), Skin.Style(theme).rim or 0
	local band, scale = rim > 0 and WIDE_BAND or BAND, SCALE * entry.owner.scale
	for _, texture in ipairs(entry.edges) do texture:SetTexture(path) end
	for _, texture in ipairs(entry.corners) do texture:SetSize(CORNER * scale, CORNER * scale) end
	local outer = (EDGE - rim) * scale
	entry.holder:ClearAllPoints()
	entry.holder:SetPoint("TOPLEFT", entry.front, "TOPLEFT", -outer, outer)
	entry.holder:SetPoint("BOTTOMRIGHT", entry.front, "BOTTOMRIGHT", outer, -outer)
	entry.top:SetPoint("TOPLEFT", entry.holder, "TOPLEFT", entry.corner and CORNER * scale or outer + entry.topStart, 0)
	entry.left:SetPoint("TOPLEFT", entry.holder, "TOPLEFT", 0, -(entry.corner and CORNER * scale or outer + entry.leftStart))

	-- The large ornaments bring their own rail.
	local wrap = db.wrap and not entry.plain and Skin.Texture(theme, "windowWrap") and true or false
	for _, texture in ipairs(entry.edges) do texture:SetShown(not wrap) end
	for _, own in ipairs(entry.wraps) do own.frame:SetShown(wrap) end
	local figures = Skin.Texture(theme, "minimapFlanks")
	for _, texture in ipairs(entry.figures) do
		if figures then texture:SetTexture(figures) end
		texture:SetShown(figures and true or false)
	end

	entry.title:SetTexture(Skin.Texture(theme, "windowPanel"))
	entry.title:SetShown(not entry.dialog)
	entry.line:SetShown(not entry.dialog)
	entry.line:SetTexture(path)
	entry.line:SetTexCoord(CUT, 1 - CUT, band[1] / 256, band[2] / 256)
	entry.line:SetHeight((band[2] - band[1]) * LINE)
	local ring = db.ring and Skin.Texture(theme, "portraitRing")
	local size = RING / 2 * entry.k * (Skin.Style(theme).ring or 1)
	if entry.fade then
		entry.fade:SetSize(2 * size, 2 * size)
		entry.body:SetSize(2 * size * BODY / RING, 2 * size * BODY / RING)
	end
	for _, texture in ipairs(entry.quarters) do
		if ring then texture:SetTexture(ring) end
		texture:SetSize(size, size)
		texture:SetShown(ring and true or false)
	end
	if entry.round then
		entry.round:SetTexture(Skin.Texture(theme, "padButton"))
		entry.round:SetShown(not ring)
	end
	local crest = db.crest and not entry.plain and not entry.header and Skin.Texture(theme, "windowCrest")
	if crest then entry.crest:SetTexture(crest) end
	entry.crest:SetShown(crest and true or false)
	if entry.ownDivider then
		entry.ownDivider:SetTexture(path)
		entry.ownDivider:SetTexCoord(band[1] / 256, band[2] / 256, CUT, 1 - CUT)
		entry.ownDivider:SetWidth((band[2] - band[1]) * scale)
	end
end

local SyncTabs

-- Shows our art or the game's. Only alpha, levels and frames of our own: fine in combat.
local function Sync(entry)
	local window = entry.window
	local full = entry.key == "map" and window.IsMaximized and window:IsMaximized() -- the spellbook may be wide
	local owner = entry.owner
	local shown = themed and owner.on and owner.db[entry.key] and not full or false
	-- Baganator hides the metal when its player wants no borders.
	if entry.loose and not entry.nine:IsShown() then shown = false end
	if shown then
		-- The game may lift a window that opens above another one.
		local level = entry.nine:GetFrameLevel()
		local picture = entry.host.PortraitContainer and entry.host.PortraitContainer:GetFrameLevel() or level
		entry.back:SetFrameLevel(math.max(0, math.min(level, picture) - 1))
		-- The title and the buttons of a dialog are only one level above it.
		entry.front:SetFrameLevel(entry.dialog and level or level + 2)
		entry.holder:SetFrameLevel(entry.dialog and level or level + 1)
		entry.wraps[1].frame:SetFrameLevel(math.max(0, window:GetFrameLevel() - 1))
		entry.wraps[2].frame:SetFrameLevel(entry.dialog and level or level + 1)
		FitWrap(entry)
	end
	entry.back:SetShown(shown)
	entry.front:SetShown(shown)
	entry.wraps[1].frame:SetShown(shown and entry.wrapPath ~= nil and db.wrap and not entry.plain)
	if entry.pane then
		PaintPane(entry.pane, shown)
		for _, ground in ipairs(entry.grounds) do Hide(ground or nil, shown) end
		local width, height = window:GetSize()
		local size = math.max(1, math.min(PANE_CREST, width * 0.6, height * 0.6))
		entry.pane.crest:SetSize(size, size)
		-- Baganator can make its windows transparent.
		if entry.loose then entry.pane.ground:SetAlpha(entry.nine:GetAlpha()) end
	end
	for _, name in ipairs(entry.pieces) do Hide(entry.nine[name], shown) end
	if entry.header then
		local plate = shown and Skin.Texture(theme, "windowHeader")
		PaintNine(entry.header, plate)
		entry.headerBack:SetTexture(Skin.Texture(theme, "windowPanel"))
		entry.headerBack:SetShown(plate and true or false)
		for _, ground in ipairs(entry.headerGrounds) do Hide(ground, plate) end
	end
	Hide(entry.divider, shown)
	if entry.ownDivider then entry.ownDivider:SetShown(shown) end
	SyncTabs(entry, shown)
end

---------------------------------------------------------------------------
-- Frames around single buttons: gear slots, side tabs, the spells of a profession
---------------------------------------------------------------------------

local function Region(parent, layer, level, size, x)
	local texture = parent:CreateTexture(nil, layer, nil, level)
	texture:SetPoint("CENTER", x or 0, 0)
	texture:SetSize(size, size)
	return texture
end

-- size: what the frame encloses. cut: units taken off its left side
local function CreateFrameArt(parent, layer, level, size, x, cut)
	local full = size * FRAME
	local border = Region(parent, layer, level, full, x)
	if cut then
		border:SetSize(full - cut, full)
		border:SetPoint("CENTER", x + cut / 2, 0)
		border:SetTexCoord(cut / full, 1, 0, 1)
	end
	-- Only a line of light along the inner edge
	local rim = Region(parent, layer, level + 1, size * RIM, x)
	rim:SetBlendMode("ADD")
	return border, rim
end

-- The slim frame of the action buttons, for items that lie close together
local function CreateSlim(button, layer, level, size)
	return Region(button, layer, level, size * RIM)
end

local function PaintSlot(button)
	local own = slots[button]
	if not own then return end
	local path = active and db.character and db.slots and Skin.Texture(theme, "buttonBorder")
	local on = path and true or false
	own.border:SetShown(on)
	for _, region in ipairs(own.hidden) do Hide(region, on) end
	local quality = on and GetInventoryItemQuality("player", button:GetID())
	local color = quality and ns:Readable(quality) and quality > 1 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	own.rim:SetShown(color and true or false)
	if on then
		own.border:SetTexture(path)
		own.rim:SetTexture(Skin.Texture(theme, "buttonHover"))
	end
	if color then
		own.rim:SetVertexColor(color.r, color.g, color.b, 1)
	end
end

local function CreateSlots()
	for _, name in ipairs(SLOTS) do
		local button = _G["Character" .. name .. "Slot"]
		if button and not slots[button] then
			local own, size = { hidden = {} }, button:GetWidth()
			-- The game's own socket and the square line in the color of the quality
			for _, region in ipairs(button.BorderFrame and { button.BorderFrame:GetRegions() } or {}) do
				own.hidden[#own.hidden + 1] = region
			end
			if not button.BorderFrame then -- the ammunition has its socket on the button itself
				for _, region in ipairs({ button:GetRegions() }) do
					if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "BACKGROUND" then own.hidden[#own.hidden + 1] = region end
				end
			end
			own.hidden[#own.hidden + 1] = button.IconBorder
			own.hidden[#own.hidden + 1] = button:GetNormalTexture()
			-- Above the icon, below its numbers. The frame covers the outer half of the line.
			own.rim = Region(button, "ARTWORK", 0, size * GEAR_LINE)
			own.border = Region(button, "ARTWORK", 1, size * GEAR)
			own.rim:SetDesaturated(true) -- the line has the color of the quality
			slots[button] = own
		end
	end
end

-- The tabs to the right of a window. Their icons are 44 units large, with two cut corners.
local function PaintTab(tab)
	local own = tabs[tab]
	local picked = own.on and tab.SelectedTexture ~= nil and tab.SelectedTexture:IsShown()
	own.back:SetShown(own.on)
	own.border:SetShown(own.on)
	own.rim:SetShown(picked)
	local shade = picked and 1 or TAB_SHADE
	own.border:SetVertexColor(shade, shade, shade)
	Hide(tab.Background, own.on)
	Hide(tab.SelectedTexture, own.on)
end

local function TabsOf(entry)
	local window, list = entry.window, {}
	local journal, map = window.TabContainer, entry.key == "map" and QuestMapFrame
	local lists = { window.ModeTabs and window.ModeTabs.Tabs, window.rightProfessionTabs or false,
		entry.key == "legacy" and window.Tabs, journal and journal.Tabs, map and map.TabButtons }
	for i = 1, 5 do
		for _, tab in ipairs(lists[i] or {}) do list[#list + 1] = tab end
	end
	list[#list + 1] = window.ProfessionsOverviewTab
	if window.socialTabPool then -- the friends list
		for tab in window.socialTabPool:EnumerateActive() do list[#list + 1] = tab end
	end
	if entry.key == "group" and LFGParentFrame then
		for _, name in ipairs({ "ListingTab", "BrowsingTab", "WhoListingTab" }) do list[#list + 1] = LFGParentFrame[name] end
	end
	return list
end

-- The bookmarks of the guild window: small square icons on a strip of parchment
local marks = {}
local function SyncMarks(entry, path)
	local window = entry.window
	for _, page in ipairs({ window, window.GuildFinderFrame or false, window.CommunityFinderFrame or false }) do
		for _, name in ipairs(page and MARKS or {}) do
			local mark = page[name]
			local own = mark and marks[mark]
			if mark and path and not own then
				own = { grounds = {} }
				for _, region in ipairs({ mark:GetRegions() }) do
					if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "BORDER" then own.grounds[#own.grounds + 1] = region end
				end
				own.border, own.rim = CreateFrameArt(mark, "OVERLAY", 1, MARK, 0, MARK_CUT)
				own.rim:Hide()
				marks[mark] = own
			end
			if own then
				if path then own.border:SetTexture(path) end
				own.border:SetShown(path and true or false)
				for _, region in ipairs(own.grounds) do Hide(region, path) end
			end
		end
	end
end

function SyncTabs(entry, shown)
	local path = shown and db.tabs and Skin.Texture(theme, "slotFrame")
	if entry.key == "guild" then SyncMarks(entry, path) end
	for _, tab in ipairs(TabsOf(entry)) do
		local own = tabs[tab]
		if path and not own and tab.Icon then
			own = {}
			own.back = Region(tab, "BACKGROUND", 1, TAB + 2, TAB_X)
			own.back:SetColorTexture(0.03, 0.028, 0.026)
			own.border, own.rim = CreateFrameArt(tab, "OVERLAY", 1, TAB, TAB_X, TAB_CUT)
			tabs[tab] = own
			if tab.SetChecked then hooksecurefunc(tab, "SetChecked", PaintTab) end
		end
		if own then
			own.on = path and true or false
			if path then
				own.border:SetTexture(path)
				own.rim:SetTexture(Skin.Texture(theme, "buttonHover"))
			end
			PaintTab(tab)
		end
	end
end

-- The spells in the book of professions: 40 units, their icon is cut to 34. Out of combat only: they are secure.
local function PaintSpells()
	local path = active and db.professions and db.slots and Skin.Texture(theme, "slotFrame")
	local pages = { ProfessionsBookFrame or false, ProfessionsFrame and ProfessionsFrame.BookPage or false }
	for _, page in ipairs(pages) do
		local content = page and page.ProfessionsContentFrame
		for _, name in ipairs(content and PROFESSIONS or {}) do
			for _, button in ipairs(content[name] and content[name].spellButtons or {}) do
				if path and not spells[button] then
					local border, rim = CreateFrameArt(button, "OVERLAY", 1, SPELL)
					rim:Hide()
					spells[button] = border
				end
				local border = spells[button]
				if border then
					if path then border:SetTexture(path) end
					border:SetShown(path and true or false)
					Hide(button.IconBorder, path)
					Hide(button.IconTextureOverlay, path)
					local text = button.spellString
					if text and path then
						ledger:Save(text, "points")
						text:ClearAllPoints()
						text:SetPoint("LEFT", button, "RIGHT", SPELL_TEXT, 7)
					elseif text then
						ledger:Restore(text)
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- The stats of the character window
---------------------------------------------------------------------------

-- One line of the list. The game uses the same few lines again while the list scrolls.
local function PaintRow(row)
	local own = rows[row]
	local path = statsOn and Skin.Texture(theme, "windowHeader")
	if not own then
		if not path then return end
		own = {}
		rows[row] = own
		if row.Title then own.pieces = CreateHeader(row, HEADER) end
	end
	local text = row.Title or row.Label
	if own.pieces then
		PaintNine(own.pieces, path)
		Hide(row.Background, path)
	elseif row.Background then
		if path then
			ledger:Save(row.Background, "desaturated", "vertex")
			row.Background:SetDesaturated(true)
			local r, g, b = Skin.Color(theme, "glow")
			row.Background:SetVertexColor(r, g, b, 1)
		else
			ledger:Restore(row.Background)
		end
	end
	-- Titles a little lighter than the names below them
	PaintText(text, path, row.Title and 0.35 or 0)
end

local function PaintPanes()
	statsOn = active and db.character and db.stats and Skin.Texture(theme, "windowHeader") ~= nil or false
	for _, name in ipairs({ "CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox" }) do
		local pane = _G[name]
		if pane and pane.ScrollBox and (panes[pane] or statsOn) then
			local own = panes[pane]
			if not own then
				own = CreatePane(pane, { 6, -1, -6, 4 })
				panes[pane] = own
				if ScrollUtil and ScrollUtil.AddAcquiredFrameCallback then
					ScrollUtil.AddAcquiredFrameCallback(pane.ScrollBox, function(_, row) PaintRow(row) end, own)
				end
			end
			Hide(pane.Border, statsOn)
			Hide(pane.ClassBackground, statsOn)
			PaintPane(own, statsOn)
			pane.ScrollBox:ForEachFrame(function(row) PaintRow(row) end)
		end
	end
	-- Lines that wait to be used again
	for row in pairs(rows) do PaintRow(row) end
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local function Find(item)
	local window = item.window or _G[item.name]
	if window and item.child then window = window[item.child] end
	return window, item.child and item.name .. "." .. item.child or item.name or window
end

local function AttachItem(item)
	local window, id = Find(item)
	if not window or entries[id] or item.border and not window[item.border] then return end
	local host = item.border and window[item.border] or window
	if not (item.dialog or item.basic or host.NineSlice) then return end
	local entry = Create(window, host, item)
	entries[id] = entry
	local function Update() Sync(entry) end
	window:HookScript("OnShow", Update)
	window:HookScript("OnSizeChanged", Update) -- also when the map fills the screen
	if window.socialTabPool and window.RefreshTabs then hooksecurefunc(window, "RefreshTabs", Update) end
end

local function Attach()
	for _, item in ipairs(WINDOWS) do AttachItem(item) end
	for _, item in ipairs(Art.extra) do AttachItem(item) end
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
			local window, id = Find(item)
			if window and not entries[id] then return Windows:Request() end
		end
		for name in pairs(Art.late) do -- pages that arrive on their own
			if _G[name] then
				Art.late[name] = nil
				return Windows:Request()
			end
		end
	end)
end

local function OthersOn()
	for _, owner in ipairs(Art.owners) do if owner.on then return true end end
	return false
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	themed = Skin.Texture(theme, "frameBorder") ~= nil
	active = enabled and themed
	Art.active, Art.theme, Art.db = active, theme, db
	if active or themed and OthersOn() then
		InstallHooks()
		if Art.FindBags then Art.FindBags() end
		Attach()
		CreateSlots()
		for _, entry in pairs(entries) do Paint(entry) end
	end
	for _, entry in pairs(entries) do Sync(entry) end
	for button in pairs(slots) do PaintSlot(button) end
	PaintSpells()
	PaintPanes()
	for _, part in ipairs(Art.parts) do part() end
end

function Windows:Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Windows:OnInitialize(savedOptions)
	db, OWN.db = savedOptions, savedOptions
end

function Windows:SetScale(scale)
	OWN.scale = Skin.Clamp(scale, 0.75, 1.5, 1)
	self:Request()
end

function Windows:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	OWN.on = enabled
	self:Request()
end

function Windows:ApplyTheme(newTheme)
	theme = newTheme
	self:Request()
end

Art.windows = WINDOWS
Art.Hide, Art.PaintText, Art.Nine, Art.PaintNine = Hide, PaintText, Nine, PaintNine
Art.CreatePane, Art.PaintPane, Art.CreatePlate, Art.CreateHeader = CreatePane, PaintPane, CreatePlate, CreateHeader
Art.CreateFrameArt, Art.CreateSlim, Art.Region = CreateFrameArt, CreateSlim, Region
Art.ledger, Art.PROFESSIONS, Art.ROUND, Art.NO_PICTURE = ledger, PROFESSIONS, ROUND / 58, NO_PICTURE
function Art.Request() Windows:Request() end

ns.Components:Register(Windows)
