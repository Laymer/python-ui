-- Component "moments": a banner in the art of the player for a few seconds after something big: a new level, an epic
-- item, a boss, a battleground won or a new PvP rank. It has no sound, never comes in a fight, and several wait for
-- each other. A quest that is ready to turn in and a new zone have a slim plate instead, for smaller news.
--
--   ns.Moments:Add(kind, title, text, icon, color, still)   kind: "level", "item", "boss", "battle", "quest" or "zone", also
--       the option for it. still: a function, false: it is no news any more by the time it could be shown
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Moments = {
	id = "moments", title = "Big Moments",
	defaults = { enabled = true, scale = 1, level = true, item = true, boss = true, battle = true, quest = true, zone = true, movable = true, emblem = true, smoke = true, motion = true },
	options = {
		{ key = "level", label = "New level", type = "toggle" },
		{ key = "item", label = "Epic item", type = "toggle", tooltip = "Epic or better, the first time you get it. Materials do not count." },
		{ key = "boss", label = "Boss defeated", type = "toggle", tooltip = "In dungeons and raids." },
		{ key = "battle", label = "PvP victory and new rank", type = "toggle" },
		{ key = "quest", label = "Quest is ready to turn in", type = "toggle", tooltip = "A slim plate with the name of the quest and the way to go." },
		{ key = "zone", label = "New zone with its levels", type = "toggle", tooltip = "A slim plate instead of the name that the game writes. Its color tells how dangerous the zone is for you." },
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
local SLIM = { quest = true, zone = true }
local SLIM_WIDE, SLIM_MOST, SLIM_HIGH, SLIM_ROOM = 300, 460, 37.5, 104 -- the slim plate: it grows with a long name
local SLIM_CREST, SLIM_UP, SLIM_BELOW = 42, 6, 5 -- its emblem and the line below it
local AGAIN_ZONE, FRESH = 180, 25    -- seconds: until the same zone counts again, and until a new one is an old one
local LATER = 0.6                    -- the log may change many times at once
local EPIC = 4
local PLAIN = { [0] = true, [5] = true, [7] = true } -- classes of items: consumable, reagent, material
local TRIES, AGAIN = 5, 1

local db, theme
local enabled, scale = false, 1
local showing, turn = false, 0       -- turn: counts the banners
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
	-- The slim plate for quests and zones
	local slim = CreateFrame("Frame", nil, root)
	self.slim = slim
	slim:Hide()
	slim:SetPoint("CENTER", root, "CENTER", 0, 0)
	slim:EnableMouse(false)
	slim.aura = ns.Aura.New(slim, { smoke = 0.42, keep = true })
	slim.aura.frame:SetFrameLevel(slim:GetFrameLevel())
	slim.aura.frame:SetPoint("TOPLEFT", slim, "TOPLEFT", 22, -7)
	slim.aura.frame:SetPoint("BOTTOMRIGHT", slim, "BOTTOMRIGHT", -22, 7)
	local plate = CreateFrame("Frame", nil, slim)
	plate:SetAllPoints(slim)
	plate:SetFrameLevel(slim:GetFrameLevel() + 3)
	plate:EnableMouse(false)
	slim.strip = Skin.NewStrip(plate)
	slim.crest = plate:CreateTexture(nil, "OVERLAY")
	slim.crest:SetSize(SLIM_CREST, SLIM_CREST)
	slim.crest:SetPoint("CENTER", plate, "TOP", 0, SLIM_UP)
	slim.heading = plate:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	slim.heading:SetPoint("CENTER", plate, "CENTER", 0, -1)
	slim.heading:SetWordWrap(false)
	slim.check = plate:CreateTexture(nil, "OVERLAY")
	slim.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
	slim.check:SetVertexColor(0.45, 1, 0.45)
	slim.check:SetDesaturated(true)
	slim.check:SetSize(20, 20)
	slim.check:SetPoint("RIGHT", slim.heading, "LEFT", -3, 0)
	slim.text = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	slim.text:SetPoint("TOP", plate, "BOTTOM", 0, -SLIM_BELOW)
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
	local slim = self.slim
	slim.strip:Paint(theme)
	slim.crest:SetTexture(Skin.Texture(theme, "windowCrest"))
	slim.crest:SetShown(Skin.Texture(theme, "windowCrest") ~= nil)
	slim.aura:Paint(theme, { motion = db.motion, smoke = db.smoke })
	slim.aura:SetShown(theme ~= ns.Neutral)
end

-- One of the two looks. The other one is hidden as a whole.
function Moments:Look(small)
	self.plaque:SetShown(not small)
	self.heading:SetShown(not small)
	self.text:SetShown(not small)
	self.slim:SetShown(small)
end

function Moments:Over()
	self.root:Hide()
	local mine = turn
	C_Timer.After(PAUSE, function()
		if mine ~= turn then return end -- an example has begun in the meantime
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
	repeat
		moment = table.remove(self.queue, 1)
	until not moment or GetTime() - moment.at < (moment.kind == "zone" and FRESH or OLD) and (not moment.still or moment.still())
	if not moment then return end
	showing, turn = true, turn + 1
	if not self.root then self:Create() end
	self:Paint()
	mover:Arrange()
	if not mover:Placed() then mover.arrange() end
	local small = SLIM[moment.kind] or false
	self:Look(small)
	if small then
		local slim = self.slim
		slim.heading:SetWidth(0)
		slim.heading:SetText(moment.title)
		slim.heading:SetTextColor(unpack(moment.color or { 1, 0.82, 0.24 }))
		slim.text:SetText(type(moment.text) == "function" and moment.text() or moment.text)
		slim.check:SetShown(moment.kind == "quest")
		local long = slim.heading:GetStringWidth()
		long = ns:Readable(long) and type(long) == "number" and long or 0
		local width = Skin.Clamp(long + SLIM_ROOM, SLIM_WIDE, SLIM_MOST, SLIM_WIDE)
		if long > width - SLIM_ROOM then slim.heading:SetWidth(width - SLIM_ROOM) end
		slim:SetSize(width, SLIM_HIGH)
		slim.strip:Fit(width, SLIM_HIGH)
		if moment.kind == "zone" and ZoneTextFrame then ZoneTextFrame:Hide() end -- the same name, once is enough
	else
		self.heading:SetText(moment.title)
		self.heading:SetTextColor(Skin.Color(theme, "glow"))
		self.text:SetText(moment.text)
		self.text:SetTextColor(unpack(moment.color or { 1, 1, 1 }))
	end
	self.icon:SetShown(moment.icon ~= nil)
	self.border:SetShown(moment.icon ~= nil and Skin.Texture(theme, "buttonBorder") ~= nil)
	if moment.icon then self.icon:SetTexture(moment.icon) end
	self.root:SetAlpha(0)
	self.root:Show()
	self.fade:Stop()
	self.fade:Play()
end

function Moments:Add(kind, title, text, icon, color, still)
	if not enabled or not db[kind] then return end
	local queue = self.queue
	for i = #queue, 1, -1 do -- two levels in one fight: only the last one counts
		if (kind == "level" or kind == "zone") and queue[i].kind == kind then table.remove(queue, i) end
	end
	if #queue >= MOST then table.remove(queue, 1) end
	queue[#queue + 1] = { kind = kind, title = title, text = text, icon = icon, color = color, still = still, at = GetTime() }
	self:Next()
end

---------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------

function Moments:Level(level)
	if not ns:Readable(level) or type(level) ~= "number" then return end
	if ns.Legend and ns.Legend:Takes("level", level) then return end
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
	if ns.Legend and ns.Legend:Item(id, name, quality, icon) then return end -- its card comes instead
	local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	self:Add("item", quality > EPIC and L.momentLegend or L.momentEpic, name, icon, color and { color.r, color.g, color.b } or nil)
end

local patterns
function Moments:Loot(text)
	if not ns:Readable(text) or type(text) ~= "string" or not (enabled and db.item or ns.Legend and ns.Legend.on) then return end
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
	if ns.Legend and ns.Legend:Takes("boss") then return end
	self:Add("boss", L.momentBoss, name)
end

-- A quest whose last part is done now. What was ready at the login, or at once when it was taken, is no news.
local log                            -- quest -> done
local reading = false

local Call = Skin.Read

local function Done(id) return Call(C_QuestLog.IsComplete, id) == true or Call(C_QuestLog.ReadyForTurnIn, id) == true end

local function Where(id)
	for _, quest in ipairs(ns.QuestData and ns.QuestData.list or {}) do
		if quest.kind == "quest" and quest.id == id and quest.distance then return L.momentQuestFar:format(ns.QuestData:Yards(quest.distance)) end
	end
	return L.questsReady
end

function Moments:Quests()
	reading = false
	if not (enabled and C_QuestLog and C_QuestLog.GetInfo) then return end
	local now, before = {}, log
	log = now
	for index = 1, Call(C_QuestLog.GetNumQuestLogEntries) or 0 do
		local info = Call(C_QuestLog.GetInfo, index)
		local id = type(info) == "table" and ns:Readable(info.isHeader) and not info.isHeader and info.questID
		if id and ns:Readable(id) and type(id) == "number" and id > 0 and ns:Readable(info.isHidden) and not info.isHidden then
			now[id] = Done(id)
			if before and now[id] and before[id] == false and ns:Readable(info.title) and type(info.title) == "string" then
				self:Add("quest", info.title, function() return Where(id) end, nil, nil, function() return log[id] == true end)
			end
		end
	end
end

local function ReadLog()
	if reading then return end
	reading = true
	C_Timer.After(LATER, function() ns:Try("moments.quests", Moments.Quests, Moments) end)
end

-- Red, orange, green or gray, for the level of the player
local function Danger(first, final, level)
	if first > level + 4 then return L.momentZone.danger, { 1, 0.32, 0.26 } end
	if first > level + 1 then return L.momentZone.hard, { 1, 0.62, 0.26 } end
	if final >= level - 1 then return L.momentZone.right, { 0.42, 0.92, 0.45 } end
	if final >= level - 7 then return L.momentZone.easy, { 0.42, 0.92, 0.45 } end
	return L.momentZone.low, { 0.72, 0.72, 0.72 }
end

local LANDED = 1
local zone, zoneSeen = nil, {}
function Moments:Zone(silent)
	local map = Call(C_Map and C_Map.GetBestMapForUnit, "player")
	local name = type(map) == "number" and ns.WorldMap and ns.WorldMap:Name(map) or nil
	if name == zone or not silent and Call(UnitOnTaxi, "player") then return end -- in the air: the landing counts
	zone = name
	local levels = name and ns.Quests and ns.Quests.zones[name]
	local level = Call(UnitLevel, "player")
	if silent or not levels or type(level) ~= "number" then return end
	local now = GetTime()
	if zoneSeen[name] and now - zoneSeen[name] < AGAIN_ZONE then return end
	zoneSeen[name] = now
	local word, color = Danger(levels[1], levels[2], level)
	local own = Call(GetRealZoneText)
	self:Add("zone", type(own) == "string" and own ~= "" and own or name, L.momentZoneText:format(levels[1], levels[2], word), nil, color,
		function() return zone == name end)
end

local handlers = {
	QUEST_LOG_UPDATE = ReadLog,
	ZONE_CHANGED_NEW_AREA = function(self) self:Zone() end,
	-- The end of a flight. For a moment the game still says that the player flies.
	PLAYER_CONTROL_GAINED = function() C_Timer.After(LANDED, function() ns:Try("moments.zone", Moments.Zone, Moments) end) end,
	PLAYER_ENTERING_WORLD = function(self)
		log = nil
		self:Zone(true)
		ReadLog()
	end,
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
	function() return "quest", "The Legend of Stalvan", L.momentQuestFar:format(L.questsYards:format(240)) end,
	function()
		local word, color = Danger(18, 30, 24)
		return "zone", "Duskwood", L.momentZoneText:format(18, 30, word), nil, color
	end,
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
	self.on = enabled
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

