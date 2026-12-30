-- A message in the art of the theme at the top of the screen. It fades in, stays a while, and goes away with a click.
--
--   ns.Notice:Show(title, text, icons, more)   icons: up to six pictures, may be empty
--       more, may be left out: { top = distance from the top of the screen, scale =, hold = seconds }
--       returns a ticket
--   ns.Notice:Hide(ticket)   without a ticket: whatever is there
--   ns.Notice:SetScale(scale)
local _, ns = ...
local Skin = ns.Skin

local Notice = { scale = 1 }
ns.Notice = Notice

local WIDTH, TOP, HOLD = 380, 150, 14
local ICON, GAP, MOST = 30, 8, 6
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.94 }

local function Fade(root, from, to, seconds)
	local group = root:CreateAnimationGroup()
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetFromAlpha(from)
	alpha:SetToAlpha(to)
	alpha:SetDuration(seconds)
	group:SetToFinalAlpha(true)
	return group
end

function Notice:Create()
	local root = CreateFrame("Button", nil, UIParent)
	self.root = root
	root:Hide()
	root:SetFrameStrata("HIGH")
	root:SetScript("OnClick", function() self:Hide() end)
	self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 70, crest = 50, keep = true })
	self.plaque.frame:SetAllPoints(root)
	self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
	local front = CreateFrame("Frame", nil, root)
	front:SetAllPoints(root)
	front:SetFrameLevel(root:GetFrameLevel() + 4)
	front:EnableMouse(false)
	self.title = front:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	self.title:SetPoint("TOP", front, "TOP", 0, -20)
	self.text = front:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	self.text:SetWidth(WIDTH - 40)
	self.icons = {}
	for i = 1, MOST do
		local icon, border = front:CreateTexture(nil, "ARTWORK"), front:CreateTexture(nil, "OVERLAY")
		icon:SetSize(ICON, ICON)
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		border:SetSize(ICON * 128 / 104, ICON * 128 / 104)
		border:SetPoint("CENTER", icon, "CENTER", 0, 0)
		self.icons[i] = { icon = icon, border = border }
	end
	self.come, self.go = Fade(root, 0, 1, 0.5), Fade(root, 1, 0, 1)
	self.go:SetScript("OnFinished", function() root:Hide() end)
end

function Notice:SetScale(scale)
	self.scale = Skin.Clamp(scale, 0.75, 1.5, 1)
	if self.root then self.root:SetScale(self.scale) end
end

function Notice:Hide(ticket)
	if ticket and ticket ~= self.ticket then return end
	self.ticket = nil
	if not self.root then return end
	self.come:Stop()
	self.go:Stop()
	self.root:Hide()
end

function Notice:Show(title, text, icons, more)
	if not self.root then self:Create() end
	local root, theme = self.root, ns.Themes:GetActive()
	local scale = more and more.scale or self.scale
	root:SetScale(scale)
	root:ClearAllPoints()
	root:SetPoint("TOP", UIParent, "TOP", 0, -(more and more.top and more.top / scale or TOP))
	self.title:SetText(title)
	self.title:SetTextColor(Skin.Color(theme, "glow"))
	self.text:SetText(text)
	local count = math.min(MOST, #(icons or {}))
	for i, part in ipairs(self.icons) do
		local shown = i <= count
		part.icon:SetShown(shown)
		part.border:SetShown(shown and Skin.Texture(theme, "buttonBorder") ~= nil)
		if shown then
			part.icon:ClearAllPoints()
			part.icon:SetPoint("TOP", root, "TOP", (i - (count + 1) / 2) * (ICON + GAP), -44)
			part.icon:SetTexture(icons[i])
			part.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
		end
	end
	local top = 46 + (count > 0 and ICON + 8 or 0)
	self.text:ClearAllPoints()
	self.text:SetPoint("TOP", root, "TOP", 0, -top)
	root:SetSize(WIDTH, top + math.ceil(self.text:GetStringHeight()) + 18)
	self.plaque:Paint(theme, OPTIONS, 1)
	self.plaque:SetShown(true)
	self.go:Stop()
	root:Show()
	self.come:Play()
	local mine = {}
	self.ticket = mine
	C_Timer.After(more and more.hold or HOLD, function()
		if self.ticket == mine then self.go:Play() end
	end)
	return mine
end
