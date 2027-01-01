-- Moving smoke and a themed border around any rectangle of the interface.
--
--   local aura = ns.Aura.New(parent, { smoke = 0.6, border = 0.4, plate = true })
--       smoke: size of the smoke, border: size of the hollow frame (nil: none),
--       plate: dark ground inside, edge: size of the edging that the main bar has (nil: none),
--       clear: the smoke stays outside of the rectangle and is this strong (1: as everywhere)
--       flanks: size of the emblems at the sides (nil: none), noLeft, noRight: only the other one,
--       keep: also stays in a fight against players, when the borders are hidden (Borders.lua)
--   aura.frame            our own frame: anchor it, its rectangle is the outline
--   aura:Paint(theme, { motion = true, plate = true, flanks = true, ground = true })
--       ground: the edging brings its dark ground along, as on the main bar. smoke = false: none
--   aura:Dress(class)     after Paint: the art of a class that the game keeps secret
--   aura:SetScale(scale)     thicker or thinner art, the rectangle stays
--   Aura.Overhang(border, scale)   how much further out the rectangle must then lie, so that the hollow
--       frame covers no more of what is inside
--   aura:SetOutline(parts)   the hollow frame also goes around tabs and buttons at the sides,
--       parts as in Outline.Layout, whose box is smaller than the rectangle by parts.outset.
--       nil: the plain rectangle
--   aura:SetCalm(light, smoke)   1: as painted, less: darker edging and fainter smoke
--   aura:SetShown(shown)
local _, ns = ...
local Skin = ns.Skin

local Aura = {}
Aura.__index = Aura
ns.Aura = Aura

Aura.MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Shared\\"

local BORDER_SIZE, BORDER_SLICE, BORDER_RIM = 256, 48, 30 -- the rim of the hollow frame ends 37 px inside
local RIM_INSIDE = 9      -- that far it reaches into the rectangle, in pixels
-- The painted band of the hollow frame, in pixels from its outer side. The frames with an own rim are wider.
local BAND, WIDE_BAND = { 27, 38 }, { 8, 25 }
local SLIM = 2.6          -- the line around a single tab or button
local FLANK_OUT = 12      -- middle of an emblem outside the rectangle
local PLATE_SCALE, PLATE_SLICE, PLATE_RIM = 0.5, 32, 16
local FAINT = 0.35        -- smoke around a hollow frame: more of it looks like a dirty edge
local STEP = 1 / 20       -- small, slow smoke does not need more pictures than this

local moves = setmetatable({}, { __mode = "k" }) -- animation group -> its animation

-- A soft light that breathes, flickers or beats like a heart: see SetPulse.
function Aura.Pulse(region)
	local group = region:CreateAnimationGroup()
	group:SetLooping("BOUNCE")
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetSmoothing("IN_OUT")
	moves[group] = alpha
	return group
end

function Aura.SetPulse(group, low, high, seconds)
	group:Stop()
	local alpha = moves[group]
	alpha:SetFromAlpha(low)
	alpha:SetToAlpha(high)
	alpha:SetDuration(seconds)
end

-- anticlockwise: negative seconds for one turn
function Aura.Turn(texture, seconds)
	local group = texture:CreateAnimationGroup()
	group:SetLooping("REPEAT")
	local rotation = group:CreateAnimation("Rotation")
	rotation:SetOrigin("CENTER", 0, 0)
	rotation:SetDegrees(seconds > 0 and -360 or 360)
	rotation:SetDuration(math.abs(seconds))
	moves[group] = rotation
	return group
end

function Aura.SetTurn(group, seconds)
	group:Stop()
	moves[group]:SetDuration(math.abs(seconds))
end

function Aura.Play(group, on)
	if not on then
		group:Stop()
	elseif not group:IsPlaying() then
		group:Play()
	end
end

local function Slice(texture, margin)
	texture:SetTextureSliceMargins(margin, margin, margin, margin)
	texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
end

local function Outset(sliced, rim)
	local holder, parent = sliced.holder, sliced.holder:GetParent()
	holder:ClearAllPoints()
	holder:SetPoint("TOPLEFT", parent, "TOPLEFT", -rim, rim)
	holder:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", rim, -rim)
end

-- A nine-slice picture draws its margins one unit per pixel, so its size is set by a scale.
local function CreateSliced(parent, scale, rim, margin, layer)
	local holder = CreateFrame("Frame", nil, parent)
	holder:EnableMouse(false)
	holder:SetScale(scale)
	holder:SetFrameLevel(parent:GetFrameLevel())
	local texture = holder:CreateTexture(nil, layer)
	texture:SetAllPoints(holder)
	local sliced = { holder = holder, texture = texture, margin = margin }
	Outset(sliced, rim)
	return sliced
end

local function SizeBorder(border)
	local corner = BORDER_SLICE * border.scale
	for _, texture in ipairs(border.corners) do texture:SetSize(corner, corner) end
	border.outer = (BORDER_RIM - border.rim) * border.scale
	Outset(border, border.outer)
end

-- The hollow frame has to fit to the unit. The game shrinks the margins of a sliced picture by an
-- amount that depends on the screen, so the frame is put together from its own eight pieces.
-- Only anchors, no arithmetic with sizes: they may be secret.
local function CreateBorder(parent, scale)
	local holder = CreateFrame("Frame", nil, parent)
	holder:EnableMouse(false)
	holder:SetFrameLevel(parent:GetFrameLevel())
	local border = { holder = holder, scale = scale, rim = 0, pieces = {}, corners = {} }
	local cut = BORDER_SLICE / BORDER_SIZE
	local function Piece(left, right, top, bottom)
		local texture = holder:CreateTexture(nil, "OVERLAY")
		texture:SetTexCoord(left, right, top, bottom)
		border.pieces[#border.pieces + 1] = texture
		return texture
	end
	local function Corner(point, left, top)
		local texture = Piece(left, left + cut, top, top + cut)
		texture:SetPoint(point, holder, point, 0, 0)
		border.corners[#border.corners + 1] = texture
		return texture
	end
	local far = 1 - cut
	local topLeft, topRight = Corner("TOPLEFT", 0, 0), Corner("TOPRIGHT", far, 0)
	local bottomLeft, bottomRight = Corner("BOTTOMLEFT", 0, far), Corner("BOTTOMRIGHT", far, far)
	local function Between(first, last, across, ...)
		local texture = Piece(...)
		texture:SetPoint("TOPLEFT", first, across and "TOPRIGHT" or "BOTTOMLEFT", 0, 0)
		texture:SetPoint("BOTTOMRIGHT", last, across and "BOTTOMLEFT" or "TOPRIGHT", 0, 0)
	end
	Between(topLeft, topRight, true, cut, far, 0, cut)
	Between(bottomLeft, bottomRight, true, cut, far, far, 1)
	Between(topLeft, bottomLeft, false, 0, cut, cut, far)
	Between(topRight, bottomRight, false, far, 1, cut, far)
	SizeBorder(border)
	return border
end

-- width, height: of the parent, nil if unknown
local function ShapeBorder(border, width, height)
	local shape = border.outline and border.path and width and width > 1 and height > 1
	for _, texture in ipairs(border.pieces) do texture:SetShown(border.path ~= nil and not shape) end
	if shape then
		local outer = border.outer
		local Outline, parts, inner = ns.Outline, border.outline, BORDER_SLICE * border.scale - outer
		local from, to = unpack(border.wide and WIDE_BAND or BAND)
		local metrics = {
			inner = inner, outer = outer, edge = outer - from * border.scale, slim = SLIM, from = from, to = to,
		}
		local profile, bottom, plain, cells = Outline.Layout(parts, width - 2 * parts.outset, height - 2 * parts.outset, metrics)
		-- The slim frames first: the frame around the text lies on top of their open ends.
		local pieces = {}
		for _, cell in ipairs(cells) do
			for _, piece in ipairs(Outline.Cell(cell, metrics)) do pieces[#pieces + 1] = piece end
		end
		for _, piece in ipairs(Outline.Pieces(profile, bottom, inner, outer, plain)) do pieces[#pieces + 1] = piece end
		for _, piece in ipairs(pieces) do piece.x, piece.y = piece.x + parts.outset, piece.y - parts.outset end
		border.shape = border.shape or {}
		Outline.Draw(border.shape, border.holder, border.holder:GetParent(), border.path, pieces)
	else
		for _, texture in ipairs(border.shape or {}) do texture:Hide() end
	end
end

local function PaintBorder(border, theme)
	border.path = Skin.Texture(theme, "frameBorder")
	border.rim = Skin.Style(theme).rim or 0
	border.wide = border.rim > 0
	for _, texture in ipairs(border.pieces) do texture:SetTexture(border.path) end
	SizeBorder(border)
end

local function PaintSliced(sliced, path)
	sliced.texture:SetShown(path ~= nil)
	if path then
		sliced.texture:SetTexture(path)
		Slice(sliced.texture, sliced.margin)
	end
end

function Aura.New(parent, style)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	frame:Hide()
	local base = { smoke = style.smoke, border = style.border, edge = style.edge, flanks = style.flanks }
	local self = setmetatable({ frame = frame, style = style, base = base, scale = 1, time = math.random() * 60, wait = math.random() * STEP }, Aura)

	self.smoke = ns.Smoke.New(frame, style.edge ~= nil)
	self.faint = (style.border or style.plate) and FAINT or 1
	if style.clear then self.smoke.outside = true end
	self.smoke:SetCalm((style.clear or 1) * self.faint)
	if style.plate then self.plate = CreateSliced(frame, PLATE_SCALE, PLATE_RIM, PLATE_SLICE, "BORDER") end
	if style.border then self.border = CreateBorder(frame, style.border) end

	if style.edge then self.edge = { back = {}, front = {} } end
	if style.flanks then
		-- In front of the hollow frame: the side pieces of the minimap, two in one picture.
		local holder = CreateFrame("Frame", nil, frame)
		holder:EnableMouse(false)
		holder:SetAllPoints(frame)
		holder:SetFrameLevel(frame:GetFrameLevel() + 1)
		self.flanks, self.flankHolder = {}, holder
		for side = style.noLeft and 2 or 1, style.noRight and 1 or 2 do
			local texture = holder:CreateTexture(nil, "OVERLAY")
			texture:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
			texture:SetSize(style.flanks, style.flanks)
			texture:SetPoint("CENTER", holder, side == 1 and "LEFT" or "RIGHT", (side == 1 and -1 or 1) * FLANK_OUT, 0)
			self.flanks[#self.flanks + 1] = texture
		end
	end

	frame:SetScript("OnSizeChanged", function() self:Fit() end)
	frame:SetScript("OnShow", function() self:Fit() end)
	if not style.keep and ns.Borders then ns.Borders:Watch(self) end
	return self
end

-- The edging of the main bar in small. It never changes, so it costs nothing.
function Aura:PlaceEdge(width, height)
	local wrap, scale = ns.BarWrap, self.style.edge
	local open = not self.ground
	local columns = wrap.Split(width, wrap.MARGIN_X, 1, 5, wrap.TEX_W, open, scale)
	local rows = wrap.Split(height, wrap.MARGIN_Y, 0.5, 1, wrap.TEX_H, open, scale)
	for layer, pool in pairs(self.edge) do
		wrap.PlacePieces(self.frame, pool, layer, self.edgePaths[layer], columns, rows, open)
		if self.light then wrap.Shade(pool, self.light) end -- some may be new
	end
end

function Aura:Fit()
	local width, height = self.frame:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) then
		if self.border then ShapeBorder(self.border) end
		return
	end
	if self.border then ShapeBorder(self.border, width, height) end
	self.fitted = width > 1 and height > 1
	if self.edge and self.fitted and self.edgePaths then self:PlaceEdge(width, height) end
	if self.fitted and self.smokePath then
		self.smoke:Place(width, height, self.style.smoke)
		self.smoke:Draw(self.time)
	else
		self.smoke:Hide()
	end
end

function Aura:Paint(theme, options)
	self.smokePath = options.smoke ~= false and Skin.Texture(theme, "barSmoke") or nil
	if self.smokePath then
		self.smoke:SetTexture(self.smokePath)
		self.smoke:SetStyle(Skin.Style(theme))
		self.smoke:SetGlow(Skin.Color(theme, "glow"))
		self.smoke.still = not options.motion
	end
	if self.edge then
		self.ground = options.ground
		self.edgePaths = { back = Skin.Texture(theme, "barBack"), front = Skin.Texture(theme, "barFront") }
	end
	if self.plate then PaintSliced(self.plate, options.plate and Skin.Texture(theme, "barPlate") or nil) end
	if self.border then PaintBorder(self.border, theme) end
	local flanks = options.flanks and Skin.Texture(theme, "minimapFlanks") or nil
	for _, texture in ipairs(self.flanks or {}) do
		texture:SetTexture(flanks)
		texture:SetShown(flanks ~= nil)
	end

	self.frame:SetScript("OnUpdate", options.motion and self.smokePath and function(_, elapsed)
		self.time, self.wait = self.time + elapsed, self.wait + elapsed
		if self.wait >= STEP and self.fitted then
			self.wait = self.wait % STEP -- so that the auras keep taking turns
			self.smoke:Draw(self.time)
		end
	end or nil)
	self:Fit()
end

-- After Paint: the pictures of a class that the game hides, see UnitThemes.lua
function Aura:Dress(class)
	local draw = ns.HiddenArt
	for _, texture in ipairs(self.border and self.border.pieces or {}) do draw(texture, class, "FrameBorder") end
	for _, texture in ipairs(self.flanks or {}) do draw(texture, class, "MinimapFlanks") end
	for _, piece in ipairs(self.smoke.pieces) do draw(piece.texture, class, "BarSmoke", "REPEAT", "CLAMP") end
end

function Aura.Overhang(border, scale)
	return RIM_INSIDE * border * (scale - 1)
end

function Aura:SetScale(scale)
	if scale == self.scale then return end
	self.scale = scale
	local base, style = self.base, self.style
	style.smoke = base.smoke * scale
	if base.edge then style.edge = base.edge * scale end
	if self.border then
		self.border.scale = base.border * scale
		SizeBorder(self.border)
	end
	for _, texture in ipairs(self.flanks or {}) do texture:SetSize(base.flanks * scale, base.flanks * scale) end
	self:Fit()
end

-- Without any color, for somebody who is dead or gone
function Aura:SetGray(gray)
	for _, texture in ipairs(self.border and self.border.pieces or {}) do texture:SetDesaturated(gray) end
	for _, texture in ipairs(self.flanks or {}) do texture:SetDesaturated(gray) end
	for _, piece in ipairs(self.smoke.pieces) do piece.texture:SetDesaturated(gray) end
end

function Aura:SetCalm(light, smoke)
	self.light = light
	for _, pool in pairs(self.edge or {}) do ns.BarWrap.Shade(pool, light) end
	self.smoke:SetCalm(smoke * self.faint)
end

-- Everything but a plate and what others have put into the frame
function Aura:SetBorderAlpha(alpha)
	if self.border then self.border.holder:SetAlpha(alpha) end
	if self.flankHolder then self.flankHolder:SetAlpha(alpha) end
	if self.edge then
		self.light = self.light or 1 -- from now on new pieces are shaded, too
		for _, pool in pairs(self.edge) do ns.BarWrap.Shade(pool, self.light) end
	end
	self.smoke:SetVeil(alpha)
end

function Aura:SetOutline(outline)
	self.border.outline = outline
	self:Fit()
end

-- Lifts only the hollow frame, so that it stays whole next to tabs and buttons.
function Aura:RaiseBorder(strata, level)
	self.border.holder:SetFrameStrata(strata)
	self.border.holder:SetFrameLevel(level)
end

function Aura:SetShown(shown)
	self.frame:SetShown(shown and true or false)
end