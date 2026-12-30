-- Components "party", "pet" and "targetOfTarget": the small unit frames of the game in the art of whoever is in
-- them. A style (Slim, Medium, Full) sets the switches for ring, emblem, smoke, glow and movement, and each of
-- them can be changed afterwards. Everything lies behind Blizzard's frame, so its red warning, the role icons,
-- buffs and texts stay as they are. Dead or offline: gray, without glow and movement.
local _, ns = ...
local Skin, UnitArt = ns.Skin, ns.UnitArt
local Yes = Skin.Yes

-- Party: measured on the screen. The metal ring has the center 23, -24.6 and the radius 21.2, which is not the center
-- of the portrait picture in PartyFrameTemplates.xml. The metal around name, health and mana ends at -5.7, 120.3 and
-- -40.7. The rim of ours starts just below that edge. The others (PetFrame.xml, TargetFrame.xml) have a picture of
-- the same size and shape, one unit further left and nearly two further up.
local SIZE = 0.63
local PARTY = { x = 23, y = -24.6, size = SIZE, small = true, bars = { left = 28, top = -4.1, right = 121.9, bottom = -42.3 } }
local OTHER = { x = 22.5, y = -23.2, size = SIZE, small = true, bars = { left = 27, top = -2.4, right = 120.9, bottom = -40.8 } }

-- size: of ring and smoke, halo: of the glow compared with them, light: strength of the glow, border: thickness
local LOOKS = {
	slim = { size = 1, halo = 1, light = 0.6, border = 1 },
	medium = { size = 1, halo = 1.12, light = 0.6, border = 1 },
	full = { size = 1, halo = 1, light = 1, border = 1.08 },
}
local BESIDE_PETS = 0.88   -- rings and smoke are smaller while the game shows the pets of the group
local LOOK_AGAIN = 0.2     -- seconds. The game sends no events for the target of a target

-- Before the player has a group, the game's Edit Mode shows four party frames.
local EXAMPLES = { { "WARRIOR", "PROTECTION" }, { "PRIEST", "HOLY" }, { "MAGE", "FROST" }, { "ROGUE", "SUBTLETY" } }

local PRESETS = {
	slim = { ring = false, emblem = false, smoke = false, glow = true, motion = true },
	medium = { ring = true, emblem = true, smoke = false, glow = true, motion = true },
	full = { ring = true, emblem = true, smoke = true, glow = true, motion = true },
}

local function Defaults()
	local defaults = { enabled = true, scale = 1, style = "slim", ring = false, emblem = false, smoke = false, glow = true, motion = true }
	return defaults -- a table of its own for each part
end

local function Options(first)
	local options = {
		{ key = "style", label = "Style", type = "select", presets = PRESETS, tooltip = "Sets the five switches below.",
			choices = { { value = "slim", label = "Slim" }, { value = "medium", label = "Medium" }, { value = "full", label = "Full" } } },
		{ key = "ring", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "emblem", label = "Emblem at the end of the bars", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "glow", label = "Glow behind the portrait", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	}
	if first then table.insert(options, 1, first) end
	return options
end

---------------------------------------------------------------------------
-- One small frame
---------------------------------------------------------------------------

local Small = {}
Small.__index = Small

-- place: see UnitArt.lua. choose(): its theme (nil: keep Blizzard's look), whether it is gray, and the class if the game hides it.
-- unitOf(): whose aggro makes it flash, nil: nobody's. Out of combat only.
local function NewSmall(host, place, part, choose, unitOf)
	local self = setmetatable({ host = host, art = UnitArt.New(host, place), part = part, choose = choose, unitOf = unitOf }, Small)
	self.art.frame:Hide()
	host:HookScript("OnShow", function() self:Update() end)
	return self
end

-- Textures of our own only: fine in combat. force: options have changed
function Small:Update(force)
	local part, art = self.part, self.art
	local theme, gray, hidden
	if part.enabled then theme, gray, hidden = self.choose() end
	gray = gray and true or false
	local shown = Skin.Texture(theme, "portraitRing") ~= nil
	local crowded = part.crowded and part.db.style ~= "slim" or false
	if shown and (force or self.dressed or theme ~= self.theme or gray ~= self.gray or crowded ~= self.crowded) then
		self.theme, self.gray, self.crowded, self.dressed = theme, gray, crowded, false
		local db, look = part.db, LOOKS[part.db.style]
		art:Paint(theme, {
			bars = true, ornament = db.ring, emblem = db.emblem, smoke = db.smoke, glow = db.glow and not gray,
			motion = db.motion and not gray, gray = gray, light = look.light, halo = look.halo, border = look.border,
		}, look.size * part.scale * (crowded and BESIDE_PETS or 1))
	elseif not shown then
		self.theme = nil
	end
	if shown and Skin.IsSecret(hidden) then
		self.dressed = true
		art:Dress(hidden)
	end
	local unit = shown and not gray and part.db.aggro and self.unitOf and self.unitOf()
	art:SetAlarm(unit and UnitArt.HasAggro(unit))
	art.frame:SetShown(shown)
end

-- Dead or offline
local function Gone(unit)
	if not Yes(UnitExists(unit)) then return false end
	if Yes(UnitIsDeadOrGhost(unit)) then return true end
	local online = UnitIsConnected(unit)
	return Yes(UnitIsPlayer(unit)) and not Skin.IsSecret(online) and not online
end

-- find(): creates the frames that are missing and returns all. Out of combat only.
local function Create(component, find)
	local key = component.id .. ".layout"
	component.defaults = component.defaults or Defaults()
	component.options = component.options or Options()
	local part = { scale = 1, enabled = false, frames = {} }

	function part.Update(force)
		for _, small in pairs(part.frames) do small:Update(force == true) end
	end

	function part.Layout()
		if part.enabled then find(part) end
		part.Update(true)
	end

	-- After something in the game has changed: only what is new gets painted.
	function part.Refresh()
		part.Update()
		if part.enabled then ns:RunOutOfCombat(key .. ".find", function() find(part) part.Update() end) end
	end

	local function request() ns:RunOutOfCombat(key, part.Layout) end

	function component:OnInitialize(db) part.db = db end
	function component:SetScale(scale) part.scale = Skin.Clamp(scale, 0.75, 1.5, 1) request() end
	function component:SetEnabled(on) part.enabled = on and true or false request() end
	function component:ApplyTheme() request() end
	ns.Components:Register(component)
	return part
end

-- Runs handler for these events of these units, nil: for all.
local function Listen(events, unit, handler)
	local frame = CreateFrame("Frame")
	for event in events:gmatch("%S+") do
		if unit then pcall(frame.RegisterUnitEvent, frame, event, unit) else pcall(frame.RegisterEvent, frame, event) end
	end
	frame:SetScript("OnEvent", handler)
	return frame
end

---------------------------------------------------------------------------
-- Party
---------------------------------------------------------------------------

local function Editing()
	return EditModeManagerFrame ~= nil and EditModeManagerFrame.IsEditModeActive ~= nil
		and Yes(EditModeManagerFrame:IsEditModeActive())
end

local function ThemeOfMember(db, index)
	local unit = "party" .. index
	if Yes(UnitExists(unit)) then
		local gray = Gone(unit)
		if db.whose == "mine" then return (ns.Themes:GetActive()), gray end
		if db.whose == "class" then
			local _, class = UnitClass(unit)
			if Skin.IsSecret(class) or not ns.Classes[class] then return end
			return ns.Themes:Get(class, "DEFAULT"), gray
		end
		return ns.UnitTheme(unit, {}), gray
	end
	if not Editing() then return end
	if db.whose == "mine" then return (ns.Themes:GetActive()) end
	local class, spec = unpack(EXAMPLES[index])
	return ns.Themes:Get(class, db.whose == "class" and "DEFAULT" or spec)
end

local watching = false

-- The game hands out its four frames anew from time to time, and a frame may get another place.
local function FindParty(part)
	if not PartyFrame then return end
	for index = 1, 4 do
		local host = PartyFrame["MemberFrame" .. index]
		if host and not part.frames[host] then
			part.frames[host] = NewSmall(host, PARTY, part, function()
				local place = host.layoutIndex
				if type(place) == "number" and EXAMPLES[place] then return ThemeOfMember(part.db, place) end
			end, function()
				local place = host.layoutIndex
				return type(place) == "number" and EXAMPLES[place] and "party" .. place or nil
			end)
		end
	end
	if watching then return end
	watching = true
	local function pets() part.crowded = GetCVarBool ~= nil and GetCVarBool("showPartyPets") and true or false end
	local function roster()
		if not part.enabled then return end
		if part.db.whose == "spec" then ns.Inspect:AskGroup() end
		part.Refresh() -- the first group of the session: the frames may only exist now
	end
	pets()
	ns.Inspect:Watch(part.Update)
	Listen("GROUP_ROSTER_UPDATE PLAYER_ENTERING_WORLD", nil, function() C_Timer.After(0, roster) end)
	Listen("PLAYER_REGEN_ENABLED", nil, part.Update)
	Listen("CVAR_UPDATE", nil, function(_, _, name)
		if name ~= "showPartyPets" then return end
		pets()
		part.Update()
	end)
	for index = 1, 4 do
		-- Only the frame of this member, and none while raid frames take their place: health changes all the time.
		local unit = "party" .. index
		Listen("UNIT_HEALTH UNIT_CONNECTION UNIT_FLAGS UNIT_NAME_UPDATE UNIT_THREAT_SITUATION_UPDATE", unit, function()
			for host, small in pairs(part.frames) do
				if small.unitOf() == unit and host:IsVisible() then small:Update() end
			end
		end)
	end
	PartyFrame:HookScript("OnShow", function() C_Timer.After(0, part.Refresh) end)
	if EventRegistry then
		for _, event in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do
			EventRegistry:RegisterCallback(event, function() C_Timer.After(0, part.Refresh) end, part)
		end
	end
	if part.db.whose == "spec" then ns.Inspect:AskGroup() end
end

local whose = { key = "whose", label = "Whose look", type = "select", choices = {
	{ value = "spec", label = "Each member's class and spec" }, { value = "class", label = "Each member's class" },
	{ value = "mine", label = "Your own, for everyone" },
} }
local party = { id = "party", title = "Party Frames", defaults = Defaults(), options = Options(whose) }
party.defaults.whose, party.defaults.style, party.defaults.aggro = "spec", "medium", true
party.options[#party.options + 1] = { key = "aggro", label = "Flash when a member has aggro", type = "toggle",
	tooltip = "In the color of that member's art, while a creature is attacking the member." }
for key, value in pairs(PRESETS.medium) do party.defaults[key] = value end
Create(party, FindParty)

---------------------------------------------------------------------------
-- Pet: in the look of its owner
---------------------------------------------------------------------------

Create({ id = "pet", title = "Pet Frame" }, function(part)
	if not PetFrame or part.frames[PetFrame] then return end
	part.frames[PetFrame] = NewSmall(PetFrame, OTHER, part, function()
		return (ns.Themes:GetActive()), Gone("pet")
	end)
	Listen("UNIT_HEALTH UNIT_FLAGS", "pet", part.Update)
	Listen("UNIT_PET", "player", part.Update)
end)

---------------------------------------------------------------------------
-- Target of target, also that of the focus
---------------------------------------------------------------------------

Create({ id = "targetOfTarget", title = "Target of Target" }, function(part)
	for _, one in ipairs({ { TargetFrame, "targettarget" }, { FocusFrame, "focustarget" } }) do
		local host, unit = one[1] and one[1].totFrame, one[2]
		if host and not part.frames[host] then
			local small = NewSmall(host, OTHER, part, function()
				local theme, hidden = ns.UnitTheme(unit, { monsters = true, wait = true })
				return theme, Gone(unit), hidden
			end)
			part.frames[host] = small
			-- A frame of its own, because the art hides where there is none. Runs only while the game shows its frame.
			local wait, clock = 0, CreateFrame("Frame", nil, host)
			clock:SetScript("OnUpdate", function(_, elapsed)
				wait = wait + elapsed
				if wait < LOOK_AGAIN or not part.enabled then return end
				wait = 0
				small:Update()
			end)
		end
	end
end)
