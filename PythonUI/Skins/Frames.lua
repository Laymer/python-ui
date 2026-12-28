-- Component "frames": art around the bag bar, micro menu, chat windows and experience bars.
local _, ns = ...
local Skin, Aura, BarWrap = ns.Skin, ns.Aura, ns.BarWrap

local LAYOUT_KEY = "frames.layout"
local CHAT_CHECK = 1 -- seconds between looks for new chat windows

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
		{ key = "chat", label = "Art around chat windows", type = "toggle" },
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
	local wait = 0
	local watcher = CreateFrame("Frame")
	watcher:SetScript("OnUpdate", function(_, elapsed)
		wait = wait + elapsed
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