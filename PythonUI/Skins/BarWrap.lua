-- Art that wraps around the main action bar: a back layer behind the buttons, a front
-- layer over their outer rims, two end pieces and a slowly moving layer of smoke or light.
--
--   BarWrap.Layout(bar, container, button, scale)   geometry, out of combat only
--   BarWrap.Paint(theme, db)                        textures and options, safe in combat
--   BarWrap.SetShown(shown)                         safe in combat, the frames are our own
--   BarWrap.IsActive()                              true while the art replaces the plate
local _, ns = ...
local Skin = ns.Skin

local BarWrap = {}
ns.BarWrap = BarWrap

-- The texture shows a bar of 7 x 2 buttons (tools/art/pyart/wrap.py). The middle
-- 5 x 1 buttons repeat without a seam, so any bar length can be put together from it.
local PX = 2.2            -- texture pixels per unit
local PITCH = 47          -- button plus gap
local TEX_W, TEX_H = 1024, 512
local MARGIN_X = (TEX_W / PX - 7 * PITCH) / 2
local MARGIN_Y = (TEX_H / PX - 2 * PITCH) / 2
local CAP = 256 / PX
local CAP_EDGE = 236 / PX -- the bar's end inside the left end piece
local INTRUSION = 9 / PX  -- how far the front layer reaches into the bar
local BUTTON, OPENING = 45, 35.75

local DRIFT_SECONDS = 3.6
local DRIFT_X, DRIFT_Y = 7, 3
-- Strongest, weakest and resting opacity. Light is added on top of the art, so it stays low.
local OPACITY = { ADD = { 0.42, 0.12, 0.25 }, BLEND = { 0.75, 0.3, 0.55 } }

local wrap        -- { back, front, motion, pieces, caps, drift, fade }
local scale = 1
local painted, wanted, moving = false, false, false
local paint = {}

local function CreateLayer(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:EnableMouse(false)
	frame:Hide()
	return frame
end

local function CreateDrift(frame)
	local drift = frame:CreateAnimationGroup()
	drift:SetLooping("BOUNCE")
	local alpha = drift:CreateAnimation("Alpha")
	alpha:SetDuration(DRIFT_SECONDS)
	alpha:SetSmoothing("IN_OUT")
	local move = drift:CreateAnimation("Translation")
	move:SetOffset(DRIFT_X, DRIFT_Y)
	move:SetDuration(DRIFT_SECONDS)
	move:SetSmoothing("IN_OUT")
	return drift, alpha
end

-- Splits one axis into { offset, length, texture start, texture end }.
-- inner: buttons in a corner piece, period: buttons in the repeating middle.
local function Split(length, outset, margin, inner, period, textureSize)
	local total = length + 2 * outset
	local corner = math.min(inner * PITCH * scale, total / 2)
	local edge = (margin + corner / scale) * PX / textureSize
	local size = margin * scale + corner
	local parts = { { -outset - margin * scale, size, 0, edge } }
	local middle = total - 2 * corner
	if middle > 0.5 then
		local count = math.max(1, math.floor(middle / (period * PITCH * scale) + 0.5))
		local step = middle / count
		for i = 1, count do
			parts[#parts + 1] = { -outset + corner + (i - 1) * step, step, edge, 1 - edge }
		end
	end
	parts[#parts + 1] = { length + outset - corner, size, 1 - edge, 1 }
	return parts
end
BarWrap.Split = Split

local LAYERS = { back = "BORDER", front = "ARTWORK", motion = "ARTWORK" }

local function PlacePieces(layer, columns, rows)
	local frame, pool = wrap[layer], wrap.pieces[layer]
	local used = 0
	for _, row in ipairs(rows) do
		for _, column in ipairs(columns) do
			used = used + 1
			local texture = pool[used]
			if not texture then
				texture = frame:CreateTexture(nil, LAYERS[layer])
				pool[used] = texture
			end
			texture:ClearAllPoints()
			texture:SetPoint("TOPLEFT", frame, "TOPLEFT", column[1], -row[1])
			texture:SetSize(column[2], row[2])
			texture:SetTexCoord(column[3], column[4], row[3], row[4])
			texture:Show()
		end
	end
	for i = used + 1, #pool do pool[i]:Hide() end
end

local function PlaceCaps(width, height, outset)
	local size = CAP * scale
	for side, texture in ipairs(wrap.caps) do
		local x = side == 1 and -outset - CAP_EDGE * scale or width + outset - (CAP - CAP_EDGE) * scale
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", wrap.front, "TOPLEFT", x, (size - height) / 2)
		texture:SetSize(size, size)
		texture:SetTexCoord((side - 1) / 2, side / 2, 0, 1)
	end
	-- A standing bar has no room for them.
	wrap.capsFit = width >= height
end

local function PlaceArt()
	local width, height = wrap.back:GetSize()
	if Skin.IsSecret(width) or Skin.IsSecret(height) or not width or width <= 0 or height <= 0 then return end
	-- Larger art would reach over the icons, so it moves outward by the difference.
	local clearance = (BUTTON - math.min(BUTTON, OPENING * scale)) / 2
	local outset = math.max(0, INTRUSION * scale - clearance)
	local columns = Split(width, outset, MARGIN_X, 1, 5, TEX_W)
	local rows = Split(height, outset, MARGIN_Y, 0.5, 1, TEX_H)
	for layer in pairs(LAYERS) do PlacePieces(layer, columns, rows) end
	PlaceCaps(width, height, outset)
	BarWrap.Repaint()
end

local function Create(container)
	wrap = { pieces = { back = {}, front = {}, motion = {} }, caps = {} }
	for layer in pairs(LAYERS) do wrap[layer] = CreateLayer(container) end
	for side = 1, 2 do wrap.caps[side] = wrap.front:CreateTexture(nil, "OVERLAY") end
	wrap.drift, wrap.fade = CreateDrift(wrap.motion)
	wrap.back:SetScript("OnSizeChanged", PlaceArt)
end

local function UpdateShown()
	if not wrap then return end
	local shown = painted and wanted
	wrap.back:SetShown(shown)
	wrap.front:SetShown(shown)
	wrap.motion:SetShown(shown)
	local opacity = OPACITY[paint.blend] or OPACITY.ADD
	wrap.fade:SetFromAlpha(opacity[1])
	wrap.fade:SetToAlpha(opacity[2])
	wrap.motion:SetAlpha(moving and opacity[1] or opacity[3])
	if shown and moving then
		if not wrap.drift:IsPlaying() then wrap.drift:Play() end
	else
		wrap.drift:Stop()
	end
end

-- container is a plain frame that Edit Mode scales. The bar itself measures its children.
function BarWrap.Layout(bar, container, button, artScale)
	if not container then return end
	if not wrap then Create(container) end
	scale = artScale
	local level = button:GetFrameLevel()
	wrap.back:SetFrameLevel(container:GetFrameLevel())
	wrap.front:SetFrameLevel(level + 2)
	wrap.motion:SetFrameLevel(level + 3)
	for layer in pairs(LAYERS) do
		wrap[layer]:ClearAllPoints()
		wrap[layer]:SetAllPoints(bar)
	end
	PlaceArt()
end

-- Highest level in use, for controls that must stay on top.
function BarWrap.TopLevel()
	return wrap and wrap.motion:GetFrameLevel() or 0
end

function BarWrap.Repaint()
	if not wrap or not painted then return end
	for layer, pool in pairs(wrap.pieces) do
		for _, texture in ipairs(pool) do
			texture:SetTexture(paint[layer])
			if layer == "motion" then texture:SetBlendMode(paint.blend) end
		end
	end
	for _, texture in ipairs(wrap.caps) do
		texture:SetTexture(paint.caps)
		texture:SetShown(paint.showCaps and wrap.capsFit and true or false)
	end
end

function BarWrap.Paint(theme, db)
	paint.back, paint.front = Skin.Texture(theme, "barBack"), Skin.Texture(theme, "barFront")
	paint.motion, paint.caps = Skin.Texture(theme, "barMotion"), Skin.Texture(theme, "barCaps")
	paint.blend = theme and theme.motion or "ADD"
	paint.showCaps = db.endCaps
	moving = db.motion and true or false
	painted = db.wrap and paint.back and paint.front and paint.motion and paint.caps and true or false
	BarWrap.Repaint()
	UpdateShown()
end

function BarWrap.SetShown(shown)
	wanted = shown and true or false
	UpdateShown()
end

function BarWrap.IsActive()
	return wrap ~= nil and painted
end
