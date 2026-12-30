-- Component "targetCast": the cast bars of the target and the focus in the art of whoever is casting, as their
-- frames (TargetArt.lua): players in the art of their class and specialization, creatures in that of their type.
-- The fill, the red of an interrupted cast, the icon and the shield stay as the game draws them: in PvP the
-- game does not tell addons which casts can be interrupted.
--
-- The game hangs these bars below the buffs, and then it may keep their size secret and stop our scripts for
-- it. So our frame has a size of its own, and everything is painted when the target changes, not when a cast begins.
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local LAYOUT_KEY = "targetCast.layout"
local WIDTH, HEIGHT = 150, 10   -- TargetSpellBarTemplate
local TEXT_HEIGHT = 12          -- Blizzard's box for the name of the spell, below the bar
local OUTSET = 3                -- the rim of the hollow frame then touches the bar
local BORDER, SMOKE, EMBLEM = 0.32, 0.36, 32
-- Frame levels above the unit frame. The game puts the bar one below it, where the lower side of a large
-- portrait ring would hide the end of a cast. The target of the target stays on top.
local OWN_LEVEL, ABOVE = -1, 4

local TargetCast = {
	id = "targetCast",
	title = "Target Cast Bars",
	defaults = { enabled = true, scale = 1, target = true, focus = true, monsters = true, emblem = true, smoke = true, motion = true },
	options = {
		{ key = "target", label = "Cast bar of the target", type = "toggle" },
		{ key = "focus", label = "Cast bar of the focus", type = "toggle" },
		{ key = "monsters", label = "Art for creatures and NPCs, friendly ones too", type = "toggle" },
		{ key = "emblem", label = "Emblem at the right side", type = "toggle" },
		{ key = "smoke", label = "Smoke around the bar", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db
local enabled = false
local artScale = 1
local units = { { unit = "target", host = "TargetFrame" }, { unit = "focus", host = "FocusFrame" } }

local function Raise(item, level)
	item.bar:SetFrameLevel(math.max(0, item.frame:GetFrameLevel() + level))
	-- Below the bar, so that name, fill, icon and shield stay in front.
	item.aura.frame:SetFrameLevel(math.max(0, item.bar:GetFrameLevel() - 1))
end

local function Place(item)
	Raise(item, enabled and db[item.unit] and ABOVE or OWN_LEVEL)
	item.aura:SetScale(artScale)
	local outset = OUTSET + Aura.Overhang(BORDER, artScale)
	item.aura.frame:ClearAllPoints()
	item.aura.frame:SetSize(WIDTH + 2 * outset, HEIGHT + TEXT_HEIGHT + 2 * outset)
	item.aura.frame:SetPoint("TOPLEFT", item.bar, "TOPLEFT", -outset, outset)
	item.aura:Fit()
end

local function Plain(item)
	if not item.painted then return end
	item.painted = nil
	item.aura:SetShown(false)
	item.ledger:RestoreAll()
end

-- Only our own frame and pictures without protection: the target may change in combat.
local function Update(item)
	if not item.aura then return end
	local theme, hidden
	if enabled and db[item.unit] then theme, hidden = ns.UnitTheme(item.unit, { monsters = db.monsters, wait = true }) end
	if not Skin.Texture(theme, "frameBorder") then return Plain(item) end
	if theme == item.painted and not item.dressed and not Skin.IsSecret(hidden) then return end
	item.dressed = false
	item.aura:Paint(theme, { motion = db.motion, smoke = db.smoke, flanks = db.emblem })
	if Skin.IsSecret(hidden) then
		item.dressed = true
		item.aura:Dress(hidden)
	end
	local r, g, b = Skin.Color(theme, "primary")
	item.ground:SetColorTexture(0.03 + 0.05 * r, 0.03 + 0.05 * g, 0.03 + 0.05 * b, 0.88)
	if not item.painted then
		for _, region in ipairs({ item.bar.Border, item.bar.TextBorder }) do
			item.ledger:Save(region, "alpha")
			region:SetAlpha(0)
		end
		item.aura:SetShown(true)
	end
	item.painted = theme
end

local function Create(item, host, bar)
	local aura = Aura.New(bar, { smoke = SMOKE, border = BORDER, flanks = EMBLEM, noLeft = true }) -- the icon is on the left
	local ground = aura.frame:CreateTexture(nil, "ARTWORK", nil, 7)
	ground:SetPoint("TOPLEFT", aura.frame, "TOPLEFT", 1, -1)
	ground:SetPoint("BOTTOMRIGHT", aura.frame, "BOTTOMRIGHT", -1, 1)
	item.frame, item.bar, item.aura, item.ground, item.ledger = host, bar, aura, ground, Skin.NewLedger()
	local function again() ns:Try("targetCast", Update, item) end
	ns.Inspect:Watch(again)
	-- The game calls them for every new target, and when a neutral creature becomes an enemy.
	for _, method in ipairs({ "CheckClassification", "CheckFaction" }) do
		if type(host[method]) == "function" then hooksecurefunc(host, method, again) end
	end
end

local function Layout()
	for _, item in ipairs(units) do
		local host = _G[item.host]
		local bar = host and host.spellbar
		if enabled and bar and not item.aura and bar.Border and bar.TextBorder then Create(item, host, bar) end
		if item.aura then
			Plain(item) -- the settings may have changed
			Place(item)
			Update(item)
		end
	end
end

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function TargetCast:OnInitialize(savedOptions)
	db = savedOptions
end

function TargetCast:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function TargetCast:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function TargetCast:ApplyTheme()
	Request()
end

ns.Components:Register(TargetCast)
