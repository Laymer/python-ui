-- The game loads a picture from the disk when it is shown for the first time, and that takes a moment. In a
-- battleground every new target may be of another class or kind. So the pictures of the unit frames are loaded
-- one after the other while the player enters, and kept until the next reload. About 75 MB of graphics memory.
local _, ns = ...
local Skin = ns.Skin

local FIRST, EACH = 2, 0.1      -- seconds: after the loading screen, between two pictures
local KEYS = { "portraitRing", "portraitSmall", "frameBorder", "minimapFlanks", "barSmoke", "minimapSmoke" }
local PLACES = { pvp = true, arena = true }
local USERS = { "targetFrame", "focusFrame", "targetOfTarget", "targetCast" }

local Preload = {}
ns.Preload = Preload

local list, holder, kept
local running, nextOne = false, 1

-- Every picture once. First what is certain to come: the looks of the classes, then creatures, then specializations.
function Preload.List()
	local paths, seen = {}, {}
	local function add(theme)
		for _, key in ipairs(KEYS) do
			local path = Skin.Texture(theme, key)
			if path and not seen[path] then
				seen[path] = true
				paths[#paths + 1] = { path = path, tiled = key == "barSmoke" }
			end
		end
	end
	for class in pairs(ns.Classes) do add(ns.Themes:Get(class, "DEFAULT")) end
	for _, theme in pairs(ns.MonsterThemes or {}) do add(theme) end
	for class, specs in pairs(ns.Classes) do
		for _, spec in ipairs(specs) do add(ns.Themes:Get(class, spec.key)) end
	end
	return paths
end

local function Wanted()
	local _, place = IsInInstance()
	if Skin.IsSecret(place) or not PLACES[place] then return false end
	for _, id in ipairs(USERS) do
		local entry = ns.Components.byID[id]
		if entry and entry.db and entry.db.enabled then return true end
	end
	return false
end

local function Step()
	-- Out of sight, but shown for a moment: then the game really loads it. Later it is only kept.
	if kept and kept[nextOne - 1] then kept[nextOne - 1]:Hide() end
	local item = list[nextOne]
	if not item then running = false return end
	local texture = holder:CreateTexture(nil, "BACKGROUND")
	texture:SetSize(1, 1)
	texture:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
	texture:SetAlpha(0.01)
	if item.tiled then texture:SetTexture(item.path, "REPEAT", "CLAMP") else texture:SetTexture(item.path) end
	kept[nextOne] = texture
	nextOne = nextOne + 1
	C_Timer.After(EACH, Step)
end

function Preload.Start()
	if running or list or not Wanted() then return end -- once is enough
	list, kept, running = Preload.List(), {}, true
	holder = CreateFrame("Frame", nil, UIParent)
	holder:EnableMouse(false)
	holder:SetFrameStrata("BACKGROUND")
	holder:SetSize(1, 1)
	holder:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	Step()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function()
	if not list then C_Timer.After(FIRST, function() ns:Try("preload", Preload.Start) end) end
end)
