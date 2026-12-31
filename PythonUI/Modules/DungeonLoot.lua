-- Which items of the gear lists (Data/Gear.lua, Data/Leveling.lua) come from the dungeon where the player is.
-- The lists say it in words, such as "Isalien, Dire Maul East" or "Drops in Uldaman".
local _, ns = ...

local Loot = {}
ns.DungeonLoot = Loot

-- Other names of the dungeons in Data/Quests.lua, and the raids
local ALSO = {
    ["Hall of Thanes"] = { "The Hall of Thanes" }, ["Excavation Site"] = { "Excavation Site: Wetlands" },
    ["Sunken Temple"] = { "The Temple of Atal'Hakkar" },
}
local RAIDS = { "Hyjal Summit", "Barrow Deeps", "Onyxia's Lair" }
-- By the number of the map, in case the game writes the name in another way
local IDS = {
    [389] = "Ragefire Chasm", [36] = "The Deadmines", [43] = "Wailing Caverns", [33] = "Shadowfang Keep", [48] = "Blackfathom Deeps",
    [34] = "The Stockade", [47] = "Razorfen Kraul", [90] = "Gnomeregan", [189] = "Scarlet Monastery", [129] = "Razorfen Downs",
    [70] = "Uldaman", [209] = "Zul'Farrak", [349] = "Maraudon", [109] = "Sunken Temple", [230] = "Blackrock Depths",
    [229] = "Blackrock Spire", [429] = "Dire Maul", [329] = "Stratholme", [289] = "Scholomance", [249] = "Onyxia's Lair",
}
-- Bosses that a list names without the dungeon
local HOME = { ["Kirtonos the Herald"] = "Scholomance", ["Ok'thor the Breaker"] = "Blackrock Depths" }
-- What is left of a source besides the boss
local WORDS = { "undead side", "living side", "Service Gate", "Shared Boss Loot", "Mini%-Bosses", "Drops in", "Multiple", "Bosses", "Drop$",
    "Leatherworking.*", "Tailoring.*", "Blacksmithing.*", "Auction House.*" }

local function plain(name) return (name:lower():gsub("^the ", "")) end

local function names(dungeon)
    local list = { dungeon }
    for _, other in ipairs(ALSO[dungeon] or {}) do table.insert(list, 1, other) end -- the longer one first
    return list
end

-- The name of a dungeon as in the lists, nil: none that is known
function Loot:Known(id, name)
    local all = {}
    for _, dungeon in ipairs(ns.Quests.dungeons) do all[#all + 1] = dungeon[1] end
    for _, raid in ipairs(RAIDS) do all[#all + 1] = raid end
    name = plain(name)
    for _, dungeon in ipairs(all) do
        for _, other in ipairs(names(dungeon)) do if name:find(plain(other), 1, true) then return dungeon end end
    end
    return IDS[id]
end

-- The other way round: the number of the map of a dungeon
function Loot:Map(name)
    local known = self:Known(nil, name)
    for id, dungeon in pairs(IDS) do if known and dungeon == known then return id end end
end

-- true and the boss if the lists name one, false: from somewhere else. Rewards of quests do not count.
function Loot:From(source, dungeon)
    if HOME[source] == dungeon then return true, source end
    for part in (source .. " / "):gmatch("(.-) / ") do
        if not part:lower():find("quest", 1, true) then
            for _, name in ipairs(names(dungeon)) do
                local first, last = part:find(name, 1, true)
                if first then
                    local before, after = part:sub(1, first - 1):gsub("Lower $", ""):gsub("Upper $", ""), part:sub(last + 1)
                    after = after:gsub("^ East", ""):gsub("^ West", ""):gsub("^ North", ""):gsub("^ Arena", "")
                    local boss = before .. after
                    for _, word in ipairs(WORDS) do boss = boss:gsub(word, "") end
                    boss = boss:gsub("[()]", ""):gsub("^[%s,]+", ""):gsub("[%s,]+$", ""):gsub(" in$", ""):gsub("[%s,]+$", "")
                    return true, boss ~= "" and boss or nil
                end
            end
        end
    end
    return false
end

local function entry(item) return ns.Gear.items[item] or ns.Leveling.items[item] end

local function info(item)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not get then return end
    local name, link, quality = get(item)
    if ns:Readable(name) and ns:Readable(link) and ns:Readable(quality) then return name, link, quality end
end

-- { place -> { id, name, link } }
local function worn()
    local list = {}
    for place = 1, 18 do
        local id = ns.Battle.Read(GetInventoryItemID, "player", place)
        if id then
            local link = ns.Battle.Read(GetInventoryItemLink, "player", place)
            list[place] = { id = id, name = info(link or id), link = link }
        end
    end
    return list
end

-- What the lists name for each slot: { { slot, item, level = when it can be used } }
local function wanted(class, key, level)
    local list = {}
    if level < 60 then
        local now, _, coming = ns:LevelGear(class, key, level)
        if not now then return list end
        for _, slot in ipairs(ns.Leveling.slots) do if now[slot] then list[#list + 1] = { slot, now[slot] } end end
        for _, item in ipairs(coming) do list[#list + 1] = { item[2], item[3], level = item[1] } end
        return list
    end
    local spec, db = (ns.Gear.classes[class] or {})[key], ns.SpecWindow.db or {}
    if not spec then return list end
    local mode = spec[db.gearMode] and db.gearMode or "pve"
    for _, stage in ipairs({ "last", "first" }) do
        local items = ns:GearList(class, key, mode, stage) or {}
        for _, slot in ipairs(ns.Gear.slots) do if items[slot] then list[#list + 1] = { slot, items[slot], last = stage == "last" } end end
    end
    return list
end

-- The upgrades of the player in a dungeon: { { item, name, quality, boss, level }, ... }, the usable ones first
function Loot:Upgrades(dungeon, class, key, level)
    local result, seen, better, equipped = {}, {}, {}, worn()
    local list = wanted(class, key, level)
    local function wears(slot, item)
        local name = info(item) or entry(item):match("^[^|]*")
        for _, place in ipairs(ns.GearPage.PLACES[slot]) do
            local have = equipped[place]
            if have and (have.id == item or have.name == name) then return true end
        end
    end
    -- Somebody who wears the later item does not need the earlier one.
    for _, pick in ipairs(list) do if (pick.level or pick.last) and wears(pick[1], pick[2]) then better[pick[1]] = true end end
    -- What is worn may be better without being on a list. An empty place is not.
    local function beaten(slot, item)
        if level >= 60 then return false end
        local _, link = info(item)
        for _, place in ipairs(ns.GearPage.PLACES[slot]) do
            local have = equipped[place]
            local new = have and link and ns:ItemWorth(link, class, key, level, place)
            local old = new and have.link and ns:ItemWorth(have.link, class, key, level, place)
            if not old or old < new then return false end
        end
        return true
    end
    for _, pick in ipairs(list) do
        local slot, item = pick[1], pick[2]
        local text = entry(item)
        local here, boss = self:From(text:match("|(.*)$") or "", dungeon)
        local count = here and C_Item and ns.Battle.Read(C_Item.GetItemCount, item, true)
        if here and not seen[item] and not better[slot] and not wears(slot, item) and not (type(count) == "number" and count > 0)
            and not beaten(slot, item) then
            local name, _, quality = info(item)
            seen[item] = true
            result[#result + 1] = { item = item, name = name or text:match("^[^|]*"), quality = quality, waits = not name, boss = boss, level = pick.level, at = #result }
        end
    end
    table.sort(result, function(a, b)
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
        return a.at < b.at
    end)
    return result
end
