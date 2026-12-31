-- Addon buttons made with LibDBIcon: moved to the ring and, if wanted, faded.
local _, ns = ...

local MinimapButtonSkin = {}
ns.MinimapButtonSkin = MinimapButtonSkin

local LIBRARY = "LibDBIcon-1.0"
local DEFAULT_RADIUS = 5

local applied = false
local wantedRadius, wantedFade
local suspended = false -- while the buttons are in the drawer (Drawer.lua)
local previousRadius
local callbackRegistered = false
local faded = setmetatable({}, { __mode = "k" }) -- button -> name, only those we changed
local watcher

local function GetLibrary()
	return LibStub and LibStub(LIBRARY, true)
end

-- The library adds its radius to half the map width. Neither SetButtonRadius nor
-- ShowOnEnter writes to the saved variables of the addon that owns the button.
local function SetRadius(library)
	if library.radius == wantedRadius then return end
	previousRadius = library.radius or DEFAULT_RADIUS
	library:SetButtonRadius(wantedRadius)
end

local function RestoreRadius(library)
	-- Leave it alone if someone else has changed it since.
	if previousRadius and library.radius == wantedRadius then
		library:SetButtonRadius(previousRadius)
	end
	previousRadius = nil
end

-- Buttons that already fade are left alone, so all of ours go back to "always shown".
local function FadeButton(library, button, name)
	if faded[button] or button.showOnMouseover then return end
	faded[button] = name
	library:ShowOnEnter(name, true)
end

local function FadeAll(library)
	for _, name in ipairs(library:GetButtonList()) do
		FadeButton(library, library:GetMinimapButton(name), name)
	end
end

local function UnfadeAll(library)
	for button, name in pairs(faded) do
		if button.showOnMouseover then library:ShowOnEnter(name, false) end
	end
	wipe(faded)
end

local function OnIconCreated(_, button, name)
	if applied and wantedFade and not suspended then FadeButton(GetLibrary(), button, name) end
end

local function RegisterCallback(library)
	if callbackRegistered then return end
	callbackRegistered = true
	library.RegisterCallback(MinimapButtonSkin, "LibDBIcon_IconCreated", OnIconCreated)
end

local function Update()
	local library = GetLibrary()
	if not library then return false end
	RegisterCallback(library)
	SetRadius(library)
	if wantedFade and not suspended then FadeAll(library) else UnfadeAll(library) end
	return true
end

-- The library may arrive later with an addon that is loaded on demand.
local function WatchForLibrary()
	if not watcher then
		watcher = CreateFrame("Frame")
		watcher:SetScript("OnEvent", function(self)
			if not applied or Update() then self:UnregisterEvent("ADDON_LOADED") end
		end)
	end
	watcher:RegisterEvent("ADDON_LOADED")
end

function MinimapButtonSkin.Apply(radiusOffset, fade)
	local library = GetLibrary()
	if applied and library and radiusOffset ~= wantedRadius then RestoreRadius(library) end
	applied = true
	wantedRadius = radiusOffset
	wantedFade = fade and true or false
	if not Update() then WatchForLibrary() end
end

function MinimapButtonSkin.Suspend(value)
	suspended = value and true or false
	if applied then Update() end
end

function MinimapButtonSkin.Restore()
	if not applied then return end
	applied = false
	local library = GetLibrary()
	if not library then return end
	RestoreRadius(library)
	UnfadeAll(library)
end
