local _, ns = ...
local method = "https://www.method.gg/wow-forever/class-guides/"
local leveling = "https://www.warcrafttavern.com/forever/guides/druid-leveling/"
local feral = "https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-stat-priority"

ns.Stats.DRUID = {
    BALANCE = {
        {
            variant = "Leveling - Multi-DoT", minLevel = 10, maxLevel = 59,
            stats = { "Spell damage", "Intellect", "Stamina / Spirit", "Armor" },
            condition = "Mana-efficient questing with Insect Swarm and Moonfire.",
            source = leveling, date = "2026-11-25", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Spell pierce (6+)", "Hit to 17%", "Haste", "Spell damage", "Crit",
                "Arcane damage", "Nature damage", "Intellect", "MP5", "Spirit" },
            condition = "Gear-dependent. Pierce is expensive and gives no benefit below 6.",
            source = method .. "balance-druid/bis-gear-and-stats",
            date = "2026-12-23", gameVersion = "1.60.1",
        },
    },
    FERAL = {
        {
            variant = "Leveling - Feral", minLevel = 1, maxLevel = 59,
            stats = { "Weapon DPS", "Strength / Agility / AP", "Stamina / Spirit", "Intellect / Spell power / Healing power" },
            condition = "Agility grants attack power only in Cat. Roughly 1 Strength = 1 Agility = 2 AP there.",
            source = "https://mobalytics.gg/wow-forever/classes/druid-leveling-guide",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Cat DPS", minLevel = 60, maxLevel = 60,
            stats = { "Weapon DPS", "Expertise to 6.5%", "Hit to 8%", "Agility", "Strength" },
            condition = "Attacking raid bosses from behind. Count up to 4% hit from Nature's Reach.",
            source = feral, date = "2026-11-04", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Bear threat", minLevel = 60, maxLevel = 60,
            stats = { "Weapon DPS", "Expertise to 14%", "Hit to 8%", "Agility", "Strength" },
            condition = "Facing raid bosses. Dodge cap is 6.5%, parry cap is 14%.",
            source = feral, date = "2026-11-04", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Bear mitigation", minLevel = 60, maxLevel = 60,
            stats = { "Armor to 17,265", "Defense to 440", "Stamina", "Agility", "Dodge" },
            condition = "Physical raid damage. The guide treats the 440 anti-crit target as provisional.",
            source = feral, date = "2026-11-04", gameVersion = "1.60.1",
        },
    },
    RESTORATION = {
        {
            variant = "Leveling - Healing", minLevel = 10, maxLevel = 59,
            stats = { "Healing power", "Intellect", "Stamina / Spirit", "Armor" },
            condition = "Group healing build.",
            source = leveling, date = "2026-11-25", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Healing", minLevel = 60, maxLevel = 60,
            stats = { "Healing power", "Intellect", "Spirit", "MP5", "Crit", "Haste" },
            source = method .. "restoration-druid/bis-gear-and-stats",
            date = "2026-12-13", gameVersion = "1.60.1",
        },
    },
}
