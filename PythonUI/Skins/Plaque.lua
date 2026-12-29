-- A dark panel in the art of a theme, for one rectangle with text in it: the chat text bar and the tooltips.
-- It comes in four designs, the same for both. Everything lies behind the text.
--
--   local plaque = ns.Plaque.New(parent, { border = 0.36, wrap = 0.2, smoke = 0.3, flanks = 28, sigil = 90, crest = 52, keep = true })
--       border, smoke, flanks, keep: as in Aura.New. wrap: units per pixel of the large ornaments.
--       solid: the ground is one plain color of the theme, and with options.haze smoke drifts through it
--       sigil: largest size of the faint emblem in the ground, crest: size of the medallion on top (nil: none)
--   plaque.frame                  anchor it, its rectangle is the panel
--   plaque:Paint(theme, options, scale)
--       design, ornaments, emblem, sigil, crest, smoke, haze, motion, dark or, for a solid ground, fill (its strength, 0 to 1)
--   plaque:SetLit(lit)            a solid ground gets brighter, as while typing
--   plaque:SetShown(shown)
local _, ns = ...
local Skin, Aura = ns.Skin, ns.Aura

local Plaque = {}
Plaque.__index = Plaque
ns.Plaque = Plaque

Plaque.DESIGNS = {
	{ value = "slim", label = "Slim" },
	{ value = "classic", label = "Classic" },
	{ value = "ornate", label = "Ornate" },
	{ value = "royal", label = "Royal" },
}
-- The smoke inside: two layers of the shared picture, then the theme's own smoke that rises from the lower edge.
-- Units, seconds. color: strength of the theme's color, or of its own colors.
local HAZE = {
	{ width = 260, height = 65, speed = 9, rise = 0.10, riseTime = 23, alpha = 1, color = 0.66 },
	{ width = 200, height = 50, speed = -13, rise = 0.14, riseTime = 17, alpha = 0.5, color = 0.03 },
	{ width = 210, speed = 7, alpha = 0.65, color = 0.7, own = true },
}
local PALE = 0.5 -- a brighter color than this is dimmed down to it, so that white text stays easy to read
-- Behind the text the smoke is veiled, up to this far from the upper and lower edge, where it fades in.
local VEIL, VEIL_FADE = 0.72, 7
local OWN_TOP, OWN_BOTTOM = 0.56, 0.955 -- the wisps in barSmoke, see Smoke.lua
local STEP = 1 / 30
local THIN = 0.68 -- the border of the slim design, compared with the others

-- windowWrap, as in Windows.lua: the edge is 80 of 512 pixels inside, the corners reach 48 pixels further,
-- and the 256 pixels between them repeat.
local WRAP, WRAP_OUT, WRAP_IN, WRAP_TILE = 512, 80, 48, 256
local FIRST, LAST = (WRAP_OUT + WRAP_IN) / WRAP, 1 - (WRAP_OUT + WRAP_IN) / WRAP
local CREST_Y = 0.38       -- the medallion stands this part of its size above the edge
local SIGIL, SHINE = 0.2, 0.07
local HAZE_SOLID, HAZE_LIT = 0.13, 0.19 -- the same under the smoke
local SOLID, LIT = 0.26, 0.36 -- strength of the theme's color in a solid ground, and while it is lit

function Plaque.New(parent, style)
	local aura = Aura.New(parent, { border = style.border, smoke = style.smoke, flanks = style.flanks, keep = style.keep })
	local frame = aura.frame
	local self = setmetatable({ aura = aura, frame = frame, style = style, pieces = {} }, Plaque)

	-- In the lowest layer: a tooltip may be on the same level as its art.
	local function Ground(level)
		local texture = frame:CreateTexture(nil, "BACKGROUND", nil, level)
		texture:SetAllPoints(frame)
		return texture
	end
	self.ground = Ground(2)
	if style.solid then
		self.haze, self.time, self.wait = {}, math.random() * 60, 0
		for i in ipairs(HAZE) do
			self.haze[i] = Ground(2 + i)
			if not HAZE[i].own then self.haze[i]:SetTexture(Aura.MEDIA .. "SmokeFill.tga", "REPEAT", "REPEAT") end
		end
		-- Above the smoke. The gradients never change, see below.
		self.veil = {}
		for i = 1, 3 do
			local texture = frame:CreateTexture(nil, "BACKGROUND", nil, 6)
			texture:SetTexture("Interface\\Buttons\\WHITE8X8")
			self.veil[i] = texture
		end
		local top, middle, bottom = unpack(self.veil)
		top:SetPoint("TOPLEFT", frame, "TOPLEFT")
		top:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -VEIL_FADE)
		bottom:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, VEIL_FADE)
		bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
		middle:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
		middle:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
	else
		self.ground:SetTexCoord(0.25, 0.75, 0.25, 0.75) -- the calm middle of windowPanel
		-- Never animate or fade it: the game then forgets the colors of a gradient and paints them white.
		self.shine = Ground(4)
		self.shine:SetTexture("Interface\\Buttons\\WHITE8X8")
		self.shine:SetBlendMode("ADD")
	end
	if style.sigil then
		self.sigil = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
		self.sigil:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
		self.sigil:SetAlpha(SIGIL)
	end

	local holder = CreateFrame("Frame", nil, frame)
	holder:EnableMouse(false)
	holder:SetAllPoints(frame)
	holder:SetFrameLevel(frame:GetFrameLevel())
	self.holder = holder
	if style.crest then self.crest = holder:CreateTexture(nil, "OVERLAY", nil, 3) end
	if not style.keep then ns.Borders:Watch(self) end

	frame:HookScript("OnSizeChanged", function() self:Fit() end)
	frame:HookScript("OnShow", function() self:Fit() end)
	return self
end

-- Fits the large ornaments around the panel: four corners, and along the sides as many repeats as there is room for.
function Plaque:Wrap(path, width, height)
	-- A very low panel gets smaller ornaments, so that two corners always fit.
	local k = math.min(self.wrapScale, (math.min(width, height) - 1) / (2 * WRAP_IN))
	local out, corner, deep = WRAP_OUT * k, WRAP_IN * k, (WRAP_OUT + WRAP_IN) * k
	local used = 0
	local function Piece(x, y, w, h, left, right, top, bottom)
		used = used + 1
		local texture = self.pieces[used] or self.holder:CreateTexture(nil, "BORDER")
		self.pieces[used] = texture
		texture:SetTexture(path)
		texture:SetTexCoord(left, right, top, bottom)
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", self.holder, "TOPLEFT", x, -y)
		texture:SetSize(w, h)
		texture:Show()
	end
	local farX, farY = width - corner, height - corner
	Piece(-out, -out, deep, deep, 0, FIRST, 0, FIRST)
	Piece(farX, -out, deep, deep, LAST, 1, 0, FIRST)
	Piece(-out, farY, deep, deep, 0, FIRST, LAST, 1)
	Piece(farX, farY, deep, deep, LAST, 1, LAST, 1)
	local function Side(length, place)
		local room, tile = length - 2 * corner, WRAP_TILE * k
		local count = math.max(1, math.floor(room / tile + 0.5))
		-- A short side shows the middle of the picture instead of all of it squeezed together.
		local part = math.min(1, room / tile)
		local from, to = 0.5 - (LAST - FIRST) * part / 2, 0.5 + (LAST - FIRST) * part / 2
		for i = 0, count - 1 do place(corner + i * room / count, room / count, from, to) end
	end
	Side(width, function(x, w, l, r)
		Piece(x, -out, w, deep, l, r, 0, FIRST)
		Piece(x, farY, w, deep, l, r, LAST, 1)
	end)
	Side(height, function(y, h, t, b)
		Piece(-out, y, deep, h, 0, FIRST, t, b)
		Piece(farX, y, deep, h, LAST, 1, t, b)
	end)
	for i = used + 1, #self.pieces do self.pieces[i]:Hide() end
end

-- Runs all the time: no garbage.
function Plaque:Drift(time)
	local width, height, speed = self.width or 420, self.height or 24, self.speed
	for i = 1, #HAZE do
		local layer, texture = HAZE[i], self.haze[i]
		local from = (-time * layer.speed * speed / layer.width) % 1
		if layer.own then
			texture:SetTexCoord(from, from + width / layer.width, OWN_TOP, OWN_BOTTOM)
		else
			local top = 0.5 + layer.rise * math.sin(2 * math.pi * time / layer.riseTime)
			texture:SetTexCoord(from, from + width / layer.width, top, top + height / layer.height)
		end
	end
end

function Plaque:PaintHaze(theme, options)
	local shown = options.haze and true or false
	local r, g, b = Skin.Color(theme, "glow")
	local dim = math.min(1, PALE / math.max(0.01, 0.2126 * r + 0.7152 * g + 0.0722 * b))
	local style = Skin.Style(theme)
	local own = Skin.Texture(theme, "barSmoke")
	self.hazy, self.speed = shown, style.speed
	for i, texture in ipairs(self.haze) do
		local layer = HAZE[i]
		local c = layer.color
		if layer.own then
			texture:SetTexture(own, "REPEAT", "CLAMP")
			texture:SetVertexColor(c, c, c, layer.alpha * options.fill)
		else
			c = c * dim
			texture:SetVertexColor(r * c, g * c, b * c, layer.alpha * options.fill)
		end
		texture:SetShown(shown and (not layer.own or own ~= nil))
	end
	local clear, dark = CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, VEIL * options.fill)
	for i, texture in ipairs(self.veil) do
		texture:SetGradient("VERTICAL", i == 3 and clear or dark, i == 1 and clear or dark)
		texture:SetShown(shown)
	end
	self.holder:SetScript("OnUpdate", shown and options.motion and function(_, elapsed)
		self.time, self.wait = self.time + elapsed, self.wait + elapsed
		if self.wait < STEP then return end
		self.wait = self.wait % STEP
		self:Drift(self.time)
	end or nil)
	self:Drift(self.time)
end

function Plaque:Fit()
	if not self.path then return end
	local width, height = self.frame:GetSize()
	-- The game may keep the size of a tooltip secret. The hollow border needs no numbers.
	local known = not Skin.IsSecret(width) and not Skin.IsSecret(height)
	if known and (width <= 4 or height <= 4) then return end
	if known then self.width, self.height = width, height end
	if self.hazy then self:Drift(self.time) end
	local wrapped = known and self.wrapPath ~= nil
	if wrapped then
		self:Wrap(self.wrapPath, width, height)
	else
		for _, texture in ipairs(self.pieces) do texture:Hide() end
	end
	self.aura.border.holder:SetShown(not wrapped)
	if self.sigil then
		local size = known and math.min(self.style.sigil, width * 0.6, height * 0.8) or self.style.sigil / 2
		self.sigil:SetSize(size, size)
	end
end

function Plaque:Paint(theme, options, scale)
	self.path = Skin.Texture(theme, "frameBorder")
	self.wrapPath = options.ornaments and Skin.Texture(theme, "windowWrap") or nil
	self.wrapScale = self.style.wrap * scale

	local aura = self.aura
	aura:SetScale(scale * (options.design == "slim" and THIN or 1))
	aura.style.smoke = self.style.smoke * scale
	aura:Paint(theme, { motion = options.motion, smoke = options.smoke and true or false, flanks = options.emblem })
	for _, texture in ipairs(aura.flanks or {}) do texture:SetSize(self.style.flanks * scale, self.style.flanks * scale) end

	local r, g, b = Skin.Color(theme, "glow")
	if self.shine then
		self.ground:SetTexture(Skin.Texture(theme, "windowPanel"))
		self.ground:SetAlpha(options.dark)
		self.shine:SetGradient("VERTICAL", CreateColor(r, g, b, 0), CreateColor(r, g, b, SHINE))
	else
		self.solid = { r, g, b, options.fill }
		self:PaintHaze(theme, options)
	end
	local medallion = Skin.Texture(theme, "windowCrest")
	if self.sigil then
		self.sigil:SetTexture(medallion)
		self.sigil:SetShown(options.sigil and medallion ~= nil)
	end
	if self.crest then
		local size = self.style.crest * scale
		self.crest:SetTexture(medallion)
		self.crest:SetSize(size, size)
		self.crest:ClearAllPoints()
		self.crest:SetPoint("CENTER", self.holder, "TOP", 0, size * CREST_Y)
		self.crest:SetShown(options.crest and medallion ~= nil)
	end
	self:SetLit(self.lit)
	self:Fit()
end

function Plaque:SetLit(lit)
	self.lit = lit and true or false
	if not self.solid then return end
	local r, g, b, alpha = unpack(self.solid)
	local light = self.hazy and (self.lit and HAZE_LIT or HAZE_SOLID) or self.lit and LIT or SOLID
	self.ground:SetColorTexture(r * light, g * light, b * light, alpha)
end

function Plaque:SetBorderAlpha(alpha)
	self.holder:SetAlpha(alpha)
end

function Plaque:SetShown(shown)
	self.aura:SetShown(shown)
end
