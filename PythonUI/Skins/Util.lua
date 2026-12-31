-- Shared helpers for the skins. Everything lives in ns.Skin.
local _, ns = ...

local Skin = {}
ns.Skin = Skin

-- Secret values (cooldowns, counts, some region state in combat) may not be
-- compared or used in arithmetic by addon code.
function Skin.IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value)
end

-- The first result of a function of the game, nil if there is no such function, it fails or the value is secret.
function Skin.Read(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, value = pcall(fn, ...)
	if ok and ns:Readable(value) then return value end
end

-- The name of a unit in the color of its class, nil if the game keeps it secret
function Skin.Named(unit, class)
	local name = UnitName(unit)
	if Skin.IsSecret(name) or type(name) ~= "string" then return end
	local color = not Skin.IsSecret(class) and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if not color then return name end
	return ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name)
end

function Skin.Clamp(value, low, high, default)
	if type(value) ~= "number" then return default end
	return math.max(low, math.min(high, value))
end

-- Art around bars belongs below everything else. The experience bar is in LOW, the buttons are in
-- MEDIUM: art that shares the buttons' strata would hide the fill of an experience bar between them.
Skin.GROUND = "BACKGROUND"

-- Blizzard moves a whole action bar to another strata when a spell is picked up (UpdateFrameStrata), and
-- that takes everything inside along. Fixed frames stay where they are, below the experience bar.
function Skin.ToGround(frame)
	frame:SetFrameStrata(Skin.GROUND)
	if frame.SetFixedFrameStrata then frame:SetFixedFrameStrata(true) end
end

-- Theme access. A missing texture returns nil: callers then leave Blizzard's art alone. Texture also leaves out art
-- that the player has not reached yet (Themes.lua), while Has knows that the theme has a picture for it.
function Skin.Has(theme, key)
	local textures = theme and theme.textures
	local path = textures and textures[key]
	if type(path) == "string" and path ~= "" then return path end
end

function Skin.Texture(theme, key)
	local bare = theme and theme.bare
	if not (bare and bare[key]) then return Skin.Has(theme, key) end
end

-- The size of a part that grows with the player, 1: all of it (Themes.lua)
function Skin.Grown(theme, part)
	return theme and theme.grow and theme.grow[part] or 1
end

local WHITE = { 1, 1, 1, 1 }
function Skin.Color(theme, key, alpha)
	local colors = theme and theme.colors
	local color = colors and (colors[key] or key == "glow" and colors.accent) or WHITE
	local r = color[1] or color.r or 1
	local g = color[2] or color.g or 1
	local b = color[3] or color.b or 1
	return r, g, b, alpha or color[4] or color.a or 1
end

-- How the effects of a theme look and move (tools/art/themes/styles.py).
local PLAIN = { smoke = 0.8, speed = 1, sway = 1, low = 0.35, high = 0.6, seconds = 3 }
local dimmed, dimmedBy = {}, 1
function Skin.Style(theme)
	local style, light = theme and theme.style or PLAIN, ns.brightness or 1
	if light == 1 then return style end
	if light ~= dimmedBy then dimmed, dimmedBy = {}, light end
	local copy = dimmed[style]
	if not copy then
		copy = {}
		for key, value in pairs(style) do copy[key] = value end
		for _, key in ipairs({ "smoke", "low", "high" }) do copy[key] = Skin.Light(style[key]) end
		dimmed[style] = copy
	end
	return copy
end

-- The strength of a glow, after the brightness that the player has chosen for the whole addon
function Skin.Light(alpha)
	return math.min(1, alpha * (ns.brightness or 1))
end

-- Ledger: remembers the original value of a property before the first change and
-- puts it back on restore. One ledger per component, so each restores on its own.
--
--   ledger:Save(region, "points", "size")   -- no effect if already saved
--   ledger:Restore(region)                  -- one region
--   ledger:RestoreAll()
--
-- Properties that Blizzard's own code may show or hide are never saved as "shown";
-- hide such regions with alpha instead.
local handlers = {
	points = {
		get = function(region)
			local points = {}
			for i = 1, region:GetNumPoints() do
				points[i] = { region:GetPoint(i) }
			end
			return points
		end,
		set = function(region, points)
			region:ClearAllPoints()
			if #points == 0 then
				-- XML regions without anchors fill their parent.
				region:SetAllPoints(region:GetParent())
				return
			end
			for _, p in ipairs(points) do
				region:SetPoint(p[1], p[2], p[3], p[4], p[5])
			end
		end,
	},
	size = {
		get = function(region) return { region:GetSize() } end,
		set = function(region, size) region:SetSize(size[1], size[2]) end,
	},
	scale = {
		get = function(region) return region:GetScale() end,
		set = function(region, scale) region:SetScale(scale) end,
	},
	alpha = {
		get = function(region) return region:GetAlpha() end,
		set = function(region, alpha) region:SetAlpha(alpha) end,
	},
	art = {
		get = function(texture)
			local atlas = texture:GetAtlas()
			return { atlas = atlas, file = not atlas and texture:GetTexture() or nil }
		end,
		set = function(texture, art)
			if art.atlas then
				texture:SetAtlas(art.atlas)
			else
				texture:SetTexture(art.file)
			end
		end,
	},
	texcoord = {
		get = function(texture) return { texture:GetTexCoord() } end,
		set = function(texture, coords) texture:SetTexCoord(unpack(coords)) end,
	},
	vertex = {
		get = function(region)
			-- May return nothing.
			local r, g, b, a = region:GetVertexColor()
			return { r or 1, g or 1, b or 1, a or 1 }
		end,
		set = function(region, color) region:SetVertexColor(unpack(color)) end,
	},
	desaturated = {
		get = function(texture) return texture:IsDesaturated() end,
		set = function(texture, value) texture:SetDesaturated(value) end,
	},
	blend = {
		get = function(texture) return texture:GetBlendMode() end,
		set = function(texture, mode) texture:SetBlendMode(mode) end,
	},
	layer = {
		get = function(region) return { region:GetDrawLayer() } end,
		set = function(region, layer) region:SetDrawLayer(layer[1], layer[2]) end,
	},
	font = {
		get = function(text) return { text:GetFont() } end,
		set = function(text, font) text:SetFont(font[1], font[2], font[3]) end,
	},
	shadow = {
		get = function(text) return { { text:GetShadowOffset() }, { text:GetShadowColor() } } end,
		set = function(text, shadow)
			text:SetShadowOffset(shadow[1][1] or 0, shadow[1][2] or 0)
			text:SetShadowColor(shadow[2][1] or 0, shadow[2][2] or 0, shadow[2][3] or 0, shadow[2][4] or 0)
		end,
	},
	level = {
		get = function(frame) return frame:GetFrameLevel() end,
		set = function(frame, level) frame:SetFrameLevel(level) end,
	},
}

-- "art" goes first: SetAtlas and SetTexture may reset texture coordinates.
local ORDER = {
	"art", "texcoord", "layer", "blend", "desaturated", "vertex",
	"font", "shadow", "scale", "level", "size", "points", "alpha",
}

local Ledger = {}
Ledger.__index = Ledger

function Skin.NewLedger()
	return setmetatable({ saved = setmetatable({}, { __mode = "k" }) }, Ledger)
end

function Ledger:Save(region, ...)
	local saved = self.saved[region]
	if not saved then
		saved = {}
		self.saved[region] = saved
	end
	for i = 1, select("#", ...) do
		local property = select(i, ...)
		if saved[property] == nil then
			saved[property] = { value = handlers[property].get(region) }
		end
	end
end

function Ledger:Restore(region)
	local saved = self.saved[region]
	if not saved then return end
	self.saved[region] = nil
	-- SetAtlas sets the coordinates itself; setting them again could distort the art.
	if saved.art and saved.art.value.atlas then saved.texcoord = nil end
	for _, property in ipairs(ORDER) do
		local entry = saved[property]
		if entry then handlers[property].set(region, entry.value) end
	end
end

-- Makes a part of the game invisible. hidden false: gives it back
function Ledger:Hide(region, hidden)
	if not region then return end
	if hidden == false then return self:Restore(region) end
	self:Save(region, "alpha")
	region:SetAlpha(0)
end

function Ledger:RestoreAll()
	local regions = {}
	for region in pairs(self.saved) do regions[#regions + 1] = region end
	for _, region in ipairs(regions) do self:Restore(region) end
end

-- Runs fn once on the next frame, however often it is requested before that.
function Skin.Debounce(fn)
	local pending = false
	return function()
		if pending then return end
		pending = true
		C_Timer.After(0, function()
			pending = false
			fn()
		end)
	end
end

-- Returns the title of the first loaded addon that already owns an area.
-- Entries are addon folder names, or { name, check } with an extra condition.
function Skin.FindConflict(entries)
	for _, entry in ipairs(entries) do
		local name, check = entry, nil
		if type(entry) == "table" then name, check = entry[1], entry[2] end
		if C_AddOns.IsAddOnLoaded(name) and (not check or check()) then
			return C_AddOns.GetAddOnMetadata(name, "Title") or name
		end
	end
end

-- A slim plate, as wide as wanted: the right end of the header of a window, and the same mirrored at the left. Its
-- middle gets longer, the ends keep their shape.
--
--   local strip = Skin.NewStrip(frame)       fills the frame
--   strip:Fit(width, height), strip:Paint(theme)
local Strip = {}
Strip.__index = Strip

function Skin.NewStrip(frame, layer)
	local strip = setmetatable({}, Strip)
	for i = 1, 3 do
		strip[i] = frame:CreateTexture(nil, layer or "BACKGROUND", nil, 2)
		strip[i]:SetPoint(i == 1 and "LEFT" or i == 2 and "CENTER" or "RIGHT", frame, i == 1 and "LEFT" or i == 2 and "CENTER" or "RIGHT", 0, 0)
	end
	strip[1]:SetTexCoord(1, 0.75, 0, 1)
	strip[2]:SetTexCoord(0.5, 0.75, 0, 1)
	strip[3]:SetTexCoord(0.75, 1, 0, 1)
	return strip
end

function Strip:Fit(width, height)
	local ends = math.min(2 * height, width / 2 - 1)
	for i = 1, 3 do self[i]:SetSize(i == 2 and width - 2 * ends or ends, height) end
end

function Strip:Paint(theme)
	local r, g, b = 1, 1, 1
	if theme == ns.Neutral then r, g, b = Skin.Color(theme, "primary") end
	for i = 1, 3 do
		self[i]:SetTexture(Skin.Texture(theme, "windowHeader"))
		self[i]:SetVertexColor(r, g, b)
	end
end

-- Small white signs in one picture, colored by whoever uses them
Skin.SIGNS = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapSigns.tga"
local SIGN = { shield = { 0, 0.5, 0, 0.5 }, bag = { 0.5, 1, 0, 0.5 }, skull = { 0, 0.5, 0.5, 1 }, up = { 0.5, 1, 0.5, 1 } }
function Skin.Sign(texture, name)
	texture:SetTexture(Skin.SIGNS)
	texture:SetTexCoord(unpack(SIGN[name]))
	return texture
end

function Skin.Print(message)
	print("|cffd0a040Python UI:|r " .. message)
end
