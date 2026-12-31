-- The buffs that each class keeps up on itself, used by Skins/BuffReminder.lua. docs/research/buffs.md
--
--   spells   what to cast, the best choice first. One the player knows is enough for the reminder.
--   auras    more buffs that count as well, such as those for the whole group. One rank of each: the
--            reminder compares names, in the player's own language.
--   group    only in a party, raid or instance: short ones or those that nobody needs alone
--   brief    lasts a few minutes only: the reminder leaves again instead of waiting for it
--   level    from this level on the player counts as somebody who knows it
--   weapon   "main" or "off": something on that weapon instead of a buff. label: its name, if not the spell's.
--
-- all: every specialization, after the lines of its own.
local _, ns = ...

local WISDOM, MIGHT, KINGS = { 19854, 19853, 19852, 19850, 19742 }, { 19838, 19837, 19836, 19835, 19834, 19740 }, { 20217 }
-- A protecting or freeing blessing takes the place of the long one for a few seconds: not worth a reminder.
local BLESSINGS = { 19742, 19740, 20217, 25894, 25782, 25898, 1022, 6940, 1044 }
local AURAS = { 465, 7294, 19746, 19876, 19888, 19891, 20218 }

local function first(...)
    local list = {}
    for _, part in ipairs({ ... }) do
        for _, id in ipairs(type(part) == "table" and part or { part }) do list[#list + 1] = id end
    end
    return list
end

local DEVOTION = { 10293, 10292, 1032, 10291, 643, 10290, 465 }
local LIGHTNING = { 10432, 10431, 8134, 945, 905, 325, 324 }
local WATER = { 408510 }
local LIGHTNING_SHIELD = { spells = LIGHTNING, auras = { 408510, 974 } }
local WATER_SHIELD = { spells = first(WATER, LIGHTNING), auras = { 974 } }
local WINDFURY, FLAMETONGUE, ROCKBITER = { 16362, 10486, 8235, 8232 }, { 16342, 16341, 16339, 8030, 8027, 8024 },
    { 16316, 16315, 16314, 10399, 8019, 8018, 8017 }
local MAGE_ARMOR, ICE_ARMOR = { 22783, 22782, 6117 }, { 10220, 10219, 7320, 7302, 7301, 7300, 168 }
local THORNS = { 9910, 9756, 8914, 1075, 782, 467 }
local FORTITUDE, SPIRIT = { 10938, 10937, 2791, 1245, 1244, 1243 }, { 27841, 14819, 14818, 14752 }
local INTELLECT, MARK = { 10157, 10156, 1461, 1460, 1459 }, { 9885, 9884, 8907, 5234, 6756, 5232, 1126 }

ns.Buffs = {
    WARRIOR = { all = { { spells = { 11551, 11550, 11549, 6192, 5242, 6673 }, auras = { 403215 }, group = true, brief = true } } },
    PALADIN = {
        HOLY = { { spells = first(WISDOM, KINGS, MIGHT), auras = BLESSINGS }, { spells = first(19746, DEVOTION), auras = AURAS } },
        PROTECTION = { { spells = { 25780 }, group = true }, { spells = first(KINGS, MIGHT), auras = BLESSINGS }, { spells = DEVOTION, auras = AURAS } },
        RETRIBUTION = { { spells = first(MIGHT, KINGS), auras = BLESSINGS }, { spells = first(20218, 7294, DEVOTION), auras = AURAS } },
        DEFAULT = { { spells = first(MIGHT, KINGS), auras = BLESSINGS }, { spells = DEVOTION, auras = AURAS } },
    },
    HUNTER = {
        MARKSMANSHIP = { { spells = { 20906, 20905, 19506, 1299348 } } },
        all = { { spells = { 13165, 13163 }, auras = { 5118, 13161, 13159, 20043, 34074, 415423, 409580 } } },
    },
    ROGUE = { all = { { spells = { 2842 }, level = 20, weapon = "main", label = "poison" }, { spells = { 2842 }, level = 20, weapon = "off", label = "poison" } } },
    PRIEST = {
        SHADOW = { { spells = { 15473 } } },
        all = {
            { spells = FORTITUDE, auras = { 21562 } },
            { spells = SPIRIT, auras = { 27681 } },
            { spells = { 10952, 10951, 1006, 602, 7128, 588 } },
        },
    },
    SHAMAN = {
        ENHANCEMENT = {
            { spells = first(WINDFURY, FLAMETONGUE, ROCKBITER), weapon = "main" },
            { spells = first(WINDFURY, FLAMETONGUE, ROCKBITER), weapon = "off" },
            LIGHTNING_SHIELD,
        },
        ELEMENTAL = { { spells = first(FLAMETONGUE, ROCKBITER), weapon = "main" }, LIGHTNING_SHIELD },
        RESTORATION = { { spells = first(FLAMETONGUE, ROCKBITER), weapon = "main" }, WATER_SHIELD },
        DEFAULT = { { spells = first(ROCKBITER, FLAMETONGUE), weapon = "main" }, LIGHTNING_SHIELD },
    },
    MAGE = {
        FROST = { { spells = first(ICE_ARMOR, MAGE_ARMOR), auras = { 168, 7302, 6117, 428741 } } },
        ARCANE = { { spells = first(MAGE_ARMOR, ICE_ARMOR), auras = { 168, 7302, 6117, 428741 } } },
        FIRE = { { spells = first(MAGE_ARMOR, ICE_ARMOR), auras = { 168, 7302, 6117, 428741 } } },
        DEFAULT = { { spells = first(ICE_ARMOR, MAGE_ARMOR), auras = { 168, 7302, 6117, 428741 } } },
        all = { { spells = INTELLECT, auras = { 23028 } } },
    },
    WARLOCK = { all = { { spells = { 11735, 11734, 11733, 1086, 706, 696, 687 }, auras = { 687, 706, 403619 } } } },
    DRUID = {
        FERAL = { { spells = THORNS } },
        DEFAULT = { { spells = THORNS } },
        BALANCE = {},
        RESTORATION = {},
        all = { { spells = MARK, auras = { 21849 } } },
    },
}

-- Raid Check (RaidCheck.lua): what everybody should have before the pull. class: somebody of it must be there.
--   label    the name of the line, if it is not that of the first spell
--   rare     a talent: only asked for once somebody has it
ns.RaidBuffs = {
    { class = "PRIEST", spells = FORTITUDE, auras = { 21562 } },
    { class = "DRUID", spells = MARK, auras = { 21849 } },
    { class = "MAGE", spells = INTELLECT, auras = { 23028 }, mana = true },
    { class = "PRIEST", spells = SPIRIT, auras = { 27681 }, mana = true, rare = true },
    { class = "PALADIN", spells = first(KINGS, MIGHT, WISDOM), auras = BLESSINGS, label = "blessing" },
    { spells = { 19705 }, label = "food", icon = "Interface\\Icons\\Spell_Misc_Food" },
}

-- The buffs that a class casts on the other members of its party. Shouts, auras and totems reach the whole party on
-- their own, so nobody has to be reminded of a member.
--
--   only     "mana": classes with mana only, "tank": tanks only
--   tank, melee, caster   instead of spells: what suits the member, the best choice first
ns.PartyBuffs = {
    PRIEST = { { spells = FORTITUDE, auras = { 21562 } }, { spells = SPIRIT, auras = { 27681 }, only = "mana" } },
    MAGE = { { spells = INTELLECT, auras = { 23028 }, only = "mana" } },
    DRUID = { { spells = MARK, auras = { 21849 } }, { spells = THORNS, only = "tank" } },
    PALADIN = { { tank = first(KINGS, MIGHT), melee = first(MIGHT, KINGS), caster = first(WISDOM, KINGS), auras = BLESSINGS } },
}
