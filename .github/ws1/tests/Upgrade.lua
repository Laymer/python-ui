-- The upgrade check: what stats are worth, what a class can wear, and when it says nothing.
local c, ns = ...
local function mod(name) return "ITEM_MOD_" .. name .. "_SHORT" end
local items, worn, cannot = {}, {}, {}
local function link(id) return "|Hitem:" .. id .. "::::|h[x]|h" end
local function item(id, where, kind, sort, stats, more)
    items[id] = {name="Item " .. id, quality=3, least=1, where=where, kind=kind, sort=sort, stats=stats, price=12345}
    for k, v in pairs(more or {}) do items[id][k] = v end
    return link(id)
end
local function find(text) return items[tonumber(tostring(text):match("item:(%d+)"))] end
C_Item = {
    GetItemInfo = function(text)
        local it = find(text)
        if it and not it.loading then return it.name, text, it.quality, 1, it.least, "", "", 1, it.where, 1, it.price, it.kind, it.sort end
    end,
    GetItemStats = function(text) assert(not text:find("item:%d+:%d")); local it = find(text); return it and it.stats end,
    GetItemSpell = function(text) return find(text).spell end,
}
C_PlayerInfo = {CanUseItem=function(id) return not cannot[id] and items[id].least <= c.level end}
GetInventoryItemLink = function(_, place) return worn[place] end
local function judge(text, class, key, level)
    c.level = level or 60
    local v, wait = ns:JudgeLoot(text, class, key, c.level)
    return v and v.kind or wait, v
end
local STR, AGI, INT, STA, DPS = mod("STRENGTH"), mod("AGILITY"), mod("INTELLECT"), mod("STAMINA"), mod("DAMAGE_PER_SECOND")

-- Every specialization has weights at every level, and wants what its class is about.
for class, entry in pairs(ns.Classes) do
    for _, spec in ipairs(entry) do
        for level = 1, 60 do
            local w = assert(ns:StatWeights(class, spec.key, level), class .. spec.key)
            local top = w.role == "healer" and w.heal or w.role == "caster" and math.max(w.sp, w.int) or math.max(w.str, w.agi, w.sta)
            assert(top >= 0.5 and w.sta > 0 and (w.dps == 1) == (w.role == "fighter" or w.role == "tank"), class .. spec.key .. level)
        end
    end
end
assert(not ns:StatWeights("ROGUE", "DEFAULT", 60))

-- Better, about the same, worse, and an empty place
local old = item(1, "INVTYPE_HEAD", 4, 2, {[AGI]=20, RESISTANCE0_NAME=100})
worn[1] = "|Hitem:1:2543:0|h[x]|h" -- its enchant does not count
assert(judge(item(2, "INVTYPE_HEAD", 4, 2, {[AGI]=26, RESISTANCE0_NAME=110}), "ROGUE", "COMBAT") == "upgrade")
assert(judge(item(3, "INVTYPE_HEAD", 4, 2, {[AGI]=21, RESISTANCE0_NAME=100}), "ROGUE", "COMBAT") == nil)
local kind, v = judge(item(4, "INVTYPE_HEAD", 4, 2, {[INT]=40}), "ROGUE", "COMBAT")
assert(kind == "sell" and v.price == 12345)
assert(judge(old, "ROGUE", "COMBAT") == "sell") -- a second one
worn[1] = nil
assert(judge(old, "ROGUE", "COMBAT") == "upgrade")
-- Percent and rating are the same thing
worn[1] = old
assert(judge(item(5, "INVTYPE_HEAD", 4, 2, {[AGI]=20, [mod("CRIT_RATING")]=1.5}), "ROGUE", "COMBAT") == "upgrade")
assert(judge(item(6, "INVTYPE_HEAD", 4, 2, {[AGI]=20, [mod("CRIT_MELEE_RATING")]=18}), "ROGUE", "COMBAT") == "upgrade")
assert(judge(item(7, "INVTYPE_HEAD", 4, 2, {[AGI]=15, [mod("CRIT_SPELL_RATING")]=2}), "ROGUE", "COMBAT") == "sell")
-- Things that cannot be weighed: silence instead of "worse"
assert(judge(item(8, "INVTYPE_HEAD", 4, 2, {[AGI]=5, RESISTANCE2_NAME=20}), "ROGUE", "COMBAT") == nil)
assert(judge(item(9, "INVTYPE_HEAD", 4, 2, {[AGI]=5}, {spell="Proc"}), "ROGUE", "COMBAT") == nil)
items[1].spell = "Proc"
assert(judge(link(2), "ROGUE", "COMBAT") == nil)
items[1].spell = nil

-- What a class wears
local plate = item(10, "INVTYPE_HEAD", 4, 4, {[AGI]=90})
cannot[10] = true
assert(judge(plate, "ROGUE", "COMBAT") == "sell")
local cloth = item(11, "INVTYPE_HEAD", 4, 1, {[AGI]=90})
assert(judge(cloth, "ROGUE", "COMBAT") == nil) -- better, but for somebody else to wear
assert(judge(item(12, "INVTYPE_HEAD", 4, 3, {[STR]=90}), "WARRIOR", "ARMS", 30) == "upgrade" and judge(link(12), "WARRIOR", "ARMS", 50) == nil)
assert(judge(item(13, "INVTYPE_CLOAK", 4, 1, {[STR]=9}), "WARRIOR", "ARMS") == "upgrade")
cannot[14] = true
assert(judge(item(14, "INVTYPE_RELIC", 4, 7, {}), "MAGE", "FIRE") == "sell" and judge(link(14), "PALADIN", "HOLY") == nil)
-- A few levels too early
local soon = item(15, "INVTYPE_HEAD", 4, 2, {[AGI]=50}, {least=24})
kind, v = judge(soon, "ROGUE", "COMBAT", 21)
assert(kind == "later" and v.level == 24)
assert(judge(soon, "ROGUE", "COMBAT", 20) == nil and judge(soon, "ROGUE", "COMBAT", 24) == "upgrade")

-- Rings go against the weaker one, trinkets are never judged.
worn[11], worn[12] = item(20, "INVTYPE_FINGER", 4, 0, {[AGI]=30}), item(21, "INVTYPE_FINGER", 4, 0, {[AGI]=10})
assert(judge(item(22, "INVTYPE_FINGER", 4, 0, {[AGI]=15}), "ROGUE", "COMBAT") == "upgrade")
worn[12] = worn[11]
assert(judge(link(22), "ROGUE", "COMBAT") == "sell")
assert(judge(item(23, "INVTYPE_TRINKET", 4, 0, {[AGI]=90}), "ROGUE", "COMBAT") == nil)

-- Weapons
local function weapon(id, where, sort, dps, stats) stats = stats or {}; stats[DPS] = dps; return item(id, where, 2, sort, stats) end
worn[16], worn[17] = weapon(30, "INVTYPE_WEAPON", 7, 40), weapon(31, "INVTYPE_WEAPON", 7, 20)
assert(judge(weapon(32, "INVTYPE_WEAPON", 7, 30), "ROGUE", "COMBAT") == "upgrade") -- for the off hand
-- a dagger for the off hand of a sword rogue
assert(judge(weapon(33, "INVTYPE_WEAPON", 15, 60), "ROGUE", "COMBAT") == "upgrade")
assert(judge(weapon(34, "INVTYPE_WEAPONMAINHAND", 15, 60), "ROGUE", "COMBAT") == nil) -- dagger against sword
assert(judge(weapon(35, "INVTYPE_2HWEAPON", 8, 45), "WARRIOR", "ARMS") == "sell")
assert(judge(weapon(36, "INVTYPE_2HWEAPON", 8, 60), "WARRIOR", "ARMS") == "upgrade")
assert(judge(link(36), "WARRIOR", "PROTECTION") == nil)
worn[16], worn[17] = link(35), nil
assert(judge(link(33), "WARRIOR", "FURY") == nil) -- one hand against two
worn[16] = weapon(37, "INVTYPE_2HWEAPON", 10, 60, {[INT]=10})
assert(judge(weapon(38, "INVTYPE_2HWEAPON", 10, 20, {[INT]=20}), "MAGE", "FIRE") == "upgrade") -- damage is nothing to a mage
worn[18] = weapon(39, "INVTYPE_RANGED", 2, 30)
assert(judge(weapon(40, "INVTYPE_RANGED", 2, 40), "HUNTER", "SURVIVAL") == "upgrade")

-- Healing counts for healers, the right school for casters
worn[5] = item(50, "INVTYPE_ROBE", 4, 1, {[INT]=10})
local heal = item(51, "INVTYPE_ROBE", 4, 1, {[INT]=5, [mod("SPELL_HEALING_DONE")]=40})
assert(judge(heal, "PRIEST", "HOLY") == "upgrade" and judge(heal, "PRIEST", "SHADOW") == "sell")
local fire = item(52, "INVTYPE_ROBE", 4, 1, {[INT]=8, [mod("FIRE_DAMAGE_DONE")]=20})
assert(judge(fire, "MAGE", "FIRE") == "upgrade" and judge(fire, "MAGE", "FROST") == nil)
assert(judge(item(53, "INVTYPE_ROBE", 4, 1, {[INT]=5, [mod("SPELL_POWER")]=20}), "PRIEST", "HOLY") == "upgrade")

-- On the gear list, by number or by name, unless worn
worn = {[1]=item(60, "INVTYPE_HEAD", 4, 4, {[STR]=90})}
local listed = item(12640, "INVTYPE_HEAD", 4, 4, {[STR]=18})
assert(judge(listed, "WARRIOR", "ARMS") == "list" and judge(listed, "MAGE", "FIRE") == "sell")
items[60].name = "Item 12640"
assert(judge(listed, "WARRIOR", "ARMS") == "sell")
assert(judge(listed, "WARRIOR", "DEFAULT") == nil) -- no specialization, no opinion
items[60].name = "Item 60"
assert(judge(listed, "WARRIOR", "ARMS", 58) == "sell") -- while leveling the better one stays on

-- Seen in the game: cloth gloves of a caster are nothing for a druid in cat or bear form
worn[10] = item(4253, "INVTYPE_HAND", 4, 2, {[STR]=6, [AGI]=6, [STA]=3, RESISTANCE0_NAME=61})
local mittens = item(2224, "INVTYPE_HAND", 4, 1, {[INT]=7, [mod("SPELL_POWER")]=3, RESISTANCE0_NAME=26})
assert(judge(mittens, "DRUID", "FERAL", 27) == "sell")
worn[10] = nil
assert(judge(mittens, "DRUID", "FERAL", 27) ~= "upgrade")

-- Junk, other goods, loading and hidden values
assert(judge(item(70, "", 15, 0, {}, {quality=0}), "MAGE", "FIRE") == "sell")
assert(judge(item(71, "", 15, 0, {}, {quality=0, price=0}), "MAGE", "FIRE") == nil)
assert(judge(item(72, "", 7, 5, {}), "MAGE", "FIRE") == nil)
items[70].loading = true
assert(judge(link(70), "MAGE", "FIRE") == true)
assert(judge(c.secret, "MAGE", "FIRE") == nil and judge(nil, "MAGE", "FIRE") == nil)
worn[1] = c.secret
assert(judge(link(12), "WARRIOR", "ARMS", 30) == nil)

assert(ns:Money(12345) == "1g 23s" and ns:Money(20000) == "2g" and ns:Money(305) == "3s 5c" and ns:Money(400) == "4s" and ns:Money(7) == "7c")
C_Item, C_PlayerInfo, GetInventoryItemLink = nil
