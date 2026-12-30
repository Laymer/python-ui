-- The pages inside two windows, part of the component "windows": reputation, skills, PvP, currency, statistics,
-- titles and equipment sets of the character, and the pages of the professions.
--
-- Grounds, borders, title plates and colors are ours. Every list, button and bar keeps its place and its use, and
-- colors that mean something (standing, difficulty, quality) stay as they are.
local _, ns = ...
local Skin, Art = ns.Skin, ns.WindowArt
local Hide, PaintText = Art.Hide, Art.PaintText

local HEADER = 34          -- windowHeader behind a title of 28 units
local INSET = 4
local TEXT_X = 40          -- such a title begins right of the emblem
local PLATE_OUT = 1
local ICON, ICON_CUT = 34, 9 -- an equipment set: its frame ends at the edge of the list
local GEAR_ICON = 32
local TAB = 34             -- the four round-cornered buttons above the stats
local FILL = "Interface\\TargetingFrame\\UI-StatusBar" -- light and without a color of its own
local DIM, GLARE = 0.4, 0.6 -- brightness of such a bar: its white numbers stay readable
local LISTS = { "ReputationFrame", "TokenFrame", "SkillsFrame", "StatisticsFrame" }

local on, craft = false, false -- the two switches
local rows, plates, frames = {}, {}, {}
local left, right, sheets, cards = nil, nil, {}, {}
local lists, sides, hooked = {}, {}, {}

local function Watch(frame, method, fn)
	local key = frame and frame[method] and tostring(frame) .. method
	if not key or hooked[key] then return end
	hooked[key] = true
	hooksecurefunc(frame, method, fn)
end

-- The regions a frame has in this layer. Ours come later: call it before the first of them.
local function Grounds(frame, layer)
	local list = {}
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:GetDrawLayer() == layer then list[#list + 1] = region end
	end
	return list
end

local function HideAll(list, hidden)
	for _, region in ipairs(list) do Hide(region, hidden) end
end

---------------------------------------------------------------------------
-- Pieces of a page
---------------------------------------------------------------------------

-- The game's picture of a skill is a dark blue that no color can brighten. Ours is light, in the color of the theme.
-- The game puts its own back whenever it fills in a line.
local function PaintFill(bar)
	local fill, own = bar.Fill, plates[bar]
	if own.busy then return end
	own.busy = true
	if on then
		local r, g, b = Skin.Color(Art.theme, "glow")
		local light = 0.3 * r + 0.59 * g + 0.11 * b
		if light < DIM then
			local white = (DIM - light) / (1 - light)
			r, g, b = r + (1 - r) * white, g + (1 - g) * white, b + (1 - b) * white
		elseif light > GLARE then
			r, g, b = r * GLARE / light, g * GLARE / light, b * GLARE / light
		end
		Art.ledger:Save(fill, "art", "texcoord")
		fill:SetTexture(FILL)
		fill:SetTexCoord(0, 1, 0, 1)
		fill:SetVertexColor(r, g, b)
		own.tinted = true
	elseif own.tinted then
		Art.ledger:Restore(fill)
		fill:SetVertexColor(1, 1, 1)
		own.tinted = nil
	end
	own.busy = nil
end

-- A bar of the character pages: only its trough changes. tint: the bar has no color of its own
local function PaintBar(bar, shown, tint)
	if not bar then return end
	local own = plates[bar]
	if not own then
		if not shown then return end
		own = { hidden = Grounds(bar, "BACKGROUND") }
		own.plate = Art.CreatePlate(bar, "BACKGROUND", 1, bar, PLATE_OUT - 4)
		plates[bar] = own
	end
	HideAll(own.hidden, shown)
	Art.PaintNine(own.plate, shown and Skin.Texture(Art.theme, "barPlate"))
	if tint and bar.Fill then
		local function again() PaintFill(bar) end
		Watch(bar, "UpdateBarColor", again)
		Watch(bar.Fill, "SetAtlas", again)
		PaintFill(bar)
	end
end

-- The rank of a profession: trough and line of the game make room for our plate.
local function PaintRank(bar, shown)
	if not (bar and bar.Background) then return end
	local own = plates[bar]
	if not own then
		if not shown then return end
		own = Art.CreatePlate(bar, "ARTWORK", 0, bar.Background, PLATE_OUT)
		plates[bar] = own
	end
	Hide(bar.Background, shown)
	Hide(bar.Border, shown)
	Art.PaintNine(own, shown and Skin.Texture(Art.theme, "barPlate"))
end

-- shift: a text that begins at the left moves right of the emblem
local function PaintHeader(row, own, shown, hidden, text, shift)
	if not own.pieces then
		if not shown then return end
		own.hidden = hidden() -- before our own
		own.pieces = Art.CreateHeader(row, HEADER, shift and INSET)
	end
	HideAll(own.hidden, shown)
	Art.PaintNine(own.pieces, shown and Skin.Texture(Art.theme, "windowHeader"))
	if not (text and shift) then return end
	if shown then
		Art.ledger:Save(text, "points")
		text:SetPoint("LEFT", TEXT_X, 0)
	else
		Art.ledger:Restore(text)
	end
end

-- A frame around an icon. slim: for icons that lie close together
local function PaintIcon(parent, icon, size, shown, slim, cut)
	local own = frames[parent]
	if not own then
		if not shown then return end
		own = {}
		if slim then
			own.border = Art.CreateSlim(parent, "OVERLAY", -1, size)
			own.border:SetPoint("CENTER", icon, "CENTER")
		else
			local rim
			own.border, rim = Art.CreateFrameArt(parent, "OVERLAY", -4, size, 0, cut)
			own.border:SetPoint("CENTER", icon, "CENTER", cut and cut / 2 or 0, 0)
			rim:Hide()
		end
		frames[parent] = own
	end
	if shown then own.border:SetTexture(Skin.Texture(Art.theme, slim and "buttonBorder" or "slotFrame")) end
	own.border:SetShown(shown)
	return own
end

---------------------------------------------------------------------------
-- The character
---------------------------------------------------------------------------

-- A line of a list. The game takes the same few lines again and again, and sets their texts and bars before this.
local function PaintLine(row)
	local own = rows[row]
	if not own then
		if not on then return end
		own = {}
		rows[row] = own
	end
	if row.StateIcon then
		PaintHeader(row, own, on, function() return Grounds(row, "BACKGROUND") end, row.Name, true)
		return PaintText(row.Name, on, 0.35)
	end
	if not own.stripe then
		own.stripe = row:CreateTexture(nil, "BACKGROUND", nil, -1)
		own.stripe:SetPoint("TOPLEFT", 0, -1)
		own.stripe:SetPoint("BOTTOMRIGHT", 0, 1)
		own.stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
	end
	own.stripe:SetShown(on)
	if on then
		local r, g, b = Skin.Color(Art.theme, "glow")
		own.stripe:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.13), CreateColor(r, g, b, 0.02))
	end
	local content = row.Content
	if not content then return end
	PaintBar(content.ReputationBar, on)
	PaintBar(content.SkillsBar, on, true)
end

-- Titles and equipment sets
local function PaintChoice(row)
	local own = rows[row]
	if not own then
		if not on then return end
		own = {}
		rows[row] = own
		if row.icon then own.card = Grounds(row, "BACKGROUND")[1] end
	end
	local ground = row.Stripe or own.card
	if ground then
		if on then
			Art.ledger:Save(ground, "desaturated", "vertex")
			ground:SetDesaturated(true)
			ground:SetVertexColor(Skin.Color(Art.theme, "glow"))
		else
			Art.ledger:Restore(ground)
		end
	end
	if row.icon then PaintIcon(row, row.icon, ICON, on, false, ICON_CUT) end
end

local function PaintList(box, paint)
	if not box then return end
	if not lists[box] then
		if not on or not (ScrollUtil and ScrollUtil.AddInitializedFrameCallback) then return end
		lists[box] = { paint = paint, lines = {} }
		-- The lines above and below a list
		for _, child in ipairs({ box:GetChildren() }) do
			local line = child:GetRegions()
			if line and line:GetObjectType() == "Texture" and child:GetWidth() < 2 then
				table.insert(lists[box].lines, line)
			end
		end
		ScrollUtil.AddInitializedFrameCallback(box, function(_, row) paint(row) end, lists[box])
	end
	HideAll(lists[box].lines, on)
	box:ForEachFrame(function(row) paint(row) end)
end

-- What stands on the right for the chosen line. Its lines are filled in anew each time.
local function PaintSide(pane)
	PaintText(pane.Title, on, 0.35)
	PaintBar(pane.StandingBar, on)
	PaintBar(pane.RankBar, on, true)
	if not pane.rowPools then return end
	for row in pane.rowPools:EnumerateActive() do
		local own = rows[row] or {}
		if on or rows[row] then
			rows[row] = own
			if row.Background then
				PaintHeader(row, own, on, function() return { row.Background } end, row.Label)
				PaintText(row.Label, on, 0.35)
			elseif row.Icon and row.IconSlot then
				PaintIcon(row, row.Icon, GEAR_ICON, on)
				Hide(row.IconSlot, on)
			end
			-- Names are golden unless their color means something.
			if row.Label and not row.Background then PaintText(row.Label, on, 0, true) end
		end
	end
end

-- The grounds of both halves. The gear page keeps the game's.
local function SyncHalves()
	local gear = PaperDollFrame and PaperDollFrame:IsShown()
	for _, half in ipairs({ left or false, right or false }) do
		if half then
			local shown = on and not gear or false
			HideAll(half.hidden, shown)
			Art.PaintPane(half.pane, shown)
		end
	end
end

local function PaintSheet(sheet)
	if not sheet then return end
	if not sheets[sheet] then
		if not on then return end
		sheets[sheet] = Art.CreatePane(sheet, { 6, -1, -6, 4 })
	end
	Hide(sheet.Border, on)
	Art.PaintPane(sheets[sheet], on)
	PaintList(sheet.ScrollBox, PaintChoice)
end

local function PaintCharacter()
	local window = CharacterFrame
	if not (window and window.LeftPaneHost and window.RightPaneHost) then return end
	if on and not left then
		-- Below everything, in the place of the game's ground: other parts of these pages are on the same level.
		left = { hidden = Grounds(window.LeftPaneHost, "BACKGROUND") }
		left.pane = Art.CreatePane(window.LeftPaneHost, { 1, -1, -1, 1 },
			{ level = -8, layer = "BACKGROUND", frame = { 6, -30, -8, 8 }, centered = true })
		right = { hidden = Grounds(window.RightPaneHost, "BACKGROUND") }
		right.pane = Art.CreatePane(window.RightPaneHost, { 1, -1, -1, 1 },
			{ level = -8, layer = "BACKGROUND", frame = { 9, -9, -8, 9 } })
		if PaperDollFrame then
			PaperDollFrame:HookScript("OnShow", SyncHalves)
			PaperDollFrame:HookScript("OnHide", SyncHalves)
		end
	end
	SyncHalves()
	for _, name in ipairs(LISTS) do
		local page = _G[name]
		if page then
			PaintList(page.ScrollBox, PaintLine)
		else
			Art.late[name] = true
		end
	end
	for _, pane in ipairs(window.SidePanes or {}) do
		if on and not sides[pane] then
			sides[pane] = true
			Watch(pane, "LayoutRows", PaintSide)
		end
		if sides[pane] then PaintSide(pane) end
	end
	local season = PVPRankFrame and PVPRankFrame.MainInfoFrame
	if season then PaintText(season.CurrentSeasonField, on, 0.35) end
	if PaperDollFrame then
		PaintSheet(PaperDollFrame.TitleManagerPane)
		PaintSheet(PaperDollFrame.EquipmentManagerPane)
	end
	for i = 1, 4 do
		local tab = _G["PaperDollSidebarTab" .. i]
		if tab and tab.Icon and (on or rows[tab]) then
			if not rows[tab] then rows[tab] = { hidden = Grounds(tab, "BORDER") } end
			HideAll(rows[tab].hidden, on)
			PaintIcon(tab, tab, TAB, on, true)
			local chosen = tab.GetCheckedTexture and tab:GetCheckedTexture()
			if chosen and on then
				Art.ledger:Save(chosen, "desaturated", "vertex")
				chosen:SetDesaturated(true)
				chosen:SetVertexColor(Skin.Color(Art.theme, "glow"))
			elseif chosen then
				Art.ledger:Restore(chosen)
			end
		end
	end
	-- Lines that wait to be used again
	for row in pairs(rows) do
		if row.StateIcon or row.Content then PaintLine(row) elseif row.Stripe or row.icon then PaintChoice(row) end
	end
end

---------------------------------------------------------------------------
-- The professions
---------------------------------------------------------------------------

-- Groups and recipes of the list on the left. The color of a recipe tells its difficulty.
local function PaintRecipe(row)
	local own = rows[row]
	if not own then
		if not craft then return end
		own = {}
		rows[row] = own
	end
	if row.CollapseButton then
		PaintHeader(row, own, craft, function() return { row:GetNormalTexture() } end, row:GetFontString(), true)
		return
	end
	for _, light in ipairs({ row.SelectedOverlay or false, row.HighlightOverlay or false }) do
		if light and craft then
			Art.ledger:Save(light, "desaturated", "vertex")
			light:SetDesaturated(true)
			light:SetVertexColor(Skin.Color(Art.theme, "glow"))
		elseif light then
			Art.ledger:Restore(light)
		end
	end
end

local function PaintForm(form)
	local own = cards[form]
	if not own then
		if not craft then return end
		own = Art.CreatePane(form, { 4, -4, -4, 4 }, { bare = true, calm = true })
		cards[form] = own
		Watch(form, "Init", PaintForm)
	end
	-- The small form has no border.
	Art.PaintPane(own, craft and (not form.NineSlice or form.NineSlice:IsShown()) or false)
	Hide(form.NineSlice, craft)
	local result = form.OutputIcon
	if result then
		if craft and not own.ring then
			own.ring = Art.Region(result, "OVERLAY", 2, result:GetWidth() * Art.ROUND)
			own.ring:SetTexCoord(0, 0.5, 0, 1) -- its right half is a glow
		end
		if own.ring then
			own.ring:SetShown(craft)
			if craft then own.ring:SetTexture(Skin.Texture(Art.theme, "padButton")) end
		end
	end
	if not form.reagentSlotPool then return end
	for slot in form.reagentSlotPool:EnumerateActive() do
		local button = slot.Button
		if button then PaintIcon(button, button, button:GetWidth(), craft, true) end
	end
end

local function PaintCrafting()
	local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
	local list = page and page.RecipeList
	if list then
		if craft and not cards[list] then cards[list] = Art.CreatePane(list, { 4, -4, -4, 4 }) end
		if cards[list] then
			Hide(list.Background, craft)
			Hide(list.BackgroundNineSlice, craft)
			Art.PaintPane(cards[list], craft)
		end
		local box = list.ScrollBox
		if box and craft and not lists[box] and ScrollUtil and ScrollUtil.AddInitializedFrameCallback then
			lists[box] = {}
			ScrollUtil.AddInitializedFrameCallback(box, function(_, row) PaintRecipe(row) end, lists[box])
		end
		if box and lists[box] then box:ForEachFrame(function(row) PaintRecipe(row) end) end
	end
	if page then PaintRank(page.RankBar, craft) end
	if page and page.SchematicForm then PaintForm(page.SchematicForm) end

	for _, book in ipairs({ ProfessionsBookFrame or false, ProfessionsFrame and ProfessionsFrame.BookPage or false }) do
		local content = book and book.ProfessionsContentFrame
		for _, name in ipairs(content and Art.PROFESSIONS or {}) do
			local card = content[name]
			if card and card.Background then
				if craft and not cards[card] then
					cards[card] = Art.CreatePane(card, { 8, -8, -8, 8 }, { bare = true, calm = true })
				end
				if cards[card] then Art.PaintPane(cards[card], craft) end
				PaintText(card.ProfessionName, craft, 0.35)
				PaintText(card.missingHeader, craft, 0.35)
				PaintRank(card.StatusBar, craft)
			end
		end
	end
	for row in pairs(rows) do
		if row.CollapseButton or row.SelectedOverlay then PaintRecipe(row) end
	end
end

table.insert(Art.parts, function()
	local ready = Art.active and Skin.Texture(Art.theme, "windowHeader") ~= nil
	on = ready and Art.db.character and Art.db.pages or false
	craft = ready and Art.db.professions and Art.db.crafting or false
	PaintCharacter()
	PaintCrafting()
end)
