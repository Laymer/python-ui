-- The controller bars of the game (Blizzard_GamepadActionBars): groups of eight buttons, four
-- square and four round. The group in use grows, also in combat, so everything here is anchored
-- to Blizzard's frames or resizes textures of our own. No Blizzard frame is moved or resized.
--
--   GamepadSkin.Layout(theme, db, request)  out of combat only. Does nothing until the player
--                                           turns the controller interface on, then calls request.
--   GamepadSkin.Paint(theme, db)            textures, colours, options; safe in combat
--   GamepadSkin.SetCalm(light, smoke, frames)  1: as painted, less: darker art, fainter smoke, darker frames
--   GamepadSkin.Restore()                   Blizzard's look again
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local GamepadSkin = {}
ns.GamepadSkin = GamepadSkin

-- The texture shows more than the group: measures from tools/art/pyart/pad.py.
local COVER_X, COVER_Y = 320 / 266, 160 / 86
local SMOKE, SMOKE_INSET = 0.16, 9 -- four groups stand close together: more of it and they run into each other
local FRAME_OUTSET, GLOW_OUTSET = 1, 6
local EMPTY_ALPHA = 0.55
local COUNT_SIZE = 13
local HALF = 4 -- buttons 1 to 4 are square, 5 to 8 are round

local bars = {}    -- Blizzard's group -> our art
local buttons = {} -- Blizzard's button -> our textures
local active, watching, managerHooked = false, false, false
local theme, db
local calmLight, calmSmoke, calmFrames = 1, 1, 1

local function IsControllerOn()
	return InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() and true or false
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------

local function Outset(texture, anchor, by)
	texture:SetPoint("TOPLEFT", anchor, "TOPLEFT", -by, by)
	texture:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", by, -by)
end

local TINTED = {
	"PushedTexture", "CheckedTexture", "SpellHighlightTexture",
	"SquareShadowFocus", "CircleShadowFocus",
}

local function Tint(region)
	if not region then return end
	local r, g, b = Skin.Color(theme, "glow")
	region:SetDesaturated(true)
	-- No alpha: Blizzard's animations control it.
	region:SetVertexColor(r, g, b)
end

local function Untint(region)
	if not region then return end
	region:SetDesaturated(false)
	region:SetVertexColor(1, 1, 1)
end

-- Under the mouse only the frame around the icon lights up. Blizzard picks its own art for each shape again
-- and again, so the last one is kept for the way back.
local function Ring(button, own)
	local ring = button.HighlightTexture
	if not ring then return end
	own.hoverArt = ring:GetAtlas() or own.hoverArt
	local path = Skin.Texture(theme, own.round and "padButton" or "buttonHover")
	if not path then
		Tint(ring)
		return
	end
	ring:SetTexture(path)
	ring:SetTexCoord(0, own.round and 0.5 or 1, 0, 1)
	ring:SetBlendMode(own.round and "ADD" or "BLEND")
	-- The ring of the square buttons already has its color.
	if own.round then Tint(ring) else Untint(ring) end
	ring:ClearAllPoints()
	Outset(ring, button, FRAME_OUTSET)
	own.ringed = true
end

local function Unring(button, own)
	local ring = button.HighlightTexture
	if not ring then return end
	Untint(ring)
	if not own.ringed then return end
	own.ringed = nil
	ring:SetTexCoord(0, 1, 0, 1)
	ring:SetBlendMode("BLEND")
	if own.hoverArt then ring:SetAtlas(own.hoverArt) end
	ring:ClearAllPoints()
	ring:SetAllPoints(button)
end

-- Blizzard sets its art again whenever a group grows, shrinks or a button is pressed.
local function Dress(button)
	local own = buttons[button]
	if not (active and own) then return end
	local normal = button:GetNormalTexture()
	if normal then normal:SetAlpha(0) end
	for _, key in ipairs(TINTED) do Tint(button[key]) end
	-- As on the other bars: a pressed button lights up without the color of the theme.
	if button.PushedTexture then button.PushedTexture:SetVertexColor(0.85, 0.85, 0.85) end
	Ring(button, own)
end

local function IsEmpty(button)
	-- Jump, interact, back and inspect have no action but an icon of their own.
	if button.SpecialActionIcon and button.SpecialActionIcon:IsShown() then return false end
	local shown, texture = button.icon:IsShown(), button.icon:GetTexture()
	if Skin.IsSecret(shown) or Skin.IsSecret(texture) then return false end
	return not shown or not texture
end

local function Refresh(button)
	local own = buttons[button]
	if not (active and own) then return end
	local empty = IsEmpty(button)
	own.border:SetAlpha(empty and EMPTY_ALPHA or 1)
	own.depth:SetEmpty(empty)
	if empty then own.range:Hide() end
end

local function OnRange(button, checksRange, inRange)
	local own = buttons[button]
	if not (active and own) then return end
	local out = false
	if db.rangeTint and not Skin.IsSecret(checksRange) and not Skin.IsSecret(inRange) then
		out = checksRange and not inRange and true or false
	end
	own.range:SetShown(out)
end

local function SyncGlow(button)
	local own = buttons[button]
	if not own then return end
	local ours = active and db.glow and own.glowPath and ns.ButtonSkin.HasDefaultAlert(button) and true or false
	local alert = button.SpellActivationAlert
	if alert and ours then
		alert:SetAlpha(0)
		own.alertHidden = true
	elseif alert and own.alertHidden then
		alert:SetAlpha(1)
		own.alertHidden = nil
	end
	own.glow:SetShown(ours)
	Aura.Play(own.pulse, ours)
end

local HOOKS = {
	SetShapeToSquare = Dress,
	SetShapeToCircle = Dress,
	Update = Refresh,
	UpdateState = Refresh,
	RefreshRange = OnRange,
}

local function AttachButton(button, round)
	if buttons[button] or not button.icon then return end
	local own = {
		round = round,
		border = button:CreateTexture(nil, "OVERLAY", nil, -1),
		range = button:CreateTexture(nil, "ARTWORK", nil, 0),
		glow = button:CreateTexture(nil, "OVERLAY", nil, 6),
		depth = ns.Depth.New(button, round),
		ledger = Skin.NewLedger(),
	}
	buttons[button] = own
	Outset(own.border, button, FRAME_OUTSET)
	Outset(own.glow, button, GLOW_OUTSET)
	Outset(own.depth.rim, button, FRAME_OUTSET)
	own.depth:Around(button, GLOW_OUTSET)
	own.range:SetAllPoints(button)
	own.range:SetColorTexture(unpack(ns.ButtonSkin.RANGE))
	local mask = round and button.CircleMask or button.SquareMask
	if mask then own.range:AddMaskTexture(mask) end
	own.range:Hide()
	own.glow:Hide()
	own.pulse = Aura.Pulse(own.glow)
	Aura.SetPulse(own.pulse, 1, 0.5, 0.6)
	for method, handler in pairs(HOOKS) do
		if button[method] then hooksecurefunc(button, method, handler) end
	end
end

local function Shade(own)
	own.border:SetVertexColor(calmFrames, calmFrames, calmFrames)
	own.depth.rim:SetVertexColor(calmFrames, calmFrames, calmFrames)
end

local function PaintButton(button, own)
	Shade(own)
	-- One picture: the round frame on the left, its glow on the right.
	local pair = own.round and Skin.Texture(theme, "padButton")
	local border = pair or not own.round and Skin.Texture(theme, "buttonBorder") or nil
	own.glowPath = pair or not own.round and Skin.Texture(theme, "buttonGlow") or nil
	own.border:SetShown(border ~= nil)
	if border then
		own.border:SetTexture(border)
		own.border:SetTexCoord(0, own.round and 0.5 or 1, 0, 1)
	end
	own.depth:Paint(border, db.depth and border ~= nil)
	if own.glowPath then
		own.glow:SetTexture(own.glowPath)
		own.glow:SetTexCoord(own.round and 0.5 or 0, 1, 0, 1)
	end
	if not db.rangeTint then own.range:Hide() end
	own.ledger:RestoreAll()
	if db.clearText and button.Count then ns.ButtonSkin.Sharpen(button.Count, own.ledger, math.floor(COUNT_SIZE * (db.textSize or 1) + 0.5)) end
	Dress(button)
	Refresh(button)
	SyncGlow(button)
end

---------------------------------------------------------------------------
-- Groups
---------------------------------------------------------------------------

local function Fit(art)
	local width, height = art.frame:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) or width <= 1 or height <= 1 then return end
	art.wrap:SetSize(width * COVER_X, height * COVER_Y)
end

local function AttachBar(bar)
	if bars[bar] then return end
	-- A child of the group: it hides and fades with it. In the lowest strata, the art of the group
	-- in use stays below the buttons of its neighbours and below the experience bar.
	local frame = CreateFrame("Frame", nil, bar)
	frame:EnableMouse(false)
	Skin.ToGround(frame)
	frame:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 2))
	frame:SetAllPoints(bar)
	local art = { frame = frame, ground = frame:CreateTexture(nil, "BACKGROUND", nil, -8), wrap = frame:CreateTexture(nil, "BORDER") }
	art.wrap:SetPoint("CENTER")
	art.ground:SetAllPoints(art.wrap)
	art.ground:SetTexture(Aura.MEDIA .. "PadGround.tga")
	art.aura = Aura.New(frame, { smoke = SMOKE })
	art.aura.frame:SetFrameLevel(frame:GetFrameLevel())
	art.aura.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", SMOKE_INSET, -SMOKE_INSET)
	art.aura.frame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -SMOKE_INSET, SMOKE_INSET)
	frame:SetScript("OnSizeChanged", function() Fit(art) end)
	bars[bar] = art
	function art:SetBorderAlpha(alpha) self.frame:SetAlpha(alpha) end
	if ns.Borders then ns.Borders:Watch(art) end
	Fit(art)
	for i, button in ipairs(bar.actionButtons) do AttachButton(button, i > HALF) end
end

local function Calm(art)
	art.wrap:SetVertexColor(calmLight, calmLight, calmLight)
	art.aura:SetCalm(calmLight, calmSmoke)
end

local function PaintBar(bar, art)
	local wrap = db.wrap and Skin.Texture(theme, "padWrap")
	art.frame:Show()
	art.wrap:SetShown(wrap and true or false)
	if wrap then art.wrap:SetTexture(wrap) end
	-- The same dark tone as the ground of the other bars.
	local r, g, b = Skin.Color(theme, "primary")
	art.ground:SetVertexColor(0.03 + 0.05 * r, 0.03 + 0.05 * g, 0.03 + 0.05 * b, 0.92)
	art.ground:SetShown(not db.hideGround)
	art.aura:Paint(theme, { motion = db.motion })
	art.aura:SetShown(db.sideArt)
	Tint(bar.BackgroundFocus)
	Calm(art)
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function GamepadSkin.Paint(newTheme, newDB)
	theme, db = newTheme, newDB
	if not active then return end
	for bar, art in pairs(bars) do PaintBar(bar, art) end
	for button, own in pairs(buttons) do PaintButton(button, own) end
end

function GamepadSkin.SetCalm(light, smoke, frames)
	calmLight, calmSmoke, calmFrames = light, smoke, frames
	for _, art in pairs(bars) do Calm(art) end
	for _, own in pairs(buttons) do Shade(own) end
end

local function OnAlert(_, button)
	SyncGlow(button)
end

function GamepadSkin.Layout(newTheme, newDB, request)
	theme, db = newTheme, newDB
	local main = GamepadMainActionBarFrame
	local groups = main and main.PageUnit and main.PageUnit.actionBars
	if not groups then return end
	if not watching then
		watching = true
		main:HookScript("OnShow", request)
	end
	if not next(bars) and not IsControllerOn() then return end
	for _, bar in pairs(groups) do
		if bar.actionButtons then AttachBar(bar) end
	end
	if not managerHooked and ActionButtonSpellAlertManager then
		managerHooked = true
		hooksecurefunc(ActionButtonSpellAlertManager, "ShowAlert", OnAlert)
		hooksecurefunc(ActionButtonSpellAlertManager, "HideAlert", OnAlert)
	end
	active = true
	GamepadSkin.Paint(theme, db)
end

function GamepadSkin.Restore()
	if not active then return end
	active = false
	for bar, art in pairs(bars) do
		art.aura:SetShown(false)
		art.frame:Hide()
		Untint(bar.BackgroundFocus)
	end
	for button, own in pairs(buttons) do
		own.border:Hide()
		own.depth:Paint(nil, false)
		own.range:Hide()
		SyncGlow(button)
		local normal = button:GetNormalTexture()
		if normal then normal:SetAlpha(1) end
		for _, key in ipairs(TINTED) do Untint(button[key]) end
		Unring(button, own)
		own.ledger:RestoreAll()
	end
end
