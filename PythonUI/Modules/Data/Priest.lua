local _, ns = ...
local method = "https://www.method.gg/wow-forever/class-guides/"

ns.Stats.PRIEST = {
    DISCIPLINE = {
        {
            variant = "Leveling - Healing", minLevel = 10, maxLevel = 59,
            stats = { "Healing power", "MP5", "Intellect", "Spirit", "Crit" },
            source = "https://www.icy-veins.com/wow-forever/discipline-priest-leveling",
            date = "2026-11-16", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Healing", minLevel = 60, maxLevel = 60,
            stats = { "Healing power", "Intellect >= Spirit >= MP5", "Spell crit", "Stamina" },
            source = method .. "discipline-priest/bis-gear-and-stats",
            date = "2026-12-16", gameVersion = "1.60.1",
        },
    },
    HOLY = {
        {
            variant = "Leveling - Healing", minLevel = 10, maxLevel = 59,
            stats = { "Healing power", "MP5", "Spirit", "Intellect", "Crit" },
            source = "https://www.icy-veins.com/wow-forever/holy-priest-leveling",
            date = "2026-11-16", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Healing", minLevel = 60, maxLevel = 60,
            stats = { "Healing power >= Spirit", "MP5", "Intellect", "Stamina", "Spell crit" },
            source = method .. "holy-priest/bis-gear-and-stats",
            date = "2026-12-16", gameVersion = "1.60.1",
        },
    },
    SHADOW = {
        {
            variant = "Leveling - Shadow", minLevel = 1, maxLevel = 59,
            stats = { "Spell power", "Spirit", "Intellect", "Stamina", "Crit", "Hit", "Haste", "MP5" },
            condition = "DoTs and wand attacks leading into Shadowform.",
            source = "https://mobalytics.gg/wow-forever/classes/priest-leveling-guide",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Shadow", minLevel = 60, maxLevel = 60,
            stats = { "Hit to cap", "Spell damage", "Crit", "Intellect", "Spirit" },
            condition = "Count the 5% hit from Shadow Focus when talented.",
            source = method .. "shadow-priest/bis-gear-and-stats",
            date = "2026-12-04", gameVersion = "1.60.1",
        },
    },
}
