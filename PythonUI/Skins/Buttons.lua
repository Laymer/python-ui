-- Skins one Blizzard action button: art, states, proc glow and text.
--
--   ButtonSkin.Configure(theme, db, scale)   shared by all buttons, call it first
--   ButtonSkin.Attach(button, options)       skin or refit a button (geometry)
--   ButtonSkin.ThemeAll()                    textures, colours, options; safe in combat
--   ButtonSkin.SetCalm(light)                light of the frames, less than 1 in a fight; icons keep theirs
--   ButtonSkin.Refresh(button)               empty and range state
--   ButtonSkin.DetachAll()                   Blizzard's look again (geometry)
--   ButtonSkin.Sharpen(text, ledger, size)   a crisp outline and a shadow, in this size if given
--
-- options: padding  = gap to the next button, default 2. The frame never reaches past it.
--          backdrop = false: no backdrop, a covered button below brings it
--          covered  = true: lies below another button, so backdrop and icon only
--          extraArt = one more Blizzard region to hide
local _, ns = ...
local Skin = ns.Skin

local ButtonSkin = {}
ns.ButtonSkin = ButtonSkin

local OPENING = 104 / 128 -- of the frame art
local GLOW_SIZE = 1.12     -- the proc glow lies on the frame and stays off the next button
local PRESSED = 0.85       -- light of the frame of a pressed button, without the color of the theme
local ACTIVE = 0.6         -- light of the ring of an active ability
ButtonSkin.RANGE = { 0.6, 0.06, 0.06, 0.3 }
local DEFAULT_SIZE = 45
local DEFAULT_PADDING = 2
local CROP = 0.07
local EMPTY_ALPHA = 0.45
-- Text on a button of the default size, before the player's own choice (textSize). Smaller buttons get smaller text, but never less than the minimum.
local KEY_SIZE, LONG_KEY_SIZE, COUNT_SIZE, NAME_SIZE, MIN_SIZE = 12, 10, 13, 9, 8
local LONG_KEY = 1 -- letters. "c-1", "C1" and "10" are longer

local NO_OPTIONS = {}
local HIDDEN_ART = { "SlotArt", "SlotBackground", "overlayTex" }
local COOLDOWNS = { "cooldown", "lossOfControlCooldown", "chargeCooldown" }

local config = { db = {}, scale = 1, light = 1 }
local states = setmetatable({}, { __mode = "k" })

local function ActiveState(button)
	local state = states[button]
	if state and state.active then return state end
end

local function Centre(region, anchor, side)
	region:ClearAllPoints()
	region:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	region:SetSize(side, side)
end

-- Blizzard's child frames are not protected. The check keeps it safe if one ever is.
local function CanChange(frame)
	return frame and not (InCombatLockdown() and frame:IsProtected())
end

---------------------------------------------------------------------------
-- State textures
---------------------------------------------------------------------------

local function Retexture(button, state, region, path, blend)
	if not region then return end
	if not path then
		state.ledger:Restore(region)
		return
	end
	state.ledger:Save(region, "art", "texcoord", "blend", "size", "points")
	region:SetTexture(path)
	region:SetTexCoord(0, 1, 0, 1)
	if blend then region:SetBlendMode(blend) end
	Centre(region, button, state.canvas)
end

local function StylePushed(button, state)
	local pushed, path = button:GetPushedTexture(), Skin.Texture(config.theme, "buttonPressed")
	if not pushed then return end
	if path then state.ledger:Save(pushed, "vertex", "desaturated") end
	Retexture(button, state, pushed, path, "BLEND")
	if path then
		-- Keys are pressed all the time in a fight: a flash in the color of the theme would melt into the art.
		pushed:SetDesaturated(true)
		pushed:SetVertexColor(PRESSED, PRESSED, PRESSED)
	end
end

local function StyleChecked(button, state, path)
	local checked = button.CheckedTexture
	if not checked then return end
	if path then state.ledger:Save(checked, "vertex", "desaturated") end
	Retexture(button, state, checked, path, "ADD")
	if path then
		local r, g, b = Skin.Color(config.theme, "accent")
		checked:SetDesaturated(true)
		-- No alpha here: Blizzard's UpdateFlash controls it.
		-- Halfway to white, so that it differs from the art around the bar.
		checked:SetVertexColor((1 + r) / 2 * ACTIVE, (1 + g) / 2 * ACTIVE, (1 + b) / 2 * ACTIVE)
	end
end

local function StyleStates(button, state)
	if state.options.covered then return end -- the mouse never reaches it
	local hover = Skin.Texture(config.theme, "buttonHover")
	Retexture(button, state, button:GetHighlightTexture(), hover, "BLEND")
	Retexture(button, state, button.NewActionTexture, hover)
	Retexture(button, state, button.SpellHighlightTexture, hover)
	Retexture(button, state, button.Border, Skin.Texture(config.theme, "buttonBorder"))
	StyleChecked(button, state, hover)
	StylePushed(button, state)
end

local function HideRegion(state, region)
	if not region then return end
	state.ledger:Save(region, "alpha")
	region:SetAlpha(0)
end

local function HideBlizzardArt(button, state)
	HideRegion(state, button:GetNormalTexture())
	HideRegion(state, state.options.extraArt)
	for _, key in ipairs(HIDDEN_ART) do HideRegion(state, button[key]) end
end

---------------------------------------------------------------------------
-- Own textures
---------------------------------------------------------------------------

local function CreateState(button)
	local state = {
		ledger = Skin.NewLedger(),
		backdrop = button:CreateTexture(nil, "BACKGROUND", nil, -1),
		border = button:CreateTexture(nil, "OVERLAY", nil, -1),
		range = button:CreateTexture(nil, "ARTWORK", nil, 0),
		depth = ns.Depth.New(button),
	}
	state.range:SetColorTexture(unpack(ButtonSkin.RANGE))
	state.range:Hide()
	states[button] = state
	return state
end

local function PaintOwn(texture, path, wanted)
	local shown = path ~= nil and wanted ~= false
	if shown then texture:SetTexture(path) end
	texture:SetShown(shown)
end

---------------------------------------------------------------------------
-- Empty slot and range
---------------------------------------------------------------------------

local function IsEmpty(state)
	local shown, texture = state.icon:IsShown(), state.icon:GetTexture()
	if Skin.IsSecret(shown) or Skin.IsSecret(texture) then return false end
	return not shown or not texture
end

local function IsOutOfRange(action)
	if not (C_ActionBar and C_ActionBar.IsActionInRange) then return false end
	local inRange = C_ActionBar.IsActionInRange(action)
	if Skin.IsSecret(inRange) then return false end
	return inRange == false
end

-- Blizzard writes keys in gray and turns them red when the target is out of range.
local function Brighten(button, state)
	local hotKey = button.HotKey
	local themed = config.db.keyColor == "theme"
	if not hotKey or not (config.db.clearText or themed) then return end
	local r, g, b = hotKey:GetVertexColor()
	if Skin.IsSecret(r) or Skin.IsSecret(g) or Skin.IsSecret(b) or not b then return end
	state.ledger:Save(hotKey, "vertex")
	local own = state.keyR and math.abs(r - state.keyR) + math.abs(g - state.keyG) + math.abs(b - state.keyB) < 0.03
	if own or math.abs(r - g) < 0.1 and math.abs(g - b) < 0.1 then
		r, g, b = 1, 1, 1
		if themed then
			-- Halfway to white: easy to read, and no red theme looks like a target out of range.
			local red, green, blue = Skin.Color(config.theme, "accent")
			r, g, b = (1 + red) / 2, (1 + green) / 2, (1 + blue) / 2
		end
		hotKey:SetVertexColor(r, g, b)
		state.keyR, state.keyG, state.keyB = r, g, b
	end
end

local function Refresh(button)
	local state = ActiveState(button)
	if not state then return end
	Brighten(button, state)
	local empty = IsEmpty(state)
	state.border:SetAlpha(empty and EMPTY_ALPHA or 1)
	state.depth:SetEmpty(empty)
	if empty or not config.db.rangeTint then
		state.range:Hide()
	elseif button.action then
		state.range:SetShown(IsOutOfRange(button.action))
	end
	-- Pet buttons have no action; Blizzard re-reports their range by itself.
end
ButtonSkin.Refresh = Refresh

local function OnRangeIndicator(button, checksRange, inRange)
	local state = ActiveState(button)
	if not state then return end
	local out = false
	if config.db.rangeTint and not Skin.IsSecret(checksRange) and not Skin.IsSecret(inRange) then
		out = checksRange and not inRange and true or false
	end
	state.range:SetShown(out)
	Brighten(button, state)
end

---------------------------------------------------------------------------
-- Proc glow
---------------------------------------------------------------------------

local function AddAlpha(group, from, to, duration)
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetFromAlpha(from)
	alpha:SetToAlpha(to)
	alpha:SetDuration(duration)
	alpha:SetSmoothing("IN_OUT")
end

local function AddScale(group, from, to, duration)
	local scale = group:CreateAnimation("Scale")
	scale:SetOrigin("CENTER", 0, 0)
	scale:SetScaleFrom(from, from)
	scale:SetScaleTo(to, to)
	scale:SetDuration(duration)
	scale:SetSmoothing("IN_OUT")
end

local function CreateGlow(button, state)
	local glow = CreateFrame("Frame", nil, button)
	glow:Hide()
	glow:SetFrameLevel(button:GetFrameLevel() + 3)
	Centre(glow, button, state.canvas * GLOW_SIZE)

	local texture = glow:CreateTexture(nil, "OVERLAY")
	texture:SetAllPoints(glow)

	local burst = texture:CreateAnimationGroup()
	AddAlpha(burst, 0, 1, 0.25)
	AddScale(burst, 1.25, 1, 0.25)

	local pulse = texture:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	AddAlpha(pulse, 1, 0.55, 0.8) -- it breathes but never grows over the next button

	burst:SetScript("OnFinished", function() pulse:Play() end)
	-- Runs again when a hidden bar comes back while the proc is still active.
	glow:SetScript("OnShow", function() pulse:Play() end)
	glow:SetScript("OnHide", function()
		burst:Stop()
		pulse:Stop()
	end)

	state.glow, state.glowTexture, state.burst, state.pulse = glow, texture, burst, pulse
end

local function ShowGlow(button, state, path, withBurst)
	if not state.glow then CreateGlow(button, state) end
	state.glowTexture:SetTexture(path)
	if state.glow:IsShown() then return end
	state.glow:Show()
	if withBurst and state.glow:IsVisible() then
		state.pulse:Stop()
		state.burst:Play()
	end
end

function ButtonSkin.HasDefaultAlert(button)
	local manager = ActionButtonSpellAlertManager
	if not manager then return false end
	local hasAlert, alertType = manager:HasAlert(button)
	return hasAlert and alertType == manager.SpellAlertType.Default
end

local function SyncAlert(button, state, withBurst)
	local path = state.active and config.db.glow and Skin.Texture(config.theme, "buttonGlow")
	local ours = path and ButtonSkin.HasDefaultAlert(button)
	local alert = button.SpellActivationAlert
	if alert and ours then
		alert:SetAlpha(0)
		state.alertHidden = true
	elseif alert and state.alertHidden then
		alert:SetAlpha(1)
		state.alertHidden = nil
	end
	if ours then
		ShowGlow(button, state, path, withBurst)
	elseif state.glow then
		state.glow:Hide()
	end
end

local function OnShowAlert(_, button, skipBirth)
	local state = ActiveState(button)
	if state then SyncAlert(button, state, not skipBirth) end
end

local function OnHideAlert(_, button)
	local state = ActiveState(button)
	if state then SyncAlert(button, state) end
end

---------------------------------------------------------------------------
-- Geometry
---------------------------------------------------------------------------

local function Measure(button, state)
	local size = button:GetWidth()
	if Skin.IsSecret(size) or size <= 0 then size = state.size or DEFAULT_SIZE end
	state.size = size
	state.canvas = math.min(size * config.scale, size + (state.options.padding or DEFAULT_PADDING))
	state.iconSide = math.min(size, state.canvas * OPENING)
end

local function FitIcon(button, state)
	local icon = state.icon
	-- Insets instead of a size: Blizzard's icon has no size of its own to go back to.
	local inset = (state.size - state.iconSide) / 2
	state.ledger:Save(icon, "points")
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
	icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
	if icon == button.icon then
		state.ledger:Save(icon, "texcoord")
		icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
	end
	if button.IconMask and not state.unmasked then
		icon:RemoveMaskTexture(button.IconMask)
		state.unmasked = true
	end
	if button.Flash then
		state.ledger:Save(button.Flash, "size", "points")
		Centre(button.Flash, icon, state.iconSide)
	end
end

local function FillIcon(state, frame)
	if not CanChange(frame) then return end
	state.ledger:Save(frame, "points")
	frame:ClearAllPoints()
	frame:SetAllPoints(state.icon)
end

local function ScaleFrame(state, frame, scale, anchor)
	if not CanChange(frame) then return end
	state.ledger:Save(frame, "scale")
	frame:SetScale(scale)
	if anchor then
		state.ledger:Save(frame, "points")
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	end
end

local function FitAssistedHighlight(button, state)
	ScaleFrame(state, button.AssistedCombatHighlightFrame, state.iconSide / state.size, button)
end

local function FitFrames(button, state)
	for _, key in ipairs(COOLDOWNS) do FillIcon(state, button[key]) end
	FillIcon(state, button.CooldownFlash)
	-- The cast, interrupt and reticle art has one fixed size, made for 45-unit buttons.
	local castScale = state.iconSide / DEFAULT_SIZE
	ScaleFrame(state, button.SpellCastAnimFrame, castScale, button)
	ScaleFrame(state, button.TargetReticleAnimFrame, castScale, button)
	-- Fills the button through its own anchors, only its centred children need the scale.
	ScaleFrame(state, button.InterruptDisplay, castScale)
	ScaleFrame(state, button.AutoCastOverlay, state.iconSide / state.size, button)
	FitAssistedHighlight(button, state)
end

local function FitOwn(button, state)
	Centre(state.backdrop, button, state.canvas)
	Centre(state.border, button, state.canvas)
	Centre(state.depth.rim, button, state.canvas)
	state.depth:Around(state.border, state.canvas * ns.Depth.REACH)
	state.range:ClearAllPoints()
	state.range:SetAllPoints(state.icon)
	if state.glow then Centre(state.glow, button, state.canvas * GLOW_SIZE) end
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

-- A thick outline fills the holes of small letters. A thin one with a full black shadow stays sharp.
function ButtonSkin.Sharpen(text, ledger, size)
	local file, old = text:GetFont()
	if not file then return end
	ledger:Save(text, "font", "shadow")
	text:SetFont(file, size or old, "OUTLINE")
	text:SetShadowColor(0, 0, 0, 1)
	text:SetShadowOffset(1, -1)
end

local function Write(state, text, size)
	if not config.db.clearText then return end
	size = math.max(MIN_SIZE, math.floor(size * (config.db.textSize or 1) * state.iconSide / (DEFAULT_SIZE * OPENING) + 0.5))
	ButtonSkin.Sharpen(text, state.ledger, size)
	return size
end

-- Names of keys as the game writes them in this language -> two letters
local names
local function Names()
	if names then return names end
	names = {}
	local function add(global, short)
		local name = _G[global]
		if type(name) == "string" and #name > #short then names[name] = short end
	end
	for i = 3, 15 do add("KEY_BUTTON" .. i, "M" .. i) end
	for i = 0, 9 do add("KEY_NUMPAD" .. i, "N" .. i) end
	for key, short in pairs({
		MOUSEWHEELUP = "WU", MOUSEWHEELDOWN = "WD", SPACE = "SP", PAGEUP = "PU", PAGEDOWN = "PD", INSERT = "IN", DELETE = "DE",
		HOME = "HO", END = "EN", BACKSPACE = "BS", NUMPADPLUS = "N+", NUMPADMINUS = "N-", NUMPADMULTIPLY = "N*",
		NUMPADDIVIDE = "N/", NUMPADDECIMAL = "N.",
	}) do add("KEY_" .. key, short) end
	return names
end

-- "c-1" -> "C1", "a-c-Mouse Button 4" -> "ACM4". Pictures of controller buttons and the dot stay.
function ButtonSkin.Shorten(key)
	if key == RANGE_INDICATOR or key:find("|", 1, true) then return key end
	local front = ""
	while true do
		local modifier, rest = key:match("^(%a%a?)%-(.+)$")
		if not modifier then break end
		front, key = front .. modifier:upper(), rest
	end
	return front .. (Names()[key] or key)
end

-- The game writes the key again whenever it changes; state.fullKey is what it wrote last.
local function WriteKey(state, hotKey)
	local key = hotKey:GetText()
	if not key or Skin.IsSecret(key) then return end
	if key ~= state.shortKey then state.fullKey = key end
	state.shortKey = config.db.shortKeys and ButtonSkin.Shorten(state.fullKey) or state.fullKey
	if key ~= state.shortKey then hotKey:SetText(state.shortKey) end
	return state.shortKey
end

local function RestoreKey(button, state)
	local hotKey, key = button.HotKey, state.shortKey
	state.shortKey, state.keyR = nil, nil
	if not (hotKey and key) then return end
	local now = hotKey:GetText()
	if now and not Skin.IsSecret(now) and now == key and key ~= state.fullKey then hotKey:SetText(state.fullKey) end
end

local function PlaceHotKey(button, state)
	local hotKey = button.HotKey
	if not hotKey then return end
	state.ledger:Save(hotKey, "size", "points")
	hotKey:ClearAllPoints()
	hotKey:SetPoint("TOPRIGHT", state.icon, "TOPRIGHT", -1, -2)
	hotKey:SetWidth(state.iconSide - 2)
	local key = WriteKey(state, hotKey)
	local long = key and #key > LONG_KEY
	local size = Write(state, hotKey, long and LONG_KEY_SIZE or KEY_SIZE)
	if size then hotKey:SetHeight(size + 2) end
	if config.db.hideKeys then
		state.ledger:Save(hotKey, "alpha")
		hotKey:SetAlpha(0)
	end
	Brighten(button, state)
end

local function PlaceText(button, state)
	PlaceHotKey(button, state)
	local count, name = button.Count, button.Name
	if count then
		state.ledger:Save(count, "points")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", state.icon, "BOTTOMRIGHT", -1, 2)
		Write(state, count, COUNT_SIZE)
	end
	if name then
		state.ledger:Save(name, "size", "points", "alpha")
		name:ClearAllPoints()
		name:SetPoint("BOTTOM", state.icon, "BOTTOM", 0, 1)
		name:SetWidth(state.iconSide)
		Write(state, name, NAME_SIZE)
	end
end

---------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------

local function OnUpdateButtonArt(button)
	local state = ActiveState(button)
	if not state then return end
	HideBlizzardArt(button, state)
	StylePushed(button, state)
end

local function OnUpdateHotkeys(button)
	local state = ActiveState(button)
	if state then PlaceHotKey(button, state) end
end

local function OnAssistedHighlight(_, button)
	local state = ActiveState(button)
	if state then FitAssistedHighlight(button, state) end
end

local BUTTON_HOOKS = {
	Update = Refresh,
	UpdateButtonState = Refresh, -- pet buttons
	UpdateButtonArt = OnUpdateButtonArt,
	UpdateHotkeys = OnUpdateHotkeys,
	SetHotkeys = OnUpdateHotkeys, -- pet buttons
}

local function HookButton(button, state)
	if state.hooked then return end
	state.hooked = true
	for method, handler in pairs(BUTTON_HOOKS) do
		if button[method] then hooksecurefunc(button, method, handler) end
	end
end

local sharedHooked = false
local function HookShared()
	if sharedHooked then return end
	sharedHooked = true
	if ActionButton_UpdateRangeIndicator then
		hooksecurefunc("ActionButton_UpdateRangeIndicator", OnRangeIndicator)
	end
	if ActionButtonSpellAlertManager then
		hooksecurefunc(ActionButtonSpellAlertManager, "ShowAlert", OnShowAlert)
		hooksecurefunc(ActionButtonSpellAlertManager, "HideAlert", OnHideAlert)
	end
	-- Creates its highlight frame on first use, often after the button was skinned.
	if AssistedCombatManager and AssistedCombatManager.SetAssistedHighlightFrameShown then
		hooksecurefunc(AssistedCombatManager, "SetAssistedHighlightFrameShown", OnAssistedHighlight)
	end
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function ButtonSkin.Configure(theme, db, scale)
	config.theme, config.db, config.scale = theme, db, scale
end

local function Shade(state)
	local light = config.light
	state.border:SetVertexColor(light, light, light)
	state.depth.rim:SetVertexColor(light, light, light)
end

function ButtonSkin.SetCalm(light)
	config.light = light
	for _, state in pairs(states) do Shade(state) end
end

local EMPTY = 0.6 -- an empty slot is darker than the frames, so the abilities stand out

local function Theme(button, state)
	Shade(state)
	PaintOwn(state.backdrop, Skin.Texture(config.theme, "buttonBackdrop"), state.options.backdrop ~= false and not config.db.hideGround)
	state.backdrop:SetVertexColor(EMPTY, EMPTY, EMPTY)
	PaintOwn(state.border, Skin.Texture(config.theme, "buttonBorder"), not state.options.covered)
	state.depth:Paint(Skin.Texture(config.theme, "buttonBorder"),
		config.db.depth and not state.options.covered and Skin.Texture(config.theme, "buttonBorder") ~= nil)
	StyleStates(button, state)
	if button.Name then button.Name:SetAlpha(config.db.macroNames and 1 or 0) end
	SyncAlert(button, state)
	Refresh(button)
end

function ButtonSkin.Attach(button, options)
	local icon = button.icon or button.background
	if not icon then return end
	local state = states[button] or CreateState(button)
	state.active, state.icon, state.options = true, icon, options or NO_OPTIONS
	HookShared()
	HookButton(button, state)
	Measure(button, state)
	HideBlizzardArt(button, state)
	FitIcon(button, state)
	FitFrames(button, state)
	FitOwn(button, state)
	PlaceText(button, state)
	Theme(button, state)
end

function ButtonSkin.ThemeAll()
	for button, state in pairs(states) do
		if state.active then Theme(button, state) end
	end
end

-- visit(button, size of its frame) for every ability button that wears our art
function ButtonSkin.Each(visit)
	for button, state in pairs(states) do
		if state.active and not state.options.covered then visit(button, state.canvas * GLOW_SIZE) end
	end
end

local function Detach(button, state)
	state.active = false
	SyncAlert(button, state)
	state.backdrop:Hide()
	state.border:Hide()
	state.depth:Paint(nil, false)
	state.range:Hide()
	state.ledger:RestoreAll()
	RestoreKey(button, state)
	if state.unmasked then
		state.icon:AddMaskTexture(button.IconMask)
		state.unmasked = nil
	end
	-- Only bar buttons change art with Edit Mode's "hide bar art". On the others this
	-- call would overwrite sizes that Blizzard sets once at load.
	if button.bar and button.UpdateButtonArt then button:UpdateButtonArt() end
end

function ButtonSkin.DetachAll()
	for button, state in pairs(states) do
		if state.active then Detach(button, state) end
	end
end
