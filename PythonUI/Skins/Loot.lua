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
local RING, RINGS = 48, "Interface\\AddOns\\PythonUI\\Media\\Resources\\" -- around the picture of a button (tools/art/resources.py)
local SWELL, PALE = { 0.05, 0.6, 0.7 }, 0.2 -- of the light around a roll button: from, to, seconds; how much white is in it
local GOLD = { 1, 0.82, 0.25 }
local STACK = 100             -- from one roll window to the next, as in GroupLootContainer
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
		{ key = "movable", label = "Drag roll windows, the loot window and pop-ups", type = "toggle",
			tooltip = "Hold the left mouse button and drag: need, greed and pass windows by a free spot, the loot window by its title, messages about won items and achievements anywhere. The place is kept. A loot window that opens at the mouse stays there." },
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
	item.front = front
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

-- Rings of light around the button that fits best, in the outline of its dice or its coin: one shines all the
-- time, a paler one on top of it swells and fades.
local function ButtonLight(item, name, file, button)
	local light = item[name]
	if not light then
		light = {}
		for i = 1, 2 do
			local ring = item.front:CreateTexture(nil, "ARTWORK", nil, i)
			ring:SetTexture(RINGS .. file)
			ring:SetBlendMode("ADD")
			Center(ring, button, RING)
			light[i] = ring
		end
		light.pulse = Aura.Pulse(light[2])
		Aura.SetPulse(light.pulse, unpack(SWELL))
		item[name] = light
	end
	return light
end

-- color: nil for no light
local function Shine(light, color)
	for i, ring in ipairs(light) do
		ring:SetShown(color ~= nil)
		if color then
			local white = i == 2 and PALE or 0
			ring:SetVertexColor(color[1] + (1 - color[1]) * white, color[2] + (1 - color[2]) * white, color[3] + (1 - color[3]) * white)
		end
	end
	local moving = color ~= nil and db.motion
	Aura.Play(light.pulse, moving)
	if not moving then light[2]:SetAlpha(0.35) end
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
	Shine(ButtonLight(item, "need", "RollNeed.tga", buttons.NeedButton), kind == "upgrade" and need and color or nil)
	Shine(ButtonLight(item, "greed", "RollGreed.tga", buttons.GreedButton), kind == "sell" and greed and color or nil)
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
-- Places of the windows (Movers.lua)
---------------------------------------------------------------------------

local function PaintExample(example)
	if art then PaintSurround(Surround(example, 0.42, 2, 0, {})) end
end

local function ScaleOf(frame)
	return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

-- The need, greed and pass windows. The game stacks them in GroupLootContainer and moves that container itself.
-- It stays where it is. db.position: middle of the first window
local function EachRoll(fn)
	local container = GroupLootContainer
	for i, window in pairs(container and container.rollFrames or {}) do fn(window, i, container) end
end

local rolls = Skin.NewMover({ key = "position", title = "Need, greed and pass windows", width = 277, height = 67,
	x = 0.5, y = 0.3, paint = PaintExample,
	arrange = function(anchor, way)
		local any = false
		EachRoll(function(window, i, container)
			any = true
			window:ClearAllPoints()
			if anchor then
				window:SetPoint("CENTER", anchor, "CENTER", 0, STACK * (i - 1) * way)
			else
				window:SetPoint("CENTER", container, "BOTTOM", 0, (container.reservedSize or STACK) * (i - 0.5))
			end
		end)
		return any
	end })

local function DragRoll(window)
	local index
	EachRoll(function(other, i) if other == window then index = i end end)
	local x, y = window:GetCenter()
	if index and x then rolls:Start(x, y - STACK * (index - 1) * rolls:Way()) end
end

-- The loot window. The game places it whenever it opens, and moves it for other windows. It stays with the mouse
-- if the player has chosen that, with a controller and in the Edit Mode.
local placing = false
local function OwnPlace(window)
	if not window or GetCVarBool and GetCVarBool("lootUnderMouse") then return false end
	if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then return false end
	if EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive() then return false end
	return not (InCombatLockdown() and window:IsProtected())
end

local lootPlace = Skin.NewMover({ key = "lootPosition", title = "Loot window", width = 220, height = 290,
	x = 0.2, y = 0.5, paint = PaintExample,
	arrange = function(anchor)
		local window = LootFrame
		if not OwnPlace(window) then return false end
		if anchor then -- without: the game places it when it opens next
			placing = true
			-- The plain functions: the others tell the Edit Mode about a change of its own layout.
			local clear, set = window.ClearAllPointsBase or window.ClearAllPoints, window.SetPointBase or window.SetPoint
			clear(window)
			set(window, "TOPLEFT", anchor, "TOPLEFT", 0, 0)
			placing = false
		end
		return window:IsShown()
	end })

local function DragLoot()
	local window = LootFrame
	local x, y = window:GetLeft(), window:GetTop()
	if not (x and OwnPlace(window)) then return end
	local scale = ScaleOf(window)
	lootPlace:Start(x * scale + lootPlace.width / 2, y * scale - lootPlace.height / 2)
end

-- The messages about won items, money and achievements: one stack, in the order of the game
local GAP = 10
local function EachAlert(fn)
	for _, system in ipairs(AlertFrame and AlertFrame.alertFrameSubSystems or {}) do
		local pool = system.alertFramePool
		if pool then
			for alert in pool:EnumerateActive() do fn(alert) end
		end
	end
end

local alerts = Skin.NewMover({ key = "alertPosition", title = "Loot and achievement messages", width = 276, height = 88,
	x = 0.5, y = 0.25, paint = PaintExample,
	arrange = function(anchor, way)
		local before, any = anchor or AlertFrame, false
		local side, other = "BOTTOM", "TOP"
		if way < 0 and anchor then side, other = other, side end
		EachAlert(function(alert)
			alert:ClearAllPoints()
			if before == anchor then
				alert:SetPoint(side, anchor, side, 0, 0)
			else
				alert:SetPoint(side, before, other, 0, side == "TOP" and -GAP or GAP)
			end
			before, any = alert, true
		end)
		return any
	end })

local function DragAlert()
	local first
	EachAlert(function(alert) first = first or alert end)
	local x, y
	if first then x, y = first:GetCenter() end
	if not x then return end
	-- The first message lies at the lower end of the anchor, or at the upper one.
	local scale, way = ScaleOf(first), alerts:Way()
	local _, height = first:GetSize()
	alerts:Start(x * scale, (y - way * height / 2) * scale + way * alerts.height / 2)
end

local grabbed = setmetatable({}, { __mode = "k" })
local function OnAlerts()
	if not enabled then return end
	EachAlert(function(alert)
		if grabbed[alert] then return end
		grabbed[alert] = true
		alert:RegisterForDrag("LeftButton") -- a click still does what it did
		alert:HookScript("OnDragStart", DragAlert)
		alert:HookScript("OnDragStop", function() alerts:Finish() end)
		alert:HookScript("OnHide", function() alerts:Finish() end)
	end)
	alerts:Arrange()
end

local handles
local function LayoutPlaces()
	if enabled and not handles then
		handles = {}
		-- Below the buttons and the icon of a window, which keep their clicks and tooltips.
		for i = 1, ROLLS do
			local window = _G["GroupLootFrame" .. i]
			if window then
				local handle = rolls:Handle(window, window:GetFrameLevel())
				handle:SetScript("OnDragStart", function() DragRoll(window) end)
				handles[#handles + 1] = handle
			end
		end
		if type(GroupLootContainer_Update) == "function" then
			hooksecurefunc("GroupLootContainer_Update", function() rolls:Arrange() end)
		end
		if LootFrame and LootFrame.SetPoint then
			local title = LootFrame.TitleContainer or LootFrame
			local handle = lootPlace:Handle(LootFrame, title:GetFrameLevel() + 1)
			handle:ClearAllPoints()
			handle:SetPoint("TOPLEFT", LootFrame, "TOPLEFT", 4, 0)
			handle:SetPoint("BOTTOMRIGHT", LootFrame, "TOPRIGHT", -26, -22) -- left of the close button
			handle:SetScript("OnDragStart", DragLoot)
			handles[#handles + 1] = handle
			hooksecurefunc(LootFrame, "SetPoint", function()
				if not placing then lootPlace:Arrange() end
			end)
		end
		if AlertFrame and AlertFrame.UpdateAnchors then hooksecurefunc(AlertFrame, "UpdateAnchors", OnAlerts) end
	end
	for _, handle in ipairs(handles or {}) do handle:EnableMouse(enabled and db.movable) end
	for _, mover in ipairs({ rolls, lootPlace, alerts }) do mover:Update(db, enabled) end
end

Loot.actions = {}
for _, mover in ipairs({ rolls, lootPlace, alerts }) do mover:Actions(Loot.actions) end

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
	events:SetScript("OnEvent", function(_, event, _, success)
		-- An item that cannot be loaded would be asked for again and again.
		if enabled and (event ~= "GET_ITEM_INFO_RECEIVED" or waiting and success ~= false) then Soon() end
	end)
end

-- Rows that are out of sight now come back with the next Refresh. Without us they have to look like before.
local function Clear()
	for _, item in pairs(items) do
		item.light:Hide()
		item.border:Hide()
		for name in pairs({ glow = true, card = true }) do
			if item[name] then item[name]:Hide() end
		end
		if item.need then Shine(item.need, nil) end
		if item.greed then Shine(item.greed, nil) end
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
	LayoutPlaces()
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
