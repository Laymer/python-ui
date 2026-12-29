-- Component "frames": art around the bag bar, micro menu, chat windows and experience bars.
local _, ns = ...
local Skin, Aura, BarWrap = ns.Skin, ns.Aura, ns.BarWrap

local LAYOUT_KEY = "frames.layout"
local CHAT_CHECK = 1 -- seconds between looks for new chat windows
local SHAPE_CHECK = 0.25 -- seconds between looks at tabs and buttons that come, go or move

local BAGS = {
	"MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
	"CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton",
}
local MICRO = {
	"CharacterMicroButton", "ProfessionMicroButton", "SpellbookMicroButton", "TalentMicroButton",
	"LegacyMicroButton", "QuestLogMicroButton", "HousingMicroButton", "GuildMicroButton",
	"LFDMicroButton", "CollectionsMicroButton", "EJMicroButton", "HelpMicroButton",
	"StoreMicroButton", "MainMenuMicroButton",
}

local STATUS_BARS = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }

local Frames = {
	id = "frames",
	title = "Bags, Menu, Chat and Experience",
	defaults = { enabled = true, scale = 1, bags = true, micro = true, chat = true, experience = true, depth = true, smoke = true, motion = true },
	options = {
		{ key = "bags", label = "Art around the bags", type = "toggle" },
		{ key = "micro", label = "Art around the micro menu", type = "toggle" },
		{ key = "chat", label = "Art around chat windows, tabs and buttons", type = "toggle" },
		{ key = "experience", label = "Art around experience and reputation bars", type = "toggle" },
		{ key = "depth", label = "Soft shadow under the bag buttons", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local ledger = Skin.NewLedger()
local auras = {}   -- target frame -> { aura, group }
local borders = {} -- button -> { holder, texture, group }

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------

local function Wanted(group)
	return active and db[group] and true or false
end

-- The rim of the hollow frame then starts right outside the chat box.
local CHAT_BORDER, CHAT_OUTSET = 0.4, 2.5
local CHAT_SMOKE = 0.6 -- faint, and only around the box: messages and the names on the tabs stay easy to read
local BAR_EDGE, BAR_OUTSET = 0.36, 1

-- Thicker art lies further out, so that it covers no more of what is inside.
local function Growth(group)
	if group == "chat" then return Aura.Overhang(CHAT_BORDER, artScale) end
	return group == "experience" and BarWrap.RIM * BAR_EDGE * (artScale - 1) or 0
end

local function Place(entry)
	local frame, more = entry.aura.frame, Growth(entry.group)
	local left, top, right, bottom = unpack(entry.outset)
	entry.aura:SetScale(artScale)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", entry.box, "TOPLEFT", -left - more, top + more)
	frame:SetPoint("BOTTOMRIGHT", entry.box, "BOTTOMRIGHT", right + more, -bottom - more)
	entry.key = nil -- the shape around tabs and buttons is drawn again
end

-- target: the frame to surround. parent: hides the art together with it.
local function Surround(target, group, parent, outset, style)
	local entry = auras[target]
	if not entry then
		local aura = Aura.New(parent, style)
		-- Behind everything else on the screen, so no text or button is ever covered.
		Skin.ToGround(aura.frame)
		entry = { aura = aura, group = group, box = target, outset = outset }
		auras[target] = entry
		Place(entry)
	end
	return entry
end

local function AddBorder(button, group, inset)
	if not button or borders[button] then return end
	local width, height = button:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) then return end
	-- The button frame is a 128 px picture. Its corners keep their shape on narrow buttons.
	local scale = (group == "micro" and 30 or 45) / 128
	local holder = CreateFrame("Frame", nil, button)
	holder:EnableMouse(false)
	holder:SetScale(scale)
	holder:SetPoint("TOPLEFT", button, "TOPLEFT", inset[1] / scale, -inset[2] / scale)
	holder:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset[1] / scale, inset[2] / scale)
	local texture = holder:CreateTexture(nil, "OVERLAY", nil, 6)
	texture:SetAllPoints(holder)
	borders[button] = { holder = holder, texture = texture, group = group }
	if group == "bags" then
		local depth = ns.Depth.New(button)
		depth:Around(button, width * ns.Depth.REACH)
		borders[button].depth = depth
	end
end

local function HideArt(region, hidden)
	if not region then return end
	if hidden then
		ledger:Save(region, "alpha")
		region:SetAlpha(0)
	else
		ledger:Restore(region)
	end
end

local function HideDividers()
	if not BagsBar then return end
	for _, key in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
		local pool = BagsBar[key]
		if pool then
			for divider in pool:EnumerateActive() do HideArt(divider, Wanted("bags")) end
		end
	end
end

---------------------------------------------------------------------------
-- Chat: Blizzard's windows and those of Chattynator
---------------------------------------------------------------------------

local function PaintAura(entry)
	entry.aura:Paint(theme, { motion = db.motion, smoke = db.smoke, plate = true })
end

-- What is painted on the screen. The window itself also holds tabs, buttons and the edit box.
local function ChatBox(window)
	return window.background or window.backdrop or window.visuals and window.visuals.backgroundTex
		or window.ScrollingMessagesWrapper or window.Background or window
end

-- Tabs and buttons around the box. Each gets a slim frame that runs into the border.
local CHAT_BUTTONS = {
	"ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton",
	"ChatFrameMenuButton", "QuickJoinToastButton", "FriendsMicroButton", "TextToSpeechButton",
}
-- What is painted of Blizzard's tabs and buttons is smaller than the frames, measured on the screen.
local TAB_HEIGHT, TAB_SIDE = 19, 4
local BUTTON_ART, SOCIAL_ART = { 23, 22 }, { 23, 30 }
local SOCIAL = { QuickJoinToastButton = true, FriendsMicroButton = true }
local BUTTON_REACH = 12   -- a button further away does not belong to the window
local BUTTON_ABOVE = 60   -- the friends button hangs this far above the box

-- art: the painted size, in the middle of the region
local function AddRect(list, region, art)
	if not (region and region.IsVisible and region:IsVisible()) then return end
	local rect = BarWrap.ScreenRect(region)
	if not rect then return end
	if art then
		local s = region:GetEffectiveScale()
		for axis = 1, 2 do
			local spare = (rect[axis + 2] - rect[axis] - art[axis] * s) / 2
			if spare > 0 then rect[axis], rect[axis + 2] = rect[axis] + spare, rect[axis + 2] - spare end
		end
	end
	list[#list + 1] = rect
end

-- Blizzard's tabs are painted at the bottom of their frame.
local function AddTab(list, tab)
	local count = #list
	AddRect(list, tab)
	local rect = list[count + 1]
	if rect then
		local s = tab:GetEffectiveScale()
		rect[1], rect[3] = rect[1] + TAB_SIDE * s, rect[3] - TAB_SIDE * s
		rect[4] = math.min(rect[4], rect[2] + TAB_HEIGHT * s)
	end
end

-- Chattynator can show tabs and buttons only under the mouse. The border does not jump with them.
local function Lasting(bar)
	return not (bar.GetScript and bar:GetScript("OnEnter"))
end

local function ChatParts(window)
	local tabs, buttons = {}, {}
	if window.TabsBar then
		if Lasting(window.TabsBar) then
			for _, tab in ipairs(window.TabsBar.Tabs or {}) do AddRect(tabs, tab) end
		end
		local bar = window.ButtonsBar
		if bar and Lasting(bar) then
			for _, button in ipairs(bar.buttons or {}) do AddRect(buttons, button) end
		end
		return tabs, buttons
	end
	local dock = GENERAL_CHAT_DOCK
	if window.isDocked and dock then
		for _, docked in ipairs(dock.DOCKED_CHAT_FRAMES or {}) do AddTab(tabs, _G[docked:GetName() .. "Tab"]) end
		for _, name in ipairs(CHAT_BUTTONS) do
			AddRect(buttons, _G[name], SOCIAL[name] and SOCIAL_ART or BUTTON_ART)
		end
	else
		AddTab(tabs, window.GetName and _G[(window:GetName() or "") .. "Tab"])
		AddRect(buttons, window.buttonFrame and window.buttonFrame.minimizeButton, BUTTON_ART)
	end
	return tabs, buttons
end

-- Everything in units from the upper left corner of the box.
local function ChatOutline(window, box, scale)
	local tabs, buttons = ChatParts(window)
	local reach, above = BUTTON_REACH * scale, BUTTON_ABOVE * scale
	local function Near(rects)
		local list = {}
		for _, rect in ipairs(rects) do
			if rect[1] < box[3] + reach and rect[3] > box[1] - reach and rect[4] > box[2] and rect[2] < box[4] + above then
				list[#list + 1] = {
					(rect[1] - box[1]) / scale, (rect[2] - box[4]) / scale,
					(rect[3] - box[1]) / scale, (rect[4] - box[4]) / scale,
				}
			end
		end
		return list
	end
	tabs, buttons = Near(tabs), Near(buttons)
	if #tabs == 0 and #buttons == 0 then return end
	-- Chattynator keeps the buttons in the box, beside the text.
	local messages = window.TabsBar and window.ScrollingMessages
	local text = messages and messages.GetRect and BarWrap.ScreenRect(messages) or box
	return {
		tabs = tabs, buttons = buttons, outset = CHAT_OUTSET + Growth("chat"),
		text = { (text[1] - box[1]) / scale, (text[3] - box[1]) / scale },
	}
end

-- The same number for the same picture, to a tenth of a unit.
local function ShapeKey(outline)
	local key = {}
	local function Put(list)
		for _, value in ipairs(list) do key[#key + 1] = ("%.1f"):format(value) end
	end
	for _, rect in ipairs(outline.tabs) do Put(rect) end
	key[#key + 1] = "|"
	for _, rect in ipairs(outline.buttons) do Put(rect) end
	Put(outline.text)
	return table.concat(key, " ")
end

local function UpdateShape(entry)
	local scale = entry.aura.frame:GetEffectiveScale()
	local box = BarWrap.ScreenRect(entry.box)
	if Skin.IsSecret(scale) or not box then return end -- keeps the last shape
	local outline = ChatOutline(entry.window, box, scale)
	local key = outline and ShapeKey(outline) or ""
	if key == entry.key then return end
	entry.key = key
	entry.aura:SetOutline(outline)
end

local function UpdateShapes()
	for _, entry in pairs(auras) do
		if entry.window and entry.aura.frame:IsVisible() then UpdateShape(entry) end
	end
end

local function AddChat(window)
	local entry, box = auras[window], ChatBox(window)
	if entry and entry.box == box and entry.window then return end
	if not entry then
		entry = Surround(window, "chat", window, { CHAT_OUTSET, CHAT_OUTSET, CHAT_OUTSET, CHAT_OUTSET }, { smoke = 0.5, border = CHAT_BORDER, clear = CHAT_SMOKE })
	end
	entry.box = box -- another skin of the chat addon may bring another box
	Place(entry)
	entry.aura:RaiseBorder(window:GetFrameStrata(), window:GetFrameLevel() + 10)
	PaintAura(entry)
	entry.aura:SetShown(Wanted("chat"))
	entry.window = window
	UpdateShape(entry)
end

local function FindChat()
	local host = ChattynatorHyperlinkHandler
	if host then
		for _, child in ipairs({ host:GetChildren() }) do
			if child.ScrollingMessages and child.TabsBar then AddChat(child) end
		end
		return
	end
	-- The game's own list also has the windows that open for a whisper.
	for _, name in ipairs(CHAT_FRAMES or {}) do
		local window = _G[name]
		-- Docked windows take turns, so only the visible one shows its art.
		if window and window:IsShown() then AddChat(window) end
	end
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

-- Blizzard's container is larger than the bar in it, and not evenly on all sides.
local function StatusBarBox(container)
	local _, bar = next(container.bars or {})
	return bar or container -- all bars of a container share one place
end

local BAR_LEVEL = 100 -- its edging shows on top of the art of action bars around it

local function Create()
	if BagsBar and db.bags then
		Surround(BagsBar, "bags", BagsBar, { 3, 3, 3, 3 }, { smoke = 0.55, plate = true })
		for _, name in ipairs(BAGS) do AddBorder(_G[name], "bags", { 0, 0 }) end
	end
	if MicroMenu and MicroMenuContainer and db.micro then
		-- The menu lays out its children, its container does not.
		Surround(MicroMenu, "micro", MicroMenuContainer, { 3, 2, 3, 2 }, { smoke = 0.55, plate = true })
		for _, name in ipairs(MICRO) do AddBorder(_G[name], "micro", { 2, 2 }) end
	end
	if db.experience then
		for _, name in ipairs(STATUS_BARS) do
			local bar = _G[name]
			if bar then
				local o = BAR_OUTSET
				local entry = Surround(StatusBarBox(bar), "experience", bar, { o, o, o, o }, { smoke = 0.42, edge = BAR_EDGE })
				entry.aura.frame:SetFrameLevel(BAR_LEVEL)
			end
		end
	end
	for _, target in ipairs({ MicroMenu or false, BagsBar or false }) do
		local entry = target and auras[target]
		if entry and not entry.update then
			entry.update = function() entry.aura:SetShown(Wanted(entry.group) and not BarWrap.Embraces(target)) end
			for _, event in ipairs({ "OnSizeChanged", "OnShow", "OnHide" }) do
				target:HookScript(event, BarWrap.NeighborChanged)
			end
		end
	end
	if db.chat then FindChat() end
end

-- In a vehicle the menu moves somewhere else.
local function MenuAway()
	return MicroMenu ~= nil and MicroMenu:GetParent() ~= MicroMenuContainer
end

-- The art of the main bar runs around menu and bags that lie beside it: no second frame then.
local function UpdateNeighbors()
	for _, target in ipairs({ MicroMenu or false, BagsBar or false }) do
		local entry = target and auras[target]
		if entry then
			local away = target == MicroMenu and MenuAway()
			local wanted = Wanted(entry.group) and not away
			entry.aura:SetShown(wanted and not BarWrap.Embraces(target))
			BarWrap.SetNeighbor(target, wanted, entry.update)
		end
	end
end

-- Textures and visibility of our own frames only: allowed in combat.
local function Paint()
	for target, entry in pairs(auras) do
		PaintAura(entry)
		if not entry.update then entry.aura:SetShown(Wanted(entry.group)) end
	end
	UpdateNeighbors()
	local path = Skin.Texture(theme, "buttonBorder")
	for _, border in pairs(borders) do
		border.holder:SetShown(Wanted(border.group) and path ~= nil)
		if border.depth then border.depth:Paint(nil, Wanted(border.group) and db.depth and path ~= nil) end
		if path then
			border.texture:SetTexture(path)
			border.texture:SetTextureSliceMargins(40, 40, 40, 40)
			border.texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
		end
	end
	HideArt(BagsBar and BagsBar.BorderArt, Wanted("bags"))
	HideArt(MicroMenu and MicroMenu.BorderArt, Wanted("micro"))
	HideArt(MicroMenu and MicroMenu.BackgroundArt, Wanted("micro"))
	HideDividers()
	-- Its own frame would show as a second outline inside ours.
	for _, name in ipairs(STATUS_BARS) do HideArt(_G[name] and _G[name].BarFrameTexture, Wanted("experience")) end
end

local hooked = false
local function InstallHooks()
	if hooked then return end
	hooked = true
	if BagsBar and BagsBar.UpdateDividers then hooksecurefunc(BagsBar, "UpdateDividers", HideDividers) end
	if MicroMenu and MicroMenu.UpdateScale then
		hooksecurefunc(MicroMenu, "UpdateScale", Skin.Debounce(function() if active then Paint() end end))
	end
	local wait, shapeWait = 0, 0
	local watcher = CreateFrame("Frame")
	watcher:SetScript("OnUpdate", function(_, elapsed)
		wait, shapeWait = wait + elapsed, shapeWait + elapsed
		if shapeWait >= SHAPE_CHECK then
			shapeWait = 0
			-- Only our own textures move, so this is allowed in combat.
			if active and db.chat then UpdateShapes() end
		end
		if wait < CHAT_CHECK then return end
		wait = 0
		if active and db.chat and not InCombatLockdown() then FindChat() end
	end)
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if active then
		InstallHooks()
		Create()
		for _, entry in pairs(auras) do
			if entry.aura.scale ~= artScale then Place(entry) end
		end
	end
	Paint()
end

function Frames:OnInitialize(savedOptions)
	db = savedOptions
end

function Frames:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Frames:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Frames:ApplyTheme(newTheme)
	theme = newTheme
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Frames)