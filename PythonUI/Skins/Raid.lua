-- Component "raid": a slim frame and a faint emblem of each member's class on the raid frames of the game, also on
-- the raid-style party frames. Nothing moves and nothing glows, so forty of them stay calm and cheap.
--
-- Everything is a texture of ours in the game's own frame: above the health bar, below the name, the buffs, the
-- red frame of aggro and the frame of the target.
local _, ns = ...
local Skin = ns.Skin
local Yes = Skin.Yes

local LAYOUT_KEY = "raid.layout"
local GROUPS, MOST = 8, 200
local SCALE = 0.15                 -- units per pixel of frameBorder
local SIZE, SLICE = 256, 48
local BAND, WIDE_BAND = 27, 8      -- where the painted band begins, see Aura.lua
local EMBLEM, EMBLEM_MOST, EMBLEM_ALPHA = 0.7, 34, 0.3
local GRAY = 0.55                  -- light of the art of somebody who is dead or gone

local Raid = {
	id = "raid",
	title = "Raid Frames",
	defaults = { enabled = true, scale = 1, emblem = true },
	options = {
		{ key = "emblem", label = "Faint class emblem on each frame", type = "toggle" },
	},
}

local db
local enabled, artScale, veil = false, 1, 1
local members = {}                 -- frame of the game -> our art
local watching = false

---------------------------------------------------------------------------
-- One frame
---------------------------------------------------------------------------

local cut = SLICE / SIZE
-- point, left, right, top, bottom; the sides hang between the corners
local CORNERS = {
	{ "TOPLEFT", 0, cut, 0, cut }, { "TOPRIGHT", 1 - cut, 1, 0, cut },
	{ "BOTTOMLEFT", 0, cut, 1 - cut, 1 }, { "BOTTOMRIGHT", 1 - cut, 1, 1 - cut, 1 },
}
local SIDES = {
	{ 1, 2, true, cut, 1 - cut, 0, cut }, { 3, 4, true, cut, 1 - cut, 1 - cut, 1 },
	{ 1, 3, false, 0, cut, cut, 1 - cut }, { 2, 4, false, 1 - cut, 1, cut, 1 - cut },
}

local function Create(host)
	local art = { pieces = {} }
	for i = 1, 8 do
		local entry = CORNERS[i] or SIDES[i - 4]
		local texture = host:CreateTexture(nil, "ARTWORK", nil, -2)
		texture:SetTexCoord(unpack(entry, i <= 4 and 2 or 4))
		texture:Hide()
		art.pieces[i] = texture
	end
	for i, side in ipairs(SIDES) do
		local first, last, across = art.pieces[side[1]], art.pieces[side[2]], side[3]
		art.pieces[i + 4]:SetPoint("TOPLEFT", first, across and "TOPRIGHT" or "BOTTOMLEFT", 0, 0)
		art.pieces[i + 4]:SetPoint("BOTTOMRIGHT", last, across and "BOTTOMLEFT" or "TOPRIGHT", 0, 0)
	end
	art.emblem = host:CreateTexture(nil, "ARTWORK", nil, -3)
	art.emblem:SetPoint("RIGHT", host, "RIGHT", -4, 0)
	art.emblem:Hide()
	return art
end

-- The class of whoever is in the frame, nil: a pet, a target, nobody. And whether he is dead or gone
local function Member(host)
	local unit = host.unit
	if type(unit) ~= "string" or not (unit == "player" or unit:find("^raid%d+$") or unit:find("^party%d$")) then return end
	if not Yes(UnitExists(unit)) or not Yes(UnitIsPlayer(unit)) then return end
	local _, class = UnitClass(unit)
	if Skin.IsSecret(class) or not ns.Classes[class] then return end
	local online = UnitIsConnected(unit)
	return class, Yes(UnitIsDeadOrGhost(unit)) or not Skin.IsSecret(online) and not online
end

-- Textures of our own only: fine in combat. force: an option has changed
local function Paint(host, art, force)
	local class, gone
	if enabled then class, gone = Member(host) end
	local theme = class and ns.Themes:Get(class, "DEFAULT")
	local path = Skin.Texture(theme, "frameBorder")
	gone = gone and true or false
	local height = path and host:GetHeight() or 0
	if Skin.IsSecret(height) or height < 1 then height = 36 end
	if not force and art.path == path and art.gone == gone and art.height == height then return end
	art.path, art.gone, art.height = path, gone, height
	local shown = path ~= nil
	local light = gone and GRAY or 1
	for _, texture in ipairs(art.pieces) do
		texture:SetShown(shown)
		if shown then
			texture:SetTexture(path)
			texture:SetDesaturated(gone)
			texture:SetVertexColor(light, light, light)
			texture:SetAlpha(veil)
		end
	end
	if shown then
		local scale = SCALE * artScale
		local out = ((Skin.Style(theme).rim or 0) > 0 and WIDE_BAND or BAND) * scale
		for i, corner in ipairs(CORNERS) do
			local texture, point = art.pieces[i], corner[1]
			texture:SetSize(SLICE * scale, SLICE * scale)
			texture:ClearAllPoints()
			texture:SetPoint(point, host, point, point:find("LEFT") and -out or out, point:find("TOP") and out or -out)
		end
	end
	local crest = shown and db.emblem and Skin.Texture(theme, "windowCrest") or nil
	art.emblem:SetShown(crest ~= nil)
	if crest then
		local size = math.min(EMBLEM_MOST, height * EMBLEM)
		art.emblem:SetTexture(crest)
		art.emblem:SetSize(size, size)
		art.emblem:SetDesaturated(gone)
		art.emblem:SetAlpha(EMBLEM_ALPHA * veil)
	end
end

local function Update(force)
	for host, art in pairs(members) do Paint(host, art, force == true) end
end

---------------------------------------------------------------------------
-- All frames
---------------------------------------------------------------------------

-- The game makes its frames when they are needed for the first time, and keeps them.
local function EachHost(visit)
	local function group(frame)
		for _, host in ipairs(frame and frame.memberUnitFrames or {}) do visit(host) end
	end
	group(CompactPartyFrame)
	for i = 1, GROUPS do group(_G["CompactRaidGroup" .. i]) end
	for i = 1, MOST do
		local host = _G["CompactRaidFrame" .. i]
		if not host then break end
		visit(host)
	end
end

ns.RaidFrames = { Each = EachHost } -- also for RaidAuras.lua

local repaint = false -- an option has changed: paint all of them again

local function Layout()
	local force = repaint
	repaint = false
	if enabled then
		EachHost(function(host)
			if members[host] then return end
			local art = Create(host)
			members[host] = art
			host:HookScript("OnShow", function() Paint(host, art) end)
		end)
	end
	Update(force)
end

-- For frames that are new. In a battleground somebody comes or goes every few seconds.
local function Look() ns:RunOutOfCombat(LAYOUT_KEY, Layout) end

local function Request()
	repaint = true
	Look()
end

-- Art around frames can be hidden in fights between players, see Borders.lua.
function Raid:SetBorderAlpha(alpha)
	veil = alpha
	for _, art in pairs(members) do
		for _, texture in ipairs(art.pieces) do texture:SetAlpha(alpha) end
		art.emblem:SetAlpha(EMBLEM_ALPHA * alpha)
	end
end

local function Watch()
	if watching then return end
	watching = true
	-- The game places its frames after the same event.
	local later = Skin.Debounce(function()
		if not enabled then return end
		Update()
		Look()
	end)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_ROLES_ASSIGNED" }) do
		pcall(events.RegisterEvent, events, event)
	end
	events:SetScript("OnEvent", later)
	local state = CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_FLAGS", "UNIT_CONNECTION" }) do pcall(state.RegisterEvent, state, event) end
	state:SetScript("OnEvent", function(_, _, unit)
		if not enabled or Skin.IsSecret(unit) or type(unit) ~= "string" then return end
		-- In a large battle most of these events are about creatures and strangers.
		if unit ~= "player" and not unit:find("^raid%d+$") and not unit:find("^party%d$") then return end
		for host, art in pairs(members) do
			if host.unit == unit then Paint(host, art) end
		end
	end)
	if EventRegistry then
		for _, event in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do EventRegistry:RegisterCallback(event, later, Raid) end
	end
	if ns.Borders then ns.Borders:Watch(Raid) end
end

function Raid:OnInitialize(savedOptions) db = savedOptions end

function Raid:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function Raid:SetEnabled(on)
	enabled = on and true or false
	if enabled then Watch() end
	Request()
end

function Raid:ApplyTheme() Request() end

ns.Components:Register(Raid)
