-- Component "living": what lives in the art. The large eyes blink, one after the other and never two at once, and
-- fall asleep while the player is away. On the figures at both ends of the action bar something slow happens that
-- belongs to the specialization: venom drips, snow falls, leaves drift. In combat all eyes are open and all is still.
--
--   ns.Living.Attach(texture, layer, sublevel, mirrored)   call it before the texture gets its size and picture
--
-- The rest follows the texture by itself: its picture decides which eyes and movements there are (LivingData.lua).
-- Everything lies on our own art. The movement is drawn by the game, so nothing of it runs in every frame here.
local _, ns = ...
local Skin = ns.Skin

local Living = {}
ns.Living = Living

local LOW, HIGH = 5, 12                 -- seconds between two blinks
local FALL, SHUT, RISE = 0.05, 0.09, 0.06 -- a blink: half closed, closed, half closed
local DOZE, STEPS = 1.4, 14             -- seconds until the eyes are closed or open again, in this many steps
local LOGIN = 2                         -- at the login they open after this time
local IN, OUT = 0.35, 0.35              -- parts of a movement in which it appears and goes

local component = {
	id = "living",
	title = "Eyes and Movement",
	defaults = { enabled = true, scale = 1, blink = true, sleep = true, motion = true, strength = 1 },
	options = {
		{ key = "blink", label = "Eyes blink", type = "toggle", tooltip = "The large eyes in the art blink from time to time. In combat they stay open." },
		{ key = "sleep", label = "Eyes close while I am away", type = "toggle", tooltip = "The eyes fall asleep when you are marked as away, and open when you return or log in." },
		{ key = "motion", label = "Movement in the art", type = "toggle", tooltip = "Something slow for each specialization, such as falling snow, or a cloth that sways. It stops in combat." },
		{ key = "strength", label = "Strength of the movement", type = "select", choices = {
			{ value = 1, label = "Calm" }, { value = 1.5, label = "Clear" }, { value = 2, label = "Strong" },
		} },
	},
}

local db
local enabled, fighting = false, false
local places = {}
local sleepy, goal = 0, 0 -- 0: open, 1: half closed, 2: closed
local blinking            -- { place= }: whose eyes are closing just now
local turn, dream = 0, 0  -- a newer one ends what an older one had planned

---------------------------------------------------------------------------
-- Eyes
---------------------------------------------------------------------------

local function Lids(place, value)
	if not place.half then return end
	local on = enabled and place.data ~= nil and place.data.lids ~= nil and value > 0
	place.half:SetShown(on)
	place.shut:SetShown(on and value > 1)
	if on then
		local alpha = place.color[4] or 1
		place.half:SetAlpha(math.min(1, value) * alpha)
		place.shut:SetAlpha(math.max(0, value - 1) * alpha)
	end
end

local function Rest()
	blinking = nil
	for _, place in ipairs(places) do Lids(place, sleepy) end
end

local function Open()
	local list = {}
	for _, place in ipairs(places) do
		if place.data and place.data.lids and place.texture:IsVisible() then list[#list + 1] = place end
	end
	return list
end

local Plan
local function Blink(mine)
	if mine ~= turn then return end
	local list = Open()
	if sleepy == 0 and goal == 0 and #list > 0 then
		local place = list[math.random(#list)]
		local this = { place = place }
		blinking = this
		Lids(place, 1)
		local function Later(seconds, value)
			C_Timer.After(seconds, function()
				if blinking == this then Lids(place, value) end
			end)
		end
		Later(FALL, 2)
		Later(FALL + SHUT, 1)
		C_Timer.After(FALL + SHUT + RISE, function()
			if blinking == this then
				blinking = nil
				Lids(place, sleepy)
			end
		end)
	end
	Plan()
end

-- With more eyes on the screen one of them blinks sooner, so that each keeps its own calm rhythm.
function Plan()
	turn = turn + 1
	if not (enabled and db.blink) or fighting then return end
	local mine = turn
	local seconds = (LOW + math.random() * (HIGH - LOW)) / math.max(1, math.min(3, #Open()))
	C_Timer.After(seconds, function() Blink(mine) end)
end

local function Doze(to, at_once)
	dream = dream + 1
	goal = to
	if at_once or sleepy == to then
		sleepy = to
		Rest()
		return
	end
	local mine, from = dream, sleepy
	blinking = nil
	local function Step(i)
		if mine ~= dream then return end
		sleepy = from + (to - from) * i / STEPS
		for _, place in ipairs(places) do Lids(place, sleepy) end
		if i < STEPS then C_Timer.After(DOZE / STEPS, function() Step(i + 1) end) end
	end
	Step(1)
end

local function Away()
	if not (enabled and db.sleep) or fighting then return false end
	local away = UnitIsAFK and UnitIsAFK("player")
	return ns:Readable(away) and away == true
end

---------------------------------------------------------------------------
-- Movement
---------------------------------------------------------------------------

local function NewLayer(place)
	local texture = place.parent:CreateTexture(nil, place.layer, nil, place.sub)
	texture:SetAlpha(0)
	local layer = { texture = texture, group = texture:CreateAnimationGroup() }
	layer.group:SetLooping("REPEAT")
	layer.come, layer.go = layer.group:CreateAnimation("Alpha"), layer.group:CreateAnimation("Alpha")
	layer.move, layer.spin = layer.group:CreateAnimation("Translation"), layer.group:CreateAnimation("Rotation")
	layer.come:SetFromAlpha(0)
	layer.go:SetToAlpha(0)
	layer.come:SetSmoothing("IN_OUT")
	layer.go:SetSmoothing("IN_OUT")
	return layer
end

local function Still(place)
	place.moving = nil
	for _, layer in ipairs(place.layers) do
		layer.group:Stop()
		layer.texture:Hide()
	end
end

local function Move(place)
	local data, size = place.data, place.size
	Still(place)
	if not (enabled and db.motion) or fighting or not (data and data.picture and size and place.shown) then return end
	local mine = {}
	place.moving = mine
	local side = place.mirrored and -1 or 1
	for i, info in ipairs(data) do
		local layer = place.layers[i] or NewLayer(place)
		place.layers[i] = layer
		local texture, peak = layer.texture, math.min(1, info.peak * db.strength) * (place.color[4] or 1)
		texture:SetTexture(data.picture)
		texture:SetBlendMode("BLEND")
		if place.mirrored then
			texture:SetTexCoord(info.right, info.left, info.up, info.down)
		else
			texture:SetTexCoord(info.left, info.right, info.up, info.down)
		end
		texture:SetSize(info.w * size, info.h * size)
		texture:ClearAllPoints()
		local corner = place.mirrored and "TOPRIGHT" or "TOPLEFT"
		texture:SetPoint(corner, place.texture, corner, side * info.x * size, -info.y * size)
		layer.come:SetToAlpha(peak)
		layer.come:SetDuration(info.time * IN)
		layer.go:SetFromAlpha(peak)
		layer.go:SetStartDelay(info.time * (1 - OUT))
		layer.go:SetDuration(info.time * OUT)
		layer.go:SetEndDelay(info.wait or 0)
		layer.move:SetOffset(side * (info.dx or 0) * size, -(info.dy or 0) * size)
		layer.move:SetDuration(info.time)
		layer.spin:SetDegrees(-side * (info.spin or 0))
		layer.spin:SetDuration(info.time)
		-- The two figures are not in step.
		local function Start()
			if place.moving ~= mine then return end
			texture:Show()
			layer.group:Play()
		end
		local delay = (info.delay or 0) + (place.mirrored and info.time * 0.5 or 0)
		if delay > 0 then C_Timer.After(delay, Start) else Start() end
	end
end

-- A part of the figure that swings, like a tail. It belongs to the picture: it is always there, and only rests.
-- Its four corners are moved around the hook it hangs from. An animation of the game with an origin of its own threw it
-- over the whole screen instead.
local STEP = 1 / 40
local function Turn(part, angle)
	local texture, c, s = part.texture, math.cos(angle), math.sin(angle)
	for i = 1, 4 do -- upper left, lower left, upper right, lower right
		local x, y = i < 3 and part.left or part.right, i % 2 == 1 and part.up or part.down
		texture:SetVertexOffset(i, x * c - y * s - x, x * s + y * c - y)
	end
end

local function Swinging(frame, elapsed)
	local part = frame.part
	part.time, part.wait = (part.time + elapsed) % part.seconds, part.wait + elapsed
	if part.wait < STEP then return end
	part.wait = 0
	Turn(part, part.angle * math.sin(2 * math.pi * part.time / part.seconds))
end

local function Swing(place)
	local data, size = place.data, place.size
	local info = data and data.sway
	local part = place.part
	if not (info and size and place.shown) then
		if part then
			part.frame:SetScript("OnUpdate", nil)
			part.texture:Hide()
		end
		return
	end
	if not part then
		part = {
			texture = place.parent:CreateTexture(nil, place.layer, nil, place.sub - 1),
			frame = CreateFrame("Frame", nil, place.parent), -- its clock, which stands still while the art is hidden
		}
		part.frame.part = part
		place.part = part
	end
	local texture, side = part.texture, place.mirrored and -1 or 1
	local corner = place.mirrored and "TOPRIGHT" or "TOPLEFT"
	texture:SetTexture(info.picture)
	if place.mirrored then texture:SetTexCoord(1, 0, info.up, info.down) else texture:SetTexCoord(0, 1, info.up, info.down) end
	texture:SetSize(info.w * size, info.h * size)
	texture:ClearAllPoints()
	texture:SetPoint(corner, place.texture, corner, side * info.x * size, -info.y * size)
	texture:SetVertexColor(place.color[1], place.color[2], place.color[3], place.color[4] or 1)
	texture:SetDesaturated(place.gray)
	texture:Show()
	-- Where the edges lie, seen from the hook.
	local before, after = info.ox * size, (info.w - info.ox) * size
	part.left, part.right = -(place.mirrored and after or before), place.mirrored and before or after
	part.up, part.down = info.oy * size, -(info.h - info.oy) * size
	part.angle, part.seconds, part.time, part.wait = side * math.rad(info.degrees), info.time, 0, 0
	Turn(part, 0)
	part.frame:SetScript("OnUpdate", enabled and db.motion and not fighting and Swinging or nil)
end

---------------------------------------------------------------------------
-- A picture and what belongs to it
---------------------------------------------------------------------------

local function PlaceLids(place)
	local data, size = place.data, place.size
	if not (data and data.lids and size) then return end
	if not place.half then
		-- Above the movement: a closed eye does not shine.
		place.half = place.parent:CreateTexture(nil, place.layer, nil, place.sub + 1)
		place.shut = place.parent:CreateTexture(nil, place.layer, nil, place.sub + 1)
	end
	local corner, side = place.mirrored and "TOPRIGHT" or "TOPLEFT", place.mirrored and -1 or 1
	for i, lid in ipairs({ place.half, place.shut }) do
		local left, right = (i - 1) / 2, i / 2
		if place.mirrored then left, right = right, left end
		lid:SetTexture(data.lids)
		lid:SetTexCoord(left, right, data.top, data.bottom)
		lid:SetSize(data.size * size, data.size * size)
		lid:ClearAllPoints()
		lid:SetPoint(corner, place.texture, corner, side * data.x * size, -data.y * size)
		lid:SetVertexColor(place.color[1], place.color[2], place.color[3])
		lid:SetDesaturated(place.gray)
	end
end

local function Refresh(place)
	if blinking and blinking.place == place then blinking = nil end
	if not place.shown then
		if place.half then
			place.half:Hide()
			place.shut:Hide()
		end
	else
		PlaceLids(place)
		Lids(place, sleepy)
	end
	Move(place)
	Swing(place)
end

local function Plain(value)
	if Skin.IsSecret(value) then return nil end
	return value
end

function Living.Attach(texture, layer, sublevel, mirrored)
	local place = {
		texture = texture, parent = texture:GetParent(), layer = layer, sub = sublevel, mirrored = mirrored,
		layers = {}, color = { 1, 1, 1, 1 }, shown = true, gray = false,
	}
	places[#places + 1] = place
	hooksecurefunc(texture, "SetTexture", function(_, path)
		path = Plain(path)
		local data = type(path) == "string" and ns.LivingData[path:gsub("\\", "/")] or nil
		if data == place.data then return end
		place.data = data
		if not (data and data.lids) and place.half then
			place.half:Hide()
			place.shut:Hide()
		end
		Refresh(place)
	end)
	hooksecurefunc(texture, "SetSize", function(_, width)
		width = Plain(width)
		if width == place.size then return end
		place.size = width
		Refresh(place)
	end)
	local function Shown(value)
		if value == place.shown then return end
		place.shown = value
		Refresh(place)
	end
	hooksecurefunc(texture, "SetShown", function(_, value) Shown(value and true or false) end)
	hooksecurefunc(texture, "Show", function() Shown(true) end)
	hooksecurefunc(texture, "Hide", function() Shown(false) end)
	hooksecurefunc(texture, "SetVertexColor", function(_, r, g, b, a)
		local old = place.color
		if Skin.IsSecret(r) or Skin.IsSecret(a) or old[1] == r and old[2] == g and old[3] == b and old[4] == (a or 1) then return end
		local veil = old[4] ~= (a or 1)
		place.color = { r, g, b, a or 1 }
		if place.half then
			place.half:SetVertexColor(r, g, b)
			place.shut:SetVertexColor(r, g, b)
			if not (blinking and blinking.place == place) then Lids(place, sleepy) end
		end
		if place.part then place.part.texture:SetVertexColor(r, g, b, a or 1) end
		if veil then Move(place) end
	end)
	hooksecurefunc(texture, "SetDesaturated", function(_, gray)
		place.gray = gray and true or false
		if place.part then place.part.texture:SetDesaturated(place.gray) end
		if place.half then
			place.half:SetDesaturated(place.gray)
			place.shut:SetDesaturated(place.gray)
		end
	end)
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function Update()
	for _, place in ipairs(places) do Refresh(place) end
	Plan()
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, login)
	if event == "PLAYER_REGEN_DISABLED" then
		fighting = true
		Doze(0, true)
		Update()
	elseif event == "PLAYER_REGEN_ENABLED" then
		fighting = false
		Update()
		if Away() then Doze(2) end
	elseif event == "PLAYER_ENTERING_WORLD" then
		if login and enabled and db.sleep and not fighting then
			Doze(2, true)
			C_Timer.After(LOGIN, function()
				if goal == 2 and not Away() then Doze(0) end
			end)
		end
	else
		local want = Away() and 2 or 0
		if want ~= goal then Doze(want) end
	end
end)

function component:OnInitialize(savedOptions)
	db = savedOptions
end

function component:SetScale() end -- as large as the art it lies on

function component:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	fighting = InCombatLockdown() and true or false
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
		if enabled then events:RegisterEvent(event) else events:UnregisterEvent(event) end
	end
	if enabled then events:RegisterUnitEvent("PLAYER_FLAGS_CHANGED", "player") else events:UnregisterEvent("PLAYER_FLAGS_CHANGED") end
	Doze(Away() and 2 or 0, true)
	Update()
end

function component:ApplyTheme()
	if not db.sleep and goal ~= 0 then Doze(0, true) end
	Update()
end

ns.Components:Register(component)
