-- Component "minimap": ring and ornament around Blizzard's minimap, themed header,
-- and a shift that keeps the ring on the screen.
local _, ns = ...

local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "minimap.layout"

-- minimapRing and minimapOrnament: 512 px canvas, 368 px round opening.
local ART_RATIO = 512 / 368
local CROWN_RATIO = 1.32   -- outer art compared with the ring
local CROWN_REACH = 1.28   -- without its empty border: what has to stay on the screen
local OUTER_RAIL = 1.09    -- the outer ring below the map ends here
local FLANK_SIZE, FLANK_X = 0.36, 0.5 -- side pieces, parts of the ring's size
local BAND_MIDDLE_RATIO = (1 + ART_RATIO) / 2

-- Blizzard's offsets from the map centre (Diel.lua, Minimap.xml).
local DIAL_X, DIAL_Y = 55, 86
local ZOOM_IN_X, ZOOM_IN_Y = 88, -68
local ZOOM_OUT_X, ZOOM_OUT_Y = 72, -84

local ZOOM_GAP = 2
local COORDS_GAP = 2
-- The ring may touch the screen edge, so addon buttons sit slightly inside its outer edge.
local ADDON_BUTTON_INSET = 12
local MAX_RETRIES = 30

local CONFLICTS = {
	"ElvUI",
	"SexyMap",
	"GladeUI",
	{ "Leatrix_Plus", function()
		return type(LeaPlusDB) == "table" and LeaPlusDB.MinimapModder == "On"
	end },
}

local component = {
	id = "minimap",
	title = "Minimap",
	defaults = {
		enabled = true,
		scale = 1,
		ornament = true,
		crown = true,
		sparks = true,
		motion = true,
		fadeAddonButtons = true,
		force = false,
	},
	options = {
		{ key = "ornament", label = "Show ornament", type = "toggle" },
		{ key = "crown", label = "Large outer designs", type = "toggle" },
		{ key = "sparks", label = "Turning sigils, sparks and light", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "fadeAddonButtons", label = "Fade addon buttons", type = "toggle" },
		{ key = "force", label = "Use even if another addon changes the minimap", type = "toggle" },
	},
}

local ledger = Skin.NewLedger()
local db, theme
local enabled = false
local active = false
local mapScale = 1
local retries = 0
local conflict -- nil: not checked yet, false: none
local conflictReported = false
local hooksInstalled = false

-- Two copies of the smoke turn at different speeds: one behind the ring, a thinner one over it.
local SMOKE = {
	{ layer = 0, alpha = ns.Smoke.OPACITY, seconds = 80 },
	{ layer = 2, alpha = 0.55 * ns.Smoke.OPACITY, seconds = 47, mirrored = true },
}

local art -- { frame, ring, ornament, smoke }
local plaques = setmetatable({}, { __mode = "k" }) -- parent frame -> plaque
local clockColor

local RequestLayout

local function Container()
	return MinimapCluster and MinimapCluster.MinimapContainer
end

-- Plaques: dark fill with thin lines, drawn behind the content of a small button.

local function CreateLine(parent, subLevel)
	local line = parent:CreateTexture(nil, "BACKGROUND", nil, subLevel)
	line:SetColorTexture(1, 1, 1, 1)
	return line
end

local function CreateOutline(parent, fill)
	local top, bottom = CreateLine(parent, -6), CreateLine(parent, -6)
	top:SetPoint("TOPLEFT", fill)
	top:SetPoint("TOPRIGHT", fill)
	top:SetHeight(1)
	bottom:SetPoint("BOTTOMLEFT", fill)
	bottom:SetPoint("BOTTOMRIGHT", fill)
	bottom:SetHeight(1)

	local left, right = CreateLine(parent, -6), CreateLine(parent, -6)
	left:SetPoint("TOPLEFT", fill, 0, -1)
	left:SetPoint("BOTTOMLEFT", fill, 0, 1)
	left:SetWidth(1)
	right:SetPoint("TOPRIGHT", fill, 0, -1)
	right:SetPoint("BOTTOMRIGHT", fill, 0, 1)
	right:SetWidth(1)
	return { top, bottom, left, right }
end

local function GetPlaque(parent, anchor, outset)
	local plaque = plaques[parent]
	if plaque then return plaque end

	local fill = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
	fill:SetColorTexture(0.04, 0.04, 0.05, 0.92)
	fill:SetPoint("TOPLEFT", anchor, -outset, outset)
	fill:SetPoint("BOTTOMRIGHT", anchor, outset, -outset)

	plaque = { fill = fill, lines = CreateOutline(parent, fill) }
	plaques[parent] = plaque
	return plaque
end

local function AddHeaderDetails(button, plaque)
	if plaque.accent then return end
	local accent = CreateLine(button, -5)
	accent:SetPoint("BOTTOMLEFT", plaque.fill, 3, 2)
	accent:SetPoint("BOTTOMRIGHT", plaque.fill, -3, 2)
	accent:SetHeight(1)
	plaque.accent = accent

	-- The game shows this layer only while the mouse is over the button.
	local hover = button:CreateTexture(nil, "HIGHLIGHT")
	hover:SetColorTexture(1, 1, 1, 1)
	hover:SetAllPoints(plaque.fill)
	hover:SetBlendMode("ADD")
	plaque.hover = hover
end

local function SetPlaqueShown(plaque, shown)
	plaque.fill:SetShown(shown)
	for _, line in ipairs(plaque.lines) do line:SetShown(shown) end
	if plaque.accent then plaque.accent:SetShown(shown) end
	if plaque.hover then plaque.hover:SetShown(shown) end
end

local function PaintPlaque(plaque)
	for _, line in ipairs(plaque.lines) do
		line:SetVertexColor(Skin.Color(theme, "primary", 0.9))
	end
	if plaque.accent then plaque.accent:SetVertexColor(Skin.Color(theme, "accent", 0.5)) end
	if plaque.hover then plaque.hover:SetVertexColor(Skin.Color(theme, "primary", 0.15)) end
end

-- Mail: the frame can be shown without its icon, so the rim follows the icon.
local function UpdateMailRim()
	local mailFrame = MiniMapMailIcon and MiniMapMailIcon:GetParent()
	local plaque = mailFrame and plaques[mailFrame]
	if plaque then SetPlaqueShown(plaque, active and MiniMapMailIcon:IsShown()) end
end

local function SkinSmallButton(button)
	if button then SetPlaqueShown(GetPlaque(button, button, 1), true) end
end

-- Remember the most recent hover/pressed state even if the skin is disabled
-- before Blizzard receives the next mouse event.
local headerAlpha
local function HideHeaderHighlight(button)
	local alpha = button.AddTexture:GetAlpha()
	if Skin.IsSecret(alpha) then return end
	headerAlpha = alpha
	button.AddTexture:SetAlpha(0)
end

local function SkinHeader()
	local button = MinimapCluster.ZoneTextButton
	if button then
		local plaque = GetPlaque(button, button, 0)
		AddHeaderDetails(button, plaque)
		SetPlaqueShown(plaque, true)
		if button.StateTexture then
			ledger:Save(button.StateTexture, "alpha")
			button.StateTexture:SetAlpha(0)
		end
		if button.AddTexture then HideHeaderHighlight(button) end
	end

	if MinimapZoneText then
		local file, size = MinimapZoneText:GetFont()
		if file then
			ledger:Save(MinimapZoneText, "font")
			MinimapZoneText:SetFont(file, size, "OUTLINE")
		end
	end

	SkinSmallButton(GameTimeFrame)
	SkinSmallButton(MinimapCluster.Tracking and MinimapCluster.Tracking.Button)
	SkinSmallButton(AddonCompartmentFrame)
	if MiniMapMailIcon then
		GetPlaque(MiniMapMailIcon:GetParent(), MiniMapMailIcon, 2)
		UpdateMailRim()
	end
end

-- The clock is loaded on demand, so this also runs on ADDON_LOADED.
local function PaintClock()
	if not TimeManagerClockTicker then return end
	if not clockColor then
		local r, g, b = TimeManagerClockTicker:GetTextColor()
		clockColor = { r, g, b }
	end
	local r, g, b = Skin.Color(theme, "text")
	TimeManagerClockTicker:SetTextColor(r, g, b)
end

local function RestoreClock()
	if not clockColor then return end
	TimeManagerClockTicker:SetTextColor(clockColor[1], clockColor[2], clockColor[3])
	clockColor = nil
end

-- With a rotating map the compass texture is only the north pointer.
local function UpdateCompass()
	if MinimapCompassTexture then
		MinimapCompassTexture:SetAlpha(GetCVarBool("rotateMinimap") and 1 or 0)
	end
	if MinimapCompassTextureUnderlay then MinimapCompassTextureUnderlay:SetAlpha(0) end
end

local function ForEachZoomTexture(button, fn)
	if not button then return end
	fn(button:GetNormalTexture(), 1)
	fn(button:GetPushedTexture(), 0.8)
	fn(button:GetHighlightTexture(), 1)
	fn(button:GetDisabledTexture(), 0.45)
end

local function PaintZoomTexture(texture, brightness)
	if not texture then return end
	ledger:Save(texture, "desaturated", "vertex")
	local r, g, b = Skin.Color(theme, "accent")
	texture:SetDesaturated(true)
	texture:SetVertexColor(r * brightness, g * brightness, b * brightness, 1)
end

-- Textures and colours only: safe in combat.
local function Paint()
	art.ring:SetTexture(Skin.Texture(theme, "minimapRing"))
	local ornament = db.ornament and Skin.Texture(theme, "minimapOrnament") or nil
	art.ornament:SetTexture(ornament)
	art.ornament:SetShown(ornament ~= nil)
	local smokePath = Skin.Texture(theme, "minimapSmoke")
	for _, smoke in ipairs(art.smoke) do
		smoke.texture:SetTexture(smokePath)
		smoke.texture:SetShown(smokePath ~= nil)
		if smokePath and db.motion then
			if not smoke.turn:IsPlaying() then smoke.turn:Play() end
		else
			smoke.turn:Stop()
		end
	end

	local crown = db.crown and Skin.Texture(theme, "minimapCrown") or nil
	art.crown:SetTexture(crown)
	art.crown:SetShown(crown ~= nil)
	local flanks = db.crown and Skin.Texture(theme, "minimapFlanks") or nil
	for _, texture in ipairs(art.flanks) do
		texture:SetTexture(flanks)
		texture:SetShown(flanks ~= nil)
	end
	local sigils = db.sparks and Skin.Texture(theme, "minimapSigils") or nil
	art.sigils:SetTexture(sigils)
	local r, g, b = Skin.Color(theme, "glow")
	for _, light in ipairs({ art.halo, art.sigils, art.sparks }) do
		light:SetShown(sigils ~= nil)
		if light ~= art.sigils then light:SetVertexColor(r, g, b) end
	end
	for _, group in ipairs(art.lights) do Aura.Play(group, sigils ~= nil and db.motion) end

	for _, plaque in pairs(plaques) do PaintPlaque(plaque) end
	PaintClock()
	UpdateCompass()
	ForEachZoomTexture(Minimap.ZoomIn, PaintZoomTexture)
	ForEachZoomTexture(Minimap.ZoomOut, PaintZoomTexture)
end

-- Geometry. Everything below runs out of combat only.

-- anticlockwise: negative seconds
local function Turn(texture, seconds)
	local turn = texture:CreateAnimationGroup()
	turn:SetLooping("REPEAT")
	local rotation = turn:CreateAnimation("Rotation")
	rotation:SetOrigin("CENTER", 0, 0)
	rotation:SetDegrees(seconds > 0 and -360 or 360)
	rotation:SetDuration(math.abs(seconds))
	return turn
end

local function CreateSmoke(frame, style)
	local texture = frame:CreateTexture(nil, "ARTWORK", nil, style.layer)
	texture:SetAllPoints()
	texture:SetAlpha(style.alpha)
	if style.mirrored then texture:SetTexCoord(1, 0, 0, 1) end
	-- Clockwise, like the smoke on the action bar.
	return { texture = texture, turn = Turn(texture, style.seconds) }
end

local function CreateArt()
	local frame = CreateFrame("Frame", nil, Minimap)
	frame:EnableMouse(false)
	frame:SetPoint("CENTER", Minimap, "CENTER")
	local ring = frame:CreateTexture(nil, "ARTWORK", nil, 1)
	ring:SetAllPoints()
	local ornament = frame:CreateTexture(nil, "ARTWORK", nil, 3)
	ornament:SetAllPoints()
	local smoke = {}
	for i, style in ipairs(SMOKE) do smoke[i] = CreateSmoke(frame, style) end

	-- Outer art, below the ring.
	local function Outer(layer, level, file)
		local texture = frame:CreateTexture(nil, layer, nil, level)
		texture:SetPoint("CENTER")
		if file then
			texture:SetTexture(Aura.MEDIA .. file)
			texture:SetBlendMode("ADD")
		end
		return texture
	end
	local halo, crown = Outer("BACKGROUND", -8, "Halo.tga"), Outer("BACKGROUND", -6)
	local sigils, sparks = Outer("BACKGROUND", -7), Outer("ARTWORK", 4, "Sparks.tga")
	sigils:SetAlpha(0.6)
	sigils:SetBlendMode("ADD")
	-- One large piece on each side, over the ring.
	local flanks = {}
	for side = 1, 2 do
		flanks[side] = frame:CreateTexture(nil, "ARTWORK", nil, 5)
		flanks[side]:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
	end
	return {
		frame = frame, ring = ring, ornament = ornament, smoke = smoke,
		halo = halo, crown = crown, flanks = flanks, sigils = sigils, sparks = sparks,
		lights = { Aura.Pulse(halo, 0.45, 0.9, 2.8), Turn(sigils, -140), Turn(sparks, 64) },
	}
end

-- Same level as MinimapBackdrop: its compass textures are in OVERLAY, so the north
-- pointer is drawn above our ARTWORK. The dial (5) and the header (10) are higher.
local function LayoutArt()
	local size = Minimap:GetWidth() * ART_RATIO
	art.frame:SetSize(size, size)
	for _, texture in ipairs({ art.crown, art.sigils, art.sparks }) do
		texture:SetSize(size * CROWN_RATIO, size * CROWN_RATIO)
	end
	for side, texture in ipairs(art.flanks) do
		texture:SetSize(size * FLANK_SIZE, size * FLANK_SIZE)
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", art.frame, "CENTER", (side == 1 and -1 or 1) * size * FLANK_X, 0)
	end
	art.halo:SetSize(size * CROWN_RATIO * 1.1, size * CROWN_RATIO * 1.1)
	local level = MinimapBackdrop and MinimapBackdrop:GetFrameLevel() or Minimap:GetFrameLevel() + 1
	art.frame:SetFrameLevel(level)
end

local function PlaceZoomButton(button, x, y)
	if not button then return end
	local width, height = button:GetWidth(), button:GetHeight()
	if Skin.IsSecret(width) or Skin.IsSecret(height) then return end
	ledger:Save(button, "points")
	local extent = math.max(width, height) / 2
	local factor = (Minimap:GetWidth() / 2 - extent - ZOOM_GAP) / math.sqrt(x * x + y * y)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x * factor, y * factor)
	button:SetFrameLevel(art.frame:GetFrameLevel() + 2)
end

local function RestoreZoomLevel(button)
	-- Not from the ledger: raising the cluster shifts all levels in between.
	if button then button:SetFrameLevel(Minimap:GetFrameLevel() + 1) end
end

-- PlayerCoords is a sibling of the map, so the map's own scale has to be added.
local function PlaceCoords()
	local coords = Container().PlayerCoords
	if not coords then return end
	ledger:Save(coords, "points")
	local reach = ART_RATIO * (db.crown and OUTER_RAIL or 1)
	local band = Minimap:GetWidth() / 2 * (reach - 1) * mapScale
	coords:ClearAllPoints()
	coords:SetPoint("TOP", Minimap, "BOTTOM", 0, -(band + COORDS_GAP))
end

-- The dial is a child of the container and keeps the scale Blizzard gives it (the
-- inverse of the container's scale). Offsets are in the dial's own units.
local function PlaceDial()
	local dial = MinimapCluster.DielFrame
	if not dial then return end
	local scale = dial:GetScale()
	if Skin.IsSecret(scale) or scale <= 0 then return end
	local radius = Minimap:GetWidth() / 2 * BAND_MIDDLE_RATIO * mapScale
	local factor = radius / math.sqrt(DIAL_X * DIAL_X + DIAL_Y * DIAL_Y) / scale
	dial:ClearAllPoints()
	dial:SetPoint("CENTER", Minimap, "CENTER", DIAL_X * factor, DIAL_Y * factor)
end

local function RestoreDial()
	local dial = MinimapCluster.DielFrame
	if not dial then return end
	local scale = dial:GetScale()
	if Skin.IsSecret(scale) or scale <= 0 then return end
	dial:ClearAllPoints()
	dial:SetPoint("CENTER", Container(), "CENTER", DIAL_X / scale, DIAL_Y / scale)
end

local function Overflow(center, half, low, high)
	if center + half > high then return high - center - half end
	if center - half < low then return low - center + half end
	return 0
end

-- The unshifted map centre is the container's centre, so repeated fits are stable.
-- Returns false while the screen position is not known yet.
local function Fit()
	local container = Container()
	local x, y = container:GetCenter()
	local left, bottom, width, height = UIParent:GetRect()
	if Skin.IsSecret(x) or Skin.IsSecret(y) or Skin.IsSecret(left) or Skin.IsSecret(bottom)
		or Skin.IsSecret(width) or Skin.IsSecret(height) then return true end
	if not (x and y and left and bottom and width and height) then return false end

	local screenScale = UIParent:GetEffectiveScale()
	local containerScale, mapEffective = container:GetEffectiveScale(), Minimap:GetEffectiveScale()
	if Skin.IsSecret(screenScale) or Skin.IsSecret(containerScale) or Skin.IsSecret(mapEffective) then return true end
	if screenScale <= 0 or containerScale <= 0 or mapEffective <= 0 then return false end
	local toScreen = containerScale / screenScale
	local minimapScale = mapEffective / screenScale
	local half = Minimap:GetWidth() / 2 * ART_RATIO * minimapScale * (db.crown and CROWN_REACH or 1)
	local dx = Overflow(x * toScreen, half, left, left + width)
	local dy = Overflow(y * toScreen, half, bottom, bottom + height)

	Minimap:ClearAllPoints()
	Minimap:SetPoint("CENTER", container, "CENTER", dx / minimapScale, dy / minimapScale)
	return true
end

local function Layout()
	-- EditMode.Exit asks for a new layout when the user is done.
	if MinimapCluster.isDragging or Skin.IsSecret(Minimap:GetWidth()) then return end

	ledger:Save(Minimap, "scale", "points")
	Minimap:SetScale(mapScale)
	LayoutArt()
	PlaceZoomButton(Minimap.ZoomIn, ZOOM_IN_X, ZOOM_IN_Y)
	PlaceZoomButton(Minimap.ZoomOut, ZOOM_OUT_X, ZOOM_OUT_Y)
	PlaceCoords()
	PlaceDial()
	ns.MinimapButtonSkin.Apply(Minimap:GetWidth() / 2 * (ART_RATIO - 1) - ADDON_BUTTON_INSET, db.fadeAddonButtons)

	if Fit() then
		retries = 0
	elseif retries < MAX_RETRIES then
		retries = retries + 1
		RequestLayout()
	end
end

-- Hooks and events: installed once, without effect while the skin is off.

local function OnEvent(_, event, addonName)
	if not active then return end
	if event == "ADDON_LOADED" then
		if addonName == "Blizzard_TimeManager" then PaintClock() end
		return
	end
	retries = 0
	RequestLayout()
end

local function OnLayoutChanged()
	if not active then return end
	retries = 0
	RequestLayout()
end

local function InstallHooks()
	if hooksInstalled then return end
	hooksInstalled = true

	local events = CreateFrame("Frame")
	events:SetScript("OnEvent", OnEvent)
	for _, event in ipairs({
		"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED",
		"DISPLAY_SIZE_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED",
	}) do
		if C_EventUtils.IsEventValid(event) then events:RegisterEvent(event) end
	end
	EventRegistry:RegisterCallback("EditMode.Exit", OnLayoutChanged, component)
	EventRegistry:RegisterCallback("Minimap.OnScaleUpdated", OnLayoutChanged, component)

	-- Blizzard places the dial again after every scale change.
	hooksecurefunc(MinimapCluster, "SetEditModeScale", OnLayoutChanged)
	hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", function()
		if active then UpdateCompass() end
		OnLayoutChanged()
	end)

	local header = MinimapCluster.ZoneTextButton
	if header and header.OnButtonStateChanged and header.AddTexture then
		hooksecurefunc(header, "OnButtonStateChanged", function()
			if active then HideHeaderHighlight(header) end
		end)
	end
	if MiniMapMailIcon then hooksecurefunc(MiniMapMailIcon, "SetShown", UpdateMailRim) end
end

-- Turning the skin on and off.

local function Activate()
	active = true
	art = art or CreateArt()
	if MinimapCompassTexture then ledger:Save(MinimapCompassTexture, "alpha") end
	if MinimapCompassTextureUnderlay then ledger:Save(MinimapCompassTextureUnderlay, "alpha") end
	SkinHeader()
	Paint()
	art.frame:Show()
	InstallHooks()
end

local function Deactivate()
	active = false
	art.frame:Hide()
	for _, plaque in pairs(plaques) do SetPlaqueShown(plaque, false) end
	RestoreClock()
	local header = MinimapCluster.ZoneTextButton
	if headerAlpha and header and header.AddTexture then header.AddTexture:SetAlpha(headerAlpha) end
	headerAlpha = nil
	ledger:RestoreAll()
	RestoreZoomLevel(Minimap.ZoomIn)
	RestoreZoomLevel(Minimap.ZoomOut)
	RestoreDial()
	ns.MinimapButtonSkin.Restore()
end

local function IsBlocked()
	if conflict == nil then conflict = Skin.FindConflict(CONFLICTS) or false end
	if not conflict or db.force then return false end
	if not conflictReported then
		conflictReported = true
		Skin.Print(("The minimap skin is off because %s changes the minimap. You can override this in the minimap options."):format(conflict))
	end
	return true
end

local function IsWanted()
	return enabled
		and Skin.Texture(theme, "minimapRing") ~= nil
		and Minimap ~= nil and Container() ~= nil
		and not IsBlocked()
end

local function Sync()
	local wanted = IsWanted()
	if wanted and not active then
		Activate()
	elseif active and not wanted then
		Deactivate()
	end
	if active then Layout() end
end

RequestLayout = Skin.Debounce(function()
	ns:RunOutOfCombat(LAYOUT_KEY, Sync)
end)

local function Refresh()
	if active and IsWanted() then Paint() end
	retries = 0
	ns:RunOutOfCombat(LAYOUT_KEY, Sync)
end

function component:OnInitialize(savedOptions)
	db = savedOptions
end

function component:ApplyTheme(newTheme)
	theme = newTheme
	Refresh()
end

function component:SetEnabled(value)
	enabled = value and true or false
	Refresh()
end

function component:SetScale(scale)
	mapScale = Skin.Clamp(scale, 0.8, 1.4, 1)
	Refresh()
end

ns.Components:Register(component)
