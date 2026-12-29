-- The enchant page of the window: the best enchant for every slot of the specialization, next to what
-- the worn piece has now.
local _, ns = ...
local L = ns.L
local gear = ns.GearPage
local page = setmetatable({ id = "enchants", title = L.enchants, tab = "Enchants" }, { __index = gear })
ns.EnchantPage = page

local ICON, TEXT = 24, 34
local SMALL = { font = "GameFontHighlightSmall", x = TEXT }
local DIM = { font = "GameFontHighlightSmall", x = TEXT, dim = 0.7 }
local GOOD = { font = "GameFontHighlightSmall", x = TEXT, color = "accent" }
local NAME = { font = "GameFontNormal", color = "accent", x = TEXT }
local PLACES = { head = 1, neck = 2, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10, legs = 7, feet = 8,
    main = 16, off = 17, two = 16, ranged = 18 }
local SOURCE = "https://www.method.gg/wow-forever/class-guides"

-- One list as { slot -> { best, other } }
function ns:EnchantList(class, key, mode)
    local spec = (self.Enchants.classes[class] or {})[key]
    local text = spec and spec[mode]
    if not text then return end
    local list, at = {}, 0
    for place in (text .. ","):gmatch("([^,]*),") do
        at = at + 1
        local best, other = place:match("^(s?%d+)/?(s?%d*)$")
        if best then list[self.Enchants.slots[at]] = { best, other ~= "" and other or nil } end
    end
    return list
end

local function describe(id)
    return ns.Enchants.names[id]:match("^([^|]+)|([^|]+)|?(.*)$")
end

-- The green line of the game's own tooltip, in the player's language
local function lineOf(place)
    local kind = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent
    if not (kind and C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return end
    local data = C_TooltipInfo.GetInventoryItem("player", place)
    if not (ns:Readable(data) and type(data) == "table" and type(data.lines) == "table") then return end
    for _, line in ipairs(data.lines) do
        if ns:Readable(line.type) and line.type == kind and ns:Readable(line.leftText) and type(line.leftText) == "string" then
            return line.leftText
        end
    end
end

-- nil: nothing worn there, false: no enchant, otherwise what the piece has
local function current(place)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", place)
    if not (ns:Readable(link) and type(link) == "string") then return end
    local id = tonumber(link:match("item:%d+:(%d*)"))
    if not id or id == 0 then return false end
    local ok, text = pcall(lineOf, place)
    return ok and text and L.enchantNow:format(text) or L.enchantOther
end

local function twoHanded()
    local id = GetInventoryItemID and GetInventoryItemID("player", 16)
    if not (ns:Readable(id) and id and C_Item and C_Item.GetItemInfoInstant) then return end
    local where = select(4, C_Item.GetItemInfoInstant(id))
    return where == "INVTYPE_2HWEAPON"
end

function page:Enchant(slot, choice, now)
    local top, y = self.y, self.y + 4
    local name, effect, kind = describe(choice[1])
    y = y + self:Text(slot == "off" and L.enchantShield or L.gearSlots[slot], DIM, y) + 1
    y = y + self:Text(name, NAME, y) + 1
    y = y + self:Text(effect .. (kind ~= "" and " (" .. kind:lower() .. ")" or ""), SMALL, y) + 1
    if choice[2] then
        local other, does = describe(choice[2])
        y = y + self:Text(L.gearAlso:format(other) .. ": " .. does, DIM, y) + 1
    end
    if now ~= nil then y = y + self:Text(now or L.enchantNone, now and GOOD or DIM, y) + 1 end
    local height = math.max(ICON + 10, y + 3 - top)
    self:Card(top, height, now and 0.3 or 1)
    local spell = choice[1]:match("^s(%d+)$")
    self:Spot(spell and "spell:" .. spell or tonumber(choice[1]), top, height)
    self.y = top + height + 3
end

function page:Draw(level)
    self:Line(L.enchants, self.styles.heading)
    local spec = (ns.Enchants.classes[self.class] or {})[self.key]
    if not spec then return self:Line(L.pickSpec, self.styles.note) end

    -- The bear or cat of the gear page is meant here as well.
    local db = ns.SpecWindow.db
    local mode = spec.tank and db.gearMode == "tank" and "tank" or "best"
    if spec.tank then
        self:Choose({ { value = "best", label = L.enchantModes.cat }, { value = "tank", label = L.enchantModes.tank } }, mode,
            function(value) db.gearMode = value == "tank" and "tank" or "pve" end)
        self.y = self.y + 3
    end

    local list, two = ns:EnchantList(self.class, self.key, mode), twoHanded()
    local cards, done, total = {}, 0, 0
    for _, slot in ipairs(ns.Enchants.slots) do
        if list[slot] then
            local now = current(PLACES[slot])
            if slot == "two" and not two or slot == "main" and two then now = nil end -- the other kind of weapon
            if now ~= nil then
                total = total + 1
                if now then done = done + 1 end
            end
            cards[#cards + 1] = { slot, list[slot], now }
        end
    end
    if total > 0 then self:Line(L.enchantDone:format(done, total), self.styles.note) end
    if level < 60 then self:Line(L.enchantAim, self.styles.note) end
    self.y = self.y + 2
    for _, card in ipairs(cards) do self:Enchant(unpack(card, 1, 3)) end
    self:Source(ns.Enchants.date, ns.Enchants.gameVersion, { SOURCE })
end

ns.SpecWindow:RegisterModule(page)
