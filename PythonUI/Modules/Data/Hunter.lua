local _, ns = ...

-- Vareion gives both orders explicitly in each specialization guide.
local function priorities(slug)
    local leveling = "https://mobalytics.gg/wow-forever/classes/hunter-leveling-1-60-vareion"
    local endgame = "https://www.method.gg/wow-forever/class-guides/" .. slug .. "-hunter/bis-gear-and-stats"

    local function entry(pve, carefulAim)
        local talent = carefulAim and "Careful Aim" or "No Careful Aim"
        return {
            variant = (pve and "PvE - " or "Leveling - ") .. talent,
            minLevel = pve and 60 or 1, maxLevel = pve and 60 or 59,
            stats = carefulAim and { "Agility = Intellect", "Strength" } or { "Agility", "Strength", "Intellect" },
            condition = carefulAim and "With Careful Aim converting Intellect to attack power." or "Without Careful Aim.",
            source = pve and endgame or leveling,
            date = pve and "2026-11-29" or "2026-12-17", gameVersion = "1.60.1",
        }
    end

    return { entry(false, false), entry(false, true), entry(true, false), entry(true, true) }
end

ns.Stats.HUNTER = {
    BEAST_MASTERY = priorities("beast-mastery"),
    MARKSMANSHIP = priorities("marksmanship"),
    SURVIVAL = priorities("survival"),
}
