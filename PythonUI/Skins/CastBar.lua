-- Component "castBar": art around the player's own cast bar and a fill in the material of the specialization:
-- fire, ice, venom, steel (tools/art/resources.py). Without one it is the bar of the game in the color of the theme.
-- The art is a child of Blizzard's bar: it shows, fades and moves with it, and costs nothing between casts.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "castBar.layout"
local FILL = "Interface\\AddOns\\PythonUI\\Media\\Resources\\Cast_%s_%s.tga" -- none for a character without a specialization
local BARS = { "PlayerCastingBarFrame", "OverlayPlayerCastingBarFrame" }
local OUTSET = 3           -- the rim of the hollow frame then touches the bar
local TEXT_HEIGHT = 12     -- Blizzard's box for the name of the spell, below the bar
local BORDER, SMOKE = 0.36, 0.42
local EMBLEM, EMBLEM_OUT = 40, 12 -- the middle of an emblem lies this far outside (Aura.lua)
local TIME_GAP = 4

local CastBar = {
	id = "castBar",
	title = "Cast Bar",
	defaults = { enabled = true, scale = 1, fill = true, emblems = true, smoke = true, motion = true },
	options = {
		{ key = "fill", label = "Bar in the material of your specialization", type = "toggle" },
		{ key = "emblems", label = "Emblems at the sides", type = "toggle" },
		{ key = "smoke", label = "Smoke around the bar", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme, fill
local enabled, active = false, false
local artScale = 1
local arts = {} -- Blizzard's bar -> { aura, ground, ledger, filled }

---------------------------------------------------------------------------
-- Fill
---------------------------------------------------------------------------

-- Blizzard sets picture and color again for every cast and when it ends or fails.
local function PaintFill(bar)
	local art = arts[bar]
	local texture = art and bar:GetStatusBarTexture()
	if not texture then return end
	local kind = bar.barType
	-- An interrupted cast stays red, a kind that may not be read keeps Blizzard's color.
	local ours = active and db.fill and not Skin.IsSecret(kind) and kind ~= "interrupted" and kind ~= "empowered"
	if ours then
		if fill then
			local atlas = texture:GetAtlas()
			if atlas and not Skin.IsSecret(atlas) then art.atlas = atlas end
			bar:SetStatusBarTexture(fill)
			texture:SetDesaturated(false)
			bar:SetStatusBarColor(1, 1, 1)
		else
			texture:SetDesaturated(true)
			bar:SetStatusBarColor(Skin.Color(theme, "glow"))
		end
		art.filled = true
	elseif art.filled then
		-- After a new choice of Blizzard only the gray has to go. Otherwise our picture is still there.
		texture:SetDesaturated(false)
		if art.atlas and not texture:GetAtlas() then
			bar:SetStatusBarTexture(art.atlas)
			bar:SetStatusBarColor(1, 1, 1)
		end
		art.filled = nil
	end
end

---------------------------------------------------------------------------
-- Place: anchors of our own frame only
---------------------------------------------------------------------------

-- The bar has three looks: free on the screen with the name below, small below the player frame with the
-- name on the bar and an icon at its left, and over a window with the name above.
local function Fit(bar)
	local art = arts[bar]
	if not (art and active) then return end
	local small = bar.look == "UNITFRAME"
	local below = not small and bar.look ~= "OVERLAY" and not bar.classicStyleCastBar
	local frame = art.aura.frame
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", bar, "TOPLEFT", -OUTSET, OUTSET)
	frame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", OUTSET, -OUTSET - (below and TEXT_HEIGHT or 0))
	local emblems = db.emblems and not small and Skin.Texture(theme, "minimapFlanks") ~= nil
	for _, texture in ipairs(art.aura.flanks) do
		texture:SetSize(EMBLEM * artScale, EMBLEM * artScale)
		texture:SetShown(emblems)
	end
	-- The seconds that are left would lie on the right emblem.
	local time = bar.CastTimeText
	if time then
		if emblems then
			art.ledger:Save(time, "points")
			time:ClearAllPoints()
			time:SetPoint("LEFT", bar, "RIGHT", OUTSET + EMBLEM_OUT + EMBLEM * artScale / 2 + TIME_GAP, 0)
		else
			art.ledger:Restore(time)
		end
	end
end

---------------------------------------------------------------------------
-- Paint
---------------------------------------------------------------------------

local function Attach(bar)
	local art = arts[bar]
	if art then return art end
	local aura = Aura.New(bar, { smoke = SMOKE, border = BORDER, flanks = EMBLEM })
	-- Below the bar, so that name, fill and sparks stay in front.
	aura.frame:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
	-- Dark ground for the name, in front of the smoke.
	local ground = aura.frame:CreateTexture(nil, "ARTWORK", nil, 7)
	ground:SetPoint("TOPLEFT", aura.frame, "TOPLEFT", 1, -1)
	ground:SetPoint("BOTTOMRIGHT", aura.frame, "BOTTOMRIGHT", -1, 1)
	art = { aura = aura, ground = ground, ledger = Skin.NewLedger() }
	arts[bar] = art
	hooksecurefunc(bar, "SetLook", Fit)
	hooksecurefunc(bar, "UpdateBarFillTexture", PaintFill)
	return art
end

local function Hide(region, ledger)
	if not region then return end
	ledger:Save(region, "alpha")
	region:SetAlpha(0)
end

local function Paint(bar)
	local art = Attach(bar)
	Hide(bar.Border, art.ledger)
	Hide(bar.TextBorder, art.ledger)
	art.aura.style.smoke = SMOKE * artScale
	art.aura:Paint(theme, { motion = db.motion, smoke = db.smoke, flanks = db.emblems })
	-- The flash at the end of a cast is gold.
	if bar.Flash then
		art.ledger:Restore(bar.Flash)
		if db.fill then
			art.ledger:Save(bar.Flash, "vertex", "desaturated")
			bar.Flash:SetDesaturated(true)
			bar.Flash:SetVertexColor(Skin.Color(theme, "glow"))
		end
	end
	local r, g, b = Skin.Color(theme, "primary")
	art.ground:SetColorTexture(0.03 + 0.05 * r, 0.03 + 0.05 * g, 0.03 + 0.05 * b, 0.88)
	Fit(bar)
	art.aura:SetShown(true)
	PaintFill(bar)
end

local function Restore(bar, art)
	art.aura:SetShown(false)
	art.ledger:RestoreAll()
	if art.filled then
		PaintFill(bar)
		bar:SetStatusBarColor(1, 1, 1)
	end
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	for _, name in ipairs(BARS) do
		local bar = _G[name]
		if bar and active and bar.SetLook and bar.UpdateBarFillTexture then
			Paint(bar)
		elseif arts[bar] then
			Restore(bar, arts[bar])
		end
	end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function CastBar:OnInitialize(savedOptions)
	db = savedOptions
end

function CastBar:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function CastBar:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function CastBar:ApplyTheme(newTheme, class, key)
	theme = newTheme
	fill = class and key and key ~= "DEFAULT" and theme ~= ns.Neutral and FILL:format(class, key) or nil
	Request()
end

ns.Components:Register(CastBar)
