-- Gold per hour: a session that the player starts, on top of the gold page, and in one line below the header while
-- the window is minimized.
--
-- It counts coins from enemies, chests and quests, and what a vendor pays for the items the player loots. Money
-- does not count while a vendor, a mailbox, a trade, an auction house or a bank is open, so nothing counts twice.
local _, ns = ...
local L = ns.L

local Tracker = { busy = {}, waiting = {}, quiet = 0 }
ns.GoldTracker = Tracker

local HOUR = 3600
local SHOW, KEEP = 60, 300       -- seconds until there is a number, and until a session is worth keeping
local SETTLE = 2                 -- money of a trade or mail may arrive after the window closed
local MOST, PLACES = 30, 5       -- kept sessions, places on the page
local REDRAW = 15
local PLATE, COLUMN, HEIGHT, MINI = 40, 70, 116, 22
local DEFAULT = { "TradePartner", "Merchant", "Banker", "GuildBanker", "MailInfo", "Auctioneer", "BlackMarketAuctioneer",
    "CharacterBanker", "AccountBanker" }

---------------------------------------------------------------------------
-- The session
---------------------------------------------------------------------------

local function fresh()
    return { time = 0, coins = 0, items = 0, zones = {}, running = false }
end

local function count(value)
    return type(value) == "number" and value >= 0 and value < math.huge
end

local function sound(session)
    return type(session) == "table" and count(session.time) and count(session.coins) and count(session.items)
end

function Tracker:Data()
    local character = ns.character
    if not character then return { session = fresh(), history = {} } end
    local data = character.gold
    if type(data) ~= "table" then
        data = {}
        character.gold = data
    end
    if not sound(data.session) then data.session = fresh() end
    if type(data.session.zones) ~= "table" then data.session.zones = {} end
    if type(data.history) ~= "table" then data.history = {} end
    return data
end

function Tracker:Session()
    return self:Data().session
end

local function zoneNow()
    local zone = GetRealZoneText and GetRealZoneText()
    return ns:Readable(zone) and type(zone) == "string" and zone ~= "" and zone or nil
end

local function moneyNow()
    local money = GetMoney and GetMoney()
    return ns:Readable(money) and count(money) and money or nil
end

-- Adds the time since the last look to the session and to the zone where it was spent.
function Tracker:Settle()
    local session = self:Session()
    if session.running and self.mark then
        local now = GetTime()
        local passed = math.max(0, now - self.mark)
        session.time, self.mark = session.time + passed, now
        if self.zone then session.zones[self.zone] = (session.zones[self.zone] or 0) + passed end
    end
    self.zone = zoneNow()
    return session
end

function Tracker:Start()
    local session = self:Session()
    session.running, self.mark, self.zone, self.money = true, GetTime(), zoneNow(), moneyNow()
end

function Tracker:Pause()
    self:Settle().running = false
    self.mark = nil
end

-- A session of some length goes to the list of places.
function Tracker:Reset()
    local session, data = self:Settle(), self:Data()
    if session.time >= KEEP then
        local place, longest = nil, 0
        for zone, seconds in pairs(session.zones) do
            if seconds > longest then place, longest = zone, seconds end
        end
        if place then
            table.insert(data.history, { zone = place, time = session.time, coins = session.coins, items = session.items })
            while #data.history > MOST do table.remove(data.history, 1) end
        end
    end
    data.session, self.mark, self.waiting = fresh(), nil, {}
end

function Tracker:HasSession()
    local session = self:Session()
    return session.running or session.time > 0
end

-- Copper an hour, nil: too early to tell
local function rate(session)
    if session.time < SHOW then return end
    return math.floor((session.coins + session.items) * HOUR / session.time)
end

function Tracker:Rate()
    return rate(self:Session())
end

-- The zones of the kept sessions, the best paid first: { zone, rate, time, runs }
function Tracker:Places()
    local list, byZone = {}, {}
    for _, run in ipairs(self:Data().history) do
        if sound(run) and type(run.zone) == "string" and run.time > 0 then
            local place = byZone[run.zone]
            if not place then
                place = { zone = run.zone, time = 0, coins = 0, items = 0, runs = 0 }
                byZone[run.zone], list[#list + 1] = place, place
            end
            place.time, place.runs = place.time + run.time, place.runs + 1
            place.coins, place.items = place.coins + run.coins, place.items + run.items
        end
    end
    for _, place in ipairs(list) do place.rate = rate(place) or 0 end
    table.sort(list, function(a, b)
        if a.rate ~= b.rate then return a.rate > b.rate end
        return a.zone < b.zone
    end)
    return list
end

-- The farm of the list in the zone of the player, else the one that pays best at this level
function Tracker:Compare(class, level)
    local mine = self:Rate()
    if not mine or self:Session().time < KEEP then return end
    local data, zone, best, here = ns.Gold, zoneNow(), nil, nil
    for _, list in ipairs({ data.classes[class] or {}, data.world, data.gathering }) do
        for _, farm in ipairs(list) do
            if farm.pays and level >= farm[2] and level <= farm[3] then
                if not best or farm.pays > best.pays then best = farm end
                if zone and farm.where:find(zone, 1, true) and (not here or farm.pays > here.pays) then here = farm end
            end
        end
    end
    local farm = here or best
    if not farm then return end
    local off = mine - farm.pays * 10000
    return (off >= 0 and L.goldAbove or L.goldBelow):format(ns:Money(math.abs(off)), farm[1], farm.pays)
end

---------------------------------------------------------------------------
-- What comes in
---------------------------------------------------------------------------

function Tracker:IsBusy()
    return next(self.busy) ~= nil or GetTime() < self.quiet
end

function Tracker:OnMoney()
    local money, before = moneyNow(), self.money
    self.money = money
    if not (money and before) or money <= before or self:IsBusy() then return end
    ns.Dungeon:Gain("coins", money - before)
    local session = self:Session()
    if session.running then session.coins = session.coins + money - before end
end

-- "You receive loot: %sx%d." as a pattern, in every language of the game
local function pattern(text)
    if type(text) ~= "string" then return end
    text = text:gsub("%%%d%$", "%%"):gsub("%%s", "\1"):gsub("%%d", "\2")
    text = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    return "^" .. text:gsub("\1", "(.+)"):gsub("\2", "(%%d+)") .. "$"
end
ns.LootPattern = pattern

local function priceOf(link)
    if not (C_Item and C_Item.GetItemInfo) then return end
    local name, _, _, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(link)
    if not ns:Readable(name) or not name then return end
    return ns:Readable(price) and count(price) and price or 0
end

function Tracker:OnLoot(text)
    if not ns:Readable(text) or type(text) ~= "string" then return end
    self.many, self.one = self.many or pattern(LOOT_ITEM_SELF_MULTIPLE), self.one or pattern(LOOT_ITEM_SELF)
    local item, amount
    if self.many then item, amount = text:match(self.many) end
    if not item then item = self.one and text:match(self.one) end
    local id = item and tonumber(item:match("|Hitem:(%d+)"))
    if not id then return end
    amount = tonumber(amount) or 1
    ns.Gather:Loot(id, amount)
    if not self:Session().running then return end
    local link = item:match("|H(item:[^|]+)|h")
    local price = priceOf(link)
    if price then
        local session = self:Session()
        session.items = session.items + price * amount
    else -- the game has to ask the server about this item first
        local wait = self.waiting[id] or { link = link, amount = 0 }
        wait.amount = wait.amount + amount
        self.waiting[id] = wait
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    end
end

function Tracker:OnItem(id)
    local wait = ns:Readable(id) and self.waiting[id]
    local price = wait and priceOf(wait.link)
    if not price then return end
    self.waiting[id] = nil
    local session = self:Session()
    session.items = session.items + price * wait.amount
end

local blocked
local function blocks(kind)
    if not blocked then
        blocked = {}
        local kinds = Enum and Enum.PlayerInteractionType or {}
        for _, name in ipairs(DEFAULT) do
            if kinds[name] then blocked[kinds[name]] = true end
        end
    end
    return ns:Readable(kind) and kind ~= nil and blocked[kind] or false
end

function Tracker:SetBusy(kind, open)
    self.busy[kind] = open or nil
    if not open then self.quiet = GetTime() + SETTLE end
end

local handlers = {
    PLAYER_MONEY = function(self) self:OnMoney() end,
    CHAT_MSG_LOOT = function(self, text) self:OnLoot(text) end,
    GET_ITEM_INFO_RECEIVED = function(self, id) self:OnItem(id) end,
    ZONE_CHANGED_NEW_AREA = function(self) self:Settle() end,
    PLAYER_LOGOUT = function(self) self:Settle() end,
    PLAYER_INTERACTION_MANAGER_FRAME_SHOW = function(self, kind)
        if blocks(kind) then self:SetBusy(kind, true) end
    end,
    PLAYER_INTERACTION_MANAGER_FRAME_HIDE = function(self, kind)
        if blocks(kind) then self:SetBusy(kind, false) end
    end,
    TRADE_SHOW = function(self) self:SetBusy("trade", true) end,
    TRADE_CLOSED = function(self) self:SetBusy("trade", false) end,
    -- Nobody loots with one of those windows open: should a close ever be missed, counting goes on from here.
    LOOT_OPENED = function(self) self.busy = {} end,
    -- After a reload the session goes on, after a new login it waits.
    PLAYER_ENTERING_WORLD = function(self, login)
        self.busy, self.money = {}, moneyNow()
        if login then
            self:Session().running, self.mark = false, nil
        elseif self:Session().running then
            self.mark = self.mark or GetTime()
        end
        self:Settle()
    end,
}

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if ns.character then ns:Try("GoldTracker", handlers[event], Tracker, ...) end
end)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

---------------------------------------------------------------------------
-- What the player sees
---------------------------------------------------------------------------

local function clock(seconds)
    seconds = math.floor(seconds)
    local hours, minutes = math.floor(seconds / HOUR), math.floor(seconds / 60) % 60
    if hours > 0 then return ("%d:%02d:%02d"):format(hours, minutes, seconds % 60) end
    return ("%d:%02d"):format(minutes, seconds % 60)
end

local function line(parent, font, width, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetWidth(width)
    text:SetWordWrap(false)
    text:SetPoint("TOP", x, y)
    return text
end

-- Only while it can be seen
local function every(frame, seconds, fn)
    local wait = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + elapsed
        if wait < seconds then return end
        wait = 0
        fn()
    end)
end

function Tracker:Redraw()
    ns.GoldPage:Refresh(ns.GoldPage.class, ns.GoldPage.key)
    ns.SpecWindow:Layout()
end

function Tracker:Toggle()
    if self:Session().running then self:Pause() else self:Start() end
end

-- The parts of a tracker, also for the experience page (XpTracker.lua). owner: Session, Update, Redraw, Toggle, Reset
local Parts = { clock = clock }
ns.TrackerParts = Parts

-- 9,999 / 12.3k / 1.2M
function Parts.short(value)
    value = math.floor(value + 0.5)
    if value >= 999950 then return ("%.1fM"):format(value / 1000000) end
    if value >= 10000 then return ("%.1fk"):format(value / 1000) end
    if value >= 1000 then return ("%d,%03d"):format(math.floor(value / 1000), value % 1000) end
    return tostring(value)
end

function Parts.Panel(owner, parent, labels)
    local width = ns.SpecWindow.CONTENT
    local panel = CreateFrame("Frame", nil, parent)
    owner.panel = panel
    panel:SetSize(width, HEIGHT)
    -- The plate of the theme: emblem, bar and end (windowHeader)
    panel.plate = {}
    for i, part in ipairs({ { 0, 1 / 8, PLATE }, { 1 / 8, 7 / 8, width - 2 * PLATE }, { 7 / 8, 1, PLATE } }) do
        local texture = panel:CreateTexture(nil, "ARTWORK")
        texture:SetTexCoord(part[1], part[2], 0, 1)
        texture:SetSize(part[3], PLATE)
        texture:SetPoint("TOPLEFT", panel, "TOPLEFT", i == 1 and 0 or i == 2 and PLATE or width - PLATE, 0)
        panel.plate[i] = texture
    end
    panel.rate = line(panel, "GameFontNormalLarge", width - 2 * PLATE + 12, 0, -(PLATE - 16) / 2)
    panel.unit = line(panel, "GameFontHighlightSmall", width, 0, -PLATE + 1)
    panel.values = {}
    for i, label in ipairs(labels) do
        local x = (i - 2) * COLUMN
        panel.values[i] = line(panel, "GameFontHighlight", COLUMN, x, -57)
        line(panel, "GameFontHighlightSmall", COLUMN, x, -72):SetText(label)
    end
    panel.buttons = {}
    for i, action in ipairs({ "Toggle", "Reset" }) do
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetSize((width - 4) / 2, 20)
        button:SetPoint("TOPLEFT", panel, "TOPLEFT", (i - 1) * (width + 4) / 2, -91)
        button:SetScript("OnClick", function()
            owner[action](owner)
            owner:Redraw()
        end)
        panel.buttons[i] = button
    end
    panel:SetScript("OnShow", function() owner.dirty = true end) -- the page was closed for a while
    local drawn = 0
    every(panel, 1, function()
        if not (owner:Session().running or owner.dirty) then return end
        owner:Update()
        drawn = drawn + 1
        if owner.dirty or drawn % REDRAW == 0 then
            owner.dirty = false
            owner:Redraw()
        end
    end)
end

-- Puts the panel at the place where the page writes next.
function Parts.Dress(panel, theme, page)
    for _, texture in ipairs(panel.plate) do
        texture:SetTexture(theme.textures.windowHeader)
        texture:SetVertexColor(unpack(theme == ns.Neutral and theme.colors.primary or { 1, 1, 1, 1 }))
    end
    panel.rate:SetTextColor(unpack(theme.colors.glow or theme.colors.accent))
    panel:SetPoint("TOPLEFT", page.parent, "TOPLEFT", 0, -page.y)
    panel:Show()
    page.y = page.y + HEIGHT
end

function Tracker:Update()
    local session = self:Settle()
    local now = rate(session)
    local text = now and ns:Money(now) or "--"
    if self.panel then
        local panel = self.panel
        panel.rate:SetText(text)
        panel.unit:SetText(session.running and (now and L.goldHour or L.goldSoon) or session.time > 0 and L.goldPaused or L.goldReady)
        panel.values[1]:SetText(clock(session.time))
        panel.values[2]:SetText(ns:Money(session.coins))
        panel.values[3]:SetText(ns:Money(session.items))
        panel.buttons[1]:SetText(session.running and L.goldPause or session.time > 0 and L.goldContinue or L.goldStart)
        panel.buttons[2]:SetText(session.time >= KEEP and L.goldSave or L.goldReset)
    end
    if self.mini then
        self.mini.text:SetText(L.goldMini:format(text, clock(session.time)) .. (session.running and "" or L.goldMiniPaused))
    end
    ns.GoldGoal:Update()
end

-- The top of the gold page (Pages.lua)
function Tracker:Draw(page, level)
    if not self.panel then Parts.Panel(self, page.parent, { L.goldTime, L.goldCoins, L.goldItems }) end
    Parts.Dress(self.panel, ns.Themes:GetActive(), page)
    self:Update()
    ns.GoldGoal:Draw(page)
    local compared = self:Compare(page.class, level)
    if compared then page:Line(compared, page.styles.note) end
    page:Line(L.goldCounts, page.styles.note)
    local places = self:Places()
    if #places > 0 then
        page.y = page.y + 2
        page:Line(L.goldPlaces, page.styles.heading)
        for i = 1, math.min(PLACES, #places) do
            local place = places[i]
            page:Stat(i, place.zone, { { reason = L.goldPlace:format(ns:Money(place.rate), clock(place.time), place.runs) } }, i == 1 and 1 or 0.45)
        end
    end
    page.y = page.y + 8
end

-- One line below the header of the minimized window, y below other lines. id: the page it opens. Returns its height.
function Parts.Mini(owner, shown, y, id)
    shown = shown and true or false
    if not owner.mini then
        if not shown then return 0 end
        local root = ns.SpecWindow.root
        local mini = CreateFrame("Button", nil, root)
        owner.mini = mini
        mini:SetSize(ns.SpecWindow.CONTENT - 24, MINI)
        mini.ground = mini:CreateTexture(nil, "BACKGROUND")
        mini.ground:SetAllPoints()
        mini.ground:SetTexCoord(0.25, 0.75, 0.4, 0.5) -- the calm middle of windowPanel
        mini.line = mini:CreateTexture(nil, "BORDER")
        mini.line:SetPoint("BOTTOMLEFT")
        mini.line:SetSize(ns.SpecWindow.CONTENT - 24, 2)
        mini.text = line(mini, "GameFontHighlight", ns.SpecWindow.CONTENT - 28, 0, -5)
        mini:SetScript("OnClick", function() ns.SpecWindow:Open(id) end)
        every(mini, 1, function()
            if owner:Session().running then owner:Update() end
        end)
    end
    owner.mini:SetShown(shown)
    if not shown then return 0 end
    local theme = ns.Themes:GetActive()
    owner.mini:SetPoint("TOP", 0, -ns.SpecWindow.HEADER - y)
    owner.mini.ground:SetTexture(theme.textures.windowPanel)
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    owner.mini.line:SetColorTexture(r, g, b, 0.8)
    owner:Update()
    return MINI
end

function Tracker:ShowMini(shown, y)
    return Parts.Mini(self, shown and self:HasSession(), y, "goldFarms")
end

---------------------------------------------------------------------------
-- The parts of a window that the player can move: quest tracker, dungeon and battleground window
---------------------------------------------------------------------------

local function share(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value <= 1 end

-- The upper left corner on the screen for a window of this size. saved: where the player has put it. place: the right
-- edge and the top without that. Both in parts of the screen.
function Parts.Corner(saved, place, w, h)
    local own = type(saved) == "table" and share(saved.x) and share(saved.y)
    local at = own and saved or place
    local width, height = UIParent:GetSize()
    return math.max(0, math.min(at.x * width - (own and 0 or w), width - w)), math.max(0, math.min(at.y * height, height - h))
end

-- Ends the move of a window. Returns the place to save, nil if the game does not tell it.
function Parts.Dropped(window)
    window.dragging = false
    window.root:StopMovingOrSizing()
    local left, bottom, _, h = window.root:GetRect()
    local width, height = UIParent:GetSize()
    if ns:Readable(left) and ns:Readable(bottom) and left and bottom and width > 0 and height > 0 then
        return { x = math.max(0, math.min(1, left * window.scale / width)),
            y = math.max(0, math.min(1, (height - (bottom + h) * window.scale) / height)) }
    end
end

-- The window itself: root, aura, panel, surface, header with banner, name and toggle, body. saved: its settings
local HEAD, PLUS = 31, "Interface\\Buttons\\UI-PlusButton-Hilight"
function Parts.Window(window, saved, width, rim)
    local root = CreateFrame("Frame", nil, UIParent)
    window.root = root
    root:Hide()
    root:SetSize(width, 120)
    root:SetScale(window.scale)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    if ns.Aura then
        window.aura = ns.Aura.New(root, { smoke = 0.35, keep = true })
        window.aura.frame:SetFrameLevel(root:GetFrameLevel())
        window.aura.frame:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -14)
        window.aura.frame:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -14, 14)
    end
    window.panel = CreateFrame("Frame", nil, root)
    window.panel:SetScale(0.5)
    window.panel:SetAllPoints()
    window.surface = window.panel:CreateTexture(nil, "BACKGROUND")
    window.surface:SetAllPoints()
    local header = CreateFrame("Frame", nil, root)
    header:SetSize(width, HEAD)
    header:SetPoint("TOP", 0, -2)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if saved.locked then return end
        root:StartMoving()
        window.dragging = true
    end)
    header:SetScript("OnDragStop", function() window:FinishDrag() end)
    window.banner = header:CreateTexture(nil, "ARTWORK")
    window.banner:SetAllPoints()
    window.name = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    window.name:SetJustifyH("CENTER")
    window.name:SetWordWrap(false)
    window.name:SetPoint("CENTER")
    window.name:SetWidth(width - 104)
    window.toggle = CreateFrame("Button", nil, header)
    window.toggle:SetSize(16, 16)
    window.toggle:SetPoint("RIGHT", -32, 0)
    window.toggle:SetHighlightTexture(PLUS, "ADD")
    window.toggle:SetScript("OnClick", function()
        saved.minimized = not saved.minimized
        window:Draw()
    end)
    window.body = CreateFrame("Frame", nil, root)
    window.body:SetPoint("TOPLEFT", rim, -HEAD - 6)
    window.body:SetSize(width - 2 * rim, 1)
end

function Parts.PaintWindow(window, theme)
    local neutral = theme == ns.Neutral
    window.name:SetTextColor(unpack(theme.colors.text))
    window.banner:SetTexture(theme.textures.windowHeader)
    window.banner:SetVertexColor(unpack(neutral and theme.colors.primary or { 1, 1, 1, 1 }))
    window.surface:SetTexture(theme.textures.windowPanel)
    if neutral then
        window.surface:ClearTextureSlice()
        window.surface:SetVertexColor(unpack(theme.colors.secondary))
    else
        window.surface:SetTextureSliceMargins(48, 48, 48, 48)
        window.surface:SetVertexColor(1, 1, 1, 1)
    end
    if window.aura and not neutral then window.aura:Paint(theme, { motion = true }) end
end
