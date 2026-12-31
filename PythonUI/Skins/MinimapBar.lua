-- The bar above the minimap: one slim plate behind the tracking button, the name of the zone, the clock and the
-- calendar of the game. The buttons stay those of the game and only get another picture; the calendar shows the day.
-- Minimap.lua switches it on and off.
local _, ns = ...

local Skin, Aura = ns.Skin, ns.Aura

local bar = {}
ns.MinimapBar = bar

local HEIGHT, ENDS = 25, 19       -- the plate, and its ends beside what stands in it
local GLASS, PAGE = 15, 16        -- the two signs
local FONT = 8
local BARE_LEFT, BARE_RIGHT = 14, 16 -- without a button at that side
local OUTSET = 3                  -- the ground of the mail and of the addon list around its button
local INK, PAPER, GROUND = { 0.07, 0.06, 0.06 }, { 0.94, 0.91, 0.85 }, { 0.04, 0.04, 0.05, 0.85 }
local CELL = { glass = { 0, 0.5, 0, 0.5 }, page = { 0.5, 1, 0, 0.5 }, band = { 0, 0.5, 0.5, 1 } }

local ledger = Skin.NewLedger()
local active = false
local theme
local host, glass, calendar -- the plate, the sign of the tracking button, { page, band, day } of the calendar
local grounds = {}          -- frame -> dark ground behind it
local lit = {}              -- button -> the strength of its light under the mouse, while it is taken away
local watched = {}
local midnight = 0

local function Header() return MinimapCluster and MinimapCluster.ZoneTextButton end
local function Tracking() return MinimapCluster and MinimapCluster.Tracking end

---------------------------------------------------------------------------
-- The pictures of the game
---------------------------------------------------------------------------

local function Dim(button)
	local light = button.AddTexture
	if not light then return end
	local alpha = light:GetAlpha()
	if Skin.IsSecret(alpha) then return end
	lit[button] = alpha
	light:SetAlpha(0)
end

local function Cover(button)
	if not button then return end
	if button.StateTexture then
		ledger:Save(button.StateTexture, "alpha")
		button.StateTexture:SetAlpha(0)
	end
	if lit[button] == nil then Dim(button) end
	-- The game sets the light again with every move of the mouse.
	if not watched[button] and button.OnButtonStateChanged and button.AddTexture then
		watched[button] = true
		hooksecurefunc(button, "OnButtonStateChanged", function() if active then Dim(button) end end)
	end
end

---------------------------------------------------------------------------
-- Ours
---------------------------------------------------------------------------

-- A sign on a button, and the same once more as light under the mouse
local function Sign(button, name, size)
	local pair = {}
	for i, layer in ipairs({ "BORDER", "HIGHLIGHT" }) do
		local texture = button:CreateTexture(nil, layer)
		texture:SetTexture(Aura.MEDIA .. "MapBar.tga")
		texture:SetTexCoord(unpack(CELL[name]))
		texture:SetSize(size, size)
		texture:SetPoint("CENTER")
		pair[i] = texture
	end
	pair[2]:SetBlendMode("ADD")
	pair[2]:SetAlpha(0.35)
	return pair
end

local function ShowPair(pair, shown) for _, texture in ipairs(pair) do texture:SetShown(shown) end end
local function TintPair(pair, r, g, b) for _, texture in ipairs(pair) do texture:SetVertexColor(r, g, b) end end

local function Create(header)
	-- A child of the header, not of the cluster: the cluster measures its own children to find its size.
	host = CreateFrame("Frame", nil, header)
	host:EnableMouse(false)
	host.strip = Skin.NewStrip(host)
	-- The middle of the plate once more, as light under the mouse
	host.light = header:CreateTexture(nil, "HIGHLIGHT")
	host.light:SetTexCoord(0.5, 0.75, 0, 1)
	host.light:SetBlendMode("ADD")
	host.light:SetAlpha(0.45)
	host.light:SetPoint("LEFT", header, "LEFT")
	host.light:SetPoint("RIGHT", header, "RIGHT")
	host.light:SetHeight(HEIGHT)
end

local function Today()
	local now = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
	if type(now) ~= "table" or Skin.IsSecret(now.monthDay) or type(now.monthDay) ~= "number" then return end
	return now
end

-- While an invitation waits, the game shows its own sign on the calendar.
local function Day()
	if not active or not calendar then return end
	local now = Today()
	local invited = GameTimeCalendarInvitesTexture and GameTimeCalendarInvitesTexture:IsShown()
	calendar.day:SetText(now and now.monthDay or "")
	calendar.day:SetShown(not invited)
	ShowPair(calendar.page, not invited)
	ShowPair(calendar.band, not invited)
	-- Once more when the next day begins
	midnight = midnight + 1
	local mine = midnight
	if now and type(now.hour) == "number" and type(now.minute) == "number" then
		C_Timer.After((23 - now.hour) * 3600 + (60 - now.minute) * 60 + 2, function()
			if mine == midnight then ns:Try("minimap.day", Day) end
		end)
	end
end

local function Ground(frame, anchor)
	local ground = grounds[frame]
	if ground then return ground end
	ground = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	ground:SetTexture(Aura.MEDIA .. "MapPlate.tga")
	ground:SetVertexColor(unpack(GROUND))
	ground:SetPoint("TOPLEFT", anchor, -OUTSET, OUTSET)
	ground:SetPoint("BOTTOMRIGHT", anchor, OUTSET, -OUTSET)
	grounds[frame] = ground
	return ground
end

-- The frame of the mail can be shown without its icon, so the ground follows the icon.
local function Mail()
	local ground = MiniMapMailIcon and grounds[MiniMapMailIcon:GetParent()]
	if ground then ground:SetShown(active and MiniMapMailIcon:IsShown()) end
end

---------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------

function bar.Apply()
	local header = Header()
	if not header then return end
	active = true
	if not host then
		Create(header)
		if MiniMapMailIcon then
			for _, name in ipairs({ "SetShown", "Show", "Hide" }) do hooksecurefunc(MiniMapMailIcon, name, Mail) end
		end
		if GameTimeCalendarInvitesTexture then
			for _, name in ipairs({ "Show", "Hide" }) do hooksecurefunc(GameTimeCalendarInvitesTexture, name, Day) end
		end
	end
	Cover(header)
	local tracking = Tracking()
	if tracking and tracking.Button then
		glass = glass or Sign(tracking.Button, "glass", GLASS)
		ShowPair(glass, true)
		Cover(tracking.Button)
		if tracking.Background then
			ledger:Save(tracking.Background, "alpha")
			tracking.Background:SetAlpha(0)
		end
	end
	if GameTimeFrame then
		if not calendar then
			calendar = { page = Sign(GameTimeFrame, "page", PAGE), band = Sign(GameTimeFrame, "band", PAGE) }
			for _, texture in ipairs(calendar.band) do texture:SetDrawLayer(texture == calendar.band[1] and "BORDER" or "HIGHLIGHT", 1) end
			local day = GameTimeFrame:CreateFontString(nil, "BORDER", "GameFontHighlightSmall")
			day:SetDrawLayer("BORDER", 2)
			local file = day:GetFont()
			if file then day:SetFont(file, FONT, "") end
			day:SetShadowOffset(0, 0)
			day:SetTextColor(unpack(INK))
			day:SetPoint("CENTER", 0, -1.5)
			calendar.day = day
		end
		Cover(GameTimeFrame)
		Day()
	end
	if MinimapZoneText then
		local file, size = MinimapZoneText:GetFont()
		if file then
			ledger:Save(MinimapZoneText, "font")
			MinimapZoneText:SetFont(file, size, "OUTLINE")
		end
	end
	if AddonCompartmentFrame then Ground(AddonCompartmentFrame, AddonCompartmentFrame):Show() end
	if MiniMapMailIcon then
		Ground(MiniMapMailIcon:GetParent(), MiniMapMailIcon)
		Mail()
	end
	host.light:Show()
	host:Show()
end

-- Out of combat: the plate reaches from the tracking button to the calendar, or less far without one of them.
function bar.Layout()
	if not active then return end
	local header, tracking = Header(), Tracking()
	local width = header:GetWidth()
	if Skin.IsSecret(width) then return end
	local level = header:GetFrameLevel()
	local left, right = BARE_LEFT, BARE_RIGHT
	if tracking and tracking.Button and tracking:IsShown() then
		left, level = 8.5 + GLASS / 2 + ENDS, math.min(level, tracking:GetFrameLevel(), tracking.Button:GetFrameLevel())
	end
	if GameTimeFrame and GameTimeFrame:IsShown() then
		right, level = 7.5 + PAGE / 2 + ENDS, math.min(level, GameTimeFrame:GetFrameLevel())
	end
	host:ClearAllPoints()
	host:SetPoint("LEFT", header, "LEFT", -left, 0)
	host:SetSize(width + left + right, HEIGHT)
	host.strip:Fit(width + left + right, HEIGHT)
	host:SetFrameLevel(math.max(0, level - 1)) -- behind all the buttons
end

-- Pictures and colors only: safe in combat
function bar.Paint(now)
	theme = now
	if not active then return end
	host.strip:Paint(theme)
	host.light:SetTexture(Skin.Texture(theme, "windowHeader"))
	local r, g, b = Skin.Color(theme, theme.colors.glow and "glow" or "accent")
	if glass then TintPair(glass, r, g, b) end
	if calendar then
		TintPair(calendar.page, unpack(PAPER))
		TintPair(calendar.band, r, g, b)
	end
end

function bar.Restore()
	if not active then return end
	active = false
	host:Hide()
	host.light:Hide()
	if glass then ShowPair(glass, false) end
	if calendar then
		ShowPair(calendar.page, false)
		ShowPair(calendar.band, false)
		calendar.day:Hide()
	end
	for _, ground in pairs(grounds) do ground:Hide() end
	for button, alpha in pairs(lit) do button.AddTexture:SetAlpha(alpha) end
	wipe(lit)
	ledger:RestoreAll()
end
