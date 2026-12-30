-- Component "scoreboard": the art of the theme on the scoreboard of battlegrounds, on the window at the end of a
-- match, and behind the score at the top of the screen. The windows are drawn by Windows.lua, like all others.
--
-- The score belongs to the widgets of the game. Whatever addons put into their container makes the game's own
-- code fail later on, so our panel only lies behind it: its parent is the screen, and the game never sees it.
-- It shows only in battlegrounds, because the game uses the same place for other things elsewhere.
local _, ns = ...
local Skin, Art, Plaque = ns.Skin, ns.WindowArt, ns.Plaque

local LAYOUT_KEY = "scoreboard.layout"
local INSET = 5 -- as in Menus.lua: windows without a picture
local LIST = {
	-- content, categories: the page with the players, and the strip with the names of its columns
	{ key = "boards", name = "PVPMatchScoreboard", picture = Art.NO_PICTURE, inset = INSET, content = "Content", categories = "ScrollCategories" },
	{ key = "boards", name = "PVPMatchResults", picture = Art.NO_PICTURE, inset = INSET, content = "content", categories = "scrollCategories", below = 50 },
}
local SIDE, TOP, BOTTOM = 18, 8, 11   -- the panel is larger than the score by this much
-- Warsong Gulch: the icon of a carried flag stands beside the text, outside of the size that the game reports.
local WARSONG, WARSONG_SIDE = 489, 38
local LEAST_WIDTH, LEAST_HEIGHT = 40, 12 -- a smaller container is empty
local DARK = 0.72
local CHECK = 0.5 -- seconds

local Scoreboard = {
	id = "scoreboard",
	title = "PvP Scoreboard and Score",
	defaults = { enabled = true, scale = 1, boards = true, panel = true, score = true, emblem = true, smoke = true, motion = true },
	options = {
		{ key = "boards", label = "Art on the scoreboard and the end screen", type = "toggle",
			tooltip = "Ornaments and crest follow the page Windows." },
		{ key = "panel", label = "Class look inside the scoreboard", type = "toggle" },
		{ key = "score", label = "Art behind the score at the top", type = "toggle",
			tooltip = "Only in battlegrounds." },
		{ key = "emblem", label = "Emblems beside the score", type = "toggle" },
		{ key = "smoke", label = "Smoke around the score", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
}

local db, theme
local owner = { on = false, scale = 1 }
table.insert(Art.owners, owner)
for _, item in ipairs(LIST) do
	item.owner = owner
	table.insert(Art.windows, item)
end

---------------------------------------------------------------------------
-- Inside the windows
---------------------------------------------------------------------------

local insides = {} -- name of the window -> { pane, strip }

local function PaintInside()
	local on = owner.on and db.boards and db.panel and Skin.Texture(Art.theme, "windowPanel") ~= nil and Skin.Texture(Art.theme, "frameBorder") ~= nil
	for _, item in ipairs(LIST) do
		local window = _G[item.name]
		local content = window and window[item.content]
		local own = insides[item.name]
		if on and content and not own then
			own = { pane = Art.CreatePane(content, { 0, 0, 0, -(item.below or 0) }, { open = true, centered = true, calm = true }), strip = {} }
			local strip = content[item.categories]
			for _, region in ipairs(strip and { strip:GetRegions() } or {}) do
				if region:GetObjectType() == "Texture" then own.strip[#own.strip + 1] = region end
			end
			insides[item.name] = own
		end
		if own then
			Art.PaintPane(own.pane, on)
			local r, g, b = Skin.Color(Art.theme, "glow")
			for _, region in ipairs(own.strip) do
				if on then
					Art.ledger:Save(region, "desaturated", "vertex")
					region:SetDesaturated(true)
					region:SetVertexColor(r, g, b, 1)
				else
					Art.ledger:Restore(region)
				end
			end
		end
	end
end
table.insert(Art.parts, PaintInside)

---------------------------------------------------------------------------
-- Behind the score
---------------------------------------------------------------------------

local plaque, watcher
local active, wait = false, 0

local function InBattleground()
	local _, place = IsInInstance()
	return not Skin.IsSecret(place) and place == "pvp"
end

local function Filled()
	local width, height = UIWidgetTopCenterContainerFrame:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) then return true end
	return width >= LEAST_WIDTH and height >= LEAST_HEIGHT
end

local function Place()
	local container, map = UIWidgetTopCenterContainerFrame, select(8, GetInstanceInfo())
	local side = not Skin.IsSecret(map) and map == WARSONG and WARSONG_SIDE or SIDE
	plaque.frame:ClearAllPoints()
	plaque.frame:SetPoint("TOPLEFT", container, "TOPLEFT", -side, TOP)
	plaque.frame:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", side, -BOTTOM)
end

local function UpdateScore()
	local visible = UIWidgetTopCenterContainerFrame:IsVisible()
	plaque:SetShown((Skin.IsSecret(visible) or visible) and Filled() or false)
end

-- Inside a battleground it looks twice a second whether there is a score. Elsewhere nothing runs.
local function Tick(_, elapsed)
	wait = wait + elapsed
	if wait < CHECK then return end
	wait = 0
	UpdateScore()
end

local function Watch()
	if not plaque then return end
	local inside = active and InBattleground()
	watcher:SetScript("OnUpdate", inside and Tick or nil)
	if inside then
		Place()
		UpdateScore()
	else
		plaque:SetShown(false)
	end
end

local function CreateScore()
	plaque = Plaque.New(UIParent, { border = 0.36, wrap = 0.2, smoke = 0.36, flanks = 38, keep = true })
	plaque.frame:SetFrameStrata("LOW") -- the score is in MEDIUM
	-- Without borders in PvP the dark panel goes, too.
	ns.Borders:Watch({ SetBorderAlpha = function(_, alpha) plaque.frame:SetAlpha(alpha) end })
	watcher = CreateFrame("Frame")
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	watcher:SetScript("OnEvent", Watch)
end

local function Layout()
	active = owner.on and db.score and Skin.Texture(theme, "frameBorder") ~= nil and UIWidgetTopCenterContainerFrame ~= nil
	if active then
		if not plaque then CreateScore() end
		plaque:Paint(theme, { design = "classic", emblem = db.emblem, smoke = db.smoke, motion = db.motion, dark = DARK }, owner.scale)
	end
	Watch()
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Request()
	Art.Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Scoreboard:OnInitialize(savedOptions)
	db, owner.db = savedOptions, savedOptions
end

function Scoreboard:SetScale(scale)
	owner.scale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Scoreboard:SetEnabled(isEnabled)
	owner.on = isEnabled and db ~= nil
	Request()
end

function Scoreboard:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(Scoreboard)
