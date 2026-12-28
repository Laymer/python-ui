local _, ns = ...

local function leveling()
    return {
        variant = "Leveling", minLevel = 1, maxLevel = 59,
        stats = { "Agility", "Strength", "Attack Power", "Stamina" },
        condition = "Primary stats. Compare secondary stats separately in this order, Hit > Expertise > Crit.",
        source = "https://mobalytics.gg/wow-forever/classes/rogue-leveling-guide",
        date = "2026-12-17", gameVersion = "1.60.1",
    }
end

local function raid(variant, stats)
    return {
        variant = variant, minLevel = 60, maxLevel = 60,
        stats = stats,
        condition = "Raid boss, WoWSims preset. Count the 3% Hit from full Precision toward 8%.",
        source = "https://talentsforever.com/rogue/stat-priority",
        date = "2026-12-22", gameVersion = "1.60.1",
    }
end

ns.Stats.ROGUE = {
    ASSASSINATION = {
        leveling(),
        raid("Raid", { "Hit to 8% = Expertise", "Agility" }),
    },
    COMBAT = {
        leveling(),
        raid("Swords / Maces", { "Expertise", "Hit to 8%", "Agility" }),
        raid("Daggers", { "Hit to 8%", "Expertise", "Agility" }),
    },
    SUBTLETY = {
        leveling(),
        raid("Raid", { "Expertise", "Hit to 8%", "Agility" }),
    },
}
