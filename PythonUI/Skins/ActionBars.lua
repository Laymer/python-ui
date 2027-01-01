-- Component "actionBars": which buttons are skinned, bar plates, end caps, main bar art.
local _, ns = ...
local Skin, ButtonSkin, BarWrap, Aura = ns.Skin, ns.ButtonSkin, ns.BarWrap, ns.Aura
local GamepadSkin = ns.GamepadSkin

local LAYOUT_KEY = "actionBars.layout"
local PLATE_MARGIN = 8
local PLATE_SCALE = 0.5
local PLATE_SLICE = 32
local END_CAP_SIZE = 139

local BARS = {
	"MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight",
	"MultiBar5", "MultiBar6", "MultiBar7", "PetActionBar", "StanceBar", "PossessActionBar",
}
local CONFLICTS = { "Bartender4", "Dominos", "ElvUI", "Masque", "GladeUI" }

-- Totem action buttons lie exactly on top of the slot buttons, which draw the empty
-- slot symbol: the slot brings the backdrop, the action button brings the border.
local TOTEM_ACTION = { backdrop = false }
local TOTEM_SLOT = { covered = true }

local ActionBars = {
	id = "actionBars",
	title = "Action Bars",
	defaults = {
		enabled = true, scale = 1, glow = true, depth = true, rangeTint = true, platesMainOnly = false,
		endCaps = true, wrap = true, sideArt = true, hideGround = false, motion = true, air = true, rich = true, calm = true, gamepad = true, clearText = true, textSize = 1, shortKeys = true, hideKeys = false, keyColor = "white", macroNames = false, newRanks = true, force = false,
	},
	options = {
		{ key = "depth", label = "Shadow and bright rim on the buttons", type = "toggle" },
		{ key = "glow", label = "Themed proc glow", type = "toggle" },
		{ key = "rangeTint", label = "Red icons when out of range", type = "toggle" },
		{ key = "platesMainOnly", label = "Bar background on main bar only", type = "toggle" },
		{ key = "wrap", label = "Wraparound art on the main bar and bars stacked on it", type = "toggle" },
		{ key = "sideArt", label = "Border and smoke around side bars and other bars", type = "toggle" },
		{ key = "hideGround", label = "Remove the solid background behind the buttons", type = "toggle" },
		{ key = "motion", label = "Pulsing light behind the bars", type = "toggle" },
		{ key = "air", label = "Smoke, snow and embers", type = "toggle", tooltip = "The air of your specialization drifts slowly around the action bars. It needs the pulsing light behind the bars." },
		{ key = "rich", label = "Full detail", type = "toggle", tooltip = "Off: fewer layers of smoke, snow and fire, for laptops and slower computers. When the game runs slowly, this happens by itself." },
		{ key = "calm", label = "Calm the art around the bars in combat", type = "toggle" },
		{ key = "gamepad", label = "Themed controller bars", type = "toggle" },
		{ key = "endCaps", label = "Themed end caps", type = "toggle" },
		{ key = "clearText", label = "Sharper text on the buttons", type = "toggle" },
		{ key = "textSize", label = "Size of the sharper text", type = "slider", min = 0.7, max = 1.5, step = 0.05, percent = true,
			tooltip = "Keys, item counts and macro names on the ability buttons." },
		{ key = "shortKeys", label = "Short key names", type = "toggle",
			tooltip = "C1 in place of c-1, M4 in place of Mouse Button 4." },
		{ key = "keyColor", label = "Color of the key names", type = "select",
			choices = { { value = "white", label = "White" }, { value = "theme", label = "Color of the specialization" } },
			tooltip = "Keys still turn red when the target is out of range." },
		{ key = "hideKeys", label = "Hide the key names", type = "toggle" },
		{ key = "macroNames", label = "Show macro names", type = "toggle" },
		{ key = "newRanks", label = "New spell ranks replace the old ones", type = "toggle",
			tooltip = "When you learn a higher rank, every button with the highest rank until then changes to it. Lower ranks that you keep on purpose and macros stay as they are. Works even without the art." },
		{ key = "force", label = "Use with other bar addons", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local worn -- the choices for the text that the buttons wear
local artScale = 1
local ledger = Skin.NewLedger()
local plates = {}        -- bar -> { frame, texture, buttons }
local auras = {}         -- glow and smoke of bars that stand apart, reused in order
local caps = {}          -- cap frame -> own texture
local flyoutButtons = {} -- pooled and unnamed, collected as they appear
local watched = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- On or off
---------------------------------------------------------------------------

local conflictReported = false
local function HasConflict()
	if db.force then return false end
	local title = Skin.FindConflict(CONFLICTS)
	if title and not conflictReported then
		conflictReported = true
		Skin.Print(("Action bar skin is off because %s is loaded. To use it anyway, turn on \"Use with other bar addons\".")
			:format(title))
	end
	return title ~= nil
end

local function ShouldSkin()
	return enabled and Skin.Texture(theme, "buttonBorder") ~= nil and not HasConflict()
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------

local function EachBar(visit)
	for _, name in ipairs(BARS) do
		local bar = _G[name]
		if bar and bar.actionButtons then visit(bar) end
	end
end

local function AttachBar(bar)
	local options = { padding = bar.buttonPadding }
	for _, button in ipairs(bar.actionButtons) do ButtonSkin.Attach(button, options) end
end

local function AttachNamed(prefix, count, options)
	for i = 1, count do
		local button = _G[prefix .. i]
		if button then ButtonSkin.Attach(button, options) end
	end
end

local function AttachTotemSpell(name)
	local button = _G[name]
	if button then ButtonSkin.Attach(button, { extraArt = _G[name .. "Highlight"] }) end
end

local function AttachAll()
	EachBar(AttachBar)
	AttachNamed("OverrideActionBarButton", 6)
	AttachNamed("MultiCastSlotButton", 4, TOTEM_SLOT)
	AttachNamed("MultiCastActionButton", 12, TOTEM_ACTION)
	AttachTotemSpell("MultiCastSummonSpellButton")
	AttachTotemSpell("MultiCastRecallSpellButton")
	for button in pairs(flyoutButtons) do ButtonSkin.Attach(button) end
end

local function RefreshBar(bar)
	if not active then return end
	for _, button in ipairs(bar.actionButtons) do ButtonSkin.Refresh(button) end
end

---------------------------------------------------------------------------
-- Plates
---------------------------------------------------------------------------

local function AnyShown(buttons)
	for _, button in ipairs(buttons) do
		if button:IsShown() then return true end
	end
	return false
end

-- In a fight the art around the bars gets darker and its smoke fainter, and comes back afterwards.
-- The frames of the buttons follow a little, the icons keep their full light. 0: as painted, 1: calm.
local CALM_LIGHT, CALM_SMOKE, CALM_FRAMES, CALM_SECONDS = 0.5, 0.4, 0.65, 0.5
local fighting, calmed = false, 0
local fader

local function ApplyCalm()
	local light, smoke = 1 - (1 - CALM_LIGHT) * calmed, 1 - (1 - CALM_SMOKE) * calmed
	BarWrap.SetCalm(light, smoke)
	local frames = 1 - (1 - CALM_FRAMES) * calmed
	ButtonSkin.SetCalm(frames)
	GamepadSkin.SetCalm(light, smoke, frames)
	for _, aura in ipairs(auras) do aura:SetCalm(light, smoke) end
end

local function UpdateCalm()
	local goal = fighting and db.calm and 1 or 0
	if calmed == goal then
		if fader then fader:SetScript("OnUpdate", nil) end -- it may be on its way to the other goal
		return
	end
	fader = fader or CreateFrame("Frame")
	fader:SetScript("OnUpdate", function(self, elapsed)
		local step = elapsed / CALM_SECONDS
		calmed = goal > calmed and math.min(goal, calmed + step) or math.max(goal, calmed - step)
		ApplyCalm()
		if calmed == goal then self:SetScript("OnUpdate", nil) end
	end)
end

local function VisibleBars()
	local bars = {}
	if active then
		EachBar(function(bar)
			local plate = plates[bar]
			if plate and bar:IsVisible() and AnyShown(plate.buttons) then
				bars[#bars + 1] = { bar = bar, container = plate.frame:GetParent() }
			end
		end)
	end
	return bars
end

-- Bars that touch each other, such as two side bars, share one outline.
-- They wear the edging and the ground of the main bar, a little smaller, in the size of their buttons.
local SIDE_SMOKE, SIDE_EDGE = 0.62, 0.9
local function PlaceAuras(bars, wrapped)
	local left, used, covered = {}, 0, {}
	local edged = Skin.Texture(theme, "barBack") ~= nil and Skin.Texture(theme, "barFront") ~= nil
	if db.sideArt and theme then
		for _, entry in ipairs(bars) do
			local rect = not wrapped[entry.bar] and BarWrap.ScreenRect(entry.bar)
			if rect then left[#left + 1] = { entry = entry, rect = rect } end
		end
	end
	while #left > 0 do
		local rects = {}
		for i, item in ipairs(left) do rects[i] = item.rect end
		local seed = left[1].entry
		local scale = seed.bar:GetEffectiveScale()
		local outline, set = BarWrap.Join(rects, 47 * scale)
		local level, rest = seed.container:GetFrameLevel(), {}
		for i, item in ipairs(left) do
			if set[i] then
				level = math.min(level, item.entry.container:GetFrameLevel())
				covered[item.entry.bar] = edged
			else
				rest[#rest + 1] = item
			end
		end
		used = used + 1
		local aura = auras[used]
		if not aura then
			aura = Aura.New(UIParent, { smoke = SIDE_SMOKE * artScale, edge = SIDE_EDGE * artScale })
			auras[used] = aura
		end
		local frame, own = aura.frame, left[1].rect
		Skin.ToGround(frame)
		frame:SetFrameLevel(level)
		local s = frame:GetEffectiveScale()
		aura.style.smoke, aura.style.edge = SIDE_SMOKE * artScale, SIDE_EDGE * artScale * scale / s
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", seed.bar, "TOPLEFT",
			(outline[1] - own[1]) / s, (outline[4] - own[4]) / s)
		frame:SetPoint("BOTTOMRIGHT", seed.bar, "BOTTOMRIGHT",
			(outline[3] - own[3]) / s, (outline[2] - own[2]) / s)
		aura:Paint(theme, { motion = db.motion, ground = not (db.hideGround or db.platesMainOnly) })
		aura:SetShown(true)
		left = rest
	end
	for i = used + 1, #auras do auras[i]:SetShown(false) end
	if calmed > 0 then ApplyCalm() end -- some may be new
	return covered
end

local function UpdatePlates()
	local path = active and not db.hideGround and Skin.Texture(theme, "barPlate")
	-- The wraparound art and the edging of the other bars bring their own ground.
	local bars = VisibleBars()
	local wrapped = BarWrap.Stack(bars)
	local covered = PlaceAuras(bars, wrapped)
	for bar, plate in pairs(plates) do
		local wanted = path and not wrapped[bar] and not covered[bar] and (bar == MainActionBar or not db.platesMainOnly)
		plate.frame:SetShown(wanted and AnyShown(plate.buttons) or false)
	end
end
local RequestPlateUpdate = Skin.Debounce(UpdatePlates)
BarWrap.OnNeighbor = function() if active then RequestPlateUpdate() end end

local function OnButtonToggled()
	if active then RequestPlateUpdate() end
end

local function WatchButtons(buttons)
	for _, button in ipairs(buttons) do
		if not watched[button] then
			watched[button] = true
			button:HookScript("OnShow", OnButtonToggled)
			button:HookScript("OnHide", OnButtonToggled)
		end
	end
end

local function CreatePlate(parent, buttons)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	frame:SetScale(PLATE_SCALE)
	Skin.ToGround(frame)
	frame:SetFrameLevel(parent:GetFrameLevel())
	-- Bars may get their final size and place after the first layout.
	frame:SetScript("OnSizeChanged", OnButtonToggled)
	local texture = frame:CreateTexture(nil, "BACKGROUND")
	texture:SetAllPoints(frame)
	WatchButtons(buttons)
	local plate = { frame = frame, texture = texture, buttons = buttons }
	function plate:SetBorderAlpha(alpha) self.frame:SetAlpha(alpha) end
	if ns.Borders then ns.Borders:Watch(plate) end
	return plate
end

local function LayoutPlate(bar, parent, buttons)
	local plate = plates[bar]
	if not plate then
		plate = CreatePlate(parent, buttons)
		plates[bar] = plate
	end
	local margin = PLATE_MARGIN * artScale / PLATE_SCALE
	plate.frame:ClearAllPoints()
	plate.frame:SetPoint("TOPLEFT", bar, "TOPLEFT", -margin, margin)
	plate.frame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", margin, -margin)
end

local function LayoutBarPlate(bar)
	local first = bar.actionButtons[1]
	-- Never the bar itself as parent: its layout code measures every child.
	if first and first.container then LayoutPlate(bar, first.container, bar.actionButtons) end
end

local function TotemButtons()
	local buttons = {}
	for i = 1, 4 do buttons[#buttons + 1] = _G["MultiCastSlotButton" .. i] end
	buttons[#buttons + 1] = MultiCastSummonSpellButton
	buttons[#buttons + 1] = MultiCastRecallSpellButton
	return buttons
end

local function LayoutPlates()
	EachBar(LayoutBarPlate)
	local totemBar = MultiCastActionBarFrame
	-- A plain frame without layout code, so it can be the parent.
	if totemBar then LayoutPlate(totemBar, totemBar, TotemButtons()) end
end

local function PaintPlates()
	local path = Skin.Texture(theme, "barPlate")
	if path then
		for _, plate in pairs(plates) do
			plate.texture:SetTexture(path)
			plate.texture:SetTextureSliceMargins(PLATE_SLICE, PLATE_SLICE, PLATE_SLICE, PLATE_SLICE)
			plate.texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
		end
	end
	UpdatePlates()
end

---------------------------------------------------------------------------
-- Main bar art
---------------------------------------------------------------------------

local function HideRegion(region) ledger:Hide(region) end

local function HideDividers()
	if not active then return end
	for _, key in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
		local pool = MainActionBar[key]
		if pool then
			for divider in pool:EnumerateActive() do HideRegion(divider) end
		end
	end
end

local function LayoutCap(cap)
	if not caps[cap] then caps[cap] = cap:CreateTexture(nil, "OVERLAY", nil, 5) end
	local texture = caps[cap]
	texture:ClearAllPoints()
	texture:SetPoint("BOTTOM", cap, "BOTTOM", 0, 0)
end

-- With the wraparound art, its end pieces stand in for Blizzard's gryphons. Without it, the same
-- pieces are drawn where the gryphons are.
local function PaintCap(cap, mirrored)
	local own = caps[cap]
	if not own then return end
	local path = db.endCaps and Skin.Texture(theme, "endCap")
	local left, right = mirrored and 1 or 0, mirrored and 0 or 1
	if db.endCaps and not path and not BarWrap.IsActive() then
		path = Skin.Texture(theme, "barCaps") -- both ends side by side in one picture
		left, right = mirrored and 0.5 or 0, mirrored and 1 or 0.5
	end
	if db.endCaps then
		HideRegion(cap.Texture)
	else
		ledger:Restore(cap.Texture)
	end
	if path then
		own:SetTexture(path)
		own:SetTexCoord(left, right, 0, 1)
	end
	local size = END_CAP_SIZE * artScale * Skin.Grown(theme, "figure")
	own:SetSize(size, size)
	own:SetShown(path and true or false)
end

local function LayoutMainBar()
	local endCaps = MainActionBar and MainActionBar.EndCaps
	if not endCaps then return end
	LayoutCap(endCaps.LeftEndCap)
	LayoutCap(endCaps.RightEndCap)
end

local function LayoutWrap()
	local bar = MainActionBar
	local first = bar and bar.actionButtons and bar.actionButtons[1]
	if not first then return end
	BarWrap.Layout(bar, first.container, artScale)
	-- The page arrows sit where the end pieces are and must stay clickable and visible.
	local page = bar.ActionBarPageNumber
	if page and db.wrap and first.container then
		ledger:Save(page, "level")
		page:SetFrameLevel(math.max(page:GetFrameLevel(), first.container:GetFrameLevel() + 1))
	end
end

local function PaintMainBar()
	local bar = MainActionBar
	if not bar then return end
	HideRegion(bar.BorderArt)
	HideDividers()
	if bar.EndCaps then
		PaintCap(bar.EndCaps.LeftEndCap, false)
		PaintCap(bar.EndCaps.RightEndCap, true)
	end
	local pageText = bar.ActionBarPageNumber and bar.ActionBarPageNumber.Text
	if pageText then
		ledger:Save(pageText, "vertex")
		pageText:SetVertexColor(Skin.Color(theme, "text"))
	end
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local InstallHooks, RequestLayout

local function Restore()
	active = false
	ButtonSkin.DetachAll()
	ledger:RestoreAll()
	GamepadSkin.Restore()
	UpdatePlates()
	for _, texture in pairs(caps) do texture:Hide() end
end

-- Reads the current state, so it can run late or twice.
local function Layout()
	if not ShouldSkin() then
		if active then Restore() end
		return
	end
	active = true
	InstallHooks()
	-- Back to Blizzard's fonts first: only the ledger of a button knows them.
	local text = ("%s %s %s %s"):format(tostring(db.clearText), tostring(db.shortKeys), tostring(db.hideKeys), tostring(db.keyColor))
	if worn and worn ~= text then ButtonSkin.DetachAll() end
	worn = text
	ButtonSkin.Configure(theme, db, artScale)
	AttachAll()
	LayoutPlates()
	LayoutMainBar()
	LayoutWrap()
	BarWrap.Paint(theme, db)
	PaintPlates()
	PaintMainBar()
	UpdateCalm()
	if db.gamepad then
		GamepadSkin.Layout(theme, db, RequestLayout)
	else
		GamepadSkin.Restore()
	end
end

function RequestLayout()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

-- Textures and colours only: allowed in combat.
local function Repaint()
	ButtonSkin.Configure(theme, db, artScale)
	ButtonSkin.ThemeAll()
	BarWrap.Paint(theme, db)
	PaintPlates()
	PaintMainBar()
	if db.gamepad then GamepadSkin.Paint(theme, db) end
end

---------------------------------------------------------------------------
-- Hooks and events
---------------------------------------------------------------------------

local function OnFlyoutLayout(flyout)
	if not active then return end
	for _, button in ipairs(flyout.buttons) do
		if not flyoutButtons[button] then
			flyoutButtons[button] = true
			ButtonSkin.Attach(button)
			-- Finishes whatever could not be changed in combat.
			if InCombatLockdown() then RequestLayout() end
		end
	end
end

local function WatchLayoutChanges()
	local request = Skin.Debounce(function()
		if active then RequestLayout() end
	end)
	EventRegistry:RegisterCallback("EditMode.Exit", request, ActionBars)
	local events = CreateFrame("Frame")
	events:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
	events:RegisterEvent("UI_SCALE_CHANGED")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", request)
	local combat = CreateFrame("Frame")
	combat:RegisterEvent("PLAYER_REGEN_DISABLED")
	combat:RegisterEvent("PLAYER_REGEN_ENABLED")
	combat:SetScript("OnEvent", function(_, event)
		fighting = event == "PLAYER_REGEN_DISABLED"
		UpdateCalm()
	end)
	fighting = InCombatLockdown() and true or false
end

local hooksInstalled = false
function InstallHooks()
	if hooksInstalled then return end
	hooksInstalled = true
	-- These two bars update their buttons themselves; the buttons have no Update.
	if StanceBar then hooksecurefunc(StanceBar, "UpdateState", RefreshBar) end
	if PossessActionBar then hooksecurefunc(PossessActionBar, "UpdateState", RefreshBar) end
	-- Totem updates call the mixin directly and so miss the hook on the button.
	if MultiCastActionButton_Update then
		hooksecurefunc("MultiCastActionButton_Update", ButtonSkin.Refresh)
	end
	if MainActionBar and MainActionBar.UpdateDividers then
		hooksecurefunc(MainActionBar, "UpdateDividers", HideDividers)
	end
	if SpellFlyout then hooksecurefunc(SpellFlyout, "UpdateLayout", OnFlyoutLayout) end
	WatchLayoutChanges()
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function ActionBars:OnInitialize(savedOptions)
	db = savedOptions
end

function ActionBars:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.85, 1.25, 1)
	RequestLayout()
end

function ActionBars:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	RequestLayout()
end

function ActionBars:ApplyTheme(newTheme)
	theme = newTheme
	if active and InCombatLockdown() and ShouldSkin() then Repaint() end
	RequestLayout()
end

ns.Components:Register(ActionBars)
