-- The best enchant for every slot at level 60. Sources and corrections: docs/research/enchants.md
--
-- A list has one place for each of ns.Enchants.slots, empty if there is nothing to recommend. "a/b": b is
-- another good choice. "s123" is the spell of an enchant, "123" an item, both as the game numbers them.
-- names: name|effect|kind, without a kind it comes from an enchanter.
local _, ns = ...

local enchants = {
    date = "2026-12-28", gameVersion = "1.60.1",
    slots = { "head", "neck", "shoulder", "back", "chest", "wrist", "hands", "legs", "feet", "main", "off", "two", "ranged" },
    classes = {},
}
ns.Enchants = enchants

enchants.names = {
    -- head and legs
    ["11642"] = "Lesser Arcanum of Constitution|+150 health|Arcanum",
    ["11644"] = "Lesser Arcanum of Resilience|+20 fire resistance|Arcanum",
    ["11645"] = "Lesser Arcanum of Voracity|+8 Strength|Arcanum",
    ["11646"] = "Lesser Arcanum of Voracity|+8 Stamina|Arcanum",
    ["11647"] = "Lesser Arcanum of Voracity|+8 Agility|Arcanum",
    ["18329"] = "Arcanum of Rapidity|+1% haste|Arcanum",
    ["18330"] = "Arcanum of Focus|+8 spell damage and healing|Arcanum",
    ["19788"] = "Hoodoo Hex|+18 spell damage and healing, +10 Stamina|Head or leg item",
    ["s15406"] = "Lesser Arcane Amalgamation|+8 Spirit|Head or leg item",
    -- neck
    ["249505"] = "Deflection|+5 defense",
    ["s1249019"] = "Strength|+5 Strength",
    ["s1249057"] = "Spell Power|+6 spell damage and healing",
    ["s1249058"] = "Healing Power|+11 healing, +4 spell damage",
    ["s1249059"] = "Agility|+5 Agility",
    -- shoulders
    ["18169"] = "Flame Mantle of the Dawn|+5 fire resistance|Shoulder item",
    ["18182"] = "Chromatic Mantle of the Dawn|+5 to all resistances|Shoulder item",
    ["23545"] = "Power of the Scourge|+15 spell damage and healing, +1% spell crit|Shoulder item",
    -- back
    ["20736"] = "Dodge|+1% dodge",
    ["s1219587"] = "Agility|+5 Agility",
    ["s20014"] = "Greater Resistance|+5 to all resistances",
    ["s20015"] = "Superior Defense|+70 armor",
    ["s25084"] = "Subtlety|2% less threat",
    -- armor kits: chest, hands, legs and feet
    ["15564"] = "Rugged Armor Kit|+5 Stamina, +40 armor|Armor kit",
    ["252487"] = "Mystic Rugged Armor Kit|+6 spell power, +40 armor|Armor kit",
    ["252488"] = "Forceful Rugged Armor Kit|+10 attack power, +40 armor|Armor kit",
    ["279258"] = "Wild Leather Armor Kit|+4 defense, +10 Stamina|Armor kit",
    -- chest
    ["s1213616"] = "Living Stats|+4 to all stats, +15 nature resistance",
    ["s13941"] = "Stats|+3 to all stats",
    ["s20025"] = "Greater Stats|+4 to all stats",
    ["s20028"] = "Major Intellect|+10 Intellect",
    -- wrists
    ["249539"] = "Superior Deflection|More defense",
    ["s1220624"] = "Greater Spellpower|+16 spell power",
    ["s1248500"] = "Greater Agility|+7 Agility",
    ["s1248599"] = "Superior Agility|+9 Agility",
    ["s1248661"] = "Superior Intellect|+9 Intellect",
    ["s20010"] = "Superior Strength|+9 Strength",
    ["s20011"] = "Superior Stamina|+9 Stamina",
    ["s23801"] = "Mana Regeneration|4 mana every 5 seconds",
    ["s23802"] = "Healing Power|+24 healing, +8 spell damage",
    -- hands
    ["s1213622"] = "Holy Power|+20 holy damage",
    ["s1213626"] = "Arcane Power|+20 arcane damage",
    ["s1248640"] = "Superior Strength|+15 Strength",
    ["s1248645"] = "Natural Power|+20 nature damage",
    ["s13815"] = "Agility|+7 Agility",
    ["s13948"] = "Minor Haste|+1% attack and casting speed",
    ["s25073"] = "Shadow Power|+20 shadow damage",
    ["s25079"] = "Healing Power|+35 healing, +12 spell damage",
    ["s25080"] = "Superior Agility|+15 Agility",
    -- feet
    ["s1328948"] = "Speed|8% faster on foot",
    ["s13890"] = "Minor Speed|4% faster on foot",
    ["s20020"] = "Greater Stamina|+7 Stamina",
    ["s20023"] = "Greater Agility|+7 Agility",
    ["s20024"] = "Spirit|+5 Spirit",
    -- weapons
    ["s1248757"] = "Insight|Your spells can double your Spirit for 10 seconds",
    ["s1248805"] = "Revelation|A spell without a crit can make the next one a sure crit",
    ["s13898"] = "Fiery Weapon|Often 40 extra fire damage",
    ["s20034"] = "Crusader|Often heals you and gives +100 Strength for 15 seconds",
    ["s22749"] = "Spell Power|+30 spell damage",
    ["s22750"] = "Healing Power|+55 healing, +19 spell damage",
    ["s23800"] = "Agility|+15 Agility",
    -- shields and other off hands
    ["11168"] = "Lesser Block|+2% block",
    ["274395"] = "Excellent Stamina|+12 Stamina",
    ["s1219577"] = "Superior Intellect|+9 Intellect",
    ["s1219578"] = "Excellent Spirit|+12 Spirit",
    ["s1219579"] = "Wisdom|+6 Intellect, +5 Spirit",
    ["s1220623"] = "Critical Strike|+1% critical strike",
    -- two-handers
    ["249523"] = "Strength|+25 Strength",
    ["s1219580"] = "Spellblasting|+65 spell power",
    ["s1248607"] = "Mighty Spell Power|+55 spell damage and healing",
    ["s1248636"] = "Mighty Healing Power|+100 healing, +34 spell damage",
    ["s1248760"] = "Recovery|A parry or dodge against you heals you for 5% health",
    ["s20036"] = "Major Intellect|+9 Intellect",
    ["s27837"] = "Agility|+25 Agility",
    -- ranged
    ["18283"] = "Biznicks 247x128 Accurascope|+3% chance to hit|Scope",
    ["279272"] = "SAF-T Ultra Precision Scope|+2% critical strike|Scope",
}

enchants.classes.WARRIOR = {
    ARMS = { best = "11645,s1249019/s1249059,,s1219587,s20025,s20010,s1248640,11645,s13890,,,s20034," },
    FURY = { best = "11645,s1249019/s1249059,,s1219587,s20025,s20010,s1248640,11645,s13890,s20034,s20034,," },
    PROTECTION = { best = "11642,s1249059,,s1219587,s20025,s20011,s25080,11642,s1328948,s20034,,," },
}
enchants.classes.PALADIN = {
    HOLY = { best = "18330,s1249058,18182,s20014,s20028,s23802,s25079,18330,252487,s22750,s1220623,," },
    PROTECTION = { best = "11642/18329,249505/s1249057,,s1219587,279258/s20025,249539/s1220624,279258/s1213622,279258/18329,279258/s20023,s20034/s13898,11168/274395,," },
    RETRIBUTION = { best = "11645,s1249019/s1249057,,s1219587,s20025,s20010,s1248640/s1213622,11645,s20023,,,s20034/s1219580," },
}
enchants.classes.HUNTER = {
    BEASTMASTERY = { best = "11647,s1249059,,s1219587/s25084,s20025/s13941,s1248599/s1248500,s25080/s13815,11647,s13890/s20023,s23800,s23800,s27837,279272/18283" },
    MARKSMANSHIP = { best = "11647,s1249059,,s1219587/s25084,s20025/s13941,s1248599/s1248500,s25080/s13815,11647,s13890/s20023,s23800,s23800,s27837,279272/18283" },
    SURVIVAL = { best = "18329/11647,s1249059,,s1219587/s25084,s20025/s13941,s1248599/s1248500,s25080/s13815,18329/11647,s13890/s20023,s20034/s23800,s23800,,279272/18283" },
}
local rogue = "11647/18329,s1249059,,s1219587,s20025,s1248599,s25080,11647/18329,s13890,s20034,s23800,,"
enchants.classes.ROGUE = { ASSASSINATION = { best = rogue }, COMBAT = { best = rogue }, SUBTLETY = { best = rogue } }
enchants.classes.PRIEST = {
    DISCIPLINE = { best = "18330/11644,s1249058/s1249057,18182/18169,s25084/s20014,s1213616/s20025,s23802/s23801,s25079/s13948,18330/11644,s1328948/s20024,s22750/s1248757,s1219579/s1219577,s1248636/s20036," },
    HOLY = { best = "18330/11644,s1249058/s1249057,18182/18169,s25084/s20014,s1213616/s20025,s23802/s23801,s25079/s13948,18330/11644,s1328948/s20024,s22750/s1248757,s1219578/s1219577,s1248636/s20036," },
    SHADOW = { best = "18330,s1249057,18182,s20014/s25084,252487/s20025,s1220624,s25073/252487,18330/252487,s1328948/252487,s1248805,,s1219580/s1248607," },
}
enchants.classes.SHAMAN = {
    ELEMENTAL = { best = "18330,s1249057,,s25084,252487,s1220624,s1248645,18330,252487,s1248805,,," },
    ENHANCEMENT = { best = "18330,s1249019,,s25084,s20025,s20010,s1248640/s13948,252488,252488,s20034,s20034,s20034," },
    RESTORATION = { best = "18330,s1249058,,s25084,252487,s23802,s25079,18330,252487,s22750,,s1248636," },
}
enchants.classes.MAGE = {
    ARCANE = { best = "18330,s1249057,,s20015,252487,s1220624,s1213626,18330,252487,s1248805,s1219579,s1219580," },
    FIRE = { best = "18330,s1249057,,s20015,252487,s1220624,252487,18330,252487,s1248805,s1219579,s1219580," },
    FROST = { best = "18330,s1249057,,s20015,252487,s1220624,252487,18330,252487,s1248805,s1219579,s1219580," },
}
local warlock = "19788,s1249057,23545,s25084/s20014,s20028/s20025,s1220624/s1248661,s25073,252487,s13890/s20020,s22749,,s1219580,"
enchants.classes.WARLOCK = { AFFLICTION = { best = warlock }, DEMONOLOGY = { best = warlock }, DESTRUCTION = { best = warlock } }
enchants.classes.DRUID = {
    BALANCE = { best = "18330,s1249057,,s25084/s20014,252487/s20025,s1220624,s1213626,18330/252487,s1328948/252487,s22749,,s1219580/s1248607," },
    FERAL = {
        best = "11647/11645,s1249059/s1249019,,s1219587,252488/s20025,s1248599/s20010,s1248640/s25080,11647/11645,s20023,,,s20034,",
        tank = "11646,249505/s1249019,18182,s20015/20736,279258/15564,249539/s20011,279258/15564,279258/15564,s1328948/279258,,,s1248760/249523,",
    },
    RESTORATION = { best = "s15406,s1249058,18182,s20014/s25084,s20028/s20025,s23802/s1248661,s25079,s15406,s20024/s20020,s1248757,s1219578,s1248636," },
}
