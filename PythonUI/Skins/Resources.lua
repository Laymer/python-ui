-- Component "resources": combo points at the target, totems below the player frame, the player's bar of mana,
-- rage or energy, and a count of soul shards. Pictures: tools/art/resources.py.
--
-- The game keeps counting, showing and fading its own points and totems; only their pictures change. The amount
-- of mana, rage or energy may be secret: it is handed from bar to bar and never read.
local _, ns = ...
local Skin = ns.Skin

local LAYOUT_KEY = "resources.layout"
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Resources\\"
-- The game puts the points on a tight arc over the portrait of the target, where they cover each other and lie on
-- the art of the ring. Ours stand on the upper edge of the frame. Units of the target frame, before the scale.
local POINT, POINT_STEP = 26, 18 -- one half of a Point picture, and from one to the next
local WIDE_STEP = { ROGUE_COMBAT = 21, DRUID_BALANCE = 22, ROGUE_ASSASSINATION = 19.5, ROGUE_DEFAULT = 19.5 }
local ROW = { left = 38, base = -21.5, foot = 10.3 } -- middle of the first one, right of the corner; the edge; from the middle of a point to its lower end
-- When the buffs of the target are above its frame, the row is below: the cast bar hangs there, too, and lower while there is a target of the target.
local BELOW, BELOW_CAST = -108, -146
local TOTEM = 44                 -- one quarter of Totems.tga around an icon of 22 units
local CELL = { 0, 1, 2, 3 }      -- slots of the game: fire, earth, water, air
local SHARD = 6265               -- the item
local SHARD_PLACE = { x = 228, y = -88, size = 30 } -- at the lower right corner of the player frame, beside the pet
local SHARD_LEVEL = 3            -- above the frame and its corner

local Resources = {
	id = "resources",
	title = "Class Resources",
	defaults = { enabled = true, scale = 1, points = true, totems = true, power = true, shards = true },
	options = {
		{ key = "power", label = "Art on your mana, rage or energy bar", type = "toggle", tooltip = "The bar keeps its color." },
		{ key = "points", label = "Combo points in the style of your specialization", type = "toggle", tooltip = "Rogues, and druids in cat form." },
		{ key = "totems", label = "Rings of the elements around active totems", type = "toggle", tooltip = "Shamans." },
		{ key = "shards", label = "Soul shard counter at the player frame", type = "toggle", tooltip = "Warlocks. Counts the shards in your bags." },
	},
}

local db, theme, class, key
local enabled = false
local rowed, rowHooked = false, false
local artScale = 1
local pointLedger, totemLedger = Skin.NewLedger(), Skin.NewLedger()
local power, shard
local rings = setmetatable({}, { __mode = "k" }) -- button of a totem -> our ring

local function Path(kind)
	return class and key and theme ~= ns.Neutral and MEDIA .. kind .. "_" .. class .. "_" .. key .. ".tga" or nil
end

---------------------------------------------------------------------------
-- Combo points
---------------------------------------------------------------------------

-- The game fades these pictures in and out for each point, so only the picture changes, never the opacity.
local FULL = { "IconUncharged", "FXUncharged" }
local EMPTY = { "BGActive", "BGInactive" }
local FLASH = { "BGGlow", "FrameGlow" }

local function Repaint(point, names, path, left, blend)
	for _, name in ipairs(names) do
		local texture = point[name]
		if texture then
			pointLedger:Save(texture, "art", "texcoord", "size", "blend")
			texture:SetTexture(path)
			texture:SetTexCoord(left, left + 0.5, 0, 1)
			local size = POINT * artScale / point:GetScale() -- the game shrinks its points
			texture:SetSize(size, size)
			if blend then texture:SetBlendMode(blend) end
		end
	end
end

-- The game fills them from the last one: in our row that one stands on the left.
local function PlacePoints()
	if not rowed then return end
	local frame = ComboFrame
	local most = frame.maxComboPoints or #frame.ComboPoints
	local y = ROW.base + ROW.foot * artScale
	if TargetFrame.buffsOnTop then y = TargetFrame.haveToT and BELOW or BELOW_CAST end
	local step = (WIDE_STEP[class .. "_" .. key] or POINT_STEP) * artScale
	local left = ROW.left + POINT * (artScale - 1) / 2
	for i, point in ipairs(frame.ComboPoints) do
		if i <= most then
			local scale = point:GetScale()
			local x = left + (most - i) * step
			point:ClearAllPoints()
			point:SetPoint("CENTER", TargetFrame, "TOPLEFT", x / scale, y / scale)
		end
	end
end

local function LayoutPoints()
	local points = ComboFrame and ComboFrame.ComboPoints
	if not points then return end
	local path = enabled and db.points and (class == "ROGUE" or class == "DRUID") and Path("Point") or nil
	local movable = TargetFrame ~= nil and type(ComboFrame.LayoutPointsCircle) == "function"
	if movable and path and not rowHooked then
		rowHooked = true
		hooksecurefunc(ComboFrame, "LayoutPointsCircle", PlacePoints)
		local bar = TargetFrame.spellbar
		if bar and bar.AdjustPosition then
			hooksecurefunc(bar, "AdjustPosition", function() if TargetFrame.buffsOnTop then PlacePoints() end end)
		end
	end
	local before = rowed
	rowed = movable and path ~= nil or false
	if rowed then PlacePoints() elseif before then ComboFrame:LayoutPointsCircle() end
	if not path then return pointLedger:RestoreAll() end
	local r, g, b = Skin.Color(theme, "glow")
	for _, point in ipairs(points) do
		Repaint(point, FULL, path, 0)
		Repaint(point, EMPTY, path, 0.5)
		Repaint(point, FLASH, path, 0, "ADD")
		local shadow, slash = point.BGShadow, point.SlashFBUncharged
		if shadow then -- a round shadow does not fit these shapes, which have a dark edge of their own
			pointLedger:Save(shadow, "alpha")
			shadow:SetAlpha(0)
		end
		if slash then
			pointLedger:Save(slash, "desaturated", "vertex")
			slash:SetDesaturated(true)
			slash:SetVertexColor(r, g, b)
		end
	end
end

---------------------------------------------------------------------------
-- Totems
---------------------------------------------------------------------------

local function PaintTotems()
	local pool = TotemFrame and TotemFrame.totemPool
	if not pool then return end
	local shown = enabled and db.totems and class == "SHAMAN"
	if not shown then
		for _, ring in pairs(rings) do ring:Hide() end
		return totemLedger:RestoreAll()
	end
	for button in pool:EnumerateActive() do
		local cell, border = CELL[button.slot], button.Border
		local ring = rings[button]
		if cell and border and button.Icon then
			if not ring then
				ring = button:CreateTexture(nil, "OVERLAY", nil, 1)
				ring:SetTexture(MEDIA .. "Totems.tga")
				ring:SetPoint("CENTER", button.Icon, "CENTER", 0, 0)
				rings[button] = ring
			end
			ring:SetSize(TOTEM, TOTEM)
			ring:SetTexCoord(cell / 4, (cell + 1) / 4, 0, 1)
			ring:Show()
			totemLedger:Save(border, "alpha")
			border:SetAlpha(0)
		elseif ring then
			ring:Hide()
			totemLedger:Restore(border)
		end
	end
end

---------------------------------------------------------------------------
-- Mana, rage or energy
---------------------------------------------------------------------------

local function PlayerBar()
	local content = PlayerFrame and PlayerFrame.PlayerFrameContent
	local area = content and content.PlayerFrameContentMain and content.PlayerFrameContentMain.ManaBarArea
	return area and area.ManaBar
end

-- A second bar right on top, filled as far as the first one. Its picture is only light and shade.
local function CreatePower(bar)
	local overlay = CreateFrame("StatusBar", nil, bar)
	overlay:EnableMouse(false)
	overlay:SetAllPoints(bar)
	overlay:SetFrameLevel(bar:GetFrameLevel()) -- the numbers lie in a higher layer of the same level
	overlay:SetMinMaxValues(bar:GetMinMaxValues())
	overlay:SetValue(bar:GetValue())
	hooksecurefunc(bar, "SetMinMaxValues", function(_, low, high) overlay:SetMinMaxValues(low, high) end)
	hooksecurefunc(bar, "SetValue", function(_, ...) overlay:SetValue(...) end)
	return overlay
end

local function LayoutPower()
	local bar = PlayerBar()
	local path = bar and enabled and db.power and Path("Power") or nil
	if not path then
		if power then power:Hide() end
		return
	end
	power = power or CreatePower(bar)
	power:SetStatusBarTexture(path)
	local fill = power:GetStatusBarTexture()
	if fill then
		fill:SetDrawLayer("ARTWORK", 1)
		if bar.ManaBarMask and power.masked ~= fill then -- the rounded ends of the bar
			fill:AddMaskTexture(bar.ManaBarMask)
			power.masked = fill
		end
	end
	power:Show()
end

---------------------------------------------------------------------------
-- Soul shards
---------------------------------------------------------------------------

local function CountShards()
	if not (shard and shard:IsShown()) then return end
	local count = C_Item.GetItemCount(SHARD)
	if not ns:Readable(count) or type(count) ~= "number" then return end
	shard.icon:SetTexCoord(count > 0 and 0 or 0.5, count > 0 and 0.5 or 1, 0, 1)
	shard.count:SetText(count)
	local light = count > 0 and 1 or 0.6
	shard.count:SetTextColor(light, light, light)
end

local function CreateShard()
	local frame = CreateFrame("Frame", nil, PlayerFrame)
	frame:EnableMouse(false)
	frame:SetFrameLevel(PlayerFrame:GetFrameLevel() + SHARD_LEVEL)
	frame.icon = frame:CreateTexture(nil, "ARTWORK")
	frame.icon:SetAllPoints(frame)
	frame.count = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
	frame.count:SetPoint("CENTER", frame, "BOTTOMRIGHT", -3, 6)
	frame:SetScript("OnEvent", CountShards)
	return frame
end

local function LayoutShard()
	local path = PlayerFrame and C_Item and C_Item.GetItemCount and enabled and db.shards and class == "WARLOCK" and Path("Point") or nil
	if not path then
		if shard then
			shard:UnregisterAllEvents()
			shard:Hide()
		end
		return
	end
	shard = shard or CreateShard()
	local size = SHARD_PLACE.size * artScale
	shard:SetSize(size, size)
	shard:ClearAllPoints()
	shard:SetPoint("CENTER", PlayerFrame, "TOPLEFT", SHARD_PLACE.x, SHARD_PLACE.y)
	shard.icon:SetTexture(path)
	shard:RegisterEvent("BAG_UPDATE_DELAYED")
	shard:RegisterEvent("PLAYER_ENTERING_WORLD")
	shard:Show()
	CountShards()
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local hooked = false
local function Layout()
	if not theme then return end
	if not hooked and TotemFrame and TotemFrame.Update then
		hooked = true
		hooksecurefunc(TotemFrame, "Update", PaintTotems)
	end
	LayoutPoints()
	PaintTotems()
	LayoutPower()
	LayoutShard()
end

function Resources:OnInitialize(savedOptions)
	db = savedOptions
end

function Resources:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Resources:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function Resources:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

ns.Components:Register(Resources)
