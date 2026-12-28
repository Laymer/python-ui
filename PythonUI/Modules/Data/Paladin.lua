local _, ns = ...

local function questing(minLevel, maxLevel, champion)
    local stats = { "Weapon damage", "Stamina / Spirit", "Strength / Spell Power", "Healing Power / Agility" }
    if champion then
        table.insert(stats, 3, "Intellect")
    end
    return {
        variant = champion and "Full Champion of the Light" or "Leveling without full Champion",
        minLevel = minLevel, maxLevel = maxLevel, stats = stats,
        condition = "Solo questing with Seal of Command. Favor slow weapons (3.3+ speed). Intellect enters at 40+ with maximum Champion of the Light.",
        source = "https://mobalytics.gg/wow-forever/classes/paladin-leveling-guide",
        date = "2026-12-17", gameVersion = "1.60.1",
    }
end

ns.Stats.PALADIN = {
    HOLY = {
        {
            variant = "Leveling healer", minLevel = 1, maxLevel = 59,
            stats = { "Healing Power", "Intellect", "MP5", "Crit", "Haste", "Spirit" },
            condition = "Healing focus. For damage, prioritize Spell Power instead.",
            source = "https://www.icy-veins.com/wow-forever/holy-paladin-leveling/",
            date = "2026-11-16", gameVersion = "1.60.1",
        },
        {
            variant = "PvE healer", minLevel = 60, maxLevel = 60,
            stats = { "Healing Power", "Intellect", "Crit", "MP5", "Spirit", "Haste" },
            condition = "Healing with Illumination and Reverence.",
            source = "https://www.method.gg/wow-forever/class-guides/holy-paladin/bis-gear-and-stats",
            date = "2026-11-30", gameVersion = "1.60.1",
        },
    },
    PROTECTION = {
        {
            variant = "Leveling tank", minLevel = 1, maxLevel = 59,
            stats = { "Spell Power", "Stamina", "Strength", "Intellect", "Defense" },
            condition = "Favor Stamina if survival is a problem.",
            source = "https://mobalytics.gg/wow-forever/classes/axphyxiate-gaming-protection-paladin-leveling-guide",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE tank", minLevel = 60, maxLevel = 60,
            stats = {
                "Defense to 440", "Stamina", "Melee Hit to 8%", "Expertise",
                "Spell Power", "Block chance", "Crit", "Block value",
            },
            condition = "Provisional. Seek Expertise on trinkets while retaining Spell Power. Block chance loses value if crush immunity is out of reach.",
            source = "https://www.method.gg/wow-forever/class-guides/protection-paladin/bis-gear-and-stats",
            date = "2026-12-19", gameVersion = "1.60.1",
        },
    },
    RETRIBUTION = {
        questing(1, 59, false),
        questing(40, 59, true),
        {
            variant = "PvE damage", minLevel = 60, maxLevel = 60,
            stats = {
                "Melee Hit to 8%", "Expertise to 6.5% soft cap", "Spell Power",
                "Strength / Attack Power", "Intellect", "Crit",
            },
            condition = "Provisional hybrid damage ranking.",
            source = "https://www.method.gg/wow-forever/class-guides/retribution-paladin/bis-gear-and-stats",
            date = "2026-11-09", gameVersion = "1.60.1",
        },
    },
}
