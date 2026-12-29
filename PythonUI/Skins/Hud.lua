-- Component "hud": the art of the theme on the smaller parts of the screen: the titles of the quest tracker, buffs
-- and debuffs, the bars for breath and fatigue, and what pops up for loot, achievements and a new level.
--
-- Everything stays where the game puts it, with its size, its clicks and its tooltips.
local _, ns = ...
local Skin, Aura, Art = ns.Skin, ns.Aura, ns.WindowArt

local LAYOUT_KEY = "hud.layout"
local GONE = 0.001            -- an animation of the game sets the alpha of some pictures again, but never their scale
local LINE = "Interface\\Buttons\\WHITE8X8"

-- Quest tracker: size of the plate, room for the button at the right, how far the emblem lies outside, start of the text
local TITLE, SECTION = 40, 34
local BUTTON_ROOM, TITLE_OUT = 20, 8
local BAR = 0.46              -- height of the bar inside of a plate

-- Buffs: the button frame around its opening, and the light in the color of a debuff
local BORDER, GLOW = 128 / 104, 1.5
local KINDS = {
	magic = { 0.25, 0.65, 1 }, curse = { 0.7, 0.2, 1 }, disease = { 0.85, 0.55, 0.1 }, poison = { 0.2, 0.9, 0.2 },
	bleed = { 1, 0.15, 0.15 }, default = { 1, 0.1, 0.1 }, enchant = { 0.75, 0.3, 1 },
}
local SIGNS = { magic = "Magic", curse = "Curse", disease = "Disease", poison = "Poison", bleed = "Bleed" }
local SIGN = 13
local TIME_BELOW, TIME_BESIDE = 2, 4 -- the art is larger than the icon: the time moves out of it by this much

-- Timers, like the cast bar
local OUTSET, TEXT_HEIGHT = 3, 14
local TIMER_BORDER, TIMER_SMOKE, TIMER_EMBLEM = 0.36, 0.36, 34

-- Pop-ups: system of the game -> the box that its own picture fills (left, top, right, bottom), its pictures and
-- the texts that are black on parchment
local TOAST = { 12, -12, -12, 12 }
local ALERTS = {
	LootAlertSystem = { box = TOAST, art = { "Background", "PvPBackground", "RatedPvPBackground", "BGAtlas" } },
	LootUpgradeAlertSystem = { box = TOAST, art = { "Background" } },
	NewPetAlertSystem = { box = TOAST, art = { "Background" } },
	NewMountAlertSystem = { box = TOAST, art = { "Background" } },
	NewToyAlertSystem = { box = TOAST, art = { "Background" } },
	MoneyWonAlertSystem = { box = { 6, -6, -6, 6 }, art = { "Background" } },
	HonorAwardedAlertSystem = { box = { 6, -6, -6, 6 }, art = { "Background" } },
	AchievementAlertSystem = { box = { 14, -14, -14, 14 }, art = { "Background" }, dark = { "Unlocked" } },
	CriteriaAlertSystem = { box = { 30, -10, -6, 10 }, art = { "Background" }, dark = { "Unlocked" } },
}
local FLASHES = { "glow", "shine" } -- in the shape of the game's own picture
local ALERT_BORDER, ALERT_CREST = 0.36, 0.2
local CREST, CREST_Y, CREST_TIME = 62, 24, 0.8

local Hud = {
	id = "hud",
	title = "Quest Tracker, Buffs and Alerts",
	defaults = { enabled = true, scale = 1, tracker = true, buffs = true, timers = true, alerts = true, smoke = true, motion = true },
	options = {
		{ key = "tracker", label = "Quest tracker titles", type = "toggle" },
		{ key = "buffs", label = "Frames around buffs and debuffs", type = "toggle",
			tooltip = "Debuffs keep a light in the color of their kind: blue magic, purple curse, orange disease, green poison, red for the rest." },
		{ key = "timers", label = "Breath and fatigue bars", type = "toggle" },
		{ key = "alerts", label = "Loot, achievement and level-up messages", type = "toggle" },
		{ key = "smoke", label = "Smoke around the bars", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local ledger = Skin.NewLedger()
local titles, icons, timers, alerts, banner = {}, {}, {}, {}, nil
local hooked = {}

local function Once(target, method, fn)
	if not (target and target[method]) then return end
	hooked[target] = hooked[target] or {}
	if hooked[target][method] then return end
	hooked[target][method] = true
	hooksecurefunc(target, method, fn)
end

-- Hides a picture that the game itself fades in and out.
local function Vanish(region, gone)
	if not region then return end
	if gone then
		ledger:Save(region, "scale")
		region:SetScale(GONE)
	else
		ledger:Restore(region)
	end
end

---------------------------------------------------------------------------
-- Quest tracker
---------------------------------------------------------------------------

local function PaintTitle(header, size)
	if not (header and header.Background and header.Text) then return end
	local on = active and db.tracker and Skin.Texture(theme, "windowHeader") ~= nil
	local own = titles[header]
	if not own then
		if not on then return end
		own = { pieces = Art.CreateHeader(header, size) }
		local first, _, last = unpack(own.pieces)
		first:SetPoint("LEFT", -TITLE_OUT, 0)
		last:SetPoint("RIGHT", -BUTTON_ROOM, 0)
		-- The plate is hollow. Its ground keeps the title readable in front of a bright sky.
		own.ground = header:CreateTexture(nil, "BACKGROUND", nil, 0)
		own.ground:SetPoint("TOPLEFT", first, "LEFT", size / 2, size * BAR / 2)
		own.ground:SetPoint("BOTTOMRIGHT", last, "LEFT", size / 3, -size * BAR / 2)
		own.ground:SetTexCoord(0.25, 0.75, 0.4, 0.5)
		titles[header] = own
	end
	Art.PaintNine(own.pieces, on and Skin.Texture(theme, "windowHeader"))
	own.ground:SetShown(on)
	if on then own.ground:SetTexture(Skin.Texture(theme, "windowPanel")) end
	Vanish(header.Background, on)
	if on then
		ledger:Save(header.Text, "points")
		header.Text:ClearAllPoints()
		header.Text:SetPoint("LEFT", header, "LEFT", size - TITLE_OUT + 5, 0)
	else
		ledger:Restore(header.Text)
	end
end

local function PaintTracker()
	local tracker = ObjectiveTrackerFrame
	if not tracker then return end
	PaintTitle(tracker.Header, TITLE)
	for _, module in ipairs(tracker.modules or {}) do PaintTitle(module.Header, SECTION) end
end

---------------------------------------------------------------------------
-- Buffs and debuffs
---------------------------------------------------------------------------

-- The kind of a debuff from the picture that the game has chosen for it, nil: it may not be read
local function KindOf(border)
	local atlas = border.GetAtlas and border:GetAtlas()
	if Skin.IsSecret(atlas) or type(atlas) ~= "string" then return end
	local kind, sign = atlas:lower():match("^ui%-debuff%-border%-(%a+)%-(%a+)$")
	if kind and KINDS[kind] then return kind, sign == "icon" end
end

local function PaintIcon(button)
	local own = icons[button]
	if not own then return end
	local on = active and db.buffs and Skin.Texture(theme, "buttonBorder") ~= nil
	local kind, sign, frame
	if on then
		if button.auraType == "Debuff" or button.auraType == "DeadlyDebuff" then
			kind, sign = KindOf(button.DebuffBorder)
			frame = button.DebuffBorder
			on = kind ~= nil -- else the game's own frame stays, with its color
		elseif button.auraType == "TempEnchant" then
			kind, frame = "enchant", button.TempEnchantBorder
		end
	end
	for _, border in ipairs({ button.DebuffBorder, button.TempEnchantBorder }) do
		Art.Hide(border, on and border == frame)
	end
	own.border:SetShown(on)
	local glow = on and kind and Skin.Texture(theme, "buttonGlow") or nil
	own.glow:SetShown(glow ~= nil)
	own.sign:SetShown(on and sign and SIGNS[kind] ~= nil or false)
	if not on then return end
	own.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
	if glow then
		own.glow:SetTexture(glow)
		own.glow:SetDesaturated(true)
		own.glow:SetVertexColor(unpack(KINDS[kind]))
	end
	if sign and SIGNS[kind] then own.sign:SetAtlas("RaidFrame-Icon-Debuff" .. SIGNS[kind]) end
end

local function AttachIcon(button)
	if icons[button] or button.isAuraAnchor or not (button.Icon and button.DebuffBorder and button.CreateTexture) then return end
	local width = button.Icon:GetWidth()
	if Skin.IsSecret(width) or not width or width < 1 then width = 30 end
	local function Layer(level, size, blend)
		local texture = button:CreateTexture(nil, "OVERLAY", nil, level)
		texture:SetPoint("CENTER", button.Icon, "CENTER", 0, 0)
		texture:SetSize(size, size)
		if blend then texture:SetBlendMode(blend) end
		texture:Hide()
		return texture
	end
	-- Below the number of stacks
	icons[button] = { border = Layer(-3, width * BORDER), glow = Layer(-2, width * GLOW, "ADD"), sign = Layer(-1, SIGN) }
	icons[button].sign:ClearAllPoints()
	icons[button].sign:SetPoint("CENTER", button.Icon, "TOPRIGHT", -3, -3)
	Once(button, "UpdateAuraType", PaintIcon)
	Once(button, "Update", PaintIcon)
end

-- The same places as in the game's AuraContainerMixin:UpdateGridLayout, only further out
local function PlaceTimes(container)
	local on = active and db.buffs and Skin.Texture(theme, "buttonBorder") ~= nil
	local across = container.isHorizontal
	local back = container.addIconsToRight
	if across then back = container.addIconsToTop end
	local point, side = across and "TOP" or "RIGHT", across and "BOTTOM" or "LEFT"
	local x, y = across and 0 or -TIME_BESIDE, across and -TIME_BELOW or 0
	if back then point, side, x, y = side, point, -x, -y end
	if not on then x, y = 0, 0 end
	for _, button in ipairs(container:GetParent().auraFrames or {}) do
		local time = icons[button] and button.Duration
		if time then
			time:SetDrawLayer(on and "OVERLAY" or "BACKGROUND", on and 7 or 0) -- in front of our art
			time:ClearAllPoints()
			time:SetPoint(point, button.Icon, side, x, y)
		end
	end
end

local function PaintBuffs()
	for _, name in ipairs({ "BuffFrame", "DebuffFrame", "ExternalDefensivesFrame" }) do
		local frame = _G[name]
		for _, button in ipairs(frame and frame.auraFrames or {}) do
			if active and db.buffs then AttachIcon(button) end
			PaintIcon(button)
		end
		local container = frame and frame.AuraContainer
		if container then
			if active and db.buffs then Once(container, "UpdateGridLayout", PlaceTimes) end
			PlaceTimes(container)
		end
	end
end

---------------------------------------------------------------------------
-- Breath and fatigue
---------------------------------------------------------------------------

local function PaintFill(timer)
	local own, bar = timers[timer], timer.StatusBar
	local fill = own and bar:GetStatusBarTexture()
	if not fill then return end
	local on = active and db.timers
	if on then
		fill:SetDesaturated(true)
		bar:SetStatusBarColor(Skin.Color(theme, "glow"))
	elseif own.filled then
		fill:SetDesaturated(false)
		bar:SetStatusBarColor(1, 1, 1)
	end
	own.filled = on
end

local function PaintTimer(timer)
	local bar = timer.StatusBar
	if not bar then return end
	local on = active and db.timers
	local own = timers[timer]
	if not own then
		if not on then return end
		local aura = Aura.New(timer, { smoke = TIMER_SMOKE, border = TIMER_BORDER, flanks = TIMER_EMBLEM })
		aura.frame:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
		aura.frame:SetPoint("TOPLEFT", bar, "TOPLEFT", -OUTSET, OUTSET)
		aura.frame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", OUTSET, -OUTSET - TEXT_HEIGHT)
		local ground = aura.frame:CreateTexture(nil, "ARTWORK", nil, 7)
		ground:SetPoint("TOPLEFT", aura.frame, "TOPLEFT", 1, -1)
		ground:SetPoint("BOTTOMRIGHT", aura.frame, "BOTTOMRIGHT", -1, 1)
		own = { aura = aura, ground = ground }
		timers[timer] = own
		Once(timer, "Setup", PaintFill)
	end
	Art.Hide(timer.Border, on)
	Art.Hide(timer.TextBorder, on)
	own.aura:SetShown(on)
	if on then
		own.aura:SetScale(artScale)
		own.aura:Paint(theme, { motion = db.motion, smoke = db.smoke, flanks = true })
		local r, g, b = Skin.Color(theme, "primary")
		own.ground:SetColorTexture(0.03 + 0.05 * r, 0.03 + 0.05 * g, 0.03 + 0.05 * b, 0.88)
	end
	PaintFill(timer)
end

local function PaintTimers()
	for _, timer in ipairs(MirrorTimerContainer and MirrorTimerContainer.mirrorTimers or {}) do PaintTimer(timer) end
end

---------------------------------------------------------------------------
-- Pop-ups
---------------------------------------------------------------------------

local function PaintAlert(alert)
	local own = alerts[alert]
	local kind = own and own.kind
	if not kind then
		for name, entry in pairs(ALERTS) do
			if _G[name] ~= nil and alert.queue == _G[name] then kind = entry end
		end
		if not kind then return end
	end
	-- Achievements of the guild have a picture and an order of their own.
	local on = active and db.alerts and not (alert.GuildBorder and alert.GuildBorder:IsShown())
	if not own then
		if not on then return end
		local aura = Aura.New(alert, { smoke = 0.3, border = ALERT_BORDER, keep = true })
		local frame, box = aura.frame, kind.box
		frame:SetFrameLevel(math.max(0, alert:GetFrameLevel() - 1))
		frame:SetPoint("TOPLEFT", alert, "TOPLEFT", box[1], box[2])
		frame:SetPoint("BOTTOMRIGHT", alert, "BOTTOMRIGHT", box[3], box[4])
		own = { kind = kind, aura = aura }
		own.ground = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
		own.ground:SetAllPoints(frame)
		own.ground:SetTexCoord(0.25, 0.75, 0.25, 0.75) -- the calm middle of windowPanel
		own.crest = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
		own.crest:SetSize(58, 58)
		own.crest:SetPoint("RIGHT", frame, "RIGHT", -8, 0)
		own.crest:SetAlpha(ALERT_CREST)
		alerts[alert] = own
	end
	own.aura:SetShown(on)
	for _, name in ipairs(kind.art) do Art.Hide(alert[name], on) end
	for _, name in ipairs(FLASHES) do Vanish(alert[name], on) end
	for _, name in ipairs(kind.dark or {}) do
		local text = alert[name]
		if text and on then
			own[name] = own[name] or { text:GetTextColor() }
			local r, g, b = Skin.Color(theme, "glow")
			text:SetTextColor(r + (1 - r) * 0.4, g + (1 - g) * 0.4, b + (1 - b) * 0.4)
		elseif text and own[name] then
			text:SetTextColor(unpack(own[name]))
			own[name] = nil
		end
	end
	if not on then return end
	own.aura:SetScale(artScale)
	own.aura:Paint(theme, { smoke = false })
	own.ground:SetTexture(Skin.Texture(theme, "windowPanel"))
	local crest = Skin.Texture(theme, "windowCrest")
	own.crest:SetTexture(crest)
	own.crest:SetShown(crest ~= nil and not alert.Shield) -- the points of an achievement are there
end

-- A new level, a flight path, an area: two golden lines around the text
local function PaintBanner(frame, tint)
	local on = active and db.alerts
	for _, line in ipairs({ frame.GLine, frame.GLine2 }) do
		-- A color that the game wants means something.
		local ours = on and not tint
		line:SetDesaturated(ours)
		if ours then
			line:SetVertexColor(Skin.Color(theme, "glow"))
		elseif not tint then
			line:SetVertexColor(1, 1, 1)
		end
	end
end

local function AttachBanner()
	local frame = EventToastManagerFrame
	if not (frame and frame.GLine and frame.GLine2) then return end
	if not banner then
		if not (active and db.alerts) then return end
		banner = CreateFrame("Frame", nil, frame)
		banner.ignoreInLayout = true -- the frame of the game measures itself by what is in it
		banner:EnableMouse(false)
		banner:SetSize(CREST, CREST)
		banner:SetPoint("CENTER", frame, "TOP", 0, CREST_Y)
		banner.crest = banner:CreateTexture(nil, "ARTWORK")
		banner.crest:SetAllPoints(banner)
		banner:Hide()
		banner.rise = banner:CreateAnimationGroup()
		local alpha = banner.rise:CreateAnimation("Alpha")
		alpha:SetFromAlpha(0)
		alpha:SetToAlpha(1)
		alpha:SetDuration(CREST_TIME)
		Once(frame, "SetColorTint", PaintBanner)
		Once(frame, "Reset", function() banner:Hide() end)
		Once(frame, "PlayAnim", function()
			local shown = active and db.alerts and frame.shouldAnim and Skin.Texture(theme, "windowCrest") ~= nil or false
			banner:SetShown(shown)
			if shown then banner.rise:Play() end
		end)
	end
	banner.crest:SetTexture(Skin.Texture(theme, "windowCrest"))
	if not (active and db.alerts) then banner:Hide() end
	PaintBanner(frame)
end

local function PaintAlerts()
	if active and db.alerts then Once(AlertFrame, "AddAlertFrame", function(_, alert) PaintAlert(alert) end) end
	for alert in pairs(alerts) do PaintAlert(alert) end
	AttachBanner()
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if active then
		-- Parts of the tracker come later: professions, achievements, scenarios.
		Once(ObjectiveTrackerFrame, "AddModule", function(_, module) PaintTitle(module.Header, SECTION) end)
	end
	PaintTracker()
	PaintBuffs()
	PaintTimers()
	PaintAlerts()
end

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Hud:OnInitialize(savedOptions)
	db = savedOptions
end

function Hud:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Hud:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function Hud:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(Hud)
