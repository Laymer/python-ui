-- Component "readyCheck": while a ready check runs, a panel below the question of the game counts who is ready and
-- names who is not. Afterwards it stays a moment with the result. The window of the game itself: Menus.lua.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local ReadyCheck = {
	id = "readyCheck",
	title = "Ready Check",
	defaults = { enabled = true, scale = 1 },
	options = {},
}

local WIDTH, NAMES = 320, 10
local STAY, LONGEST = 7, 60       -- seconds the result stays, and until a check without an end is forgotten
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.94 }

local db
local enabled = false
local root, plaque, title, text
local answers = {}                -- unit -> "ready", "notready" or "waiting"
local ticket                      -- of the check that is on the screen

local function Create()
	root = CreateFrame("Frame", nil, UIParent)
	root:Hide()
	root:EnableMouse(false)
	root:SetFrameStrata("DIALOG")
	if ReadyCheckListenerFrame then
		root:SetPoint("TOP", ReadyCheckListenerFrame, "BOTTOM", 0, -30)
	else
		root:SetPoint("CENTER", UIParent, "CENTER", 0, -80)
	end
	plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.18, sigil = 60, crest = 44, keep = true })
	plaque.frame:SetAllPoints(root)
	plaque.frame:SetFrameLevel(root:GetFrameLevel())
	local front = CreateFrame("Frame", nil, root)
	front:SetAllPoints(root)
	front:SetFrameLevel(root:GetFrameLevel() + 4)
	title = front:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOP", front, "TOP", 0, -20)
	text = front:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetWidth(WIDTH - 36)
	text:SetPoint("TOP", front, "TOP", 0, -44)
end

local function Units()
	local units = {}
	local raid = Skin.Yes(IsInRaid and IsInRaid())
	if not raid then units[1] = "player" end
	for i = 1, raid and 40 or 4 do
		local unit = (raid and "raid" or "party") .. i
		if Skin.Yes(UnitExists(unit)) then units[#units + 1] = unit end
	end
	return units
end

local function Called(unit)
	local name, _, class = UnitName(unit), UnitClass(unit)
	if Skin.IsSecret(name) or type(name) ~= "string" then return end
	local color = not Skin.IsSecret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if not color then return name end
	return ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name)
end

local function Named(list)
	local shown = {}
	for i = 1, math.min(NAMES, #list) do shown[i] = list[i] end
	local names = table.concat(shown, ", ")
	return #list > NAMES and L.andMore:format(names, #list - NAMES) or names
end

-- finished: whoever has not answered yet will not do so any more
local function Write(finished)
	local all, ready, refused, waiting = 0, 0, {}, {}
	for _, unit in ipairs(Units()) do
		local status = answers[unit]
		if not status and GetReadyCheckStatus then
			status = GetReadyCheckStatus(unit)
			if Skin.IsSecret(status) then status = nil end
		end
		if status then
			all = all + 1
			local name = status ~= "ready" and (Called(unit) or "?")
			if status == "ready" then
				ready = ready + 1
			elseif status == "notready" then
				refused[#refused + 1] = name
			else
				waiting[#waiting + 1] = name
			end
		end
	end
	if all == 0 then return false end
	local lines = {}
	if refused[1] then lines[1] = L.readyNot:format(Named(refused)) end
	if waiting[1] then lines[#lines + 1] = (finished and L.readyAway or L.readyWait):format(Named(waiting)) end
	title:SetText(ready == all and L.readyAll or L.readyCount:format(ready, all))
	text:SetText(table.concat(lines, "\n"))
	root:SetSize(WIDTH, 44 + (lines[1] and math.ceil(text:GetStringHeight()) + 6 or 0) + 14)
	return true
end

local function HideAfter(seconds)
	local mine = {}
	ticket = mine
	C_Timer.After(seconds, function()
		if ticket == mine then root:Hide() end
	end)
end

local handlers = {}

function handlers.READY_CHECK()
	if not root then Create() end
	answers = {}
	for _, unit in ipairs(Units()) do
		local status = GetReadyCheckStatus and GetReadyCheckStatus(unit)
		if not Skin.IsSecret(status) and type(status) == "string" then answers[unit] = status end
	end
	if not Write() then return end
	local theme = ns.Themes:GetActive()
	title:SetTextColor(Skin.Color(theme, "glow"))
	root:SetScale(Skin.Clamp(db.scale, 0.75, 1.5, 1))
	plaque:Paint(theme, OPTIONS, 1)
	plaque:SetShown(true)
	root:Show()
	HideAfter(LONGEST)
end

function handlers.READY_CHECK_CONFIRM(unit, ready)
	if not (root and root:IsShown()) or Skin.IsSecret(unit) or Skin.IsSecret(ready) or type(unit) ~= "string" then return end
	-- The game may name the same member by another unit.
	for _, own in ipairs(Units()) do
		if own == unit or Skin.Yes(UnitIsUnit(own, unit)) then answers[own] = ready and "ready" or "notready" end
	end
	Write()
end

-- preempted: called off, or another one starts
function handlers.READY_CHECK_FINISHED(preempted)
	if not (root and root:IsShown()) then return end
	if Skin.Yes(preempted) or not Write(true) then return root:Hide() end
	HideAfter(STAY)
end

function handlers.GROUP_LEFT()
	if root then root:Hide() end
end

local events

function ReadyCheck:OnInitialize(savedOptions) db = savedOptions end
function ReadyCheck:SetScale() end

function ReadyCheck:SetEnabled(on)
	enabled = on and true or false
	if not enabled and root then root:Hide() end
	if not enabled or events then return end
	events = CreateFrame("Frame")
	events:SetScript("OnEvent", function(_, event, ...)
		if enabled then ns:Try("readyCheck", handlers[event], ...) end
	end)
	for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end
end

function ReadyCheck:ApplyTheme() end

ns.Components:Register(ReadyCheck)
