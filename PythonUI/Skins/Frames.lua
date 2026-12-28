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
	defaults = { enabled = true, scale = 1, bags = true, micro = true, chat = true, experience = true, motion = true },
	options = {
		{ key = "bags", label = "Art around the bags", type = "toggle" },
		{ key = "micro", label = "Art around the micro menu", type = "toggle" },
		{ key = "chat", label = "Art around chat windows, tabs and buttons", type = "toggle" },
		{ key = "experience", label = "Art around experience and reputation bars", type = "toggle" },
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

-- target: the frame to surround. parent: hides the art together with it.
local function Surround(target, group, parent, outset, style)
	local entry = auras[target]
	if not entry then
		style.smoke = style.smoke * artScale
		local aura = Aura.New(parent, style)
		-- Behind everything else on the screen, so no text or button is ever covered.
		aura.frame:SetFrameStrata(Skin.GROUND)
		local left, top, right, bottom = unpack(outset)
		aura.frame:SetPoint("TOPLEFT", target, "TOPLEFT", -left, top)
		aura.frame:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", right, -bottom)
		entry = { aura = aura, group = group }
		auras[target] = entry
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
	entry.aura:Paint(theme, { motion = db.motion, plate = true })
end

-- What is painted on the screen. The window itself also holds tabs, buttons and the edit box.
local function ChatBox(window)
	return window.background or window.backdrop or window.visuals and window.visuals.backgroundTex
		or window.ScrollingMessagesWrapper or window.Background or window
end

-- The rim of the hollow frame then starts right outside the box.
local CHAT_OUTSET = 2.5

-- Tabs and buttons around the box. The border runs around all of them.
local CHAT_BUTTONS = {
	"ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton",
	"ChatFrameMenuButton", "QuickJoinToastButton", "FriendsMicroButton", "TextToSpeechButton",
}
local TAB_ART = 20        -- Blizzard's tabs are taller than what is painted of them
local BUTTON_REACH = 12   -- a button further away does not belong to the window
local BUTTON_ABOVE = 60   -- the friends button hangs this far above the box

local function AddRect(list, region, height)
	if not (region and region.IsVisible and region:IsVisible()) then return end
	local rect = BarWrap.ScreenRect(region)
	if not rect then return end
	if height then rect[4] = math.min(rect[4], rect[2] + height * region:GetEffectiveScale()) end
	list[#list + 1] = rect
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
		for _, docked in ipairs(dock.DOCKED_CHAT_FRAMES or {}) do AddRect(tabs, _G[docked:GetName() .. "Tab"], TAB_ART) end
		AddRect(tabs, dock.overflowButton, TAB_ART)
		for _, name in ipairs(CHAT_BUTTONS) do AddRect(buttons, _G[name]) end
	else
		AddRect(tabs, window.GetName and _G[(window:GetName() or "") .. "Tab"], TAB_ART)
		AddRect(buttons, window.buttonFrame and window.buttonFrame.minimizeButton)
	end
	return tabs, buttons
end

-- One hump for all tabs and one for the buttons, in units from the upper left corner of the border.
local function ChatOutline(box, tabs, buttons, scale)
	local left, right, humps = 0, 0, {}
	local reach, above = BUTTON_REACH * scale, BUTTON_ABOVE * scale
	local function Hump(rects, beside)
		local from, to, top
		for _, rect in ipairs(rects) do
			local near = rect[1] < box[3] + reach and rect[3] > box[1] - reach
				and rect[4] > box[2] and rect[2] < box[4] + above
			if near then
				if beside then
					left = math.min(left, (rect[1] - box[1]) / scale)
					right = math.max(right, (rect[3] - box[3]) / scale)
				end
				if rect[4] > box[4] + scale then
					from, to = math.min(from or rect[1], rect[1]), math.max(to or rect[3], rect[3])
					top = math.max(top or rect[4], rect[4])
				end
			end
		end
		if top then
			humps[#humps + 1] = { (from - box[1]) / scale, (to - box[1]) / scale + 2 * CHAT_OUTSET, (top - box[4]) / scale }
		end
	end
	Hump(tabs)
	Hump(buttons, true)
	if left < -1 or right > 1 or #humps > 0 then return { left = left, right = right, humps = humps } end
end

local function UpdateShape(entry)
	local scale = entry.aura.frame:GetEffectiveScale()
	local box = BarWrap.ScreenRect(entry.box)
	if Skin.IsSecret(scale) or not box then return end -- keeps the last shape
	local tabs, buttons = ChatParts(entry.window)
	local outline = ChatOutline(box, tabs, buttons, scale)
	local key = ""
	if outline then
		key = ("%.1f %.1f"):format(outline.left, outline.right)
		for _, hump in ipairs(outline.humps) do key = key .. (" %.1f %.1f %.1f"):format(unpack(hump)) end
	end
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
	if entry and entry.box == box then return end
	if not entry then
		entry = Surround(window, "chat", window, { 0, 0, 0, 0 }, { smoke = 0.5, border = 0.4 })
	end
	entry.box = box -- another skin of the chat addon may bring another box
	local frame = entry.aura.frame
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", box, "TOPLEFT", -CHAT_OUTSET, CHAT_OUTSET)
	frame:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", CHAT_OUTSET, -CHAT_OUTSET)
	entry.aura:RaiseBorder(window:GetFrameStrata(), window:GetFrameLevel() + 10)
	PaintAura(entry)
	entry.aura:SetShown(Wanted("chat"))
	entry.window = window
	entry.key = nil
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
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local window = _G["ChatFrame" .. i]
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

local BAR_OUTSET = 1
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
				local entry = Surround(StatusBarBox(bar), "experience", bar, { o, o, o, o }, { smoke = 0.42, edge = 0.36 })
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
	end
	Paint()
end

function Frames:OnInitialize(savedOptions)
	db = savedOptions
end

function Frames:SetScale(scale)
	scale = Skin.Clamp(scale, 0.75, 1.5, 1)
	for _, entry in pairs(auras) do
		entry.aura.style.smoke = entry.aura.style.smoke / artScale * scale
	end
	artScale = scale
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