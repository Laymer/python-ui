-- Component "procs": timers for what starts by chance, in one calm row on top of the action bars. At most three at a
-- time, each kind in a place of its own, so nothing moves when one ends: what your own abilities started at the left,
-- the effect on your target in the middle, weapon and gear at the right. In one place the one that ends first shows.
-- Which effects: ProcData.lua.
--
-- In combat the game keeps all effects secret. So the timers are buttons of its own CustomAuraContainerTemplate: the
-- game picks the effect, fills in icon, name, bar and seconds, and shows and hides them. Nothing here ever learns
-- which one is there. It locks each button while effects are secret, therefore place and size are those of plain
-- frames of ours (spots) and everything inside a button is made in the moment it is created.
local _, ns = ...
local Skin = ns.Skin

local LAYOUT_KEY = "procs.layout"
local FILL = "Interface\\AddOns\\PythonUI\\Media\\Resources\\Cast_%s_%s.tga"
local MARK = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestMark.tga"
local HEIGHT, GAP, ROW_GAP = 26, 8, 4      -- of a timer, between two, between the rows
local USUAL, LEAST, MOST = 180, 120, 260   -- width of a timer: a third of the bar, within these
local ICON, BORDER = 22, 128 / 104
local BAR, BAR_LEFT = 15, 31               -- height, and from the left end of the timer
local EDGE, CORNER, OUT = 0.2, 48, 5.5     -- FrameBorder: its scale, the corner in the picture, how far it stands out
local ABOVE, ABOVE_BARE = 20, 5            -- free space over the bars, with and without the art around them
local POP, SMALL = 0.28, 0.8
local LAST = 3                             -- seconds that are red and have tenths
local RED = { 1, 0.36, 0.3 }
local LONGEST = 60
-- Some materials are too dark to see at a glance how much is left.
local LIFT = { ROGUE_SUBTLETY = 0.3, WARRIOR_PROTECTION = 0.24, WARLOCK_AFFLICTION = 0.16, WARLOCK_DESTRUCTION = 0.12, HUNTER_SURVIVAL = 0.12, PRIEST_SHADOW = 0.12 }

local DIM = { PRIEST_HOLY = 0.6, PALADIN_HOLY = 0.62, MAGE_FIRE = 0.72, MAGE_FROST = 0.66, PALADIN_RETRIBUTION = 0.7, PRIEST_DISCIPLINE = 0.62, SHAMAN_ENHANCEMENT = 0.75,
	PALADIN_PROTECTION = 0.78, ROGUE_COMBAT = 0.76, MAGE_ARCANE = 0.76, SHAMAN_RESTORATION = 0.8, SHAMAN_ELEMENTAL = 0.78, WARRIOR_ARMS = 0.76, HUNTER_MARKSMANSHIP = 0.8,
	WARLOCK_DEMONOLOGY = 0.78, ROGUE_ASSASSINATION = 0.8 }

ns.BarLook = { LIFT = LIFT, DIM = DIM } -- also for the bar of a flight

local Procs = {
	id = "procs",
	title = "Proc Timers",
	defaults = { enabled = true, scale = 1, own = true, target = true, gear = true, amount = 3, names = true, movable = true },
	options = {
		{ key = "own", label = "Procs of your abilities and talents", type = "toggle", tooltip = "At the left." },
		{ key = "target", label = "Your effects on the target", type = "toggle", tooltip = "In the middle. For healers also those on a friendly target, for Beast Mastery those on the pet." },
		{ key = "gear", label = "Procs of weapons, enchants and gear", type = "toggle", tooltip = "At the right." },
		{ key = "amount", label = "How many timers at the same time", type = "select",
			choices = { { value = 1, label = "One" }, { value = 3, label = "Up to three" }, { value = 6, label = "Up to six, in two rows" } },
			tooltip = "In one place the timer that ends first shows. One: only your own procs and gear. Six: the main proc of your specialization stays in the lower row." },
		{ key = "names", label = "Names on the timers", type = "toggle" },
	},
}

local db, theme, class, key
local enabled, broken = false, false
local size = 1
local root
local spots = {}       -- plain frames: 1 to 3 the lower row, 4 to 6 the upper one
local containers = {}  -- unit -> container of the game
local timers = {}      -- name of a slot -> its parts
local examples
local unpainted = false

-- slot, unit, filter, spot, crosshair
local SLOTS = {
	{ "own", "player", "HELPFUL|PLAYER", 1 }, { "own2", "player", "HELPFUL|PLAYER", 4 },
	{ "enemy", "target", "HARMFUL|PLAYER", 2, true }, { "enemy2", "target", "HARMFUL|PLAYER", 5, true },
	{ "friend", "target", "HELPFUL|PLAYER", 2, true }, { "friend2", "target", "HELPFUL|PLAYER", 5, true },
	{ "pet", "pet", "HELPFUL", 2 }, { "pet2", "pet", "HELPFUL", 5 },
	{ "gear", "player", "HELPFUL|PLAYER", 3 }, { "gear2", "player", "HELPFUL|PLAYER", 6 },
}

local function Locked()
	return C_Secrets ~= nil and C_Secrets.ShouldAurasBeSecret ~= nil and C_Secrets.ShouldAurasBeSecret() and true or false
end

---------------------------------------------------------------------------
-- One timer: the same parts for a button of the game and for the example
---------------------------------------------------------------------------

local function Text(parent, height, align)
	local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local font = text:GetFont()
	if font then text:SetFont(font, height, "OUTLINE") end
	text:SetShadowOffset(0, 0)
	text:SetJustifyH(align)
	text:SetWordWrap(false)
	return text
end

local function Build(host, crosshair)
	local body = CreateFrame("Frame", nil, host) -- carries the animation
	body:SetAllPoints(host)
	body:EnableMouse(false)
	local level = body:GetFrameLevel()
	local timer = { body = body }

	local bar = CreateFrame("StatusBar", nil, body)
	timer.bar = bar
	bar:EnableMouse(false)
	bar:SetFrameLevel(level + 1)
	bar:SetHeight(BAR)
	bar:SetPoint("LEFT", body, "LEFT", BAR_LEFT, 0)
	bar:SetPoint("RIGHT", body, "RIGHT", -OUT, 0)
	timer.ground = bar:CreateTexture(nil, "BACKGROUND")
	timer.ground:SetAllPoints(bar)
	bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	local fill = bar:GetStatusBarTexture()
	timer.lift = bar:CreateTexture(nil, "ARTWORK", nil, 1)
	timer.lift:SetAllPoints(fill)
	timer.lift:SetBlendMode("ADD")
	timer.edge = bar:CreateTexture(nil, "ARTWORK", nil, 2)
	timer.edge:SetColorTexture(1, 0.94, 0.86, 0.8)
	timer.edge:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
	timer.edge:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	timer.edge:SetWidth(1.5)

	local rim = CreateFrame("Frame", nil, body)
	rim:EnableMouse(false)
	rim:SetFrameLevel(level + 2)
	rim:SetScale(EDGE)
	rim:SetPoint("TOPLEFT", bar, "TOPLEFT", -OUT / EDGE, OUT / EDGE)
	rim:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", OUT / EDGE, -OUT / EDGE)
	timer.rim = rim:CreateTexture(nil, "ARTWORK")
	timer.rim:SetAllPoints(rim)

	local front = CreateFrame("Frame", nil, body)
	front:EnableMouse(false)
	front:SetAllPoints(body)
	front:SetFrameLevel(level + 3)
	timer.icon = front:CreateTexture(nil, "ARTWORK")
	timer.icon:SetSize(ICON, ICON)
	timer.icon:SetPoint("LEFT", front, "LEFT", 2.5, 0)
	timer.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	timer.border = front:CreateTexture(nil, "OVERLAY")
	timer.border:SetSize(ICON * BORDER, ICON * BORDER)
	timer.border:SetPoint("CENTER", timer.icon, "CENTER", 0, 0)
	if crosshair then
		timer.mark = front:CreateTexture(nil, "OVERLAY", nil, 1)
		timer.mark:SetTexture(MARK)
		timer.mark:SetSize(ICON + 7, ICON + 7)
		timer.mark:SetPoint("CENTER", timer.icon, "CENTER", 0, 0)
	end
	timer.seconds = Text(front, 12, "RIGHT")
	timer.seconds:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
	timer.name = Text(front, 10, "LEFT")
	timer.name:SetPoint("LEFT", bar, "LEFT", 5, 0)
	timer.name:SetPoint("RIGHT", bar, "RIGHT", -34, 0)
	timer.stacks = Text(front, 12, "RIGHT")
	timer.stacks:SetPoint("BOTTOMRIGHT", timer.icon, "BOTTOMRIGHT", 3, -3)
	timer.stacks:SetTextColor(1, 0.88, 0.48)

	timer.pop = body:CreateAnimationGroup()
	local grow, come = timer.pop:CreateAnimation("Scale"), timer.pop:CreateAnimation("Alpha")
	grow:SetOrigin("CENTER", 0, 0)
	grow:SetScaleFrom(SMALL, SMALL)
	grow:SetScaleTo(1, 1)
	come:SetFromAlpha(0)
	come:SetToAlpha(1)
	for _, move in ipairs({ grow, come }) do
		move:SetDuration(POP)
		move:SetSmoothing("OUT")
	end
	return timer
end

local function Paint(timer)
	local r, g, b = Skin.Color(theme, "primary")
	timer.ground:SetColorTexture(0.03 + 0.04 * r, 0.03 + 0.04 * g, 0.03 + 0.04 * b, 0.9)
	local own = class and key and key ~= "DEFAULT" and theme ~= ns.Neutral
	r, g, b = Skin.Color(theme, "glow")
	timer.bar:SetStatusBarTexture(own and FILL:format(class, key) or "Interface\\TargetingFrame\\UI-StatusBar")
	local dim = own and DIM[class .. "_" .. key] or 1
	if own then timer.bar:SetStatusBarColor(dim, dim, dim) else timer.bar:SetStatusBarColor(r, g, b) end
	timer.lift:SetColorTexture(r, g, b, own and LIFT[class .. "_" .. key] or 0)
	timer.rim:SetTexture(Skin.Texture(theme, "frameBorder"))
	timer.rim:SetTextureSliceMargins(CORNER, CORNER, CORNER, CORNER)
	timer.rim:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
	timer.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
	if timer.mark then timer.mark:SetVertexColor(1, 0.86, 0.4) end
	timer.name:SetTextColor(Skin.Color(theme, "text"))
	timer.name:SetAlpha(db.names and 1 or 0)
end

---------------------------------------------------------------------------
-- Seconds: whole ones, and red with tenths at the end. The game counts and writes them.
---------------------------------------------------------------------------

local textOptions
local function SecondsText()
	if textOptions then return textOptions end
	local options = {}
	-- What this version of the game does not know is left out: then it writes the seconds in its own way.
	pcall(function()
		local rules = C_StringUtil.CreateNumericRuleFormatter()
		rules:SetBreakpoints({ { threshold = 0, format = "%.1f" }, { threshold = LAST, step = 1, format = "%.0f" } })
		options.textFormatter = rules
	end)
	pcall(function()
		local curve = C_CurveUtil.CreateColorCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, CreateColor(RED[1], RED[2], RED[3], 1))
		curve:AddPoint(LAST, CreateColor(1, 1, 1, 1))
		options.textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration }
	end)
	textOptions = options
	return options
end

---------------------------------------------------------------------------
-- The buttons of the game
---------------------------------------------------------------------------

local function Give(button, slot)
	local timer = Build(button, slot[5])
	Paint(timer)
	button:EnableMouse(false) -- clicks go through to the world
	button:SetAllPoints(spots[slot[4]])
	button:SetIcon(timer.icon)
	button:SetSpellName(timer.name)
	button:SetApplicationCount(timer.stacks)
	button:SetDurationBar(timer.bar, { direction = Enum.StatusBarTimerDirection.RemainingTime })
	if not pcall(button.SetDurationText, button, timer.seconds, SecondsText()) then button:SetDurationText(timer.seconds) end
	button:AddAuraShownAnimation(timer.pop)
	timers[slot[1]] = timer
end

local function Container(unit)
	local container = containers[unit]
	if not container then
		container = CreateFrame("AuraContainer", nil, root, "CustomAuraContainerTemplate")
		container:SetAllPoints(root)
		if container.SetEditModePreviewEnabled then container:SetEditModePreviewEnabled(false) end
		container:SetUnit(unit)
		containers[unit] = container
	end
	return container
end

local function Add(set, list)
	for _, spell in ipairs(list or {}) do set[spell] = true end
end

-- Which effects each slot may show. An empty list shows nothing.
local function Lists()
	local data = ns.ProcData
	local own = data[class] or {}
	local two, one = db.amount == 6, db.amount == 1
	local lists = {}
	for _, slot in ipairs(SLOTS) do lists[slot[1]] = {} end
	local main = own.main and own.main[key]
	if db.own then
		Add(lists.own, main)
		Add(two and main and lists.own2 or lists.own, own.own)
		if two then for spell in pairs(lists.own) do lists.own2[spell] = nil end end
	end
	if db.gear then
		local first = one and lists.own or lists.gear
		Add(first, data.weapon)
		Add(two and lists.gear2 or first, data.gear)
	end
	if db.target and not one then
		local pet = own.pet and own.pet[key]
		local function Pair(name, pair)
			if not pair then return end
			Add(lists[name], pair[1])
			Add(two and lists[name .. "2"] or lists[name], pair[2])
		end
		Pair("pet", pet)
		if not pet then
			Pair("enemy", own.target)
			Pair("friend", own.friend)
		end
	end
	return lists
end
Procs.Lists = Lists -- for the tests

local filled = {}      -- slot -> its list as text: a new list makes the game look through all effects again
local function Fill()
	local lists = Lists()
	for _, slot in ipairs(SLOTS) do
		local name, order = slot[1], {}
		for spell in pairs(lists[name]) do order[#order + 1] = spell end
		table.sort(order)
		local now = table.concat(order, " ")
		local filters = { includeSpellIDs = lists[name], maxDuration = LONGEST }
		if filled[name] ~= now and (now ~= "" or filled[name]) then
			local container = Container(slot[2])
			if filled[name] then
				container:SetAuraSlotCandidateFilters(name, filters)
			else
				container:AddAuraSlot(name, slot[3], { candidateFilters = filters,
					sortMethod = AuraContainerSortMethod.ExpirationOnly, sortDirection = AuraContainerSortDirection.Normal,
					initializeFrame = function(button) ns:Try("procs", Give, button, slot) end })
			end
			filled[name] = now
		end
	end
end

local function Repaint()
	-- The game has locked its buttons. They get the new look later.
	unpainted = next(timers) ~= nil and Locked()
	if not unpainted then for _, timer in pairs(timers) do Paint(timer) end end
	for _, timer in ipairs(examples or {}) do Paint(timer) end
end

---------------------------------------------------------------------------
-- Place: on top of the action bars, as wide as they are
---------------------------------------------------------------------------

local BARS = { "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7",
	"PetActionBar", "StanceBar", "PossessActionBar", "MultiCastActionBarFrame",
	"MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }

-- main and others: { left, bottom, right, top }. Returns the middle, the width and the lower edge of the row.
-- Only what reaches into the space of the row lifts it: bars beside it or far above do not.
local function Above(main, others, space, high)
	local left, right, top = main[1], main[3], main[4]
	local used, changed = {}, true
	while changed do
		changed = false
		for i, rect in ipairs(others) do
			if not used[i] and rect[4] > top and rect[2] < top + space + high and math.min(rect[3], right) - math.max(rect[1], left) > 1 then
				used[i], changed, top = true, true, rect[4]
			end
		end
	end
	return (left + right) / 2, right - left, top + space
end
Procs.Above = Above -- for the tests

local mover

local function Place()
	if not root or broken then return end
	local main = MainActionBar
	local rect = main and main:IsVisible() and ns.BarWrap.ScreenRect(main) or nil
	local first = main and main.actionButtons and main.actionButtons[1]
	local base = first and first.container and first.container:GetEffectiveScale()
	local screen = UIParent:GetEffectiveScale()
	if Skin.IsSecret(base) or Skin.IsSecret(screen) or screen <= 0 then return end
	local grown = (base or screen) / screen * size
	local unit = grown * screen -- of the screen for one of ours
	root:SetScale(grown)
	local rows = db.amount == 6 and 2 or 1
	local high = HEIGHT * rows + ROW_GAP * (rows - 1)
	local wide, x, y = USUAL, nil, nil
	if rect and rect[3] - rect[1] > rect[4] - rect[2] then
		local others = {}
		for _, name in ipairs(BARS) do
			local bar = _G[name]
			local own = bar and bar:IsVisible() and ns.BarWrap.ScreenRect(bar)
			if own then others[#others + 1] = own end
		end
		-- The cast bar comes and goes: its place stays free.
		local cast = PlayerCastingBarFrame and ns.BarWrap.ScreenRect(PlayerCastingBarFrame)
		if cast then others[#others + 1] = cast end
		local space = (ns.BarWrap.IsActive() and ABOVE or ABOVE_BARE) * unit
		local middle, width, bottom = Above(rect, others, space, high * unit)
		wide = Skin.Clamp((width / unit - 2 * GAP) / 3, LEAST, MOST, USUAL)
		x, y = (middle - (rect[1] + rect[3]) / 2) / unit, (bottom - rect[4]) / unit
	end
	root:SetSize(3 * wide + 2 * GAP, high)
	for i, spot in ipairs(spots) do
		local column, row = (i - 1) % 3, i > 3 and 1 or 0
		if db.amount == 1 then column = 1 end
		spot:ClearAllPoints()
		spot:SetSize(wide, HEIGHT)
		spot:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", column * (wide + GAP), row * (HEIGHT + ROW_GAP))
	end
	root:ClearAllPoints()
	if mover:Placed() or mover.dragged then
		root:SetPoint("CENTER", mover.anchor, "CENTER", 0, 0)
	elseif x then
		root:SetPoint("BOTTOM", main, "TOP", x, y)
	else
		root:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190 / grown)
	end
end
local PlaceSoon = Skin.Debounce(function() if enabled then ns:Try("procs", Place) end end)

mover = Skin.NewMover({ key = "procsPosition", title = "Proc timers", width = 300, height = 74, x = 0.5, y = 0.3,
	arrange = function() Place() return false end })

---------------------------------------------------------------------------
-- Example
---------------------------------------------------------------------------

local SAMPLE = { { 0, "gear", 11, "Weapon", 20007 }, { 1, "own", 15, "Your proc" }, { 2, "target", 7, "On your target" } }

local function Hide()
	if not (examples and examples.frame:IsShown()) then return end
	examples.frame:Hide()
	for _, container in pairs(containers) do container:Show() end
end

local function Sample(timer, spell, fallback)
	local name, picture
	if spell and C_Spell then
		name = C_Spell.GetSpellName and C_Spell.GetSpellName(spell)
		picture = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell)
	end
	timer.name:SetText(name or fallback)
	timer.icon:SetTexture(picture or "Interface\\Icons\\INV_Misc_QuestionMark")
end

-- What the timers would look like: all places full, each with a time of its own
function Procs:Example()
	if not (enabled and root) then return ns:Report(ns.L.procsOff) end
	if InCombatLockdown() then return end
	if not examples then
		local frame = CreateFrame("Frame", nil, root)
		examples = { frame = frame }
		frame:SetAllPoints(root)
		frame:Hide()
		for i = 1, 6 do
			local host = CreateFrame("Frame", nil, frame)
			host:SetAllPoints(spots[i])
			examples[i] = Build(host, i == 2 or i == 5)
			examples[i].host = host
		end
		frame:SetScript("OnUpdate", function(_, elapsed)
			examples.time = examples.time + elapsed
			local left = 0
			for _, timer in ipairs(examples) do
				local rest = timer.whole and timer.whole - examples.time or 0
				timer.host:SetShown(rest > 0)
				if rest > 0 then
					left = left + 1
					timer.bar:SetValue(rest)
					timer.seconds:SetText((rest < LAST and "%.1f" or "%.0f"):format(rest))
					if rest < LAST then timer.seconds:SetTextColor(RED[1], RED[2], RED[3]) else timer.seconds:SetTextColor(1, 1, 1) end
				end
			end
			if left == 0 then Hide() end
		end)
	end
	Repaint()
	local data = ns.ProcData[class] or {}
	local pet = data.pet and data.pet[key]
	local middle = pet or data.target or data.friend or {}
	local main = data.main and data.main[key] or {}
	local spells = { main[1], (middle[1] or {})[1], 20007, (data.own or {})[1] ~= main[1] and (data.own or {})[1] or (data.own or {})[2], (middle[2] or {})[1], 15602 }
	local whole, on = { 15, 12, 10, 9, 7, 8 }, { db.own, db.target, db.gear }
	examples.time = 0
	for i, timer in ipairs(examples) do
		local shown = on[(i - 1) % 3 + 1] and (i <= 3 or db.amount == 6) and (i ~= 5 or middle[2] ~= nil)
		if db.amount == 1 then shown = i == 1 and (db.own or db.gear) end
		timer.whole = shown and whole[i] or nil
		timer.host:SetShown(shown and true or false)
		if timer.mark then timer.mark:SetShown(pet == nil) end
		timer.bar:SetMinMaxValues(0, whole[i])
		timer.stacks:SetText(i == 2 and "3" or "")
		Sample(timer, spells[i], SAMPLE[(i - 1) % 3 + 1][4])
	end
	for _, container in pairs(containers) do container:Hide() end
	examples.frame:Show()
	for _, timer in ipairs(examples) do if timer.whole then timer.pop:Stop() timer.pop:Play() end end
end

Procs.actions = { { title = "Proc timers", label = ns.L.battlePreview, run = function() Procs:Example() end } }
mover:Actions(Procs.actions)

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local Request
local events

local function OnEvent(_, event)
	if event == "PLAYER_TARGET_CHANGED" then
		-- The game does not look again by itself when the unit is someone else.
		if containers.target then containers.target:UpdateAllAuras() end
	elseif event == "UNIT_PET" then
		if containers.pet then containers.pet:UpdateAllAuras() end
	elseif event == "PLAYER_REGEN_DISABLED" then
		Hide()
	else
		if unpainted then Request() end
		PlaceSoon()
	end
end

local function Watch()
	events = CreateFrame("Frame")
	events:SetScript("OnEvent", function(...) ns:Try("procs", OnEvent, ...) end)
	for _, name in ipairs(BARS) do
		local bar = _G[name]
		if bar then
			bar:HookScript("OnShow", PlaceSoon)
			bar:HookScript("OnHide", PlaceSoon)
		end
	end
	if EventRegistry then EventRegistry:RegisterCallback("EditMode.Exit", PlaceSoon, Procs) end
end

local function Create()
	root = CreateFrame("Frame", nil, UIParent)
	root:EnableMouse(false)
	for i = 1, 6 do
		spots[i] = CreateFrame("Frame", nil, root)
		spots[i]:EnableMouse(false)
	end
	Watch()
end

local function Layout()
	-- Without the frame of a timer this is no theme of ours.
	local on = enabled and not broken and Skin.Texture(theme, "frameBorder") ~= nil
	if not on and not root then return end
	if on and not (AuraContainerSortMethod and AuraContainerSortDirection and Enum.StatusBarTimerDirection) then
		broken = true -- another version of the game
		return
	end
	if not root then Create() end
	mover:Update(db, on)
	root:SetShown(on)
	for event in ("PLAYER_TARGET_CHANGED PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED PLAYER_ENTERING_WORLD EDIT_MODE_LAYOUTS_UPDATED UI_SCALE_CHANGED DISPLAY_SIZE_CHANGED"):gmatch("%S+") do
		if on then events:RegisterEvent(event) else events:UnregisterEvent(event) end
	end
	if on then events:RegisterUnitEvent("UNIT_PET", "player") else events:UnregisterEvent("UNIT_PET") end
	if not on then return Hide() end
	Repaint()
	if not ns:Try("procs", Fill) then
		broken = true
		root:Hide()
		return
	end
	Place()
	PlaceSoon() -- the bars may get their final place after us
end

function Request() ns:RunOutOfCombat(LAYOUT_KEY, Layout) end

function Procs:OnInitialize(savedOptions) db = savedOptions end

function Procs:SetScale(scale)
	size = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Procs:SetEnabled(on)
	enabled = on and true or false
	Request()
end

function Procs:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	Request()
end

ns.Components:Register(Procs)
