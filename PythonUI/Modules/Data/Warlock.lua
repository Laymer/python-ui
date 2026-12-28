local _, ns = ...
local method = "https://www.method.gg/wow-forever/class-guides/"

-- The guide drops wand DPS from its lists at level 30.
local function leveling(first, last, destruction, condition, variant)
    local stats = {
        destruction and "Spell power (Fire / Shadow)" or "Spell power / Shadow damage",
        destruction and "Intellect / Spirit" or "Spirit / Intellect",
        "Stamina",
    }
    if last < 30 then table.insert(stats, 2, "Wand DPS") end
    return {
        variant = variant or "Leveling", minLevel = first, maxLevel = last,
        stats = stats, condition = condition,
        source = "https://www.warcrafttavern.com/forever/guides/warlock-leveling/",
        date = "2026-12-23", gameVersion = "1.60.1",
    }
end

local function brand(school)
    return {
        variant = "PvE - " .. school .. " Brand", minLevel = 60, maxLevel = 60,
        stats = { "Hit to 17%", "Spell damage", school .. " damage", "Piercing to 0 resistance",
            "Crit", "Haste", "Intellect", "MP5", "Spirit" },
        condition = "Raid boss with " .. school .. " Brand. Haste value is provisional.",
        source = method .. "demonology-warlock/bis-gear-and-stats",
        date = "2026-11-29", gameVersion = "1.60.1",
    }
end

ns.Stats.WARLOCK = {
    AFFLICTION = {
        leveling(10, 29, false, "Finish with a wand."),
        leveling(30, 59, false, "Drain tanking with Drain Life."),
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 17%", "Spell damage", "Shadow damage", "Piercing to 0 resistance",
                "Crit", "Intellect", "Haste", "MP5", "Spirit" },
            source = method .. "affliction-warlock/bis-gear-and-stats",
            date = "2026-11-29", gameVersion = "1.60.1",
        },
    },
    DEMONOLOGY = {
        {
            variant = "Leveling - Pet", minLevel = 1, maxLevel = 59,
            stats = { "Spell power", "Hit", "Intellect", "Stamina", "Crit", "Spirit", "Haste" },
            condition = "General Warlock order for the Demonology 1-60 path.",
            source = "https://mobalytics.gg/wow-forever/classes/warlock-leveling-guide",
            date = "2026-12-26", gameVersion = "1.60.1",
        },
        leveling(27, 29, false, "After the level 27 respec for Demonic Brand.", "Leveling - Respec"),
        leveling(30, 59, false, "Demonic Brand with a Sayaad.", "Leveling - Respec"),
        brand("Fire"),
        brand("Shadow"),
    },
    DESTRUCTION = {
        leveling(10, 29, true, "Mana-intensive burst build. Favor Intellect within its group."),
        leveling(30, 59, true, "Mana-intensive burst build. Favor Intellect within its group."),
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 17%", "Piercing to 0 resistance", "Spell damage", "Haste",
                "Fire damage", "Shadow damage", "Crit", "Intellect", "MP5", "Spirit" },
            condition = "Raid bosses. Haste availability is uncertain.",
            source = method .. "destruction-warlock/bis-gear-and-stats",
            date = "2026-11-29", gameVersion = "1.60.1",
        },
    },
}
