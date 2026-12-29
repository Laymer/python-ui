-- Component "wheel": art around the main menu of the controller interface (GamepadRadial), a wheel with
-- eight choices. The art lies behind the wheel, so its icons and names stay as they are, and it is a child
-- of the wheel, so it opens and closes with it.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "wheel.layout"
-- Interface units. Blizzard's picture is 540 wide, but its slices end at about 233 from the middle.
local OPENING = 462                 -- the ring starts just below the edge of the slices
local RING = OPENING * 512 / 368    -- the picture of the ring (tools/art/pyart/wrap.py)
local CROWN = 1.122                 -- outer art compared with the ring, as on the minimap
local HALO = CROWN * 1.1
-- The wheel stands right of the middle of the screen: the emblems stay close, or they would leave it.
local EMBLEM, EMBLEM_X = 150, 0.445
local SMOKE, SMOKE_BACK = 0.62, 0.55
local TURN, TURN_BACK = 80, -47
local TITLE_X, TITLE_Y = 26, 9 -- the plate around the title

local Wheel = {
	id = "wheel",
	title = "Controller Main Menu",
	defaults = { enabled = true, scale = 1, crown = true, emblems = true, smoke = true, motion = true, highlight = true },
	options = {
		{ key = "crown", label = "Large ornaments around the wheel", type = "toggle" },
		{ key = "emblems", label = "Emblems at the sides", type = "toggle" },
		{ key = "highlight", label = "Selection in the color of your specialization", type = "toggle" },
		{ key = "smoke", label = "Smoke around the wheel", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local art
local ledger = Skin.NewLedger()

-- Blizzard makes the slice gray for a choice that is not available, and only then.
local function PaintSelection(wheel, segmentIndex)
	local slice = wheel.SegmentHighlight
	if not (active and db.highlight and slice) then return end
	local segment = wheel.SegmentList and wheel.SegmentList[segmentIndex or wheel.currentIndex]
	slice:SetDesaturated(true)
	if segment and not segment:IsEnabled() then
		slice:SetVertexColor(1, 1, 1)
	else
		slice:SetVertexColor(Skin.Color(theme, "glow"))
	end
end

local function Create(wheel)
	local frame = CreateFrame("Frame", nil, wheel)
	frame:EnableMouse(false)
	frame:Hide()
	frame:SetFrameLevel(math.max(0, wheel:GetFrameLevel() - 1))
	frame:SetPoint("CENTER", wheel.Background or wheel, "CENTER", 0, 0)
	art = { frame = frame, emblems = {} }
	local function Add(layer, sub)
		local texture = frame:CreateTexture(nil, layer, nil, sub)
		texture:SetPoint("CENTER", frame, "CENTER", 0, 0)
		return texture
	end
	art.halo = Add("BACKGROUND", -8)
	art.halo:SetTexture(Aura.MEDIA .. "Halo.tga")
	art.halo:SetBlendMode("ADD")
	art.pulse = Aura.Pulse(art.halo)
	art.crown = Add("BACKGROUND", 1)
	art.smoke = Add("BORDER", 1)
	art.ring = Add("ARTWORK", 1)
	art.back = Add("ARTWORK", 2)
	art.back:SetTexCoord(1, 0, 0, 1)
	art.ornament = Add("ARTWORK", 3)
	art.turn, art.turnBack = Aura.Turn(art.smoke, TURN), Aura.Turn(art.back, TURN_BACK)
	for side = 1, 2 do
		local texture = Add("OVERLAY", 1)
		texture:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
		art.emblems[side] = texture
	end
	-- The title stands where the ornaments are: a plate of the theme keeps it readable. One level higher
	-- than the ring, so level with the wheel, whose own text is drawn later.
	if wheel.HeaderText then
		art.title = Aura.New(frame, { smoke = 0.3, plate = true, keep = true })
		art.title.frame:SetPoint("TOPLEFT", wheel.HeaderText, "TOPLEFT", -TITLE_X, TITLE_Y)
		art.title.frame:SetPoint("BOTTOMRIGHT", wheel.HeaderText, "BOTTOMRIGHT", TITLE_X, -TITLE_Y)
	end
	if wheel.BeginSelection then hooksecurefunc(wheel, "BeginSelection", PaintSelection) end
end

local function Resize()
	local size = RING
	art.frame:SetSize(size, size)
	for _, key in ipairs({ "smoke", "ring", "back", "ornament" }) do art[key]:SetSize(size, size) end
	art.crown:SetSize(size * CROWN, size * CROWN)
	art.halo:SetSize(size * HALO, size * HALO)
	for side, texture in ipairs(art.emblems) do
		texture:SetSize(EMBLEM * artScale, EMBLEM * artScale)
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", art.frame, "CENTER", (side == 1 and -1 or 1) * size * EMBLEM_X, 0)
	end
end

local function Set(texture, key, wanted)
	local path = wanted and Skin.Texture(theme, key) or nil
	if path then texture:SetTexture(path) end
	texture:SetShown(path ~= nil)
	return path ~= nil
end

local function Paint()
	local style = Skin.Style(theme)
	Resize()
	Set(art.ring, "minimapRing", true)
	Set(art.ornament, "minimapOrnament", true)
	Set(art.crown, "minimapCrown", db.crown)
	for _, texture in ipairs(art.emblems) do Set(texture, "minimapFlanks", db.emblems) end
	for _, part in ipairs({ { art.smoke, art.turn, TURN, 1 }, { art.back, art.turnBack, TURN_BACK, SMOKE_BACK } }) do
		local texture, turn, seconds, strength = unpack(part)
		local shown = Set(texture, "minimapSmoke", db.smoke)
		texture:SetBlendMode(style.add and "ADD" or "BLEND")
		texture:SetAlpha(SMOKE * style.smoke * strength)
		Aura.SetTurn(turn, seconds / style.speed)
		Aura.Play(turn, shown and db.motion and true or false)
	end
	local r, g, b = Skin.Color(theme, "glow")
	art.halo:SetVertexColor(r, g, b)
	art.halo:SetAlpha(style.low)
	Aura.SetPulse(art.pulse, style.low, style.high, style.seconds)
	Aura.Play(art.pulse, db.motion and true or false)
	if art.title then
		art.title:Paint(theme, { motion = db.motion and db.smoke, plate = true })
		art.title:SetShown(true)
	end
	art.frame:Show()
end

local function PaintParts(wheel)
	ledger:RestoreAll()
	if wheel.HeaderText then
		ledger:Save(wheel.HeaderText, "vertex")
		wheel.HeaderText:SetVertexColor(Skin.Color(theme, "text"))
	end
	if db.highlight and wheel.SegmentHighlight then
		ledger:Save(wheel.SegmentHighlight, "vertex", "desaturated")
		PaintSelection(wheel)
	end
end

local function Layout()
	local wheel = GamepadRadial
	active = enabled and wheel ~= nil and Skin.Texture(theme, "minimapRing") ~= nil
	if active then
		if not art then Create(wheel) end
		Paint()
		PaintParts(wheel)
	elseif art then
		art.frame:Hide()
		ledger:RestoreAll()
	end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Wheel:OnInitialize(savedOptions)
	db = savedOptions
end

function Wheel:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Wheel:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function Wheel:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(Wheel)
