local _, ns = ...
local method = "https://www.method.gg/wow-forever/class-guides/"

ns.Stats.SHAMAN = {
    ELEMENTAL = {
        {
            variant = "Leveling - Caster", minLevel = 1, maxLevel = 59,
            stats = { "Spell power", "Intellect", "Crit", "Hit", "Spirit" },
            condition = "For similar-level enemies. Add Spirit if mana limits your pace.",
            source = "https://mobalytics.gg/wow-forever/classes/elemental-shaman-leveling-guide",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Spell hit to 17%", "Spell power", "Haste", "Crit", "Intellect", "MP5", "Spirit" },
            source = method .. "elemental-shaman/bis-gear-and-stats",
            date = "2026-12-08", gameVersion = "1.60.1",
        },
    },
    ENHANCEMENT = {
        {
            variant = "Leveling - Melee", minLevel = 1, maxLevel = 59,
            stats = { "Strength = Attack power", "Intellect", "Spell power = Agility", "Spirit" },
            condition = "Stormstrike build. Crit helps Flurry but is rare while leveling.",
            source = "https://mobalytics.gg/wow-forever/classes/shaman-leveling-guide",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 8%", "Strength", "Intellect", "Crit / Agility", "Spirit / MP5" },
            condition = "Additional hit helps spells up to 17%. Prefer flat crit when available.",
            source = method .. "enhancement-shaman/bis-gear-and-stats",
            date = "2026-12-03", gameVersion = "1.60.1",
        },
    },
    RESTORATION = {
        {
            variant = "PvE - Healing", minLevel = 60, maxLevel = 60,
            stats = { "Healing power", "Crit", "Intellect", "MP5", "Spirit" },
            source = method .. "restoration-shaman/bis-gear-and-stats",
            date = "2026-12-03", gameVersion = "1.60.1",
        },
    },
}
