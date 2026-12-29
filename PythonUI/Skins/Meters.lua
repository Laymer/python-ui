-- Component "meters": art around the damage meters, both the one of the game and Details!.
-- Everything lies behind the windows, so names, bars and numbers stay as they are.
local _, ns = ...
local Skin, Aura, BarWrap = ns.Skin, ns.Aura, ns.BarWrap

local LAYOUT_KEY = "meters.layout"
local CHECK = 0.5          -- seconds between looks for windows that opened, moved or closed
local MAX_WINDOWS = 20
local BORDER = 0.4
local OUTSET = 2.5         -- the rim of the hollow frame then touches the window
local JOIN = 25            -- windows this close (times 0.8) share one frame
-- Details!: the rectangle of the window is only the part with the rows.
local TITLE, STATUS = 16, 14

local Meters = {
	id = "meters",
	title = "Damage Meters",
	defaults = { enabled = true, scale = 1, emblems = true, smoke = true, motion = true },
	options = {
		{ key = "emblems", label = "Emblems at the sides", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local auras = {}
local last -- the windows as they were laid out

---------------------------------------------------------------------------
-- Windows
---------------------------------------------------------------------------

-- frame: gives the place. parent: hides and fades the art. top, bottom: what the frame lacks.
local function Add(list, frame, parent, top, bottom)
	if not frame:IsVisible() then return end
	local rect = BarWrap.ScreenRect(frame)
	local s = frame:GetEffectiveScale()
	if not rect or Skin.IsSecret(s) then return end
	rect[2], rect[4] = rect[2] - bottom * s, rect[4] + top * s
	list[#list + 1] = { frame = frame, parent = parent, rect = rect, top = top, bottom = bottom, scale = s }
end

local function FindWindows()
	local list = {}
	for i = 1, MAX_WINDOWS do
		local window = _G["DetailsBaseFrame" .. i]
		if window then
			local instance = window.instance or {}
			local below = instance.toolbar_side == 2
			local title = window.titleBar and window.titleBar:GetHeight() or TITLE
			if Skin.IsSecret(title) then title = TITLE end
			Add(list, window, window, below and 0 or title,
				(below and title or 0) + (instance.show_statusbar and STATUS or 0))
		end
		window = _G["DamageMeterSessionWindow" .. i]
		if window then
			-- Folded, only its title is left.
			local rows = window.MinimizeContainer
			local folded = rows and not rows:IsShown() and window.Header
			Add(list, folded or window, window, 0, 0)
		end
	end
	return list
end

---------------------------------------------------------------------------
-- Layout: only our own frames, so also in combat
---------------------------------------------------------------------------

local function PaintAura(aura)
	aura:Paint(theme, { motion = db.motion, smoke = db.smoke, flanks = db.emblems })
end

local function Place(aura, seed, outline)
	local s, own, frame = seed.scale, seed.rect, aura.frame
	local out = OUTSET + Aura.Overhang(BORDER, artScale)
	frame:SetParent(seed.parent)
	Skin.ToGround(frame)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", seed.frame, "TOPLEFT",
		(outline[1] - own[1]) / s - out, (outline[4] - own[4]) / s + seed.top + out)
	frame:SetPoint("BOTTOMRIGHT", seed.frame, "BOTTOMRIGHT",
		(outline[3] - own[3]) / s + out, (outline[2] - own[2]) / s - seed.bottom - out)
end

local function Arrange(list)
	local used = 0
	while #list > 0 do
		local rects, rest, seed = {}, {}, list[1]
		for i, window in ipairs(list) do rects[i] = window.rect end
		local outline, set = BarWrap.Join(rects, JOIN * seed.scale)
		for i, window in ipairs(list) do
			if not set[i] then rest[#rest + 1] = window end
		end
		list, used = rest, used + 1
		local aura = auras[used]
		if not aura then
			aura = Aura.New(UIParent, { smoke = 0.5, border = BORDER, flanks = 46 })
			auras[used] = aura
		end
		aura:SetScale(artScale)
		Place(aura, seed, outline)
		PaintAura(aura)
		aura:SetShown(true)
	end
	for i = used + 1, #auras do auras[i]:SetShown(false) end
end

local function Changed(list)
	if not last or #last ~= #list then return true end
	for i, window in ipairs(list) do
		if window.frame ~= last[i].frame then return true end
		for side = 1, 4 do
			if math.abs(window.rect[side] - last[i].rect[side]) > 0.5 then return true end
		end
	end
	return false
end

local function Update()
	local list = active and FindWindows() or {}
	if not Changed(list) then return end
	last = { unpack(list) }
	Arrange(list)
end

local watcher
local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if active and not watcher then
		watcher = CreateFrame("Frame")
		local wait = 0
		watcher:SetScript("OnUpdate", function(_, elapsed)
			wait = wait + elapsed
			if wait < CHECK then return end
			wait = 0
			Update()
		end)
	end
	if watcher then watcher:SetShown(active) end
	last = nil
	Update()
end

function Meters:OnInitialize(savedOptions)
	db = savedOptions
end

function Meters:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Meters:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Meters:ApplyTheme(newTheme)
	theme = newTheme
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Meters)
