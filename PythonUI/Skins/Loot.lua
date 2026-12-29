-- Component "loot": the art of the theme on the loot window, the need and greed windows, the results of
-- the rolls and the window of the master looter, and one short hint for each item (Modules/Upgrade.lua).
--
-- The windows stay the game's own: every item and button keeps its place, and nothing here ever rolls.
local _, ns = ...
local L, Skin, Aura = ns.L, ns.Skin, ns.Aura

local LAYOUT_KEY = "loot.layout"
local FRAME = 0.36            -- size of the hollow frame
local ROLLS = 4
local BORDER = 128 / 104      -- the button frame around its opening
local GLOW = 1.5              -- the flash reaches beyond the button frame
local LIGHT = 0.24            -- the light of the quality, beyond the icon
local FLASH = { 0.2, 1, 0.55 } -- from, to, seconds
local GOLD = { 1, 0.82, 0.25 }
local STACK = 100             -- from one roll window to the next, as in GroupLootContainer
local ROLL_W, ROLL_H = 277, 67 -- the example, as large as a roll window
local COIN = "|TInterface\\MoneyFrame\\UI-GoldIcon:0|t "

local Loot = {
	id = "loot",
	title = "Loot and Rolls",
	defaults = { enabled = true, scale = 1, art = true, upgrades = true, greed = true, smoke = true, motion = true, movable = true },
	options = {
		{ key = "art", label = "Art on loot and roll windows", type = "toggle" },
		{ key = "upgrades", label = "Point out upgrades and items on your gear list", type = "toggle",
			tooltip = "An estimate from the stats your specialization wants at your level. Restoration Shamans use the list for level 60, because there is none for leveling." },
		{ key = "greed", label = "Greed hint with the vendor price", type = "toggle",
			tooltip = "Shown on items that are no upgrade for you. The price is what a vendor pays, not the auction house." },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke and flashing", type = "toggle" },
		{ key = "movable", label = "Drag the need, greed and pass windows", type = "toggle",
			tooltip = "Hold the left mouse button on a free spot of the window and drag it. All roll windows move together, and the place is kept." },
	},
}
ns.LootSkin = Loot

local db, theme, class, key
local enabled, art = false, false
local artScale = 1
local waiting = false
local ledger = Skin.NewLedger()
local surrounds = {}                               -- window -> { aura, window, outset, hidden = regions }
local items = setmetatable({}, { __mode = "k" })   -- row or window -> its decoration

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------

local function Hide(region, hidden)
	if not region then return end
	if hidden then
		ledger:Save(region, "alpha")
		region:SetAlpha(0)
	else
		ledger:Restore(region)
	end
end

local function PaintSurround(entry)
	local window, out = entry.window, entry.outset + Aura.Overhang(FRAME, artScale)
	entry.aura:SetScale(artScale)
	entry.aura.frame:SetPoint("TOPLEFT", window, "TOPLEFT", -out, out)
	entry.aura.frame:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", out, -out)
	entry.aura:SetShown(art)
	if art then entry.aura:Paint(theme, { motion = db.motion, smoke = db.smoke, plate = true }) end
	for _, region in ipairs(entry.hidden) do Hide(region, art) end
end

-- outset: how far the frame lies outside the window.
-- below: how many levels under the window, whose own texts must stay in front
local function Surround(window, smoke, outset, below, hidden)
	local entry = surrounds[window]
	if not entry then
		local aura = Aura.New(window, { smoke = smoke, border = FRAME, plate = true, keep = true })
		entry = { aura = aura, window = window, outset = outset, hidden = {} }
		for _, region in pairs(hidden) do entry.hidden[#entry.hidden + 1] = region end
		surrounds[window] = entry
		PaintSurround(entry)
	end
	entry.aura.frame:SetFrameLevel(math.max(0, window:GetFrameLevel() - below))
	return entry
end

local function Center(texture, icon, size)
	texture:SetSize(size, size)
	texture:SetPoint("CENTER", icon, "CENTER", 0, 0)
end

-- host: owns the icon. size: of the icon. sub: sublevel behind the icon, above the ground of the row
local function Decorate(host, icon, size, sub)
	local item = items[host]
	if item then return item end
	item = {}
	items[host] = item
	item.light = host:CreateTexture(nil, "BACKGROUND", nil, sub)
	item.light:SetTexture(Aura.MEDIA .. "ButtonDepth.tga")
	item.light:SetTexCoord(0, 0.5, 0, 1)
	item.light:SetBlendMode("ADD")
	Center(item.light, icon, size * (1 + 2 * LIGHT))

	local front = CreateFrame("Frame", nil, host)
	front:EnableMouse(false)
	front:SetAllPoints(host)
	front:SetFrameLevel(host:GetFrameLevel() + 2)
	item.border = front:CreateTexture(nil, "OVERLAY", nil, 1)
	Center(item.border, icon, size * BORDER)
	item.glow = front:CreateTexture(nil, "OVERLAY", nil, 2)
	item.glow:SetBlendMode("ADD")
	Center(item.glow, icon, size * GLOW)
	item.pulse = Aura.Pulse(item.glow)
	Aura.SetPulse(item.pulse, unpack(FLASH))
	item.glow:Hide()
	return item
end

local function PaintItem(item, quality)
	local path = art and Skin.Texture(theme, "buttonBorder")
	item.border:SetTexture(path)
	item.border:SetShown(path and true or false)
	local color = art and type(quality) == "number" and quality > 1 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	item.light:SetShown(color and true or false)
	if color then item.light:SetVertexColor(color.r, color.g, color.b, 0.9) end
end

-- A light behind the button that fits best
local function ButtonLight(host, item, name, button)
	if not item[name] then
		local light = host:CreateTexture(nil, "BACKGROUND", nil, 4)
		light:SetTexture(Aura.MEDIA .. "Halo.tga")
		light:SetBlendMode("ADD")
		Center(light, button, 62)
		item[name], item[name .. "Pulse"] = light, Aura.Pulse(light)
		Aura.SetPulse(item[name .. "Pulse"], unpack(FLASH))
	end
	return item[name]
end

local function Light(texture, pulse, color, flash)
	texture:SetShown(color ~= nil)
	if color then texture:SetVertexColor(color[1], color[2], color[3]) end
	local moving = color ~= nil and flash and db.motion
	Aura.Play(pulse, moving)
	if not moving then texture:SetAlpha(flash and 1 or 0.6) end
end

---------------------------------------------------------------------------
-- Hints
---------------------------------------------------------------------------

local function Judge(link)
	if not (enabled and (db.upgrades or db.greed) and link) then return end
	local verdict, wait = ns:JudgeLoot(link, class, key, UnitLevel("player"))
	waiting = waiting or wait or false
	if not verdict then return end
	if verdict.kind == "sell" then return db.greed and verdict or nil end
	return db.upgrades and verdict or nil
end

-- text, color, whether it flashes. greed: the player can roll greed on it
local function Words(verdict, count, greed)
	if not verdict then return end
	local kind = verdict.kind
	if kind == "sell" then
		return COIN .. (greed and L.lootGreed or L.lootSell):format(ns:Money(verdict.price * count)), GOLD, false
	end
	local color = { Skin.Color(theme, "glow") }
	if kind == "upgrade" then return L.lootUpgrade, color, true end
	return kind == "later" and L.lootLater:format(verdict.level) or L.lootList, color, false
end

local function Tell(item, text, color, flash)
	item.hint:SetText(text or "")
	if color then item.hint:SetTextColor(color[1], color[2], color[3]) end
	local path = Skin.Texture(theme, "buttonGlow")
	local lit = color ~= nil and color ~= GOLD and path ~= nil
	if lit then item.glow:SetTexture(path) end
	Light(item.glow, item.pulse, lit and { 1, 1, 1 } or nil, flash)
end

local function Count(value)
	return ns:Readable(value) and type(value) == "number" and value > 0 and value or 1
end

---------------------------------------------------------------------------
-- The windows
---------------------------------------------------------------------------

-- The card behind an item gets darker, and the square lines in the color of the quality go.
local function PaintCard(button, ground, line)
	Hide(button.IconBorder, art)
	Hide(line, art)
	Hide(ground, art)
	if art and ground then ground:SetAlpha(0.5) end
end

-- The loot window. Coins have a row without a quality.
local function PaintLoot(row)
	if not (row.Item and row.GetSlotIndex and row.GetQuality) then return end
	local isItem = row.QualityText ~= nil
	local item = Decorate(row, row.Item, 37, 2)
	PaintItem(item, isItem and row:GetQuality() or nil)
	PaintCard(row.Item, row.NameFrame, row.BorderFrame)
	if not isItem then return end
	if not item.hint then
		item.hint = row:CreateFontString(nil, "OVERLAY", "GameFontWhiteTiny2")
		item.hint:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -2)
	end
	local slot = row:GetSlotIndex()
	local _, _, count = GetLootSlotInfo(slot)
	local text, color, flash = Words(Judge(GetLootSlotLink(slot)), Count(count), false)
	Tell(item, text, color, flash)
	-- It takes the place of the word for the quality, which the colors show anyway.
	Hide(row.QualityText, text ~= nil)
end

-- One need and greed window, also as a row of the controller's list
local function PaintRoll(window)
	if not (window.IconFrame and window.rollID and window.Name) then return end
	local hidden = { window.Background, window.Border, window.IconFrame.Border }
	if not window.rollListFrame then PaintSurround(Surround(window, 0.42, 4, 2, hidden)) end
	local _, _, count, quality, _, canNeed, canGreed, _, _, _, _, _, canTransmog = GetLootRollItemInfo(window.rollID)
	local item = Decorate(window, window.IconFrame, 34, 3)
	PaintItem(item, ns:Readable(quality) and quality or nil)
	if window.rollListFrame then
		-- The list of the controller has little room between its rows: only a dark card.
		if not item.card then
			item.card = window:CreateTexture(nil, "BACKGROUND", nil, 0)
			item.card:SetColorTexture(0, 0, 0, 0.35)
			item.card:SetAllPoints(window)
		end
		item.card:SetShown(art)
		for _, region in pairs(hidden) do Hide(region, art) end
	end
	if not item.hint then
		item.hint = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		item.hint:SetPoint("TOPLEFT", window, "TOPLEFT", 60, -44)
		item.hint:SetSize(140, 12)
		item.hint:SetJustifyH("LEFT")
		item.hint:SetWordWrap(false)
	end
	local need = ns:Readable(canNeed) and canNeed and true or false
	local greed = ns:Readable(canGreed) and ns:Readable(canTransmog) and canGreed and not canTransmog and true or false
	local verdict = Judge(GetLootRollItemLink(window.rollID))
	local text, color, flash = Words(verdict, Count(count), greed)
	Tell(item, text, color, flash)
	local buttons = window.LootButtonContainer
	if not buttons then return end
	local kind = verdict and verdict.kind
	Light(ButtonLight(window, item, "need", buttons.NeedButton), item.needPulse, kind == "upgrade" and need and color or nil, true)
	Light(ButtonLight(window, item, "greed", buttons.GreedButton), item.greedPulse, kind == "sell" and greed and color or nil, false)
end

-- Who won what
local function PaintResult(row)
	local drop = row.dropInfo
	if not (row.Item and type(drop) == "table") then return end
	local link = drop.itemHyperlink
	local quality
	if ns:Readable(link) and link and C_Item and C_Item.GetItemInfo then quality = select(3, C_Item.GetItemInfo(link)) end
	PaintItem(Decorate(row, row.Item, 48, 2), ns:Readable(quality) and quality or nil)
	local back = row.BackgroundArtFrame
	if back then PaintCard(row.Item, back.NameFrame, back.BorderFrame) end
end

local function PaintMaster()
	local row = MasterLooterFrame and MasterLooterFrame.Item
	if not (row and row.Icon) then return end
	Hide(row.IconBorder, art)
	local quality = LootFrame and LootFrame.selectedQuality
	PaintItem(Decorate(row, row.Icon, 28, -1), ns:Readable(quality) and quality or nil)
end

local function EachRow(window, paint)
	if window and window.ScrollBox and window.ScrollBox.ForEachFrame and window:IsShown() then
		window.ScrollBox:ForEachFrame(paint)
	end
end

local function EachRoll(paint)
	for i = 1, ROLLS do
		local window = _G["GroupLootFrame" .. i]
		if window and window:IsShown() then paint(window) end
	end
	EachRow(GamepadGroupLootRollFrame, paint)
end

local function Refresh()
	if not db or not theme then return end
	waiting = false
	EachRow(LootFrame, PaintLoot)
	EachRow(GroupLootHistoryFrame, PaintResult)
	EachRoll(PaintRoll)
	if MasterLooterFrame and MasterLooterFrame:IsShown() then PaintMaster() end
end
local Soon = Skin.Debounce(Refresh)

---------------------------------------------------------------------------
-- Place of the need, greed and pass windows
---------------------------------------------------------------------------

-- The game stacks them in GroupLootContainer and moves that container itself. It stays where it is: the windows
-- hang on a frame of ours instead, once the player has dragged them. db.position: middle of the first window,
-- as parts of the screen.
local anchor, example
local dragged = false

local function Placed()
	local p = enabled and db.position
	local function part(v) return type(v) == "number" and v >= 0 and v <= 1 end
	return type(p) == "table" and part(p.x) and part(p.y) and p or nil
end

-- The stack grows towards the middle of the screen.
local function Direction(y)
	return y > 0.5 and -1 or 1
end

local function PutAnchor(x, y)
	anchor:ClearAllPoints()
	anchor:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
end

local function EachPlaced(fn)
	local container = GroupLootContainer
	for i, window in pairs(container and container.rollFrames or {}) do fn(window, i, container) end
end

local wasPlaced = false
local function Arrange()
	local place = Placed()
	if anchor and place and not dragged then
		PutAnchor(place.x * UIParent:GetWidth(), place.y * UIParent:GetHeight())
	end
	if not (anchor and (place or dragged or wasPlaced)) then return end
	local hang = place or dragged
	EachPlaced(function(window, i, container)
		window:ClearAllPoints()
		if hang then
			window:SetPoint("CENTER", anchor, "CENTER", 0, STACK * (i - 1) * (anchor.way or 1))
		else
			window:SetPoint("CENTER", container, "BOTTOM", 0, (container.reservedSize or STACK) * (i - 0.5))
		end
		if example then example:Hide() end
	end)
	wasPlaced = hang and true or false
end

local function FinishDrag()
	if not dragged then return end
	dragged = false
	anchor:StopMovingOrSizing()
	local x, y = anchor:GetCenter()
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	if x and width > 0 and height > 0 then
		db.position = { x = Skin.Clamp(x / width, 0, 1), y = Skin.Clamp(y / height, 0, 1) }
		anchor.way = Direction(db.position.y)
	end
	Arrange()
end

-- window: a roll window, nil: the example
local function StartDrag(window)
	if dragged or not db.movable then return end
	if window then
		local index
		EachPlaced(function(other, i) if other == window then index = i end end)
		local x, y = window:GetCenter()
		if not (index and x) then return end
		if not Placed() then anchor.way = 1 end -- as the game stacks them
		PutAnchor(x, y - STACK * (index - 1) * (anchor.way or 1))
	end
	dragged = true
	Arrange()
	anchor:StartMoving()
end

-- Below the buttons and the icon of the window, which keep their clicks and tooltips.
local function Handle(window, level)
	local handle = CreateFrame("Frame", nil, window)
	handle:SetAllPoints(window)
	handle:SetFrameLevel(level)
	handle:RegisterForDrag("LeftButton")
	return handle
end

local handles = {}
local function LayoutRolls()
	if enabled and not anchor then
		anchor = CreateFrame("Frame", nil, UIParent)
		anchor:SetSize(ROLL_W, ROLL_H)
		anchor:SetMovable(true)
		anchor:SetClampedToScreen(true)
		anchor:EnableMouse(false)
		for i = 1, ROLLS do
			local window = _G["GroupLootFrame" .. i]
			if window then
				local handle = Handle(window, window:GetFrameLevel())
				handle:SetScript("OnDragStart", function() StartDrag(window) end)
				handle:SetScript("OnDragStop", FinishDrag)
				handle:SetScript("OnHide", FinishDrag) -- the roll is over
				handles[#handles + 1] = handle
			end
		end
		if type(GroupLootContainer_Update) == "function" then hooksecurefunc("GroupLootContainer_Update", Arrange) end
	end
	if not anchor then return end
	for _, handle in ipairs(handles) do handle:EnableMouse(enabled and db.movable) end
	local place = Placed()
	if place then anchor.way = Direction(place.y) end
	if example and not enabled then example:Hide() end
	Arrange()
end

-- A window to drag while nothing is being rolled for
local function ShowExample()
	if not (enabled and anchor) then return end
	if not example then
		example = CreateFrame("Frame", nil, anchor)
		example:SetAllPoints(anchor)
		example:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings
		example.ground = example:CreateTexture(nil, "BACKGROUND")
		example.ground:SetAllPoints(example)
		example.ground:SetColorTexture(0.04, 0.04, 0.05, 0.92)
		example.text = example:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		example.text:SetPoint("TOP", example, "TOP", 0, -8)
		example.text:SetText("Need, greed and pass windows\nDrag me to a new place")
		example.handle = Handle(example, example:GetFrameLevel())
		example.handle:EnableMouse(true)
		example.handle:SetScript("OnDragStart", function() StartDrag() end)
		example.handle:SetScript("OnDragStop", FinishDrag)
		example.handle:SetScript("OnHide", FinishDrag)
		example.done = CreateFrame("Button", nil, example, "UIPanelButtonTemplate")
		example.done:SetFrameLevel(example:GetFrameLevel() + 3)
		example.done:SetSize(90, 20)
		example.done:SetPoint("BOTTOM", example, "BOTTOM", 0, 6)
		example.done:SetText("Done")
		example.done:SetScript("OnClick", function() example:Hide() end)
	end
	if art then PaintSurround(Surround(example, 0.42, 2, 0, {})) end
	if not Placed() then PutAnchor(UIParent:GetWidth() / 2, UIParent:GetHeight() * 0.3) end
	example:Show()
end

local function ResetPlace()
	db.position = nil
	if example then example:Hide() end
	Arrange()
end

Loot.actions = {
	{ title = "Need, greed and pass windows", label = "Move", run = ShowExample },
	{ title = "Need, greed and pass windows", label = ns.L.reset, run = ResetPlace },
}

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local function SurroundPanels()
	for window, smoke in pairs({
		[LootFrame or 1] = 0.5, [GroupLootHistoryFrame or 2] = 0.6,
		[GamepadGroupLootRollFrame or 3] = 0.6, [MasterLooterFrame or 4] = 0.5,
	}) do
		if type(window) == "table" then
			Surround(window, smoke, 2, 0, { window.NineSlice, window.Bg, window.TopTileStreaks })
		end
	end
end

local hooked = false
local function InstallHooks()
	if hooked then return end
	hooked = true
	for _, window in pairs({ LootFrame or false, GroupLootHistoryFrame or false }) do
		if window and window.ScrollBox and window.ScrollBox.Update then hooksecurefunc(window.ScrollBox, "Update", Soon) end
	end
	-- Runs whenever the game fills a need and greed window or a row of the controller's list.
	if type(GroupLootFrame_SetupItemDisplay) == "function" then
		hooksecurefunc("GroupLootFrame_SetupItemDisplay", function(window)
			if enabled and theme then PaintRoll(window) end
		end)
	end
	if type(MasterLooterFrame_Show) == "function" then
		hooksecurefunc("MasterLooterFrame_Show", function()
			if enabled and theme then PaintMaster() end
		end)
	end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "LOOT_OPENED", "LOOT_SLOT_CHANGED", "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP" }) do
		pcall(events.RegisterEvent, events, event)
	end
	events:SetScript("OnEvent", function(_, event)
		if enabled and (event ~= "GET_ITEM_INFO_RECEIVED" or waiting) then Soon() end
	end)
end

-- Rows that are out of sight now come back with the next Refresh. Without us they have to look like before.
local function Clear()
	for _, item in pairs(items) do
		item.light:Hide()
		item.border:Hide()
		for name in pairs({ glow = true, need = true, greed = true, card = true }) do
			if item[name] then item[name]:Hide() end
		end
		if item.hint then item.hint:SetText("") end
	end
	ledger:RestoreAll()
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	art = enabled and db.art and Skin.Texture(theme, "frameBorder") ~= nil
	if enabled and theme then InstallHooks() end
	Clear()
	if art then SurroundPanels() end
	for _, entry in pairs(surrounds) do PaintSurround(entry) end
	LayoutRolls()
	if enabled then Refresh() end
end

function Loot:OnInitialize(savedOptions)
	db = savedOptions
end

function Loot:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Loot:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Loot:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Loot)
