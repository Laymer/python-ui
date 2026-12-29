-- Component "combat": three short signals in the art of the specialization, each with a switch of its own.
--
--   ready    a flash on an ability button when its cooldown is over, for longer cooldowns only
--   health   smoke along the edges of the screen, together with the game's own warning for low health
--   stun     a dark panel with border and smoke around the game's stun alert; text, icon and time stay
--
-- In combat the game keeps health and cooldowns secret. Nothing here reads them: the game's own warnings bring
-- the art along when they appear, and the length of a cooldown goes from the game straight into the strength of
-- the flash (a curve turns it into 0 or 1).
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "combat.layout"

local Combat = {
	id = "combat",
	title = "Combat Signals",
	defaults = { enabled = true, scale = 1, ready = true, seconds = 20, health = true, stun = true, motion = true },
	options = {
		{ key = "ready", label = "Flash when an ability is ready again", type = "toggle" },
		{ key = "seconds", label = "Only for cooldowns of at least this many seconds", type = "slider", min = 5, max = 180, step = 5 },
		{ key = "health", label = "Smoke around the screen at low health", type = "toggle",
			tooltip = "Comes and goes with the game's own red warning. If you have turned that off in the game, there is no smoke either." },
		{ key = "stun", label = "Art around the stun alert", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local enabled = false
local artScale = 1

---------------------------------------------------------------------------
-- Ability ready
---------------------------------------------------------------------------

local LOOK = 0.1                  -- seconds. The game tells about cooldowns several times for one key
local RISE, FALL, BRIGHT = 0.12, 0.65, 0.85
local flashes = {}                -- button -> its flash
local curve, curveSeconds
local planned, broken = false, false
local AT_ONCE = 12                -- buttons for each picture: all bars together would cost a noticeable moment
local again = false               -- the game has told something new while a look was on its way
local order, sizes, count, nextOne = {}, {}, 0, 1

local function Curve()
	if curve and curveSeconds == db.seconds then return curve end
	if not (C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return end
	curve, curveSeconds = C_CurveUtil.CreateCurve(), db.seconds
	curve:SetType(Enum.LuaCurveType.Step)
	curve:AddPoint(0, 0)
	curve:AddPoint(db.seconds - 0.5, 1) -- talents and lag make some a little shorter
	return curve
end

local function Move(group, kind, order, seconds)
	local animation = group:CreateAnimation(kind)
	animation:SetOrder(order)
	animation:SetDuration(seconds)
	animation:SetSmoothing("IN_OUT")
	return animation
end

local function PaintFlash(flash)
	flash.texture:SetTexture(Skin.Texture(theme, "buttonGlow"))
	local bright = Skin.Light(BRIGHT)
	flash.rise:SetToAlpha(bright)
	flash.fall:SetFromAlpha(bright)
end

local function CreateFlash(button, size)
	-- The holder carries the strength, which may be secret, the picture in it the animation.
	local holder = CreateFrame("Frame", nil, button)
	holder:SetFrameLevel(button:GetFrameLevel() + 4)
	holder:SetPoint("CENTER", button, "CENTER", 0, 0)
	holder:SetSize(size, size)
	holder:EnableMouse(false)
	local texture = holder:CreateTexture(nil, "OVERLAY")
	texture:SetAllPoints(holder)
	texture:SetBlendMode("ADD")
	texture:SetAlpha(0)
	local flash = { holder = holder, texture = texture, group = texture:CreateAnimationGroup() }
	flash.rise, flash.fall = Move(flash.group, "Alpha", 1, RISE), Move(flash.group, "Alpha", 2, FALL)
	flash.rise:SetFromAlpha(0)
	flash.fall:SetToAlpha(0)
	local shrink = Move(flash.group, "Scale", 1, RISE)
	shrink:SetOrigin("CENTER", 0, 0)
	shrink:SetScaleFrom(1.18, 1.18)
	shrink:SetScaleTo(1, 1)
	-- An invisible clock of our own: it tells when the time is over, without the global cooldown.
	local clock = CreateFrame("Cooldown", nil, holder, "CooldownFrameTemplate")
	clock:SetAllPoints(holder)
	clock:EnableMouse(false)
	clock:SetDrawSwipe(false)
	clock:SetDrawEdge(false)
	clock:SetDrawBling(false)
	clock:SetHideCountdownNumbers(true)
	clock.noCooldownCount = true -- addons that write numbers on cooldowns leave it alone
	clock:SetScript("OnCooldownDone", function()
		if not (enabled and db.ready) or flash.strength == nil then return end
		holder:SetAlpha(flash.strength)
		flash.group:Stop()
		flash.group:Play()
	end)
	flash.clock = clock
	PaintFlash(flash)
	return flash
end

local function LookAtButton(button, size)
	local action = button.action
	if type(action) ~= "number" or Skin.IsSecret(action) or action < 1 or not button:IsVisible() then return end
	local flash = flashes[button]
	if not flash then
		if InCombatLockdown() then return end
		flash = CreateFlash(button, size)
		flashes[button] = flash
	end
	if not HasAction(action) then
		flash.strength = nil
		flash.clock:Clear()
		return
	end
	local duration = C_ActionBar.GetActionCooldownDuration(action, true)
	local over = duration:IsZero()
	if Skin.IsSecret(over) or not over then flash.strength = duration:EvaluateTotalDuration(Curve()) end
	flash.clock:SetCooldownFromDurationObject(duration, true)
end

local function Collect(button, size)
	if not button:IsVisible() then return end
	count = count + 1
	order[count], sizes[count] = button, size
end

local PlanLook

local function LookAtSome()
	local last = math.min(count, nextOne + AT_ONCE - 1)
	while nextOne <= last do
		local i = nextOne
		nextOne = i + 1
		LookAtButton(order[i], sizes[i])
	end
end

local function GoOn()
	if broken or not (enabled and db.ready) then planned, again = false, false return end
	local ok, message = pcall(LookAtSome)
	if not ok then
		broken, planned = true, false -- told once, not with every key
		ns:Report("combat", message)
	elseif nextOne <= count then
		C_Timer.After(0, GoOn)
	else
		planned = false
		if again then PlanLook() end
	end
end

local function LookAtButtons()
	count, nextOne, again = 0, 1, false
	if broken or not (enabled and db.ready) or not Curve()
		or not (C_ActionBar and C_ActionBar.GetActionCooldownDuration and HasAction) then
		planned = false
		return
	end
	ns.ButtonSkin.Each(Collect)
	GoOn()
end

function PlanLook()
	if planned then again = true return end
	if broken or not (enabled and db.ready) then return end
	planned = true
	C_Timer.After(LOOK, LookAtButtons)
end

---------------------------------------------------------------------------
-- Low health
---------------------------------------------------------------------------

local PERIOD = 235                -- units of one repeat of barSmoke in its own size, as in Smoke.lua
local DEEP, OWN_HEIGHT = 0.17, 58 -- how far the smoke reaches in, compared with the height of the screen
local BEYOND = 0.12               -- this part of it lies outside, so that its roots touch the edge
local STEP, FADE = 1 / 20, 0.6
local GUARD = 6 / 256             -- empty border of each row of the picture
local ROWS = { { row = 0, speed = 11, alpha = 0.7 }, { row = 1, speed = 21, alpha = 0.55 } }
-- Which corners of the picture go to upper left, lower left, upper right, lower right. Along: first and last,
-- across: tip (1) and root (2). The roots are at the edge of the screen.
local EDGES = {
	{ "BOTTOMLEFT", "BOTTOMRIGHT", { 1, 1, 1, 2, 2, 1, 2, 2 }, x = 0, y = -1 },
	{ "TOPLEFT", "TOPRIGHT", { 1, 2, 1, 1, 2, 2, 2, 1 }, x = 0, y = 1 },
	{ "TOPLEFT", "BOTTOMLEFT", { 1, 2, 2, 2, 1, 1, 2, 1 }, x = -1, y = 0 },
	{ "TOPRIGHT", "BOTTOMRIGHT", { 1, 1, 2, 1, 1, 2, 2, 2 }, x = 1, y = 0 },
}
local screen

local function DrawSmoke()
	local along, across = screen.along, screen.across
	for _, piece in ipairs(screen.pieces) do
		local corner, row = piece.corners, piece.row
		along[1] = piece.from - (screen.time * row.speed * screen.speed / PERIOD) % 1
		along[2] = along[1] + piece.length
		across[1], across[2] = row.row / 2 + GUARD, (row.row + 1) / 2 - GUARD
		piece.texture:SetTexCoord(along[corner[1]], across[corner[2]], along[corner[3]], across[corner[4]],
			along[corner[5]], across[corner[6]], along[corner[7]], across[corner[8]])
	end
end

local function FitScreen()
	local width, height = screen.frame:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) or width < 1 or height < 1 then return end
	local deep = height * DEEP * artScale
	local period = PERIOD * deep / OWN_HEIGHT
	for _, piece in ipairs(screen.pieces) do
		local edge, texture = piece.edge, piece.texture
		local upright = edge.x ~= 0
		piece.length = (upright and height or width) / period
		if upright then texture:SetWidth(deep) else texture:SetHeight(deep) end
		for i = 1, 2 do
			texture:SetPoint(edge[i], screen.frame, edge[i], edge.x * deep * BEYOND, edge.y * deep * BEYOND)
		end
	end
	DrawSmoke()
end

local function CreateScreen()
	local frame = CreateFrame("Frame", nil, LowHealthFrame)
	frame:SetAllPoints(LowHealthFrame)
	frame:EnableMouse(false)
	Skin.ToGround(frame) -- behind the action bars and everything else: they matter most now
	-- The red of the game beats fast. The smoke stays steady behind it.
	frame:SetIgnoreParentAlpha(true)
	screen = { frame = frame, pieces = {}, time = math.random() * 60, wait = 0, speed = 1, along = {}, across = {} }
	for _, row in ipairs(ROWS) do
		for number, edge in ipairs(EDGES) do
			local texture = frame:CreateTexture(nil, "BACKGROUND", nil, row.row + 1)
			screen.pieces[#screen.pieces + 1] = { texture = texture, row = row, edge = edge, corners = edge[3],
				from = number * 0.37, length = 1 }
		end
	end
	screen.come = frame:CreateAnimationGroup()
	local alpha = screen.come:CreateAnimation("Alpha")
	alpha:SetFromAlpha(0)
	alpha:SetToAlpha(1)
	alpha:SetDuration(FADE)
	frame:SetScript("OnSizeChanged", FitScreen)
	frame:SetScript("OnShow", function()
		FitScreen()
		screen.come:Play()
	end)
end

local function LayoutScreen()
	local path = enabled and db.health and Skin.Texture(theme, "barSmoke") or nil
	if not LowHealthFrame or not path and not screen then return end
	if not screen then CreateScreen() end
	screen.frame:SetShown(path ~= nil)
	if not path then return end
	local style = Skin.Style(theme)
	screen.speed = style.speed
	for _, piece in ipairs(screen.pieces) do
		piece.texture:SetTexture(path, "REPEAT", "CLAMP")
		piece.texture:SetBlendMode(style.add and "ADD" or "BLEND")
		piece.texture:SetAlpha(math.min(1, piece.row.alpha * style.smoke / 0.8))
	end
	screen.frame:SetScript("OnUpdate", db.motion and function(_, elapsed)
		screen.time, screen.wait = screen.time + elapsed, screen.wait + elapsed
		if screen.wait < STEP then return end
		screen.wait = screen.wait % STEP
		DrawSmoke()
	end or nil)
	FitScreen()
end

---------------------------------------------------------------------------
-- Stun alert
---------------------------------------------------------------------------

local BORDER, SMOKE, SIDE = 0.42, 0.5, 38
local ICON = 48 * 128 / 104
local stun
local ledger = Skin.NewLedger()

local function LayoutStun()
	local host = LossOfControlFrame
	local on = enabled and db.stun and Skin.Texture(theme, "frameBorder") ~= nil
	if not host or not on and not stun then return end
	if not stun then
		-- Here the art stays in fights between players: this is where the alert matters.
		local aura = Aura.New(host, { smoke = SMOKE, border = BORDER, flanks = SIDE, keep = true })
		aura.frame:SetFrameLevel(math.max(0, host:GetFrameLevel() - 1))
		aura.frame:SetPoint("TOPLEFT", host, "TOPLEFT", -14, 6)
		aura.frame:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 14, -6)
		local ground = aura.frame:CreateTexture(nil, "BACKGROUND", nil, 2)
		ground:SetAllPoints(aura.frame)
		ground:SetTexCoord(0.25, 0.75, 0.35, 0.65) -- the calm middle of windowPanel
		local front = CreateFrame("Frame", nil, host)
		front:EnableMouse(false)
		front:SetAllPoints(host)
		front:SetFrameLevel(host:GetFrameLevel() + 3)
		local icon = front:CreateTexture(nil, "OVERLAY")
		icon:SetSize(ICON, ICON)
		icon:SetPoint("CENTER", host.Icon, "CENTER", 0, 0)
		stun = { aura = aura, ground = ground, icon = icon }
	end
	for _, region in ipairs({ host.blackBg or false, host.RedLineTop or false, host.RedLineBottom or false }) do
		if region and on then
			ledger:Save(region, "alpha")
			region:SetAlpha(0)
		elseif region then
			ledger:Restore(region)
		end
	end
	stun.aura:SetShown(on)
	stun.icon:SetShown(on and Skin.Texture(theme, "buttonBorder") ~= nil)
	if not on then return end
	stun.aura:SetScale(artScale)
	stun.aura:Paint(theme, { motion = db.motion, flanks = true })
	stun.ground:SetTexture(Skin.Texture(theme, "windowPanel"))
	stun.icon:SetTexture(Skin.Texture(theme, "buttonBorder"))
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local events

local function Layout()
	if not theme then return end
	if enabled and not events then
		events = CreateFrame("Frame")
		events:SetScript("OnEvent", PlanLook)
		for event in ([[ACTIONBAR_UPDATE_COOLDOWN ACTIONBAR_SLOT_CHANGED ACTIONBAR_PAGE_CHANGED UPDATE_BONUS_ACTIONBAR
			PLAYER_ENTERING_WORLD PLAYER_REGEN_ENABLED]]):gmatch("%S+") do
			pcall(events.RegisterEvent, events, event)
		end
	end
	for _, flash in pairs(flashes) do
		PaintFlash(flash)
		if not (enabled and db.ready) then flash.group:Stop() end
	end
	LayoutScreen()
	LayoutStun()
	PlanLook()
end

local function Request() ns:RunOutOfCombat(LAYOUT_KEY, Layout) end

function Combat:OnInitialize(savedOptions) db = savedOptions end

function Combat:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Combat:SetEnabled(on)
	enabled = on and true or false
	Request()
end

function Combat:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(Combat)
