-- What the player gathers in a session: herbs, ore and stone, gems, leather, cloth and fish. GoldTracker.lua reads the
-- loot messages and tells about every item. The clock works like the one of the experience page (XpTracker.lua): it
-- starts with the first herb, waits after a login and after a while without any, and goes on with the next one.
--
-- The game sorts its materials by itself, also the new ones of Forever. Only fish and gems share their place with
-- other things, so those are a list. Numbers of 1.60.1.
--
--   ns.character.gather = { time, gained = pieces, items = { [id] = pieces }, running, paused }
local _, ns = ...
local L, Parts = ns.L, ns.TrackerParts

-- Only its functions: the panel and the times are our own.
local Gather = {}
for name, value in pairs(ns.XpTracker) do if type(value) == "function" then Gather[name] = value end end
ns.Gather = Gather

local MATERIAL = 7 -- Enum.ItemClass.Tradegoods
local KINDS = { [5] = "cloth", [6] = "leather", [7] = "ore", [9] = "herbs" }
local ORDER = { "herbs", "ore", "gems", "leather", "cloth", "fish" }
local NAMES = 6 -- in one group, the others become a number
local LISTS = {
    fish = { 4603, 6289, 6291, 6303, 6308, 6317, 6358, 6359, 6361, 6362, 6522, 8365, 8959, 12238, 13422, 13754, 13755, 13756, 13757,
        13758, 13759, 13760, 13888, 13889, 13893, 21071, 21153, 251524, 286152 },
    gems = { 774, 818, 1206, 1210, 1529, 1705, 3864, 7909, 7910, 12361, 12363, 12364, 12799, 12800, 19774, 248819, 248820 },
}
local listed = {}
for kind, list in pairs(LISTS) do for _, id in ipairs(list) do listed[id] = kind end end

local enabled = false
local asked = {} -- items the game has to ask the server about

local function count(value)
    return ns:Readable(value) and type(value) == "number" and value >= 0 and value < math.huge
end

function Gather:Session()
    local character = ns.character
    local session = character and character.gather
    if type(session) ~= "table" or not count(session.time) or not count(session.gained) then
        session = { time = 0, gained = 0, items = {}, running = false, paused = false }
        if character then character.gather = session end
    end
    if type(session.items) ~= "table" then session.items = {} end
    return session
end

function Gather:Reset()
    if ns.character then ns.character.gather = nil end
    self.mark = nil
end

-- "herbs", "ore", ... or nil
function Gather:Kind(id)
    if listed[id] then return listed[id] end
    if not (C_Item and C_Item.GetItemInfoInstant) then return end
    local ok, _, _, _, _, _, class, sort = pcall(C_Item.GetItemInfoInstant, id)
    if ok and ns:Readable(class) and class == MATERIAL and ns:Readable(sort) then return KINDS[sort] end
end

function Gather:Loot(id, amount)
    if not enabled or not self:Kind(id) then return end
    local session = self:Settle()
    if session.paused then return end
    if not session.running then self:Start() end
    self.last, self.dirty = GetTime(), true
    session.gained = session.gained + amount
    session.items[id] = (count(session.items[id]) and session.items[id] or 0) + amount
end

-- name, what a vendor pays. nil: the game does not know it yet and asks for it
local function info(id)
    if not (C_Item and C_Item.GetItemInfo) then return end
    local name, _, _, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(id)
    if ns:Readable(name) and name then return name, count(price) and price or 0 end
    if not asked[id] and C_Item.RequestLoadItemDataByID then
        asked[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
end

-- { { kind, amount, worth, items = { { name, amount }, ... the most first } }, ... }, and what all of it is worth
function Gather:Groups()
    local byKind, list, total = {}, {}, 0
    for id, amount in pairs(self:Session().items) do
        local kind = type(id) == "number" and count(amount) and self:Kind(id)
        if kind then
            local group = byKind[kind] or { kind = kind, amount = 0, worth = 0, items = {} }
            byKind[kind] = group
            local name, price = info(id)
            group.amount, group.worth = group.amount + amount, group.worth + (price or 0) * amount
            total = total + (price or 0) * amount
            group.items[#group.items + 1] = { name = name or "?", amount = amount, id = id }
        end
    end
    for _, kind in ipairs(ORDER) do
        local group = byKind[kind]
        if group then
            table.sort(group.items, function(a, b)
                if a.amount ~= b.amount then return a.amount > b.amount end
                return a.id < b.id
            end)
            list[#list + 1] = group
        end
    end
    return list, total
end

local handlers = {
    PLAYER_LOGOUT = function(self) self:Settle() end,
    GET_ITEM_INFO_RECEIVED = function(self, id)
        if ns:Readable(id) and id and asked[id] then asked[id], self.dirty = nil, true end
    end,
    PLAYER_ENTERING_WORLD = function(self, login)
        local session = self:Session()
        if login then
            session.running, self.mark = false, nil
        elseif session.running then
            self.mark, self.last = self.mark or GetTime(), self.last or GetTime()
        end
    end,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if ns.character then ns:Try("Gather", handlers[event], Gather, ...) end
end)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

---------------------------------------------------------------------------
-- What the player sees, on the page of Professions.lua
---------------------------------------------------------------------------

-- Not while it is switched off
function Gather:SetEnabled(on)
    if enabled and not on then
        local session = self:Settle()
        session.running, self.mark = false, nil
    end
    enabled = on and true or false
end

function Gather:Redraw()
    self.dirty = false
    ns.ProfessionPage:Redraw()
end

function Gather:Update()
    local panel, session = self.panel, self:Settle()
    if not panel then return end
    local rate = self:Rate()
    local _, worth = self:Groups()
    panel.rate:SetText(rate and ns.TrackerParts.short(rate) or "--")
    panel.unit:SetText(session.running and (rate and L.gatherHour or L.gatherSoon) or session.paused and L.gatherPaused
        or session.time > 0 and L.gatherWaits or L.gatherReady)
    panel.values[1]:SetText(Parts.clock(session.time))
    panel.values[2]:SetText(ns.TrackerParts.short(session.gained))
    panel.values[3]:SetText(ns:Money(worth))
    panel.buttons[1]:SetText(session.running and L.goldPause or session.time > 0 and L.goldContinue or L.goldStart)
    panel.buttons[2]:SetText(L.goldReset)
end

function Gather:Draw(page)
    if self.panel then self.panel:SetShown(enabled) end
    if not enabled then return end
    page:Line(L.gather, page.styles.heading)
    if not self.panel then Parts.Panel(self, page.parent, { L.goldTime, L.gatherPieces, L.gatherWorth }) end
    Parts.Dress(self.panel, ns.Themes:GetActive(), page)
    self:Update()
    for i, group in ipairs((self:Groups())) do
        local names = {}
        for at = 1, math.min(NAMES, #group.items) do names[at] = group.items[at].amount .. " " .. group.items[at].name end
        local text = table.concat(names, ", ")
        if #group.items > NAMES then text = L.andMore:format(text, #group.items - NAMES) end
        page:Stat("+", L.gatherGroup:format(L.gatherKinds[group.kind], ns.TrackerParts.short(group.amount)),
            { { reason = text .. (group.worth > 0 and "  ·  " .. ns:Money(group.worth) or "") } }, i == 1 and 1 or 0.45)
    end
    page:Line(L.gatherNote, page.styles.note)
end
