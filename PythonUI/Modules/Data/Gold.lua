-- Where to farm gold: three places for each class at level 60, and open-world places for all.
-- Sources and how sure they are: docs/research/ws1-pvp-and-gold.md
--
-- { name, minLevel, maxLevel, where =, how =, pays = gold an hour, an estimate, most = true: at best }
local _, ns = ...

local ZULFARRAK = {
    "Zul'Farrak bosses", 60, 60, where = "Zul'Farrak, Tanaris", pays = 48,
    how = "Run past the trash, kill up to seven bosses alone and sell the blue items.",
}
local MARAUDON = {
    "Maraudon Scepter run", 60, 60, where = "Maraudon, Desolace", pays = 42,
    how = "Use the Scepter to start at the waterfall. Kill three or four bosses and sell their blues.",
}

ns.Gold = {
    date = "2026-12-28", gameVersion = "1.60.1",
    sources = {
        "https://rankedboost.com/world-of-warcraft/forever/gold-farming/level-60/",
        "https://warcraftmaps.com/gold/farms",
        "https://gamingcy.com/blog/wow-forever-gold-farming-guide",
    },
    classes = {
        WARRIOR = {
            ZULFARRAK, MARAUDON,
            { "Elementals of Irontree Woods", 55, 60, where = "Irontree Woods, northern Felwood",
              how = "Pull Toxic Horrors and Warpwood mobs for Essence of Water and Living Essence." },
        },
        PALADIN = {
            { "Stratholme undead streets", 60, 60, where = "Stratholme, undead side", pays = 18,
              how = "Pull small skeleton packs with Consecration for Runecloth and Essence of Undeath." },
            ZULFARRAK, MARAUDON,
        },
        HUNTER = {
            { "Dire Maul North tribute", 60, 60, where = "Dire Maul North, Feralas", pays = 83,
              how = "Slip past the guards with Feign Death, kill King Gordok and open the tribute chest." },
            ZULFARRAK, MARAUDON,
        },
        ROGUE = {
            { "Blackrock Depths pockets", 60, 60, where = "Blackrock Depths", pays = 53,
              how = "Stealth through, Pick Pocket the dwarves and kill two bosses." },
            { "Dire Maul East chests", 60, 60, where = "Dire Maul East, Feralas", pays = 40, most = true,
              how = "Stealth to the chests, herbs and class books. Vanish when guards catch you." },
            ZULFARRAK,
            note = "The solo Dire Maul North tribute run stopped working: Cho'Rush is immune to Sap since December 22.",
        },
        PRIEST = {
            ZULFARRAK, MARAUDON,
            { "Dire Maul East bosses", 60, 60, where = "Dire Maul East, Feralas", pays = 34, most = true,
              how = "Check the class book spots and kite two or three bosses from the ledges." },
        },
        SHAMAN = {
            { "Scholomance Dark Runes", 58, 60, where = "Scholomance, Chamber of Summoning",
              how = "Clear only the summoning room and the hall beside it for Dark Runes. Hard alone." },
            ZULFARRAK, MARAUDON,
        },
        MAGE = {
            { "Whip Lashers", 60, 60, where = "Dire Maul East, Feralas", pays = 35,
              how = "Gather one pack at a time, freeze and burn it. Pick the herbs on the way." },
            MARAUDON,
            { "Humanoid camps", 34, 60, where = "Any camp at your level", pays = 18,
              how = "Pull three or four melee enemies and use area spells for cloth and coin." },
            note = "Area pulls are weaker than in Classic: Frost Nova breaks more often and Blizzard slows less.",
        },
        WARLOCK = {
            { "Dire Maul East satyrs", 60, 60, where = "Dire Maul East, Feralas", pays = 44,
              how = "Subjugate a satyr, clear the packs with it for Felcloth and kill Hydrospawn." },
            ZULFARRAK, MARAUDON,
        },
        DRUID = {
            { "Blackrock Depths bosses", 60, 60, where = "Blackrock Depths", pays = 37,
              how = "Prowl past the packs and kill four bosses alone." },
            ZULFARRAK, MARAUDON,
        },
    },
    world = {
        { "Oasis fishing", 10, 30, where = "The oases of The Barrens",
          how = "Fish Deviate Fish. They sell well at every level." },
        { "Elemental circles", 30, 40, where = "Arathi Highlands 25.6, 30.4 and 66.7, 29.8",
          how = "Kill the exiles for Elemental Fire and Water. Two more circles drop Air and Earth." },
        { "Rock elementals", 36, 45, where = "Badlands 16.7, 39.8 and 42.9, 82.2",
          how = "Collect Elemental Earth from the rock elemental camps." },
        { "Dunemaul ogres", 40, 50, where = "Tanaris 40.0, 54.5",
          how = "They drop Mageweave Cloth often, and Gadgetzan is close by for selling." },
        { "Legashi satyrs", 45, 55, where = "Azshara 51.4, 18.8",
          how = "Farm Felcloth. Fewer players come here than to Felwood." },
        { "Jadefire satyrs", 47, 60, where = "Felwood 35.9, 67.5",
          how = "Farm Felcloth, Runecloth and Demonic Runes. No profession needed." },
        { "Andorhal undead", 51, 58, where = "Western Plaguelands 37.5, 56.1",
          how = "Steady Runecloth from the skeletons around the ruins." },
        { "Zul'Mashar trolls", 57, 60, where = "Eastern Plaguelands 62, 11", pays = 25,
          how = "Runecloth, Powerful Mojo and chests. Pull cannibals one at a time, they hex you." },
        { "Shardtooth bears", 58, 60, where = "Frostwhisper Gorge, Winterspring 59, 71", pays = 58,
          how = "Collect Shardtooth E'ko. Skinning adds Warbear Leather." },
        { "Twilight camps", 58, 60, where = "Silithus 26, 44", pays = 17,
          how = "Runecloth and Encrypted Twilight Texts from the cultists." },
    },
    gathering = {
        { "Gromsblood in Blasted Lands", 43, 60, where = "Blasted Lands", pays = 107,
          how = "Needs Herbalism. Ride the zone in a loop." },
        { "Gromsblood in Felwood", 46, 60, where = "Felwood 42.4, 41.6 and 51.6, 18.2", pays = 98,
          how = "Needs Herbalism. Dreamfoil and Plaguebloom grow on the same road." },
        { "Rich Thorium", 55, 60, where = "Winterspring 64.4, 65.3 and 69.5, 38.9",
          how = "Needs Mining. Loop from Everlook through the gorges in the south." },
    },
}
