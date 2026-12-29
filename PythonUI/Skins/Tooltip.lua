-- Component "tooltip": the pop-up window that describes an item, a spell or a character, in one of four designs.
-- Only the ground and the border change. The game keeps writing, sizing and placing its tooltips itself.
local _, ns = ...
local Skin, Plaque = ns.Skin, ns.Plaque

local LAYOUT_KEY = "tooltip.layout"
local TOOLTIPS = {
	"GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2",
	"EmbeddedItemTooltip", "GameNoHeaderTooltip", "GameSmallHeaderTooltip", "BuffFrameTooltip", "FriendsTooltip",
}
local CONFLICTS = { "ElvUI", "TipTac", "TinyTooltip" }
local OUTSET = 1           -- the border then stays clear of the text and of the health bar
local HEALTH = 9           -- the health bar of a character hangs below the tooltip, 8 high

local Tooltip = {
	id = "tooltip",
	title = "Tooltips",
	defaults = {
		enabled = true, scale = 1, design = "classic", ornaments = false, sigil = true, crest = false, smoke = false, motion = true, dark = 0.95,
	},
	options = {
		{ key = "design", label = "Design", type = "select", choices = Plaque.DESIGNS,
			tooltip = "The window that describes an item, a spell or a character. Sets the four switches below.",
			presets = {
				slim = { ornaments = false, sigil = false, crest = false, smoke = false },
				classic = { ornaments = false, sigil = true, crest = false, smoke = false },
				ornate = { ornaments = true, sigil = true, crest = false, smoke = false },
				royal = { ornaments = true, sigil = true, crest = true, smoke = true },
			} },
		{ key = "ornaments", label = "Large ornaments around the tooltip", type = "toggle" },
		{ key = "sigil", label = "Faint emblem in the background", type = "toggle" },
		{ key = "crest", label = "Crest on top", type = "toggle", tooltip = "Not on the windows that show the gear you wear." },
		{ key = "smoke", label = "Smoke around the tooltip", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "dark", label = "Dark background", type = "slider", min = 0.5, max = 1, step = 0.05, percent = true },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local arts = {} -- the game's tooltip -> { plaque, ledger, health }

local reported = false
local function HasConflict()
	local title = Skin.FindConflict(CONFLICTS)
	if title and not reported then
		reported = true
		Skin.Print(("Tooltip designs are off because %s changes the tooltips, too."):format(title))
	end
	return title ~= nil
end

-- Anchors and level of our own frame only, so it may run in combat.
local function Place(tooltip)
	local art = arts[tooltip]
	if not (art and active) then return end
	local frame = art.plaque.frame
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", tooltip, "TOPLEFT", -OUTSET, OUTSET)
	frame:SetPoint("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", OUTSET, -OUTSET - (art.health and HEALTH or 0))
	-- Behind the text, even after the game has lifted the tooltip.
	frame:SetFrameLevel(math.max(0, tooltip:GetFrameLevel() - 1))
	art.plaque.holder:SetFrameLevel(frame:GetFrameLevel())
end

local function Attach(tooltip)
	if arts[tooltip] then return arts[tooltip] end
	-- Tooltips keep their border in a fight against players: they only show when you ask for them.
	local worn = tooltip.CompareHeader ~= nil -- its label is where the crest would be
	local plaque = Plaque.New(tooltip, { border = 0.36, wrap = 0.24, smoke = 0.34, sigil = 96, crest = not worn and 54 or nil, keep = true })
	local art = { plaque = plaque, ledger = Skin.NewLedger() }
	arts[tooltip] = art
	tooltip:HookScript("OnShow", Place)
	local bar = tooltip.StatusBar
	if bar and bar.HookScript then
		local shown = bar:IsShown()
		art.health = not Skin.IsSecret(shown) and shown or false
		bar:HookScript("OnShow", function() art.health = true Place(tooltip) end)
		bar:HookScript("OnHide", function() art.health = false Place(tooltip) end)
	end
	return art
end

local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil and not HasConflict()
	for _, name in ipairs(TOOLTIPS) do
		local tooltip = _G[name]
		if tooltip and active and tooltip.NineSlice then
			local art = Attach(tooltip)
			-- The frame, not its pieces: the game paints and shows those again for every tooltip.
			art.ledger:Save(tooltip.NineSlice, "alpha")
			tooltip.NineSlice:SetAlpha(0)
			Place(tooltip)
			art.plaque:Paint(theme, db, artScale)
			art.plaque:SetShown(true)
		elseif tooltip and arts[tooltip] then
			arts[tooltip].plaque:SetShown(false)
			arts[tooltip].ledger:RestoreAll()
		end
	end
end

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Tooltip:OnInitialize(savedOptions)
	db = savedOptions
end

function Tooltip:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Tooltip:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function Tooltip:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(Tooltip)
