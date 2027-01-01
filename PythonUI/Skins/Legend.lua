-- Component "legend": the book "Your Legend". This file keeps the record: where the player has been, what happened there, and the
-- cards for the great moments. LegendCard.lua draws a card, LegendBook.lua the book. The book opens only when the player
-- wants it. Nothing here reads chat, except the player's own loot, or the combat log, and what the game keeps secret is left out.
--
--   ns.character.legend = {
--       quests, deaths,                         all of them, seconds and levels are per chapter
--       order = { key, ... }, chapters = { [key] = { kind = "land" or "dungeon", name, map, id, level, at, quests, deaths, seconds } },
--       cards = { { id, kind, n, chapter, level, at, name, icon, r, seen }, ... } }
--   key: the English name of the zone, or "D" and the number of the dungeon. id: kind, and a number or chapter: each card once.
local _, ns = ...
local L, read = ns.L, ns.Skin.Read
local Data = ns.LegendData

local Legend = {
    id = "legend", title = "Your Legend",
    defaults = { enabled = true, scale = 1, button = true, cards = true, motion = true, sound = true, movable = true },
    options = {
        { key = "button", type = "toggle", label = "Book button", tooltip = "A small book beside the menu of the game. A click opens the book, and a number shows how many new cards wait in it. Drag it wherever you like." },
        { key = "cards", type = "toggle", label = "Show new cards while I play", tooltip = "A new card turns over for a few seconds after a fight, in place of the banner for the same moment. Off: it waits in the book." },
        { key = "motion", type = "toggle", label = "Pages and cards move", tooltip = "Off: no page turns, no drifting fog." },
        { key = "sound", type = "toggle", label = "Sound of turning pages" },
        { key = "movable", type = "toggle", label = "Button and cards can be moved" },
    },
}
ns.Legend = Legend

local EPIC, LEGENDARY = 4, 5
local TICK = 30                 -- seconds between two looks at the clock
local LONG = 120                -- a longer gap was a loading screen or a standby
local FRIEND, HERO, CAMP = 5, 15, 7200
local MOST = 90                 -- cards for items: the oldest epic makes room
local JUST = 6                  -- seconds: a card of the same moment, whoever is told first

local enabled = false

local function number(value) return ns:Readable(value) and type(value) == "number" and value == value and value or nil end
local function text(value) return ns:Readable(value) and type(value) == "string" and value ~= "" and value or nil end
local function now() return number(read(GetServerTime)) or 0 end
local function level() return number(read(UnitLevel, "player")) or 1 end

---------------------------------------------------------------------------
-- The record
---------------------------------------------------------------------------

local function sound(card)
    return type(card) == "table" and type(card.id) == "string" and Data.cards[card.kind] ~= nil and number(card.r) and card.r >= 1 and card.r <= 4
end

function Legend:Book()
    local character = ns.character or {}
    local book = character.legend
    if type(book) ~= "table" then
        book = {}
        character.legend = book
        self.fresh = true
    end
    if self.checked ~= book then
        self.checked = book
        for _, key in ipairs({ "order", "chapters", "cards" }) do if type(book[key]) ~= "table" then book[key] = {} end end
        for _, key in ipairs({ "quests", "deaths" }) do book[key] = number(book[key]) or 0 end
        for i = #book.cards, 1, -1 do if not sound(book.cards[i]) then table.remove(book.cards, i) end end
        for i = #book.order, 1, -1 do
            local chapter = book.chapters[book.order[i]]
            if type(chapter) ~= "table" or type(chapter.name) ~= "string" then
                table.remove(book.order, i)
            else
                for _, key in ipairs({ "quests", "deaths", "seconds" }) do chapter[key] = number(chapter[key]) or 0 end
            end
        end
    end
    return book
end

function Legend:Card(id)
    for _, card in ipairs(self:Book().cards) do if card.id == id then return card end end
end

function Legend:Changed()
    if ns.LegendButton then ns.LegendButton:Count() end
    if ns.LegendBook then ns.LegendBook:Changed() end
end

-- A new card, once for each id. n: its number, more: { chapter, name, icon, r, quiet }. Returns it, nil: there is one already.
function Legend:Give(kind, n, more)
    more = more or {}
    local id = kind .. ":" .. tostring(n or kind ~= "fall" and more.chapter or "") -- the first fall: once, wherever it was
    if self:Card(id) then return end
    local rule = Data.cards[kind]
    local card = { id = id, kind = kind, n = n, chapter = more.chapter or self.here, level = level(), at = now(), name = more.name, icon = more.icon,
        r = more.r or rule.at and rule.at[n] or rule.r }
    if more.quiet then card.at, card.level = nil, nil end
    local cards = self:Book().cards
    cards[#cards + 1] = card
    if not more.quiet and not rule.waits and enabled and self.db.cards and ns.LegendCard then ns.LegendCard:Show(card) end
    self:Changed()
    return card
end

-- Whether the card tells about this moment already, so that no banner has to
function Legend:Takes(kind, n)
    if not enabled or not self.db.cards then return false end
    if kind == "level" then return Data.cards.level.at[n] ~= nil end
    if kind == "boss" then
        if not self.here or not self:Chapter() or self:Chapter().kind ~= "dungeon" then return false end
        n = self.here
    end
    local card = self:Card(kind .. ":" .. tostring(n))
    return card == nil or card.at ~= nil and now() - card.at < JUST
end

function Legend:Chapter() return self.here and self:Book().chapters[self.here] end

---------------------------------------------------------------------------
-- Where the player is
---------------------------------------------------------------------------

function Legend:Clock()
    local time, chapter = number(read(GetTime)), self:Chapter()
    if time and self.since and chapter then
        local gone = time - self.since
        if gone > 0 and gone < LONG then chapter.seconds = chapter.seconds + gone end
        if chapter.kind == "land" and chapter.seconds >= CAMP then self:Give("camp", nil, { chapter = self.here }) end
    end
    self.since = time
end

function Legend:Visited()
    local count = 0
    for _, chapter in pairs(self:Book().chapters) do if chapter.kind == "land" then count = count + 1 end end
    return count
end

function Legend:Enter(key, kind, name, more)
    if key == self.here then return end
    self:Clock()
    self.here = key
    if not key then return end
    local book = self:Book()
    if not book.chapters[key] then
        book.chapters[key] = { kind = kind, name = name, level = level(), at = now(), quests = 0, deaths = 0, seconds = 0, map = more.map, id = more.id }
        book.order[#book.order + 1] = key
        self:Give(kind == "land" and "arrive" or "enter", nil, { chapter = key, name = name })
        if kind == "land" then
            local seen = self:Visited()
            if Data.cards.explore.at[seen] then self:Give("explore", seen) end
        end
        self:Changed()
    end
    book.chapters[key].name = name -- in the language of the game now
end

function Legend:Where()
    if not enabled then return end
    if self.fresh then
        self.fresh = nil
        self:Before()
    end
    if read(UnitOnTaxi, "player") then return end
    local ok, inside, kind = pcall(IsInInstance)
    if ok and ns:Readable(inside) and inside then
        if not ns:Readable(kind) or kind ~= "party" and kind ~= "raid" then return self:Enter(nil) end
        local good, name, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
        if good and text(name) and number(id) then return self:Enter("D" .. id, "dungeon", name, { id = id }) end
        return self:Enter(nil)
    end
    local map = number(read(C_Map and C_Map.GetBestMapForUnit, "player"))
    local key = map and ns.WorldMap:Name(map)
    if not key or not Data.zones[key] then return self:Enter(nil) end
    self:Enter(key, "land", text(read(GetRealZoneText)) or key, { map = map })
end

---------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------

function Legend:Quest()
    local book, chapter = self:Book(), self:Chapter()
    book.quests = book.quests + 1
    if Data.cards.quests.at[book.quests] then self:Give("quests", book.quests) end
    if chapter then
        chapter.quests = chapter.quests + 1
        if chapter.kind == "land" and chapter.quests == FRIEND then self:Give("friend", nil, { chapter = self.here }) end
        if chapter.kind == "land" and chapter.quests == HERO then self:Give("hero", nil, { chapter = self.here }) end
    end
    self:Changed()
end

function Legend:Death()
    local book, chapter = self:Book(), self:Chapter()
    book.deaths = book.deaths + 1
    if chapter then chapter.deaths = chapter.deaths + 1 end
    self:Give("fall", nil, { chapter = self.here })
    self:Changed()
end

-- After a fight. One card, and it always tells about the closest one.
function Legend:Close()
    if read(UnitIsDeadOrGhost, "player") ~= false then return end
    local health, most = number(read(UnitHealth, "player")), number(read(UnitHealthMax, "player"))
    if not health or not most or most <= 0 or health <= 0 then return end
    local part = math.max(1, math.floor(health / most * 100 + 0.5))
    if part > 10 then return end
    local rare = part <= 2 and 4 or part <= 5 and 3 or 2
    local card = self:Card("close:")
    if not card then return self:Give("close", nil, { chapter = "", name = part, r = rare }) end
    if number(card.name) and part < card.name then
        card.name, card.r, card.at, card.level, card.seen, card.chapter = part, rare, now(), level(), nil, self.here
        if self.db.cards and ns.LegendCard then ns.LegendCard:Show(card) end
        self:Changed()
    end
end

function Legend:Money(quiet)
    local money = number(read(GetMoney))
    if not money then return end
    for n in pairs(Data.cards.gold.at) do if money >= n * 10000 then self:Give("gold", n, { quiet = quiet }) end end
end

function Legend:Boss(name, success)
    local chapter = self:Chapter()
    if not chapter or chapter.kind ~= "dungeon" or not (ns:Readable(success) and (success == 1 or success == true)) or not text(name) then return end
    self:Give("boss", nil, { chapter = self.here, name = name })
end

-- run: ns.Dungeon.run, when every boss of it has fallen
function Legend:Cleared(run)
    if not enabled then return end
    local key = "D" .. tostring(run.id)
    if not self:Book().chapters[key] then return end
    self:Give("clear", nil, { chapter = key })
    if run.own == 0 and run.group == 0 then self:Give("flawless", nil, { chapter = key }) end
end

-- From Moments.lua: an epic item, the first time. Returns true if its card is shown.
function Legend:Item(id, name, quality, icon)
    if not enabled then return end
    local cards, first, count = self:Book().cards, nil, 0
    for i, card in ipairs(cards) do
        if card.kind == "item" then
            count = count + 1
            if not first and card.r < 4 then first = i end
        end
    end
    if count >= MOST and first then table.remove(cards, first) end
    local new = self:Give("item", id, { name = name, icon = icon, r = quality >= LEGENDARY and 4 or quality >= EPIC and 3 or 2 })
    return new ~= nil and self.db.cards
end

-- From HonorTracker.lua: map = the title of the battleground. Both return true if the card is shown.
function Legend:Victory(map) return enabled and self:Give("victory", map, { chapter = "", name = map }) ~= nil and self.db.cards end
function Legend:Rank(rank) return enabled and self:Give("rank", rank, { chapter = "", r = rank >= 11 and 4 or rank >= 6 and 3 or 2 }) ~= nil and self.db.cards end

-- A character who has already come a long way does not begin with an empty book.
function Legend:Before()
    local own = level()
    for n in pairs(Data.cards.level.at) do if own >= n then self:Give("level", n, { quiet = true, chapter = "" }) end end
    local done = read(C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
    local book = self:Book()
    if type(done) == "table" then
        book.quests = #done
        for n in pairs(Data.cards.quests.at) do if #done >= n then self:Give("quests", n, { quiet = true, chapter = "" }) end end
    end
    self:Money(true)
    for _, run in ipairs(ns.Runs:List()) do
        local key = "D" .. tostring(run.id)
        if number(run.id) then
            if not book.chapters[key] then
                book.chapters[key] = { kind = "dungeon", name = run.name, id = run.id, at = run.began, quests = 0, deaths = 0, seconds = 0 }
                book.order[#book.order + 1] = key
                self:Give("enter", nil, { chapter = key, name = run.name, quiet = true })
            end
            self:Give("boss", nil, { chapter = key, name = run.last, quiet = true })
            if run.all and run.all > 0 and run.killed >= run.all then
                self:Give("clear", nil, { chapter = key, quiet = true })
                if run.own == 0 and run.group == 0 then self:Give("flawless", nil, { chapter = key, quiet = true }) end
            end
        end
    end
end

---------------------------------------------------------------------------
-- What a card says
---------------------------------------------------------------------------

-- title, text
function Legend:Words(card)
    local rule = Data.cards[card.kind]
    local title, line = rule.title and ns.Say(rule.title), rule.texts and rule.texts[card.n] or rule.text
    local chapter = card.chapter and self:Book().chapters[card.chapter]
    local place = chapter and chapter.name or ""
    line = line and ns.Say(line) or ""
    if card.kind == "arrive" or card.kind == "enter" then return place, line end
    if card.kind == "victory" then return tostring(card.name), line end
    if card.kind == "item" then return tostring(card.name), place ~= "" and line:format(place) or "" end
    if card.kind == "boss" then return title, line:format(tostring(card.name)) end
    if card.kind == "close" then return title, line:format(number(card.name) or 1) end
    if card.kind == "fall" then return title, line:format(card.level or 1) end
    return title:find("%%d") and title:format(number(card.n) or 0) or title, line
end

-- What is still missing on a page: { kind, n } for each card that can be named before it is found
function Legend:Goals(section, key)
    local goals = {}
    local function Want(kind, n, id)
        if not self:Card(kind .. ":" .. tostring(id or n or "")) then goals[#goals + 1] = { kind = kind, n = n, goal = true, r = n and Data.cards[kind].at and Data.cards[kind].at[n] or Data.cards[kind].r } end
    end
    local function Steps(kind)
        local list = {}
        for n in pairs(Data.cards[kind].at) do list[#list + 1] = n end
        table.sort(list)
        for _, n in ipairs(list) do Want(kind, n) end
    end
    if section == "path" then
        for _, kind in ipairs({ "level", "quests", "gold", "explore" }) do Steps(kind) end
        Want("close")
        Want("fall")
    elseif section == "land" then
        for _, kind in ipairs({ "friend", "hero", "camp" }) do Want(kind, nil, key) end
    elseif section == "dungeon" then
        for _, kind in ipairs({ "boss", "clear", "flawless" }) do Want(kind, nil, key) end
    elseif section == "battle" then
        for _, map in pairs(ns.Battle.MAPS) do Want("victory", nil, map.title) end
    elseif section == "treasure" and #self:Cards("treasure") == 0 then
        Want("item")
    end
    return goals
end

local SECTION = { level = "path", quests = "path", gold = "path", explore = "path", close = "path", fall = "path", victory = "battle", rank = "battle", item = "treasure",
    arrive = "land", friend = "land", hero = "land", camp = "land", enter = "dungeon", boss = "dungeon", clear = "dungeon", flawless = "dungeon" }
Legend.SECTION = SECTION

function Legend:Cards(section, key)
    local list = {}
    for _, card in ipairs(self:Book().cards) do
        if SECTION[card.kind] == section and (not key or card.chapter == key) then list[#list + 1] = card end
    end
    return list
end

function Legend:Unseen()
    local count = 0
    for _, card in ipairs(self:Book().cards) do if not card.seen then count = count + 1 end end
    return count
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local LATER = 2 -- after a loading screen, and after a flight, the game needs a moment to know where the player is
local function Soon() C_Timer.After(LATER, function() ns:Try("legend", Legend.Where, Legend) end) end

local handlers = {
    PLAYER_ENTERING_WORLD = function(self)
        self.since = nil
        Soon()
    end,
    ZONE_CHANGED_NEW_AREA = function(self) self:Where() end,
    PLAYER_CONTROL_GAINED = Soon,
    PLAYER_LEVEL_UP = function(self, new) if number(new) and Data.cards.level.at[new] then self:Give("level", new) end end,
    QUEST_TURNED_IN = function(self) self:Quest() end,
    PLAYER_DEAD = function(self) self:Death() end,
    PLAYER_REGEN_ENABLED = function(self) self:Close() end,
    PLAYER_MONEY = function(self) self:Money() end,
    ENCOUNTER_END = function(self, _, name, _, _, success) self:Boss(name, success) end,
    -- The banner looks for epic items anyway. It is only asked here while it is switched off.
    CHAT_MSG_LOOT = function(_, line) if ns.Moments and not ns.Moments.on then ns.Moments:Loot(line) end end,
    PLAYER_LOGOUT = function(self) self:Clock() end,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...) ns:Try("legend", handlers[event], Legend, ...) end)

function Legend:Open(card)
    if not enabled then return ns:Report(L.legendOff) end
    ns.LegendBook:Open(card)
end

Legend.actions = { { title = Legend.title, label = L.open, run = function() Legend:Open() end } }

function Legend:OnInitialize(saved) self.db = saved end

function Legend:SetScale(value)
    self.scale = value
    if ns.LegendBook then ns.LegendBook:Paint() end
end

function Legend:SetEnabled(on)
    enabled = on and true or false
    self.on = enabled
    for event in pairs(handlers) do
        if enabled then pcall(events.RegisterEvent, events, event) else events:UnregisterEvent(event) end
    end
    if enabled then
        self:Book()
        if not self.ticker and C_Timer.NewTicker then self.ticker = C_Timer.NewTicker(TICK, function() ns:Try("legend", Legend.Clock, Legend) end) end
        Soon()
    else
        if self.ticker then self.ticker:Cancel() end
        self.ticker, self.here, self.since = nil, nil, nil
        if ns.LegendBook then ns.LegendBook:Close() end
    end
    if ns.LegendCard then ns.LegendCard:Update(self.db, enabled) end
    if ns.LegendButton then ns.LegendButton:Update(self.db, enabled) end
end

function Legend:ApplyTheme(theme)
    self.theme = theme
    if ns.LegendButton then ns.LegendButton:Paint(theme) end
    if ns.LegendCard then ns.LegendCard:Paint() end
    if ns.LegendBook then ns.LegendBook:Paint() end
end

ns.Components:Register(Legend)
