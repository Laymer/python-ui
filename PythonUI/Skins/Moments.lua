-- Component "moments": a banner in the art of the player for a few seconds after something big: a new level, an epic
-- item, a boss, a battleground won or a new PvP rank. It has no sound, never comes in a fight, and several wait for
-- each other.
--
--   ns.Moments:Add(kind, title, text, icon, color)   kind: "level", "item", "boss" or "battle", also the option for it
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Moments = {
	id = "moments", title = "Big Moments",
	defaults = { enabled = true, scale = 1, level = true, item = true, boss = true, battle = true, movable = true, emblem = true, smoke = true, motion = true },
	options = {
		{ key = "level", label = "New level", type = "toggle" },
		{ key = "item", label = "Epic item", type = "toggle", tooltip = "Epic or better, the first time you get it. Materials do not count." },
		{ key = "boss", label = "Boss defeated", type = "toggle", tooltip = "In dungeons and raids." },
		{ key = "battle", label = "PvP victory and new rank", type = "toggle" },
		{ key = "movable", label = "Banner can be moved", type = "toggle" },
		{ key = "emblem", label = "Emblems at both sides", type = "toggle" },
		{ key = "smoke", label = "Smoke around the banner", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
	},
	queue = {},
}
ns.Moments = Moments

local WIDTH, HEIGHT = 340, 78
local TOP = 0.7                      -- middle of the banner, as a part of the height of the screen
local COME, STAY, GO = 0.6, 3.4, 0.9
local PAUSE, OLD, MOST = 0.5, 300, 6 -- seconds between two; nobody wants to hear of it after five minutes
local ICON, SIDE = 38, 68
local EPIC = 4
local PLAIN = { [0] = true, [5] = true, [7] = true } -- classes of items: consumable, reagent, material
local TRIES, AGAIN = 5, 1

local db, theme
local enabled, scale = false, 1
local showing = false
local seen = {}                      -- items of this session

local mover = Skin.NewMover({ key = "position", title = "Big Moments", width = WIDTH, height = HEIGHT, x = 0.5, y = TOP,
	arrange = function(anchor)
		local root = Moments.root
		if not root then return false end
		root:ClearAllPoints()
		if anchor then
			root:SetPoint("CENTER", anchor, "CENTER", 0, 0)
		else
			root:SetPoint("CENTER", UIParent, "BOTTOM", 0, UIParent:GetHeight() * TOP / scale)
		end
		return false
	end })

---------------------------------------------------------------------------
-- The banner
---------------------------------------------------------------------------

local function step(group, order, from, to, seconds)
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetOrder(order)
	alpha:SetFromAlpha(from)
	alpha:SetToAlpha(to)
	alpha:SetDuration(seconds)
end

function Moments:Create()
	local root = CreateFrame("Frame", nil, UIParent)
	self.root = root
	root:Hide()
	root:SetSize(WIDTH, HEIGHT)
	root:SetFrameStrata("HIGH")
	root:EnableMouse(false)
	self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.4, wrap = 0.2, flanks = 46, sigil = 64, crest = 54, keep = true })
	self.plaque.frame:SetAllPoints(root)
	self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
	local front = CreateFrame("Frame", nil, root)
	front:SetAllPoints(root)
	front:SetFrameLevel(root:GetFrameLevel() + 4)
	front:EnableMouse(false)
	self.heading = front:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	self.heading:SetPoint("TOP", front, "TOP", 0, -23)
	self.text = front:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	self.text:SetPoint("TOP", front, "TOP", 0, -46)
	for _, line in ipairs({ self.heading, self.text }) do
		line:SetWidth(WIDTH - 2 * SIDE)
		line:SetWordWrap(false)
		line:SetJustifyH("CENTER")
	end
	self.icon = front:CreateTexture(nil, "ARTWORK")
	self.icon:SetSize(ICON, ICON)
	self.icon:SetPoint("LEFT", front, "LEFT", 18, -2)
	self.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	self.border = front:CreateTexture(nil, "OVERLAY")
	self.border:SetSize(ICON * 128 / 104, ICON * 128 / 104)
	self.border:SetPoint("CENTER", self.icon, "CENTER", 0, 0)
	self.fade = root:CreateAnimationGroup()
	step(self.fade, 1, 0, 1, COME)
	step(self.fade, 2, 1, 1, STAY)
	step(self.fade, 3, 1, 0, GO)
	self.fade:SetToFinalAlpha(true)
	self.fade:SetScript("OnFinished", function() self:Over() end)
end

function Moments:Paint()
	if not self.root then return end
	self.root:SetScale(scale)
	self.plaque:Paint(theme, { design = "ornate", ornaments = true, sigil = true, crest = true, emblem = db.emblem, smoke = db.smoke, motion = db.motion, dark = 0.92 }, 1)
	self.plaque:SetShown(true)
	self.border:SetTexture(Skin.Texture(theme, "buttonBorder"))
end

function Moments:Over()
	self.root:Hide()
	C_Timer.After(PAUSE, function()
		showing = false
		ns:Try("moments", Moments.Next, Moments)
	end)
end

local function fighting()
	if InCombatLockdown() then return true end
	local ok, value = pcall(UnitAffectingCombat, "player")
	return ok and ns:Readable(value) and value and true or false
end

function Moments:Next()
	if showing or not enabled or #self.queue == 0 or fighting() then return end
	local moment
	repeat moment = table.remove(self.queue, 1) until not moment or GetTime() - moment.at < OLD
	if not moment then return end
	showing = true
	if not self.root then self:Create() end
	self:Paint()
	mover:Arrange()
	if not mover:Placed() then mover.arrange() end
	self.heading:SetText(moment.title)
	self.heading:SetTextColor(Skin.Color(theme, "glow"))
	self.text:SetText(moment.text)
	self.text:SetTextColor(unpack(moment.color or { 1, 1, 1 }))
	self.icon:SetShown(moment.icon ~= nil)
	self.border:SetShown(moment.icon ~= nil and Skin.Texture(theme, "buttonBorder") ~= nil)
	if moment.icon then self.icon:SetTexture(moment.icon) end
	self.root:SetAlpha(0)
	self.root:Show()
	self.fade:Stop()
	self.fade:Play()
end

function Moments:Add(kind, title, text, icon, color)
	if not enabled or not db[kind] then return end
	local queue = self.queue
	for i = #queue, 1, -1 do -- two levels in one fight: only the last one counts
		if kind == "level" and queue[i].kind == kind then table.remove(queue, i) end
	end
	if #queue >= MOST then table.remove(queue, 1) end
	queue[#queue + 1] = { kind = kind, title = title, text = text, icon = icon, color = color, at = GetTime() }
	self:Next()
end

---------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------

function Moments:Level(level)
	if not ns:Readable(level) or type(level) ~= "number" then return end
	local grown = ns:Growing() and ns.Themes.STEPS[level]
	self:Add("level", L.momentLevel:format(level), grown and L.momentGrown[level] or L.momentLevelText)
end

-- link: from the player's own loot message
function Moments:Item(link, try)
	local id = tonumber(link:match("item:(%d+)"))
	if not id or seen[id] or not (C_Item and C_Item.GetItemInfo) then return end
	local name, _, quality, _, _, _, _, _, _, icon, _, class = C_Item.GetItemInfo(link)
	if not name then -- the game asks the server first
		if try < TRIES then C_Timer.After(AGAIN, function() ns:Try("moments", Moments.Item, Moments, link, try + 1) end) end
		return
	end
	for _, value in ipairs({ name, quality, class, icon }) do if not ns:Readable(value) then return end end
	if type(quality) ~= "number" or quality < EPIC or PLAIN[class] then return end
	seen[id] = true
	local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	self:Add("item", quality > EPIC and L.momentLegend or L.momentEpic, name, icon, color and { color.r, color.g, color.b } or nil)
end

local patterns
function Moments:Loot(text)
	if not ns:Readable(text) or type(text) ~= "string" or not db.item then return end
	if not patterns then
		patterns = {}
		for _, name in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF" }) do
			patterns[#patterns + 1] = ns.LootPattern(_G[name])
		end
	end
	for _, pattern in ipairs(patterns) do
		local item = text:match(pattern)
		local link = item and item:match("|H(item:[^|]+)|h")
		if link then return self:Item(link, 1) end
	end
end

function Moments:Boss(name, success)
	if not (ns:Readable(success) and (success == 1 or success == true)) then return end
	if not ns:Readable(name) or type(name) ~= "string" then return end
	self:Add("boss", L.momentBoss, name)
end

local handlers = {
	PLAYER_LEVEL_UP = function(self, level) self:Level(level) end,
	CHAT_MSG_LOOT = function(self, text) self:Loot(text) end,
	ENCOUNTER_END = function(self, _, name, _, _, success) self:Boss(name, success) end,
	PLAYER_REGEN_ENABLED = function(self) if #self.queue > 0 then C_Timer.After(PAUSE, function() ns:Try("moments", Moments.Next, Moments) end) end end,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...) ns:Try("moments", handlers[event], Moments, ...) end)

local EXAMPLES = {
	function() return "level", L.momentLevel:format(40), L.momentLevelText end,
	function() return "item", L.momentEpic, L.momentExampleItem, "Interface\\Icons\\INV_Sword_39", { 0.64, 0.21, 0.93 } end,
	function() return "boss", L.momentBoss, L.momentExampleBoss end,
	function() return "battle", L.momentWon, "Arathi Basin" end,
}
function Moments:Example()
	if not enabled then return ns:Report(L.momentsOff) end
	self.example = (self.example or 0) % #EXAMPLES + 1
	self.queue = {}
	if showing and self.root then
		self.fade:Stop()
		self.root:Hide()
		showing = false
	end
	local kind, title, text, icon, color = EXAMPLES[self.example]()
	self.queue[1] = { kind = kind, title = title, text = text, icon = icon, color = color, at = GetTime() }
	self:Next()
end
Moments.actions = { { title = Moments.title, label = L.battlePreview, run = function() Moments:Example() end } }
mover:Actions(Moments.actions)

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function Moments:OnInitialize(saved) db = saved end

function Moments:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1)
	self:Paint()
end

function Moments:SetEnabled(on)
	enabled = on and true or false
	for event in pairs(handlers) do
		if enabled then pcall(events.RegisterEvent, events, event) else events:UnregisterEvent(event) end
	end
	if not enabled then
		self.queue, showing = {}, false
		if self.root then
			self.fade:Stop()
			self.root:Hide()
		end
	end
	ns:RunOutOfCombat("moments.mover", function() mover:Update(db, enabled) end)
end

function Moments:ApplyTheme(now)
	theme = now
	self:Paint()
	ns:RunOutOfCombat("moments.mover", function() mover:Update(db, enabled) end)
end

ns.Components:Register(Moments)

