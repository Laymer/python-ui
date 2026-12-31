-- Component "minimap": ring and ornament around Blizzard's minimap, themed header,
-- and a shift that keeps the ring on the screen.
local _, ns = ...

local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "minimap.layout"

-- minimapRing and minimapOrnament: 512 px canvas, 368 px round opening.
local ART_RATIO = 512 / 368
local CROWN_RATIO = 1.122  -- outer art compared with the ring
local CROWN_REACH = 1.088  -- without its empty border: what has to stay on the screen
local FLANK_SIZE, FLANK_X = 0.306, 0.458 -- side pieces, parts of the ring's size
local CREST_Y = 183 / 512  -- the emblem stands this far above the middle of its picture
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
		smoke = true,
		motion = true,
		fadeAddonButtons = true,
		zoomBack = true,
		force = false,
	},
	options = {
		{ key = "ornament", label = "Ornament around the minimap", type = "toggle" },
		{ key = "crown", label = "Large outer designs", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "zoomBack", label = "Go back to my zoom by itself", type = "toggle", tooltip = "Turn the mouse wheel over the minimap to look closer or farther. After 15 seconds the map is back at the zoom it had before." },
		{ key = "fadeAddonButtons", label = "Fade addon buttons", type = "toggle", tooltip = "Only while they are on the ring. In the Button Drawer they are always clear." },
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

-- For what hangs on the ring: the info plate and the button drawer
ns.MinimapRing = { IsActive = function() return active end }

-- The player turns the wheel, which presses these buttons, or presses one himself: the zoom from before comes back
-- after a while. Inside of a building the game has another zoom of its own, that one is left alone.
local ZOOM_BACK = 15
local zoom = { turn = 0 }
local function ZoomBack()
	local from, last = zoom.from, zoom.last
	zoom.from = nil
	if not (enabled and db.zoomBack and from) or Minimap:GetZoom() ~= last then return end
	Minimap:SetZoom(from)
	if Minimap.GetZoomLevels then
		Minimap.ZoomIn:SetEnabled(from ~= Minimap:GetZoomLevels() - 1)
		Minimap.ZoomOut:SetEnabled(from ~= 0)
	end
end

local function WatchZoom(button)
	if not button then return end
	button:HookScript("PreClick", function() zoom.before = Minimap:GetZoom() end)
	button:HookScript("PostClick", function()
		local now = Minimap:GetZoom()
		if not (enabled and db.zoomBack) or Skin.IsSecret(now) or now == zoom.before then return end
		if zoom.last ~= zoom.before then zoom.from = nil end -- in between somebody else has changed it
		zoom.from, zoom.last, zoom.turn = zoom.from or zoom.before, now, zoom.turn + 1
		local mine = zoom.turn
		C_Timer.After(ZOOM_BACK, function() if mine == zoom.turn then ns:Try("minimap.zoom", ZoomBack) end end)
	end)
end

-- What flows around the action bar flows around the map as well: one row behind the ring, one over it (Smoke.lua).
-- Radius compared with the art: from the edge of the map to the outer edge of the ring.
local FLOW_IN, FLOW_OUT = 0.385, 0.485 -- farther out it frays the ring
local FLOW_STEP = 1 / 30 -- pictures per second, however fast the game runs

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

-- The emblem at the top and the pieces at both sides, smaller while the player grows. They stay on the ring.
local function PlaceOuter()
	local size = art.size
	if not size then return end
	local crest, side = Skin.Grown(theme, "crest"), Skin.Grown(theme, "side")
	local whole = size * CROWN_RATIO
	art.crest:SetSize(whole * crest, whole * crest)
	art.crest:ClearAllPoints()
	art.crest:SetPoint("CENTER", art.frame, "CENTER", 0, whole * CREST_Y * (1 - crest))
	for i, texture in ipairs(art.flanks) do
		texture:SetSize(size * FLANK_SIZE * side, size * FLANK_SIZE * side)
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", art.frame, "CENTER", (i == 1 and -1 or 1) * size * (FLANK_X - FLANK_SIZE * 0.3 * (1 - side)), 0)
	end
end

local function Flow(_, elapsed)
	art.time, art.wait = art.time + elapsed, art.wait + elapsed
	if art.wait < FLOW_STEP then return end
	art.wait = art.wait % FLOW_STEP
	art.smoke:Draw(art.time)
end

-- Textures and colours only: safe in combat.
local function Paint()
	PlaceOuter()
	art.ring:SetTexture(Skin.Texture(theme, "minimapRing"))
	local ornament = db.ornament and Skin.Texture(theme, "minimapOrnament") or nil
	art.ornament:SetTexture(ornament)
	art.ornament:SetShown(ornament ~= nil)
	local style = Skin.Style(theme)
	local smokePath = db.smoke and Skin.Texture(theme, "barSmoke") or nil
	art.smoke:SetTexture(smokePath)
	art.smoke:SetStyle(style)
	art.smoke.still = not db.motion
	art.smoke:Draw(art.time)
	art.frame:SetScript("OnUpdate", smokePath and db.motion and Flow or nil)

	local crown = db.crown and Skin.Texture(theme, "minimapCrown") or nil
	art.crown:SetTexture(crown)
	art.crown:SetShown(crown ~= nil)
	local flanks = db.crown and Skin.Texture(theme, "minimapFlanks") or nil
	for _, texture in ipairs(art.flanks) do
		texture:SetTexture(flanks)
		texture:SetShown(flanks ~= nil)
	end
	local crest = db.crown and Skin.Texture(theme, "minimapCrest") or nil
	art.crest:SetTexture(crest)
	art.crest:SetShown(crest ~= nil)
	local signs = style.sigils and Skin.Texture(theme, "minimapSigils") ~= nil
	art.sigils:SetTexture(signs and Skin.Texture(theme, "minimapSigils") or nil)
	art.sigils:SetShown(signs)
	Aura.Play(art.turn, signs and db.motion)

	for _, plaque in pairs(plaques) do PaintPlaque(plaque) end
	PaintClock()
	UpdateCompass()
	ForEachZoomTexture(Minimap.ZoomIn, PaintZoomTexture)
	ForEachZoomTexture(Minimap.ZoomOut, PaintZoomTexture)
end

-- Geometry. Everything below runs out of combat only.

local function CreateArt()
	local frame = CreateFrame("Frame", nil, Minimap)
	frame:EnableMouse(false)
	frame:SetPoint("CENTER", Minimap, "CENTER")
	local ring = frame:CreateTexture(nil, "ARTWORK", nil, 1)
	ring:SetAllPoints()
	local ornament = frame:CreateTexture(nil, "ARTWORK", nil, 3)
	ornament:SetAllPoints()
	local smoke = ns.Smoke.NewRing(frame, 0, 2)

	-- Outer art, below the ring.
	local function Outer(layer, level)
		local texture = frame:CreateTexture(nil, layer, nil, level)
		texture:SetPoint("CENTER")
		return texture
	end
	local crown = Outer("BACKGROUND", -6)
	local sigils = Outer("BACKGROUND", -7)
	sigils:SetAlpha(0.6)
	sigils:SetBlendMode("ADD")
	-- One large piece on each side, over the ring.
	local flanks = {}
	for side = 1, 2 do
		flanks[side] = frame:CreateTexture(nil, "ARTWORK", nil, 5)
		flanks[side]:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
		if ns.Living then ns.Living.Attach(flanks[side], "ARTWORK", 5, side == 2) end
	end
	local crest = frame:CreateTexture(nil, "ARTWORK", nil, 6) -- the emblem at the top, in front of all
	crest:SetPoint("CENTER")
	if ns.Living then ns.Living.Attach(crest, "ARTWORK", 6) end
	return {
		crest = crest, frame = frame, ring = ring, ornament = ornament, smoke = smoke, time = 0, wait = 0,
		crown = crown, flanks = flanks, sigils = sigils,
		turn = Aura.Turn(sigils, -140),
	}
end

-- Same level as MinimapBackdrop: its compass textures are in OVERLAY, so the north
-- pointer is drawn above our ARTWORK. The dial (5) and the header (10) are higher.
local function LayoutArt()
	local size = Minimap:GetWidth() * ART_RATIO
	art.frame:SetSize(size, size)
	art.smoke:Place(size * FLOW_IN, size * FLOW_OUT)
	for _, texture in ipairs({ art.crown, art.sigils }) do
		texture:SetSize(size * CROWN_RATIO, size * CROWN_RATIO)
	end
	art.size = size
	PlaceOuter()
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
	local band = Minimap:GetWidth() / 2 * (ART_RATIO - 1) * mapScale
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
	local half = Minimap:GetWidth() / 2 * ART_RATIO * minimapScale
		* (db.crown and (Skin.Texture(theme, "minimapCrest") and CROWN_RATIO or CROWN_REACH) or 1) -- the emblem fills its picture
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
	WatchZoom(Minimap.ZoomIn)
	WatchZoom(Minimap.ZoomOut)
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
	if ns.InfoPlate then ns.InfoPlate:Follow() end
	if ns.Drawer then ns.Drawer:Follow() end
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
