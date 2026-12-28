local _, ns = ...
local method = "https://www.method.gg/wow-forever/class-guides/"
local leveling = "https://www.warcrafttavern.com/forever/guides/mage-leveling/"

ns.Stats.MAGE = {
    ARCANE = {
        {
            variant = "Leveling - Solo", minLevel = 10, maxLevel = 59,
            stats = { "Intellect", "Spell damage", "Spirit", "MP5", "Stamina", "Armor" },
            condition = "Open-world build prioritizing Missile Barrage.",
            source = leveling, date = "2026-11-18", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 17%", "Spell damage", "Crit", "Spell piercing", "Haste", "Intellect", "Spirit", "Stamina" },
            source = method .. "arcane-mage/bis-gear-and-stats",
            date = "2026-12-02", gameVersion = "1.60.1",
        },
    },
    FIRE = {
        {
            variant = "Leveling - Ignite", minLevel = 10, maxLevel = 59,
            stats = { "Spell damage", "Intellect", "MP5", "Stamina", "Spirit", "Armor" },
            condition = "Pyroblast build with Improved Scorch and Heating Up.",
            source = leveling, date = "2026-11-18", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 17%", "Spell damage", "Crit", "Haste", "Spell piercing", "Intellect", "Spirit", "Stamina" },
            source = method .. "fire-mage/bis-gear-and-stats",
            date = "2026-12-02", gameVersion = "1.60.1",
        },
    },
    FROST = {
        {
            variant = "Leveling - Shatter", minLevel = 10, maxLevel = 59,
            stats = { "Spell damage", "Intellect", "MP5", "Stamina", "Spirit", "Armor" },
            condition = "Burst damage with Fingers of Frost and Shatter.",
            source = leveling, date = "2026-11-18", gameVersion = "1.60.1",
        },
        {
            variant = "Leveling - AoE", minLevel = 1, maxLevel = 59,
            stats = { "Intellect", "Stamina", "Spirit / MP5", "Spell power" },
            condition = "AoE grinding. Favor damage once health and mana reliably last through pulls.",
            source = "https://mobalytics.gg/wow-forever/profile/kargoz/classes/1-60-frost-mage-aoe-leveling-guide-talents-strategy-best-grinding-spots",
            date = "2026-12-17", gameVersion = "1.60.1",
        },
        {
            variant = "PvE - Raid", minLevel = 60, maxLevel = 60,
            stats = { "Hit to 17%", "Spell damage", "Crit", "Haste", "Intellect", "Spell piercing", "Spirit", "Stamina" },
            source = method .. "frost-mage/bis-gear-and-stats",
            date = "2026-12-02", gameVersion = "1.60.1",
        },
    },
}
