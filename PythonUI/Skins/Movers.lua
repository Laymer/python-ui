-- Moves windows that the game places itself. They hang on a frame of ours once the player has dragged them, so no
-- frame of the game has to become movable, and the game never saves a place that is not its own.
--
--   local mover = Skin.NewMover({ key = "position", title = "Loot window", width = 220, height = 290, x = 0.2, y = 0.5,
--       arrange = function(anchor, way) ... end })
--       key: where the place is saved, as parts of the screen. x, y: where the example shows first
--       arrange: hangs the windows on the anchor, nil: back to the place of the game. way: 1 a stack grows up,
--           -1 down. Returns true if there was a window
--   mover:Update(db, enabled)      out of combat; makes the anchor
--   mover:Arrange()                after the game has placed its windows
--   mover:Start(x, y), Finish()    a drag. x, y: middle of the anchor, nil: where it is
--   mover:Handle(parent, level)    a frame that can be dragged; the caller sets OnDragStart
--   mover:ShowExample(), Reset()   for the settings, see Actions()
local _, ns = ...
local Skin = ns.Skin

local Mover = {}
Mover.__index = Mover

function Skin.NewMover(options)
	return setmetatable(options, Mover)
end

local function Part(value)
	return type(value) == "number" and value >= 0 and value <= 1
end

function Mover:Placed()
	local place = self.enabled and self.db[self.key]
	return type(place) == "table" and Part(place.x) and Part(place.y) and place or nil
end

function Mover:Put(x, y)
	self.anchor:ClearAllPoints()
	self.anchor:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
end

function Mover:Arrange()
	local place = self:Placed()
	if not (self.anchor and (place or self.dragged or self.hung)) then return end
	if place and not self.dragged then
		-- A stack grows towards the middle of the screen.
		self.way = place.y > 0.5 and -1 or 1
		self:Put(place.x * UIParent:GetWidth(), place.y * UIParent:GetHeight())
	end
	self.hung = place ~= nil or self.dragged or false
	if self.arrange(self.hung and self.anchor or nil, self.way or 1) and self.example then self.example:Hide() end
end

function Mover:Start(x, y)
	if self.dragged or not (self.anchor and self.enabled and self.db.movable) then return end
	if x then self:Put(x, y) end
	self.dragged = true
	self:Arrange()
	self.anchor:StartMoving()
end

function Mover:Finish()
	if not self.dragged then return end
	self.dragged = false
	self.anchor:StopMovingOrSizing()
	local x, y = self.anchor:GetCenter()
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	if x and width > 0 and height > 0 then
		self.db[self.key] = { x = Skin.Clamp(x / width, 0, 1), y = Skin.Clamp(y / height, 0, 1) }
	end
	self:Arrange()
end

-- The way of the stack while nothing has been moved: up, as the game does it
function Mover:Way()
	return self:Placed() and self.way or 1
end

function Mover:Handle(parent, level)
	local handle = CreateFrame("Frame", nil, parent)
	handle:SetAllPoints(parent)
	handle:SetFrameLevel(level)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStop", function() self:Finish() end)
	handle:SetScript("OnHide", function() self:Finish() end) -- the window closes while it is dragged
	return handle
end

function Mover:Update(db, enabled)
	self.db, self.enabled = db, enabled
	if enabled and not self.anchor then
		self.anchor = CreateFrame("Frame", nil, UIParent)
		self.anchor:SetSize(self.width, self.height)
		self.anchor:SetMovable(true)
		self.anchor:SetClampedToScreen(true)
		self.anchor:EnableMouse(false)
	end
	if self.example and not enabled then self.example:Hide() end
	self:Arrange()
end

-- A window to drag while there is no real one
function Mover:ShowExample()
	if not (self.enabled and self.anchor) then return end
	local example = self.example
	if not example then
		example = CreateFrame("Frame", nil, self.anchor)
		self.example = example
		example:SetAllPoints(self.anchor)
		example:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings
		example.ground = example:CreateTexture(nil, "BACKGROUND")
		example.ground:SetAllPoints(example)
		example.ground:SetColorTexture(0.04, 0.04, 0.05, 0.92)
		example.text = example:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		example.text:SetPoint("TOP", example, "TOP", 0, -8)
		example.text:SetText(ns.Say(self.title) .. "\n" .. ns.Say("Drag me to a new place"))
		example.handle = self:Handle(example, example:GetFrameLevel())
		example.handle:EnableMouse(true)
		example.handle:SetScript("OnDragStart", function() self:Start() end)
		example.done = CreateFrame("Button", nil, example, "UIPanelButtonTemplate")
		example.done:SetFrameLevel(example:GetFrameLevel() + 3)
		example.done:SetSize(90, 20)
		example.done:SetPoint("BOTTOM", example, "BOTTOM", 0, 6)
		example.done:SetText(ns.Say("Done"))
		example.done:SetScript("OnClick", function() example:Hide() end)
	end
	if self.paint then self.paint(example) end
	if not self:Placed() then self:Put(UIParent:GetWidth() * self.x, UIParent:GetHeight() * self.y) end
	example:Show()
end

function Mover:Reset()
	self.db[self.key] = nil
	if self.example then self.example:Hide() end
	self:Arrange()
end

-- The two buttons in the settings
function Mover:Actions(list)
	list[#list + 1] = { title = ns.Say(self.title), label = ns.Say("Move"), run = function() self:ShowExample() end }
	list[#list + 1] = { title = ns.Say(self.title), label = ns.L.reset, run = function() if self.db then self:Reset() end end }
end
