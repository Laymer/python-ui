-- Component "flight": a slim bar while the player flies from one flight master to another, with the name of the goal and
-- the time until the landing. The game does not tell how long a flight takes. So each one is measured the first time
-- and remembered for all characters. Until then: the sum of its known parts or the way back, "about", or no time at all.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local flight = {
	id = "flight",
	title = "Flight Timer",
	defaults = { enabled = true, scale = 1, landed = true, movable = true },
	options = {
		{ key = "landed", label = "Show how long a new flight took", type = "toggle", tooltip = "In your chat, once, after the first landing at a place. Only you see it." },
	},
}
ns.FlightTimer = flight

local FILL = "Interface\\AddOns\\PythonUI\\Media\\Resources\\Cast_%s_%s.tga"
local PICTURE = { Alliance = "Interface\\Icons\\Ability_Mount_Gryphon_01", Horde = "Interface\\Icons\\Ability_Mount_Wyvern_01" }
local WIDE, HIGH, BAR, ICON, LEFT = 250, 26, 15, 22, 31
local BORDER = 128 / 104
local EDGE, CORNER, OUT = 0.2, 48, 5.5
local TOP = 0.86                    -- height on the screen, as part of it
local EACH = 0.1                    -- seconds between two looks
local TAKEOFF = 12                  -- so long the start may take
local GROUND = 1                    -- the player is on the ground when he was not in the air for so long
local SHORT, LONG = 5, 1800         -- seconds: no flight is shorter or longer
local BETWEEN = 12                  -- a stop on the way costs less than two flights

local db, theme, class, key
local enabled, scale = false, 1
local root, driver, mover
local now                           -- { key, back, legs, to, asked, start, whole, about, known, learn }
local example
local Update

local function Read(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, value = pcall(fn, ...)
	if ok and ns:Readable(value) then return value end
end

local function Known()
	local all = ns.database
	if type(all) ~= "table" then return {} end
	if type(all.flightTimes) ~= "table" then all.flightTimes = {} end
	return all.flightTimes
end

local function Time(id)
	local seconds = Known()[id]
	return type(seconds) == "number" and seconds >= SHORT and seconds <= LONG and seconds or nil
end

local function Short(name) return (name:gsub(",.*", "")) end

---------------------------------------------------------------------------
-- What is flown and how long it takes
---------------------------------------------------------------------------

-- The stops from here to there: { "Stormwind", "Sentinel Hill", ... }
local function Stops(slot)
	local from
	for i = 1, Read(NumTaxiNodes) or 0 do
		if Read(TaxiNodeGetType, i) == "CURRENT" then from = Read(TaxiNodeName, i) end
	end
	local to = Read(TaxiNodeName, slot)
	if type(from) ~= "string" or type(to) ~= "string" or from == "" or to == "" or from == to then return end
	local stops = { from }
	local hops = Read(GetNumRoutes, slot)
	for hop = 1, type(hops) == "number" and hops - 1 or 0 do
		local at = Read(TaxiGetNodeSlot, slot, hop, false)
		local name = type(at) == "number" and Read(TaxiNodeName, at)
		if type(name) == "string" and name ~= "" and name ~= to and name ~= stops[#stops] then stops[#stops + 1] = name end
	end
	stops[#stops + 1] = to
	return stops
end

-- Seconds, and true when it is only an estimate
local function Guess(stops)
	local there = Time(table.concat(stops, ">"))
	if there then return there, false end
	local back = {}
	for i = #stops, 1, -1 do back[#back + 1] = stops[i] end
	local other = Time(table.concat(back, ">"))
	if other then return other, true end
	if #stops < 3 then return end
	local sum = 0
	for i = 2, #stops do
		local leg = Time(stops[i - 1] .. ">" .. stops[i]) or Time(stops[i] .. ">" .. stops[i - 1])
		if not leg then return end
		sum = sum + leg
	end
	return math.max(SHORT, sum - (#stops - 2) * BETWEEN), true
end
flight.Guess = Guess -- for the tests

local function Clock(seconds)
	seconds = math.max(0, math.floor(seconds + 0.5))
	return ("%d:%02d"):format(seconds / 60, seconds % 60)
end

---------------------------------------------------------------------------
-- The bar
---------------------------------------------------------------------------

local function Text(parent, height, align)
	local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	local font = text:GetFont()
	if font then text:SetFont(font, height, "OUTLINE") end
	text:SetJustifyH(align)
	text:SetWordWrap(false)
	return text
end

local function Create()
	root = CreateFrame("Frame", nil, UIParent)
	root:Hide()
	root:SetSize(WIDE, HIGH)
	root:SetFrameStrata("MEDIUM")
	root:EnableMouse(false)
	local level = root:GetFrameLevel()
	local bar = CreateFrame("StatusBar", nil, root)
	root.bar = bar
	bar:EnableMouse(false)
	bar:SetFrameLevel(level + 1)
	bar:SetHeight(BAR)
	bar:SetPoint("LEFT", root, "LEFT", LEFT, 0)
	bar:SetPoint("RIGHT", root, "RIGHT", -OUT, 0)
	bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	bar:SetMinMaxValues(0, 1)
	root.ground = bar:CreateTexture(nil, "BACKGROUND")
	root.ground:SetAllPoints(bar)
	local fill = bar:GetStatusBarTexture()
	root.lift = bar:CreateTexture(nil, "ARTWORK", nil, 1)
	root.lift:SetAllPoints(fill)
	root.lift:SetBlendMode("ADD")
	local rim = CreateFrame("Frame", nil, root)
	rim:EnableMouse(false)
	rim:SetFrameLevel(level + 2)
	rim:SetScale(EDGE)
	rim:SetPoint("TOPLEFT", bar, "TOPLEFT", -OUT / EDGE, OUT / EDGE)
	rim:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", OUT / EDGE, -OUT / EDGE)
	root.rim = rim:CreateTexture(nil, "ARTWORK")
	root.rim:SetAllPoints(rim)
	local front = CreateFrame("Frame", nil, root)
	front:EnableMouse(false)
	front:SetAllPoints(root)
	front:SetFrameLevel(level + 3)
	root.icon = front:CreateTexture(nil, "ARTWORK")
	root.icon:SetSize(ICON, ICON)
	root.icon:SetPoint("LEFT", front, "LEFT", 2.5, 0)
	root.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	root.border = front:CreateTexture(nil, "OVERLAY")
	root.border:SetSize(ICON * BORDER, ICON * BORDER)
	root.border:SetPoint("CENTER", root.icon, "CENTER", 0, 0)
	root.time = Text(front, 11.5, "RIGHT")
	root.time:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
	root.name = Text(front, 10.5, "LEFT")
	root.name:SetPoint("LEFT", bar, "LEFT", 6, 0)
	root.name:SetPoint("RIGHT", root.time, "LEFT", -6, 0)
end

local function Paint()
	local r, g, b = Skin.Color(theme, "primary")
	root.ground:SetColorTexture(0.03 + 0.04 * r, 0.03 + 0.04 * g, 0.03 + 0.04 * b, 0.9)
	local own = class and key and key ~= "DEFAULT" and theme ~= ns.Neutral
	r, g, b = Skin.Color(theme, "glow")
	local look = own and ns.BarLook and class .. "_" .. key
	root.bar:SetStatusBarTexture(own and FILL:format(class, key) or "Interface\\TargetingFrame\\UI-StatusBar")
	local dim = look and ns.BarLook.DIM[look] or 1
	if own then root.bar:SetStatusBarColor(dim, dim, dim) else root.bar:SetStatusBarColor(r, g, b) end
	root.lift:SetColorTexture(r, g, b, look and ns.BarLook.LIFT[look] or 0)
	local rim = Skin.Texture(theme, "frameBorder")
	root.rim:SetShown(rim ~= nil)
	if rim then
		root.rim:SetTexture(rim)
		root.rim:SetTextureSliceMargins(CORNER, CORNER, CORNER, CORNER)
		root.rim:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
	end
	root.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
	root.icon:SetTexture(PICTURE[Read(UnitFactionGroup, "player")] or PICTURE.Alliance)
	root.name:SetTextColor(Skin.Color(theme, "text"))
end

local function Place()
	if not root then return end
	root:SetScale(scale)
	root:ClearAllPoints()
	if mover:Placed() or mover.dragged then
		root:SetPoint("CENTER", mover.anchor, "CENTER", 0, 0)
	else
		root:SetPoint("CENTER", UIParent, "BOTTOM", 0, UIParent:GetHeight() * TOP / scale)
	end
end

mover = Skin.NewMover({ key = "position", title = "Flight timer", width = WIDE, height = 64, x = 0.5, y = TOP,
	arrange = function() Place() return false end })

local function Show(to, gone, whole, about)
	if not root then Create() end
	root.name:SetText(to)
	if whole then
		root.bar:SetValue(math.min(1, gone / whole))
		root.time:SetText(gone > whole + 3 and L.flightSoon or (about and L.flightAbout or "%s"):format(Clock(whole - gone)))
	else
		root.bar:SetValue(0)
		root.time:SetText(L.flightLearn:format(Clock(gone)))
	end
end

---------------------------------------------------------------------------
-- The flight
---------------------------------------------------------------------------

local function End()
	now = nil
	if type(ns.character) == "table" then ns.character.flight = nil end
	Update()
end

local function Landed(seconds)
	local id, to, fresh = table.concat(now.stops, ">"), now.to, not Time(table.concat(now.stops, ">"))
	if now.learn and seconds >= SHORT and seconds <= LONG then
		Known()[id] = math.floor(seconds * 10 + 0.5) / 10
		if fresh and db.landed then ns:Report(L.flightLearned:format(to, Clock(seconds))) end
	end
	End()
end

local function Look()
	local time = GetTime()
	if example then
		local gone = time - example
		if gone >= 12 then
			example = nil
			return Update()
		end
		Show("Sentinel Hill", 60 + gone, 144)
		return
	end
	if not now then return end
	local flying = Read(UnitOnTaxi, "player") == true
	if not now.start then
		if flying then
			now.start = time
			ns.character.flight = { stops = now.stops, began = Read(GetServerTime) }
			Update()
		elseif time - now.asked > TAKEOFF then
			End()
		end
		return
	end
	if not flying then
		now.ground = now.ground or time
		if time - now.ground >= GROUND then Landed(now.ground - now.start) end
		return
	end
	now.ground = nil
	Show(now.to, time - now.start, now.whole, now.about)
end

local function Begin(stops)
	local whole, about = Guess(stops)
	now = { stops = stops, to = Short(stops[#stops]), whole = whole, about = about, asked = GetTime(), learn = true }
end

local function Take(slot)
	if not enabled then return end
	local stops = Stops(slot)
	if not stops then return end
	Begin(stops)
	Update()
end

-- After a reload in the air: the time goes on, but it is not exact enough to be remembered.
local function Resume()
	local saved = type(ns.character) == "table" and ns.character.flight
	if now or type(saved) ~= "table" then return end
	local clock = Read(GetServerTime)
	local gone = type(saved.began) == "number" and type(clock) == "number" and clock - saved.began
	local fine = type(saved.stops) == "table" and #saved.stops >= 2 and gone and gone >= 0 and gone < LONG and Read(UnitOnTaxi, "player") == true
	for _, name in ipairs(fine and saved.stops or {}) do fine = fine and type(name) == "string" end
	if not fine then
		ns.character.flight = nil
		return
	end
	Begin(saved.stops)
	now.start, now.learn = GetTime() - gone, false
end

function Update()
	local on = enabled and theme ~= nil
	local shown = on and (example ~= nil or now ~= nil and now.start ~= nil)
	if shown and not root then
		Create()
		Paint()
		Place()
	end
	if root then root:SetShown(shown and true or false) end
	if driver then driver:SetScript("OnUpdate", on and (now or example) and function(_, elapsed)
		driver.wait = driver.wait + elapsed
		if driver.wait < EACH then return end
		driver.wait = 0
		ns:Try("flight", Look)
	end or nil) end
	if shown then Look() end
end

function flight:Example()
	if not enabled then return ns:Report(L.flightOff) end
	if now then return end
	example = GetTime()
	Update()
end

flight.actions = { { title = flight.title, label = L.battlePreview, run = function() flight:Example() end } }
mover:Actions(flight.actions)

local function Start()
	driver = CreateFrame("Frame")
	driver.wait = 0
	driver:SetScript("OnEvent", function() if enabled then ns:Try("flight", function() Resume() Update() end) end end)
	driver:RegisterEvent("PLAYER_ENTERING_WORLD")
	if TakeTaxiNode then hooksecurefunc("TakeTaxiNode", function(slot) ns:Try("flight", Take, slot) end) end
	-- The player lands earlier than the flight would.
	if TaxiRequestEarlyLanding then hooksecurefunc("TaxiRequestEarlyLanding", function() if now then now.learn = false end end) end
end

function flight:OnInitialize(saved) db = saved end

function flight:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	if root then Paint() end
	if driver then Update() end
end

function flight:SetEnabled(on)
	enabled = on and true or false
	if enabled and not driver then Start() end
	if not enabled then now, example = nil, nil end
	ns:RunOutOfCombat("flight.mover", function()
		mover:Update(db, enabled)
		Place()
	end)
	if driver then
		if enabled then Resume() end
		Update()
	end
end

function flight:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1)
	Place()
end

ns.Components:Register(flight)
