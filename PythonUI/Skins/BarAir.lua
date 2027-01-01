-- The air around the action bars: smoke or fog drifts slowly behind them, with snow, rain, embers or dust in it. The same
-- colors and weather as on the way home (Homeward.lua); the pictures come from tools/art/forged/air.py. All of it lies behind the art of the bars, fades out toward its
-- edge and never reaches a window. In a fight it gets fainter together with the rest of the art.
--
--   local air = ns.BarAir.New(frame)        frame: one of our own, its size is the outline of the bars
--   air:Paint(theme, on, rich)              on: shown at all, rich: with all layers
--   air:Place(width, height, scale)
--   air:SetCalm(part), air:SetVeil(alpha)   as in Smoke.lua
--   air:Draw(time)                          seconds
local _, ns = ...
local Skin = ns.Skin

local Air = {}
Air.__index = Air
ns.BarAir = Air

local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Shared\\"
local SIDE, ABOVE, BELOW = 92, 66, 30        -- so far it reaches around the bars
-- tile: size of the picture in units, x: how far it drifts in a second, sway: up and down. Two layers cross each other slowly.
local SMOKE = {
	{ tile = 340, x = 3.2, sway = 5, turn = 0, alpha = 0.5 },
	{ tile = 250, x = -2.3, sway = 7, turn = 2, alpha = 0.34 },
}
-- fall: units in a second, below 0 it rises. tile: smaller is farther away.
local WEATHER = {
	Snow = { fall = 9, x = 2, tile = 190, alpha = 0.75 },
	Rain = { fall = 78, x = 0, tile = 230, alpha = 0.3 },
	Embers = { fall = -11, x = 2, tile = 210, alpha = 0.7 },
	Dust = { fall = -2.4, x = 1.5, tile = 210, alpha = 0.55 },
}
local SLOW, FAST, LOOK = 40, 50, 3           -- pictures in a second for less detail and for all of it again; looks every so many seconds
local TAU = 2 * math.pi
local sin = math.sin

function Air.New(frame)
	local air = setmetatable({ frame = frame, calm = 1, veil = 1, shown = false }, Air)
	air.mask = frame:CreateMaskTexture()
	air.mask:SetTexture(MEDIA .. "AirMask.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	local function Layer(sub)
		local texture = frame:CreateTexture(nil, "BACKGROUND", nil, sub)
		texture:AddMaskTexture(air.mask)
		texture:Hide()
		return texture
	end
	air.smoke = { Layer(-8), Layer(-7) }
	air.weather = Layer(-6)
	air.weather:SetBlendMode("ADD")
	return air
end

-- How fast the game runs now, nil if it does not tell
local function Frames()
	local frames = Skin.Read(GetFramerate)
	return type(frames) == "number" and frames > 0 and frames or nil
end

function Air:Show()
	local on = self.shown and self.width ~= nil
	self.smoke[1]:SetShown(on)
	self.smoke[2]:SetShown(on and not self.lean)
	self.weather:SetShown(on and not self.lean)
end

function Air:Paint(theme, on, rich)
	local home = ns.Homeward
	local look = on and home and home.LookOf(theme, select(2, ns.Themes:GetActive())) or nil
	self.shown, self.rich, self.look = look ~= nil, rich, look
	self.lean = not rich
	if look then
		for i, texture in ipairs(self.smoke) do
			local color = look[i + 1]
			texture:SetTexture(MEDIA .. (look.air == "Fog" and "DriftFog.tga" or "DriftSmoke.tga"), "REPEAT", "REPEAT")
			texture:SetVertexColor(color[1], color[2], color[3])
		end
		self.kind = WEATHER[look.weather]
		self.weather:SetTexture(MEDIA .. home.WEATHER[look.weather].file, "REPEAT", "REPEAT")
		self.weather:SetVertexColor(look.color[1], look.color[2], look.color[3])
	end
	self:SetCalm(self.calm)
	self:Show()
end

function Air:Place(width, height, scale)
	local side, above, below = SIDE * scale, ABOVE * scale, BELOW * scale
	self.width, self.height, self.scale = width + 2 * side, height + above + below, scale
	for _, region in ipairs({ self.mask, self.smoke[1], self.smoke[2], self.weather }) do
		region:ClearAllPoints()
		region:SetPoint("TOPLEFT", self.frame, "TOPLEFT", -side, above)
		region:SetSize(self.width, self.height)
	end
	self:Show()
end

function Air:SetCalm(part)
	self.calm = part
	local light = part * self.veil * math.min(1, ns.brightness or 1)
	for i, texture in ipairs(self.smoke) do texture:SetAlpha(SMOKE[i].alpha * light) end
	if self.kind then self.weather:SetAlpha(self.kind.alpha * light) end
end

function Air:SetVeil(alpha)
	self.veil = alpha
	self:SetCalm(self.calm)
end

-- A slow computer gets one layer of smoke and nothing else, until the game runs well again.
function Air:Look(time)
	if not self.rich or self.looked and time - self.looked < LOOK and time >= self.looked then return end
	self.looked = time
	local frames = Frames()
	if not frames then return end
	local lean = frames < (self.lean and FAST or SLOW)
	if lean ~= self.lean then
		self.lean = lean
		self:Show()
	end
end

local function Move(texture, tile, x, y, width, height)
	x, y = x % 1, y % 1
	texture:SetTexCoord(x, x + width / tile, y, y + height / tile)
end

function Air:Draw(time)
	if not self.shown or not self.width or self.calm * self.veil <= 0 then return end
	self:Look(time)
	for i = 1, self.lean and 1 or 2 do
		local own = SMOKE[i]
		local tile = own.tile * self.scale
		Move(self.smoke[i], tile, own.turn * 0.3 + time * own.x / own.tile, own.turn * 0.2 + own.sway / own.tile * sin(TAU * time / 19 + own.turn), self.width, self.height)
	end
	if self.lean then return end
	local kind = self.kind
	Move(self.weather, kind.tile * self.scale, kind.x / kind.tile * 6 * sin(TAU * time / 13), -time * kind.fall / kind.tile, self.width, self.height)
end
