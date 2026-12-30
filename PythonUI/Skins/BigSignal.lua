-- The icon of an ability near the middle of the screen, for about a second, when its long cooldown is over.
-- Part of the component "combat" (Combat.lua), which knows when. How strong it shows may be secret: 0 for a short
-- cooldown, 1 for a long one, from the game straight into the frame. So the icons are a few on one place, and one
-- that nobody sees never covers another.
--
--   ns.BigSignal:Layout(db, on, theme)    out of combat; makes the frames
--   ns.BigSignal:Show(picture, strength)
local _, ns = ...
local Skin = ns.Skin

local Big = { icons = {}, nextOne = 1 }
ns.BigSignal = Big

local MOST = 6
local HEIGHT = 130                     -- above the middle of the screen
local COME, STAY, GO = 0.2, 0.4, 0.45
local BORDER, GLOW = 128 / 104, 1.5    -- compared with the icon

local mover = Skin.NewMover({ key = "bigPosition", title = "Icon of a long cooldown", width = 190, height = 74, x = 0.5, y = 0.62,
	arrange = function(anchor)
		local root = Big.root
		if not root then return false end
		root:ClearAllPoints()
		if anchor then
			root:SetPoint("CENTER", anchor, "CENTER", 0, 0)
		else
			root:SetPoint("CENTER", UIParent, "CENTER", 0, HEIGHT)
		end
		return false
	end })
Big.mover = mover

local function Fade(group, order, from, to, seconds)
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetOrder(order)
	alpha:SetFromAlpha(from)
	alpha:SetToAlpha(to)
	alpha:SetDuration(seconds)
	alpha:SetSmoothing("IN_OUT")
end

local function Create(root)
	local holder = CreateFrame("Frame", nil, root) -- carries the strength
	holder:SetAllPoints(root)
	holder:EnableMouse(false)
	local inner = CreateFrame("Frame", nil, holder) -- carries the animation
	inner:SetAllPoints(holder)
	inner:EnableMouse(false)
	inner:SetAlpha(0)
	local item = { holder = holder, group = inner:CreateAnimationGroup() }
	item.glow = inner:CreateTexture(nil, "BACKGROUND")
	item.glow:SetBlendMode("ADD")
	item.icon = inner:CreateTexture(nil, "ARTWORK")
	item.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	item.border = inner:CreateTexture(nil, "OVERLAY")
	for _, texture in ipairs({ item.glow, item.icon, item.border }) do texture:SetPoint("CENTER", inner, "CENTER", 0, 0) end
	Fade(item.group, 1, 0, 1, COME)
	Fade(item.group, 2, 1, 1, STAY)
	Fade(item.group, 3, 1, 0, GO)
	return item
end

function Big:Layout(db, on, theme)
	self.on = on
	if on and not self.root then
		self.root = CreateFrame("Frame", nil, UIParent)
		self.root:EnableMouse(false)
		for i = 1, MOST do self.icons[i] = Create(self.root) end
	end
	mover:Update(db, on)
	if not self.root then return end
	self.root:SetShown(on)
	if not on then return end
	local size = Skin.Clamp(db.bigSize, 32, 96, 56)
	self.root:SetSize(size, size)
	for _, item in ipairs(self.icons) do
		item.icon:SetSize(size, size)
		item.border:SetSize(size * BORDER, size * BORDER)
		item.glow:SetSize(size * GLOW, size * GLOW)
		item.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
		item.glow:SetTexture(Skin.Texture(theme, "buttonGlow"))
		item.glow:SetAlpha(Skin.Light(0.55))
	end
end

function Big:Show(picture, strength)
	if not self.on or not picture then return end
	local item = self.icons[self.nextOne]
	self.nextOne = self.nextOne % MOST + 1
	item.icon:SetTexture(picture)
	item.holder:SetAlpha(strength)
	item.group:Stop()
	item.group:Play()
end
