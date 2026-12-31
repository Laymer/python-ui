-- Two components for healers on the raid frames of the game, also on the raid-style party frames:
--   "dispels"   a ring and a sign on everybody with a debuff that the player's own class can remove
--   "ownHeals"  the player's own heals over time and shields, with the seconds that are left
--
-- In combat the game keeps all effects secret. As in Procs.lua, its own AuraContainer picks the effect and shows and
-- hides our parts: nothing here ever learns who has what. Its buttons are locked while effects are secret, so place
-- and size are those of plain frames of ours, and everything inside is made in the moment a button is created.
local _, ns = ...
local Skin = ns.Skin

local LAYOUT_KEY = "raidAuras.layout"
local RING = "Interface\\AddOns\\PythonUI\\Media\\Shared\\RaidRing.tga"
local SIGNS = "Interface\\AddOns\\PythonUI\\Media\\Shared\\RaidSigns.tga"
local RING_SCALE, RING_CORNER, RING_OUT = 0.25, 32, 1.5
local SIGN, SIGN_STEP = 15, 13
local ICON, STEP = 15, 17
local RAISE = 12        -- above the small icons of the game
local LAST = 4          -- seconds that are red

-- The order is also that of the layers: the last one lies on top.
local KINDS = {
	{ "Poison", { 0.24, 0.88, 0.28 }, { 0.5, 1, 0.5, 1 } },
	{ "Disease", { 0.88, 0.6, 0.22 }, { 0, 0.5, 0.5, 1 } },
	{ "Curse", { 0.72, 0.34, 1 }, { 0.5, 1, 0, 0.5 } },
	{ "Magic", { 0.3, 0.64, 1 }, { 0, 0.5, 0, 0.5 } },
}
-- Spells that take something off a friend
local REMOVE = {
	PRIEST = { Magic = { 527, 988 }, Disease = { 528, 552 } },
	PALADIN = { Magic = { 4987 }, Disease = { 1152, 4987 }, Poison = { 1152, 4987 } },
	DRUID = { Curse = { 2782 }, Poison = { 8946, 2893 } },
	SHAMAN = { Disease = { 2870 }, Poison = { 526 } },
	MAGE = { Curse = { 475 } },
}
-- Three places for each class. long: lasts minutes, so its charges count instead of its seconds
local HEALS = {
	PRIEST = {
		{ 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 },
		{ 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 },
		{ 401859, 552 },
	},
	DRUID = {
		{ 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 },
		{ 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 },
		{ 408124, 408120, 2893 },
	},
	SHAMAN = { { 974, 408514, long = true }, { 408521 }, { 29203 } },
	PALADIN = { { 1022, 5599, 10278, 6940, 20729 }, { 1044 }, { 407613, long = true } },
}
ns.RaidAuraData = { REMOVE = REMOVE, HEALS = HEALS, KINDS = KINDS } -- for the tests

local class
local hosts = {}        -- frame of the game -> { dispels = part, ownHeals = part }
local kinds = {}        -- what the player can remove now: kind -> true
local watching = false

local Dispels = {
	id = "dispels", title = "Removable Debuffs",
	defaults = { enabled = true, scale = 1, ring = true },
	options = {
		{ key = "ring", label = "Ring around the whole frame", type = "toggle", tooltip = "Off: only the round sign in the corner." },
	},
}
local Heals = {
	id = "ownHeals", title = "My Heals on Frames",
	defaults = { enabled = true, scale = 1, corner = "BOTTOMRIGHT", numbers = true },
	options = {
		{ key = "corner", label = "Where the icons stand", type = "select",
			choices = { { value = "BOTTOMRIGHT", label = "Lower right" }, { value = "BOTTOMLEFT", label = "Lower left" }, { value = "RIGHT", label = "Middle right" } },
			tooltip = "The game shows debuffs in the lower left corner. There they would lie below your heals." },
		{ key = "numbers", label = "Seconds on the icons", type = "toggle", tooltip = "Off: only the dark sweep shows the time." },
	},
}

local function Knows(list)
	for _, id in ipairs(list) do
		if Skin.Read(C_SpellBook and C_SpellBook.IsSpellKnown, id) or Skin.Read(IsPlayerSpell, id)
			or Skin.Read(C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook, id) then return true end
	end
	return false
end

-- Whom the frame shows, nil: a pet, a target or nobody
local function Unit(host)
	local unit = host.unit
	if Skin.IsSecret(unit) or type(unit) ~= "string" then return end
	if unit == "player" or unit:find("^raid%d+$") or unit:find("^party%d$") then return unit end
end

---------------------------------------------------------------------------
-- The parts inside the buttons of the game
---------------------------------------------------------------------------

local function MakeRing(button, kind)
	local body = CreateFrame("Frame", nil, button)
	body:EnableMouse(false)
	body:SetAllPoints(button)
	local r, g, b = unpack(kind[2])
	if Dispels.db.ring then
		local frame = CreateFrame("Frame", nil, body)
		frame:EnableMouse(false)
		frame:SetScale(RING_SCALE)
		frame:SetPoint("TOPLEFT", body, "TOPLEFT", -RING_OUT / RING_SCALE, RING_OUT / RING_SCALE)
		frame:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", RING_OUT / RING_SCALE, -RING_OUT / RING_SCALE)
		local ring = frame:CreateTexture(nil, "ARTWORK")
		ring:SetAllPoints(frame)
		ring:SetTexture(RING)
		ring:SetTextureSliceMargins(RING_CORNER, RING_CORNER, RING_CORNER, RING_CORNER)
		ring:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
		ring:SetVertexColor(r, g, b)
	end
	return body
end

local function MakeSign(part, body, kind)
	local sign = body:CreateTexture(nil, "OVERLAY")
	sign:SetAllPoints(part.signs[kind[1]])
	sign:SetTexture(SIGNS)
	sign:SetTexCoord(unpack(kind[3]))
	sign:SetVertexColor(unpack(kind[2]))
end

local textOptions
local function SecondsText()
	if textOptions then return textOptions end
	local options = {}
	-- What this version of the game does not know is left out: then it writes the seconds in its own way.
	pcall(function()
		local rules = C_StringUtil.CreateNumericRuleFormatter()
		rules:SetBreakpoints({ { threshold = 0, step = 1, format = "%.0f" } })
		options.textFormatter = rules
	end)
	pcall(function()
		local curve = C_CurveUtil.CreateColorCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, CreateColor(1, 0.36, 0.3, 1))
		curve:AddPoint(LAST, CreateColor(1, 1, 1, 1))
		options.textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration }
	end)
	textOptions = options
	return options
end

local function MakeHeal(button, long)
	button:EnableMouse(false) -- a click belongs to the member below
	local ground = button:CreateTexture(nil, "BACKGROUND")
	ground:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
	ground:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
	ground:SetColorTexture(0.03, 0.03, 0.03, 1)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(button)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button:SetIcon(icon)
	local sweep = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	sweep:EnableMouse(false)
	sweep:SetAllPoints(button)
	sweep:SetReverse(true)
	sweep:SetDrawEdge(false)
	sweep:SetDrawBling(false)
	sweep:SetHideCountdownNumbers(true)
	button:SetDurationCooldown(sweep)
	local front = CreateFrame("Frame", nil, button)
	front:EnableMouse(false)
	front:SetAllPoints(button)
	front:SetFrameLevel(sweep:GetFrameLevel() + 1)
	local text = front:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local font = text:GetFont()
	if font then text:SetFont(font, 10, "OUTLINE") end
	text:SetShadowOffset(0, 0)
	text:SetPoint("CENTER", front, "CENTER", 0.5, 0)
	if long then
		button:SetApplicationCount(text)
	elseif Heals.db.numbers then
		if not pcall(button.SetDurationText, button, text, SecondsText()) then button:SetDurationText(text) end
	end
end

---------------------------------------------------------------------------
-- One frame of the game
---------------------------------------------------------------------------

-- A switch inside a button cannot change later. Then this part gets a new container, and the old one stays hidden.
local function NewPart(host, unit, look)
	local part = { look = look, unit = unit, slots = {}, spots = {}, signs = {} }
	part.container = CreateFrame("AuraContainer", nil, host, "CustomAuraContainerTemplate")
	part.container:SetAllPoints(host)
	part.container:SetFrameLevel(host:GetFrameLevel() + RAISE)
	part.container:EnableMouse(false)
	if part.container.SetEditModePreviewEnabled then part.container:SetEditModePreviewEnabled(false) end
	part.container:SetUnit(unit)
	return part
end

local function AddSlot(part, name, filter, options)
	if part.slots[name] ~= nil then return end
	part.slots[name] = true -- whether it is switched on
	options.sortMethod, options.sortDirection = AuraContainerSortMethod.ExpirationOnly, AuraContainerSortDirection.Normal
	part.container:AddAuraSlot(name, filter, options)
end

local function FillDispels(host, part)
	local place = 0
	for i, kind in ipairs(KINDS) do
		local name = kind[1]
		if kinds[name] then
			local spot = part.signs[name] or CreateFrame("Frame", nil, host)
			part.signs[name] = spot
			local size = SIGN * Dispels.size
			spot:SetSize(size, size)
			spot:ClearAllPoints()
			spot:SetPoint("TOPRIGHT", host, "TOPRIGHT", -1.5 - place * SIGN_STEP * Dispels.size, -1.5)
			place = place + 1
			AddSlot(part, name, "HARMFUL", { candidateFilters = { includeDispelTypes = { [name] = true } },
				initializeFrame = function(button)
					ns:Try("dispels", function()
						button:EnableMouse(false)
						button:SetAllPoints(host)
						button:SetFrameLevel(part.container:GetFrameLevel() + i)
						MakeSign(part, MakeRing(button, kind), kind)
					end)
				end })
		end
	end
	for name, on in pairs(part.slots) do
		local now = kinds[name] == true
		if on ~= now then
			part.slots[name] = now
			part.container:SetAuraSlotEnabled(name, now)
		end
	end
end

local function FillHeals(host, part)
	local corner, size = Heals.db.corner, ICON * Heals.size
	local left = corner == "BOTTOMLEFT"
	for i, list in ipairs(HEALS[class]) do
		local spot = part.spots[i] or CreateFrame("Frame", nil, host)
		part.spots[i] = spot
		spot:SetSize(size, size)
		spot:ClearAllPoints()
		spot:SetPoint(corner, host, corner, (left and 1 or -1) * (3 + (i - 1) * STEP * Heals.size), corner == "RIGHT" and 0 or 3)
		local spells = {}
		for _, id in ipairs(list) do spells[id] = true end
		AddSlot(part, "heal" .. i, "HELPFUL|PLAYER", { candidateFilters = { includeSpellIDs = spells },
			initializeFrame = function(button)
				ns:Try("ownHeals", function()
					button:SetAllPoints(spot)
					MakeHeal(button, list.long)
				end)
			end })
	end
end

local PARTS = {
	{ part = Dispels, fill = FillDispels, look = function() return Dispels.db.ring and "ring" or "sign" end, wanted = function() return next(kinds) ~= nil end },
	{ part = Heals, fill = FillHeals, look = function() return Heals.db.numbers and "numbers" or "sweep" end, wanted = function() return HEALS[class] ~= nil end },
}

-- Whose frame it is changes in combat, too. What the game refuses then waits for the end of the fight.
local function Follow()
	for host, own in pairs(hosts) do
		local unit = Unit(host)
		for _, part in pairs(own) do
			if unit and part.unit ~= unit and pcall(part.container.SetUnit, part.container, unit) then part.unit = unit end
			local shown = unit ~= nil and part.unit == unit and part.on == true
			if part.shown ~= shown and pcall(part.container.SetShown, part.container, shown) then part.shown = shown end
		end
	end
end

local function Layout()
	local remove = REMOVE[class]
	kinds = {}
	for name, list in pairs(remove or {}) do if Knows(list) then kinds[name] = true end end
	for _, info in ipairs(PARTS) do
		local component = info.part
		local id, on = component.id, component.on and info.wanted()
		if on then
			local look = info.look()
			ns.RaidFrames.Each(function(host)
				local unit = host and Unit(host)
				if not unit then return end
				hosts[host] = hosts[host] or {}
				local part = hosts[host][id]
				if part and part.look ~= look then
					part.container:Hide()
					part = nil
				end
				part = part or NewPart(host, unit, look)
				hosts[host][id] = part
				info.fill(host, part)
			end)
		end
		for _, own in pairs(hosts) do if own[id] then own[id].on = on and true or false end end
	end
	Follow()
end

local function Request()
	if class then ns:RunOutOfCombat(LAYOUT_KEY, function() ns:Try("raidAuras", Layout) end) end
end

local function Watch()
	if watching then return end
	watching = true
	-- The game places its frames after the same event.
	local later = Skin.Debounce(function()
		if not (Dispels.on or Heals.on) then return end
		ns:Try("raidAuras", Follow)
		Request()
	end)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript("OnEvent", later)
	if EventRegistry then
		for _, event in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do EventRegistry:RegisterCallback(event, later, Dispels) end
	end
end

---------------------------------------------------------------------------
-- Components
---------------------------------------------------------------------------

for _, component in ipairs({ Dispels, Heals }) do
	component.size = 1
	function component:OnInitialize(saved) self.db = saved end
	function component:SetScale(scale)
		self.size = Skin.Clamp(scale, 0.75, 1.5, 1)
		Request()
	end
	function component:SetEnabled(on)
		self.on = on and true or false
		if self.on then Watch() end
		Request()
	end
	function component:ApplyTheme(_, newClass)
		class = newClass
		Request()
	end
	ns.Components:Register(component)
end
