-- The gear page of the window: a recommended item for every slot, compared with what the player wears. Below
-- level 60 the best for the exact level (Data/Leveling.lua), at 60 for dungeons and raids or against players.
local _, ns = ...
local L = ns.L
local base = ns.StatPriority
local gear = setmetatable({ id = "gearUpgrades", title = L.gear, tab = "Gear" }, { __index = base })
ns.GearPage = gear

local ICON, TEXT = 24, 34
local SMALL = { font = "GameFontHighlightSmall", x = TEXT }
local DIM = { font = "GameFontHighlightSmall", x = TEXT, dim = 0.7 }
local GOOD = { font = "GameFontHighlightSmall", x = TEXT, color = "accent" }

-- Places of the character window that count for a slot
local PLACES = {
    head = { 1 }, neck = { 2 }, shoulder = { 3 }, back = { 15 }, chest = { 5 }, wrist = { 9 }, hands = { 10 },
    waist = { 6 }, legs = { 7 }, feet = { 8 }, ring1 = { 11, 12 }, ring2 = { 12, 11 }, trinket1 = { 13, 14 },
    trinket2 = { 14, 13 }, main = { 16 }, off = { 17 }, two = { 16 }, ranged = { 18 },
}
gear.PLACES = PLACES
local STAGES = { "first", "last" }
local SOURCES = {
    pve = { first = "https://www.method.gg/wow-forever/class-guides", last = "https://wowtbc.gg/warcraftforever/bis-list/" },
    pvp = { first = "https://foreverbattlegrounds.com/gearing/", last = "https://foreverbattlegrounds.com/gearing/" },
}
SOURCES.tank = SOURCES.pve
local PLANNER = "https://www.wowhead.com/forever/gear-planner"
local AHEAD, MOST = 5, 5 -- levels to look ahead, and how many lines of it

local function itemInfo(item)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not get then return end
    return get(item)
end

-- One list as { slot -> item }, for the faction of the player.
function ns:GearList(class, key, mode, stage)
    local spec = (self.Gear.classes[class] or {})[key]
    local text = spec and spec[mode] and spec[mode][stage]
    if not text then return end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local horde = self:Readable(faction) and faction == "Horde"
    local list, at = {}, 0
    for place in (text .. ","):gmatch("([^,]*),") do
        at = at + 1
        local alliance, other = place:match("^(%d+)/?(%d*)$")
        if alliance then list[self.Gear.slots[at]] = tonumber(horde and other ~= "" and other or alliance) end
    end
    return list
end

-- The picks for one level: { slot -> item }, { slot -> item from the auction house }, and what comes in the
-- next levels: { { level, slot, item }, ... }
function ns:LevelGear(class, key, level)
    local spec = (self.Leveling.classes[class] or {})[key]
    if not spec then return end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local horde = self:Readable(faction) and faction == "Horde"
    local list, also, coming, at = {}, {}, {}, 0
    local other = (spec[2] .. ";"):gmatch("([^;]*);")
    for text in (spec[1] .. ";"):gmatch("([^;]*);") do
        at = at + 1
        local theirs, slot = other(), self.Leveling.slots[at]
        if horde and theirs ~= "=" then text = theirs end
        for from, item, second in text:gmatch("(%d+):(%d+)%+?(%d*)") do
            from, item = tonumber(from), tonumber(item)
            if from <= level then
                list[slot], also[slot] = item > 0 and item or nil, tonumber(second)
            elseif from <= level + AHEAD and item > 0 and item ~= list[slot] then
                coming[#coming + 1] = { from, slot, item, at = at }
                break
            end
        end
    end
    table.sort(coming, function(a, b)
        if a[1] ~= b[1] then return a[1] < b[1] end
        return a.at < b.at
    end)
    return list, also, coming
end

-- "Name|source"
local function entry(item)
    return ns.Gear.items[item] or ns.Leveling.items[item]
end

function gear:Name(item)
    local name, _, quality = itemInfo(item)
    if not name then self.waiting[item] = true end
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    self.colors.quality = color and { color.r, color.g, color.b } or self.colors.text
    return name or entry(item):match("^[^|]*")
end

local function origin(item)
    local text = entry(item):match("|(.*)$")
    return text ~= "" and text or nil
end

-- What the player wears: { place -> { id, name, level, link, two = true for a two-hander } }
local function worn()
    local list = {}
    for place = 1, 18 do
        local id = GetInventoryItemID and GetInventoryItemID("player", place)
        if ns:Readable(id) and id then
            local link = GetInventoryItemLink and GetInventoryItemLink("player", place)
            if not ns:Readable(link) then link = nil end
            local name, _, _, level, _, _, _, _, where = itemInfo(link or id)
            if not name then gear.waiting[id] = true end
            local exact = link and C_Item and C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
            list[place] = { id = id, name = name, level = exact or level, link = link, two = ns:Readable(where) and where == "INVTYPE_2HWEAPON" }
        end
    end
    return list
end

-- Some items exist with two numbers, so the name counts as well.
-- Returns the place. used: places that count for another slot already, so one ring never counts twice.
local function wears(equipped, slot, item, used)
    if not item then return end
    local name = itemInfo(item)
    for _, place in ipairs(PLACES[slot]) do
        local have = equipped[place]
        if have and not used[place] and (have.id == item or name and have.name == name) then return place end
    end
end

local TWIN = { ring1 = "ring2", ring2 = "ring1", trinket1 = "trinket2", trinket2 = "trinket1" }

-- { slot -> "worn" or "ahead" }, { place -> true }. better: a list whose items count as well.
local function match(equipped, slots, list, better)
    local states, used = {}, {}
    for _, step in ipairs({ { list, "worn" }, { better, "ahead" } }) do
        for _, slot in ipairs(slots) do
            local place = list[slot] and not states[slot] and (wears(equipped, slot, step[1][slot], used)
                or step[2] == "ahead" and TWIN[slot] and wears(equipped, slot, step[1][TWIN[slot]], used))
            if place then states[slot], used[place] = step[2], true end
        end
    end
    return states, used
end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

function gear:Create(parent)
    base.Create(self, parent)
    self.choices, self.icons, self.spots, self.waiting = {}, {}, {}, {}
    local events = CreateFrame("Frame", nil, parent)
    events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    pcall(events.RegisterUnitEvent, events, "UNIT_INVENTORY_CHANGED", "player") -- also a new enchant
    events:SetScript("OnEvent", function(_, event, item, success)
        -- An item that cannot be loaded would be asked for again with every drawing.
        if event == "GET_ITEM_INFO_RECEIVED" and (success == false or not (ns:Readable(item) and item and self.waiting[item])) then return end
        self:Later()
    end)
end

-- Many items arrive at once: one new drawing for all of them.
function gear:Later()
    if self.queued then return end
    self.queued = true
    C_Timer.After(0.2, function()
        self.queued = false
        if self.key then self:Redraw(true) end
    end)
end

function gear:Redraw(keepPlace)
    self:Refresh(self.class, self.key)
    local window = ns.SpecWindow
    local open = window.modules[window.selected]
    if not (open and open.module == self and window.theme) then return end
    window:Layout(not keepPlace)
end

-- A row of small buttons. options: { { value =, label = }, ... }
function gear:Choose(options, selected, pick)
    local gap = 3
    local width = (ns.SpecWindow.CONTENT + gap) / #options - gap
    local r, g, b = unpack(self.colors.accent)
    for i, option in ipairs(options) do
        self.h = self.h + 1
        local button = self.choices[self.h]
        if not button then
            button = CreateFrame("Button", nil, self.parent)
            button.ground = button:CreateTexture(nil, "BACKGROUND")
            button.ground:SetAllPoints()
            button.shine = button:CreateTexture(nil, "HIGHLIGHT")
            button.shine:SetAllPoints()
            button.shine:SetColorTexture(1, 1, 1, 0.1)
            button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            button.label:SetPoint("CENTER")
            self.choices[self.h] = button
        end
        local on = option.value == selected
        button:SetSize(width, 18)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", self.parent, "TOPLEFT", (i - 1) * (width + gap), -self.y)
        button.ground:SetColorTexture(r, g, b, on and 0.35 or 0.08)
        button.label:SetText(option.label)
        button.label:SetTextColor(unpack(on and { r, g, b, 1 } or self.colors.text))
        button:SetScript("OnClick", function()
            pick(option.value)
            self:Redraw()
        end)
        button:Show()
    end
    self.y = self.y + 21
end

-- Shows the game's own tooltip. With the usual keys, a click links or tries on the item.
-- item: a number, or "spell:123"
function gear:Spot(item, y, height)
    self.s = self.s + 1
    local spot, icon = self.spots[self.s], self.icons[self.s]
    if not spot then
        spot, icon = CreateFrame("Button", nil, self.parent), self.parent:CreateTexture(nil, "ARTWORK")
        icon:SetSize(ICON, ICON)
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        spot:SetScript("OnEnter", function()
            GameTooltip:SetOwner(spot, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(type(spot.item) == "string" and spot.item or "item:" .. spot.item)
            GameTooltip:Show()
        end)
        spot:SetScript("OnLeave", function() GameTooltip:Hide() end)
        spot:SetScript("OnClick", function()
            if type(spot.item) == "string" then return end
            local _, link = itemInfo(spot.item)
            if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
        end)
        self.spots[self.s], self.icons[self.s] = spot, icon
    end
    spot.item = item
    spot:ClearAllPoints()
    spot:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, -y)
    spot:SetSize(ns.SpecWindow.CONTENT, height)
    spot:Show()
    local spell = type(item) == "string" and tonumber(item:match("%d+"))
    local picture
    if spell then picture = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell)
    else picture = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item) end
    icon:SetTexture(picture or "Interface\\Icons\\INV_Misc_QuestionMark")
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 6, -y - 5)
    icon:Show()
end

function gear:Item(slot, item, also, have, state)
    local top, y = self.y, self.y + 4
    y = y + self:Text(L.gearSlots[slot], DIM, y) + 1
    y = y + self:Text(self:Name(item), { font = "GameFontNormal", color = "quality", x = TEXT }, y) + 1
    if state == "worn" then
        y = y + self:Text(L.gearWorn, GOOD, y) + 1
    else
        local from = origin(item)
        if from then y = y + self:Text(from, SMALL, y) + 1 end
        if state == "ahead" then
            y = y + self:Text(L.gearAhead, GOOD, y) + 1
        else
            if also then
                local source = origin(also)
                y = y + self:Text(L.gearAlso:format(self:Name(also)) .. (source and ": " .. source or ""), DIM, y) + 1
            end
            if have and have.name then
                local level = type(have.level) == "number" and L.gearLevel:format(have.level) or ""
                y = y + self:Text(L.gearNow:format(have.name) .. level, DIM, y) + 1
            end
        end
    end
    local height = math.max(ICON + 10, y + 3 - top)
    self:Card(top, height, (state == "worn" or state == "ahead") and 0.3 or 1)
    self:Spot(item, top, height)
    self.y = top + height + 3
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------

function gear:Draw(level)
    self:Line(L.gear, self.styles.heading)
    local spec = (ns.Gear.classes[self.class] or {})[self.key]
    if not spec then return self:Line(L.pickSpec, self.styles.note) end

    local db = ns.SpecWindow.db
    if level >= 1 and level < 60 and ns.Leveling.classes[self.class][self.key] then
        self:Choose({ { value = false, label = L.gearNowLevel:format(level) }, { value = true, label = L.gearNow60 } }, db.gearGoal,
            function(value) db.gearGoal = value end)
        if not db.gearGoal then return self:DrawLevel(level) end
    end
    local mode = spec[db.gearMode] and db.gearMode or "pve"
    local stage = db.gearStage == "last" and "last" or "first"
    local modes = {}
    for _, value in ipairs({ "pve", "tank", "pvp" }) do
        if spec[value] then
            modes[#modes + 1] = { value = value, label = L.gearModes[value == "pve" and spec.tank and "cat" or value] }
        end
    end
    local stages = {}
    for i, value in ipairs(STAGES) do stages[i] = { value = value, label = L.gearStages[mode == "pvp" and "pvp" or "pve"][value] } end
    self:Choose(modes, mode, function(value) db.gearMode = value end)
    self:Choose(stages, stage, function(value) db.gearStage = value end)
    self.y = self.y + 3

    local list, equipped = ns:GearList(self.class, self.key, mode, stage), worn()
    local later = stage == "first" and ns:GearList(self.class, self.key, mode, "last") or {}
    local also = ns:GearList(self.class, self.key, mode, stage == "first" and "also" or "none") or {}
    local states, used = match(equipped, ns.Gear.slots, list, later)
    local two = states.two or wears(equipped, "two", later.two, {})
    self:Cards(ns.Gear.slots, list, also, equipped, states, used, two, level < 60 and L.gearAim)
    self:Source(ns.Gear.date, ns.Gear.gameVersion, { SOURCES[mode][stage] })
end

function gear:Cards(slots, list, also, equipped, states, used, two, note)
    local cards, done, total = {}, 0, 0
    for _, slot in ipairs(slots) do
        local item = list[slot]
        if item then
            local state, place = states[slot], PLACES[slot][1]
            if not state and used[place] then place = PLACES[slot][2] or place end -- the other ring
            cards[#cards + 1] = { slot, item, also[slot] ~= item and also[slot] or nil, equipped[place], state }
            -- A two-hander stands for both hands.
            if slot ~= "two" or not list.main then
                total = total + 1
                if state or two and (slot == "main" or slot == "off") then done = done + 1 end
            end
        end
    end
    self:Line(L.gearDone:format(done, total), self.styles.note)
    if note then self:Line(note, self.styles.note) end
    self.y = self.y + 2
    for _, card in ipairs(cards) do self:Item(unpack(card, 1, 5)) end
end

-- The player often has something as good that no list knows, such as a green item with a random suffix.
function gear:Judge(level, list, equipped, states, used)
    local function value(item, place)
        local link = type(item) == "table" and item.link
        if type(item) == "number" then link = select(2, itemInfo(item)) end
        return link and ns:ItemWorth(link, self.class, self.key, level, place)
    end
    local weapon = equipped[16]
    if list.two and not states.two then
        local new, main, off = value(list.two, 16), value(weapon, 16), value(equipped[17], 17)
        if new and main and main + (off or 0) >= new then states.two = "ahead" end
    elseif list.main and weapon and weapon.two then
        local have, main, off = value(weapon, 16), value(list.main, 16), list.off and value(list.off, 17) or 0
        if have and main and off and have >= main + off then states.main, states.off = "ahead", "ahead" end
    end
    for _, slot in ipairs(ns.Leveling.slots) do
        local pair = slot == "main" or slot == "off"
        if list[slot] and not states[slot] and slot ~= "two" and not (pair and weapon and weapon.two) then
            for _, place in ipairs(PLACES[slot]) do
                local have, new = not used[place] and value(equipped[place], place), value(list[slot], place)
                if have and new and have >= new then
                    states[slot], used[place] = "ahead", true
                    break
                end
            end
        end
    end
end

function gear:DrawLevel(level)
    self.y = self.y + 3
    local list, also, coming = ns:LevelGear(self.class, self.key, level)
    local equipped, slots = worn(), ns.Leveling.slots
    local states, used = match(equipped, slots, list, {})
    self:Judge(level, list, equipped, states, used)
    self:Cards(slots, list, also, equipped, states, used, nil, L.gearLevelNote)
    if #coming > 0 then
        self.y = self.y + 4
        self:Line(L.gearNext, self.styles.heading)
        for i = 1, math.min(#coming, MOST) do
            local from, slot, item = unpack(coming[i], 1, 3)
            self:Line(L.gearNextLine:format(from, self:Name(item), L.gearSlots[slot]), self.styles.small)
        end
    end
    self:Source(ns.Leveling.date, ns.Leveling.gameVersion, { PLANNER })
end

function gear:Refresh(class, key)
    for _, pool in ipairs({ self.choices, self.icons, self.spots }) do
        for _, part in ipairs(pool) do part:Hide() end
    end
    self.h, self.s, self.waiting = 0, 0, {}
    base.Refresh(self, class, key)
end

ns.SpecWindow:RegisterModule(gear)
