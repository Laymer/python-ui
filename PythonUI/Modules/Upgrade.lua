-- Is an item better than what the player wears? An estimate from the stats that the game gives for both
-- items and the order of stats in Data/. How the numbers were chosen: docs/research/loot.md
--
--   ns:JudgeLoot(link, class, key, level)
--       { kind = "upgrade" }              clearly better, can be worn now
--       { kind = "later", level = 24 }    the same, but a few levels too early
--       { kind = "list" }                 on the gear list of the specialization, and below 60 not worse than what is worn
--       { kind = "sell", price = 1234 }   not better; what a vendor pays for one
--       nil                               nothing certain to say
--       nil, true                         the game is still loading the item, ask again
--   ns:ItemWorth(link, class, key, level, place)   a number to compare items for that place, nil if it cannot be told
local _, ns = ...

local SOON = 3          -- levels ahead
local CLEAR = 0.1       -- an upgrade is better by a tenth of the worn item
local OTHER = 0.35      -- stats that suit the role but are not in the list
local WEAPON, ARMOR = 2, 4
local DAGGER, SHIELD = 15, 6

---------------------------------------------------------------------------
-- What the stats are worth
---------------------------------------------------------------------------

-- Names in the lists of Data/. The first match of a line counts for it, each line may name several.
local NAMES = {
    { "strength", "str" }, { "agility", "agi" }, { "attack power", "ap" }, { "/ ap", "ap" }, { "intellect", "int" },
    { "spirit", "spi" }, { "stamina", "sta" }, { "healing power", "heal" }, { "spell power", "sp" }, { "spell damage", "sp" },
    { "mp5", "mp5" }, { "hit", "hit" }, { "crit", "crit" }, { "haste", "haste" }, { "expertise", "exp" }, { "pierc", "pen" },
    { "defense", "def" }, { "armor", "armor" }, { "dodge", "dodge" }, { "parry", "parry" }, { "block value", "bv" },
    { "block chance", "block" }, { "weapon d", "dps" }, { "wand dps", "wand" },
}

-- One point of each, measured in points of a main stat. Of those in PERCENT, one percent.
local WORTH = {
    str = 1, agi = 1, int = 1, spi = 1, sta = 1, ap = 0.5, sp = 0.9, heal = 0.5, mp5 = 2.5, armor = 0.03, def = 1.5, bv = 0.4,
    pen = 1, health = 0.08, mana = 0.05, dps = 3, wand = 1.5,
    hit = 12, crit = 12, haste = 10, exp = 12, dodge = 12, parry = 12, block = 5,
}
local PERCENT = { hit = true, crit = true, haste = true, exp = true, dodge = true, parry = true, block = true }
local RATING = 12 -- a number too high for percent is a rating: about this much for one percent

local function mod(name) return "ITEM_MOD_" .. name .. "_SHORT" end

local KEYS = {
    [mod("STRENGTH")] = "str", [mod("AGILITY")] = "agi", [mod("INTELLECT")] = "int", [mod("SPIRIT")] = "spi",
    [mod("STAMINA")] = "sta", [mod("ATTACK_POWER")] = "ap", [mod("SPELL_POWER")] = "power", [mod("SPELL_DAMAGE_DONE")] = "sp",
    [mod("SPELL_HEALING_DONE")] = "heal", [mod("MANA_REGENERATION")] = "mp5", [mod("POWER_REGEN0")] = "mp5",
    [mod("HIT_RATING")] = "hit", [mod("CRIT_RATING")] = "crit", [mod("HASTE_RATING")] = "haste",
    [mod("EXPERTISE_RATING")] = "exp", [mod("DEFENSE_SKILL_RATING")] = "def", [mod("DODGE_RATING")] = "dodge",
    [mod("PARRY_RATING")] = "parry", [mod("BLOCK_RATING")] = "block", [mod("BLOCK_VALUE")] = "bv",
    [mod("SPELL_PENETRATION")] = "pen", [mod("EXTRA_ARMOR")] = "armor", RESISTANCE0_NAME = "armor",
    [mod("HEALTH")] = "health", [mod("MANA")] = "mana", [mod("DAMAGE_PER_SECOND")] = "dps",
}
-- Only for one kind of attack
local MELEE = { [mod("HIT_MELEE_RATING")] = "hit", [mod("CRIT_MELEE_RATING")] = "crit", [mod("MELEE_ATTACK_POWER")] = "ap" }
local RANGED = { [mod("HIT_RANGED_RATING")] = "hit", [mod("CRIT_RANGED_RATING")] = "crit", [mod("RANGED_ATTACK_POWER")] = "ap" }
local SPELL = { [mod("HIT_SPELL_RATING")] = "hit", [mod("CRIT_SPELL_RATING")] = "crit" }

local HEALER = { HOLY = true, RESTORATION = true, DISCIPLINE = true }
local CASTER = { MAGE = true, WARLOCK = true, PRIEST = true, BALANCE = true, ELEMENTAL = true }
local SCHOOLS = {
    ARCANE = { "ARCANE" }, FIRE = { "FIRE" }, FROST = { "FROST" }, SHADOW = { "SHADOW" }, BALANCE = { "NATURE", "ARCANE" },
    ELEMENTAL = { "NATURE" }, AFFLICTION = { "SHADOW" }, DEMONOLOGY = { "SHADOW", "FIRE" }, DESTRUCTION = { "FIRE", "SHADOW" },
}
local ROLES = {
    healer = { "heal", "int", "spi", "mp5", "crit", "haste" },
    caster = { "sp", "int", "spi", "mp5", "crit", "hit", "haste", "pen" },
    fighter = { "str", "agi", "ap", "crit", "hit", "haste", "exp" },
    tank = { "str", "agi", "ap", "hit", "exp", "def", "dodge", "parry", "block", "bv", "armor" },
}

-- The list of the player's level, or of the nearest one: Restoration Shamans have none before 60.
local function entryFor(class, key, level)
    local entries = (ns.Stats[class] or {})[key]
    if not entries then return end
    local chosen = ns.slot and ns.slot.variants and ns.slot.variants[key .. (level >= 60 and ":60" or ":leveling")]
    local first
    for _, entry in ipairs(entries) do
        if level >= entry.minLevel and level <= entry.maxLevel then
            if entry.variant == chosen then return entry end
            first = first or entry
        end
    end
    return first or entries[1]
end

-- { stat -> weight }: 1 for the first line of the list, less for each one after it
function ns:StatWeights(class, key, level)
    local entry = entryFor(class, key, level)
    if not entry then return end
    local weights = {}
    for i, line in ipairs(entry.stats) do
        line = line:lower()
        for _, name in ipairs(NAMES) do
            if line:find(name[1], 1, true) then weights[name[2]] = weights[name[2]] or 1 / (1 + 0.25 * (i - 1)) end
        end
    end
    local role = key == "PROTECTION" and "tank" or HEALER[key] and "healer" or (CASTER[class] or CASTER[key]) and "caster" or "fighter"
    for _, stat in ipairs(ROLES[role]) do weights[stat] = weights[stat] or OTHER end
    weights.sta = weights.sta or OTHER
    weights.armor = weights.armor or OTHER
    weights.health = weights.sta
    weights.mana = weights.int
    if role == "fighter" or role == "tank" then
        weights.ap = math.max(weights.ap, weights.str, weights.agi)
        weights.dps = 1
    else
        weights.dps = nil
        weights.wand = weights.wand or OTHER
    end
    weights.role = role
    return weights
end

-- What a table of the game's stats is worth, and whether it holds something that cannot be weighed
local function weigh(stats, weights, class, key, dps)
    local sum, odd = 0, false
    local own = class == "HUNTER" and RANGED or weights.dps and MELEE or SPELL
    for name, amount in pairs(stats) do
        if not (ns:Readable(amount) and type(amount) == "number") then return end
        local stat = KEYS[name] or own[name]
        local worth
        if stat == "power" then
            worth = math.max((weights.sp or 0) * WORTH.sp, (weights.heal or 0) * WORTH.heal)
        elseif stat == "dps" then
            worth = dps
        elseif stat then
            if PERCENT[stat] and amount >= 5 then amount = amount / RATING end
            worth = (weights[stat] or 0) * WORTH[stat]
        else
            for _, school in ipairs(SCHOOLS[key] or {}) do
                if name == mod(school .. "_DAMAGE_DONE") then worth = (weights.sp or 0) * WORTH.sp end
            end
            -- Resistances, skills and the like: good for somebody, but not to be weighed.
            odd = odd or not worth and not (MELEE[name] or RANGED[name] or SPELL[name])
        end
        sum = sum + amount * (worth or 0)
    end
    return sum, odd
end

---------------------------------------------------------------------------
-- What the class can wear
---------------------------------------------------------------------------

local HEAVIEST = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local RELICS = { [7] = "PALADIN", [8] = "DRUID", [9] = "SHAMAN" }
local SHIELDS = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local WEAPONS = {}
for class, list in pairs({
    WARRIOR = "0 1 2 3 4 5 6 7 8 10 13 15 16 18", PALADIN = "0 1 4 5 6 7 8", HUNTER = "0 1 2 3 6 7 8 10 13 15 16 18",
    ROGUE = "0 2 3 4 7 13 15 16 18", PRIEST = "4 10 15 19", SHAMAN = "0 1 4 5 10 13 15", MAGE = "7 10 15 19",
    WARLOCK = "7 10 15 19", DRUID = "4 5 6 10 13 15",
}) do
    WEAPONS[class] = {}
    for kind in list:gmatch("%d+") do WEAPONS[class][tonumber(kind)] = true end
end
local DUAL = { WARRIOR = true, ROGUE = true, HUNTER = true, ENHANCEMENT = true }

-- true: right for the class, false: never, nil: possible, but lighter than what it should wear
local function suits(class, level, kind, sort, where)
    if kind == WEAPON then return WEAPONS[class][sort] or false end
    if RELICS[sort] then return RELICS[sort] == class end
    if sort == SHIELD then return SHIELDS[class] or false end
    if sort < 1 or sort > 4 or where == "INVTYPE_CLOAK" then return true end
    local heaviest = HEAVIEST[class]
    if sort > heaviest then return false end
    if sort == heaviest or heaviest >= 3 and level < 40 and sort == heaviest - 1 then return true end
end

local PLACES = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 }, INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_WEAPON = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

local function info(link)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not get then return end
    local name, _, quality, _, least, _, _, _, where, _, price, kind, sort = get(link)
    for _, value in pairs({ name or false, quality or false, least or false, where or false, price or false, kind or false, sort or false }) do
        if not ns:Readable(value) then return end
    end
    if not name then return nil, true end
    return { link = link, name = name, quality = quality, least = least or 0, where = where, price = price or 0, kind = kind, sort = sort }
end

local function effect(link)
    local spell = C_Item.GetItemSpell and C_Item.GetItemSpell(link)
    return not ns:Readable(spell) or spell ~= nil
end

-- The damage of a weapon counts where the class attacks with it.
local function damage(weights, class, place, sort)
    if place == 18 then
        if class == "HUNTER" then return WORTH.dps end
        return sort == 19 and (weights.wand or 0) * WORTH.wand or 0.1
    end
    local worth = (weights.dps or 0) * WORTH.dps
    if class == "HUNTER" then worth = worth * 0.15 end
    return place == 17 and worth / 2 or worth
end

-- What is worn in a place: worth, item. An empty place is worth nothing. nil: cannot be told.
local function worn(place, weights, class, key)
    local link = GetInventoryItemLink("player", place)
    if not ns:Readable(link) then return end
    if not link then return 0 end
    local item = info(link)
    local stats = C_Item.GetItemStats((link:gsub("(item:%d+):%d*", "%1:", 1))) -- without its enchant
    if not item or not ns:Readable(stats) or type(stats) ~= "table" then return end
    local worth = weigh(stats, weights, class, key, damage(weights, class, place, item.sort))
    return worth, item
end

-- "better", "worse" or nil if that would be a guess
-- and then by how much it is better, and what is worn is worth
local function compare(item, weights, class, key)
    local places = PLACES[item.where]
    if not places or item.where == "INVTYPE_TRINKET" or item.where == "INVTYPE_RELIC" then return end
    local stats = C_Item.GetItemStats(item.link)
    if not ns:Readable(stats) or type(stats) ~= "table" then return end

    local _, main = worn(16, weights, class, key)
    local offWorth, off = worn(17, weights, class, key)
    local two = main and main.where == "INVTYPE_2HWEAPON"
    if item.where == "INVTYPE_WEAPON" and (DUAL[class] or DUAL[key]) and off and off.kind == WEAPON then places = { 16, 17 } end
    if item.where == "INVTYPE_2HWEAPON" then
        if key == "PROTECTION" then return end
    elseif two and (places[1] == 16 or places[1] == 17) then
        return -- half of a pair against a two-hander
    end

    local best, base, against
    for _, place in ipairs(places) do
        local have, old = worn(place, weights, class, key)
        local new, odd = weigh(stats, weights, class, key, damage(weights, class, place, item.sort))
        if not have or not new then return end
        if item.where == "INVTYPE_2HWEAPON" then
            if not offWorth then return end
            have = have + offWorth
        end
        -- A rogue whose attacks need a dagger, or must not have one, keeps that kind in the main hand.
        local swap = class == "ROGUE" and place == 16 and old and (old.sort == DAGGER) ~= (item.sort == DAGGER)
        if not swap and (not best or new - have > best) then best, base, against, item.odd = new - have, have, old, odd end
    end
    if not best then return end
    if best >= math.max(1, base * CLEAR) then
        if against and effect(against.link) then return end
        return "better", best, base
    end
    if best <= 0 and not item.odd and not effect(item.link) then return "worse" end
end

function ns:ItemWorth(link, class, key, level, place)
    if not (C_Item and C_Item.GetItemStats and self:Readable(link) and type(link) == "string") then return end
    local weights, item = self:StatWeights(class, key, level), info(link)
    if not (weights and item) then return end
    local stats = C_Item.GetItemStats((link:gsub("(item:%d+):%d*", "%1:", 1))) -- without its enchant
    if not self:Readable(stats) or type(stats) ~= "table" then return end
    return (weigh(stats, weights, class, key, damage(weights, class, place, item.sort)))
end

---------------------------------------------------------------------------
-- The verdict
---------------------------------------------------------------------------

local lists = {}
local function onList(item, class, key)
    local spec = (ns.Gear.classes[class] or {})[key]
    if not spec then return false end
    local id = class .. key
    local list = lists[id]
    if not list then
        list = {}
        for _, mode in pairs(spec) do
            for _, text in pairs(mode) do
                for number in text:gmatch("%d+") do
                    list[tonumber(number)] = true
                    list[ns.Gear.items[tonumber(number)]:match("^[^|]*")] = true
                end
            end
        end
        lists[id] = list
    end
    if not (list[item.name] or list[tonumber(item.link:match("item:(%d+)")) or 0]) then return false end
    for _, place in ipairs(PLACES[item.where] or {}) do
        local link = GetInventoryItemLink("player", place)
        local have = ns:Readable(link) and link and info(link)
        if have and have.name == item.name then return false end -- worn already
    end
    return true
end

function ns:JudgeLoot(link, class, key, level)
    if not (self:Readable(link) and type(link) == "string" and self:Readable(level) and type(level) == "number") then return end
    if not (C_Item and C_Item.GetItemStats and GetInventoryItemLink and HEAVIEST[class]) then return end
    local item, wait = info(link)
    if not item then return nil, wait end
    local sell = item.price > 0 and { kind = "sell", price = item.price } or nil
    if item.quality == 0 then return sell end
    if (item.kind ~= WEAPON and item.kind ~= ARMOR) or not PLACES[item.where] then return end

    local id = tonumber(link:match("item:(%d+)"))
    local usable = id and C_PlayerInfo and C_PlayerInfo.CanUseItem and C_PlayerInfo.CanUseItem(id)
    usable = self:Readable(usable) and usable or false
    local fits = suits(class, level, item.kind, item.sort, item.where)
    if fits == false and not usable then return sell end

    local weights = self:StatWeights(class, key, level)
    local verdict, gain, base
    if weights then verdict, gain, base = compare(item, weights, class, key) end
    if verdict == "better" and fits then
        if usable then return { kind = "upgrade", gain = gain, base = base } end
        if item.least > level and item.least <= level + SOON then return { kind = "later", level = item.least, gain = gain, base = base } end
    end
    -- While leveling, what is worn may be better than the list. At 60 the list knows more than an estimate: sets, for example.
    if (verdict ~= "worse" or level >= 60) and onList(item, class, key) then return { kind = "list" } end
    if verdict == "worse" then return sell end
end

-- The rewards of a quest to choose from: { { link=, count= } or false, ... }
--   { index, gain = percent or nil for an empty place, level = when it can be worn, if not now }, or nil
--   { index, price } for the one that a vendor pays most for, nil when they are all worth the same or nothing
--   true: the game is still loading one of them
function ns:JudgeRewards(list, class, key, level)
    local best, sell, wait, least = nil, nil, false, nil
    for i, reward in ipairs(list) do
        if reward then
            local verdict, more = self:JudgeLoot(reward.link, class, key, level)
            local item, loading = info(reward.link)
            wait = wait or more == true or loading == true
            if verdict and verdict.gain then
                local now = verdict.kind == "upgrade"
                if not best or now and not best.now or now == best.now and verdict.gain > best.by then
                    best = { index = i, now = now, by = verdict.gain, level = not now and verdict.level or nil,
                        gain = verdict.base >= 1 and math.min(999, math.floor(verdict.gain / verdict.base * 100 + 0.5)) or nil }
                end
            end
            local price = item and item.price * (reward.count or 1) or 0
            if item then least = math.min(least or price, price) end
            if price > 0 and (not sell or price > sell.price) then sell = { index = i, price = price } end
        end
    end
    if sell and least == sell.price then sell = nil end
    return best, sell, wait
end

-- 12345 -> "1g 23s"
function ns:Money(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    if gold > 0 then return silver > 0 and ("%dg %ds"):format(gold, silver) or ("%dg"):format(gold) end
    copper = copper % 100
    if silver > 0 then return copper > 0 and ("%ds %dc"):format(silver, copper) or ("%ds"):format(silver) end
    return ("%dc"):format(copper)
end
