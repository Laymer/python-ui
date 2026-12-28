local _, ns = ...

-- Ahlaundoh covers all three trees together. Each gets independent records.
local function leveling()
    return {
        variant = "Leveling", minLevel = 1, maxLevel = 59,
        stats = { "Spirit", "Strength", "Agility", "Stamina", "Intellect" },
        condition = "Solo sustain. Move Spirit below Stamina in dungeons. The author had only tested to 30 and expects Spirit to lose value later.",
        source = "https://mobalytics.gg/wow-forever/classes/warrior-leveling-guide",
        date = "2026-12-17", gameVersion = "1.60.1",
    }
end

ns.Stats.WARRIOR = {
    ARMS = {
        leveling(),
        {
            variant = "PvE", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 8%", "Crit", "Expertise", "Haste", "Strength", "Agility", "Stamina" },
            condition = "Compare total stats when the amounts differ.",
            source = "https://www.method.gg/wow-forever/class-guides/arms-warrior/bis-gear-and-stats",
            date = "2026-12-26", gameVersion = "1.60.1",
        },
    },
    FURY = {
        leveling(),
        {
            variant = "PvE", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 8% soft cap", "Crit", "Haste", "Strength", "Agility", "Hit above 8%", "Stamina" },
            condition = "Compare total stats when the amounts differ.",
            source = "https://www.method.gg/wow-forever/class-guides/fury-warrior/bis-gear-and-stats",
            date = "2026-12-26", gameVersion = "1.60.1",
        },
    },
    PROTECTION = {
        leveling(),
        {
            variant = "Balanced tank", minLevel = 60, maxLevel = 60,
            stats = {
                "Stamina", "Expertise to 6.5% soft cap", "Hit to 8%", "Defense to 440 soft cap",
                "Armor", "Crit", "Agility", "Strength", "Expertise above 6.5%", "Defense above 440",
                "Parry", "Dodge",
            },
            condition = "Harder encounters can favor more defensive gear.",
            source = "https://www.method.gg/wow-forever/class-guides/protection-warrior/bis-gear-and-stats",
            date = "2026-12-26", gameVersion = "1.60.1",
        },
    },
}
