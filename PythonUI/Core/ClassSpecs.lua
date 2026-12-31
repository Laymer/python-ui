local _, ns = ...

-- Display order and numeric identities for 1.60.1.71619. Only names are localizable.
-- See docs/research/ws1-specializations.md for the two source tables.
ns.Classes = {
    WARRIOR = {
        tree = 1117,
        { key = "ARMS", name = "Arms", group = 11650, skill = 26 },
        { key = "FURY", name = "Fury", group = 11657, skill = 256 },
        { key = "PROTECTION", name = "Protection", group = 11670, skill = 257 },
    },
    PALADIN = {
        tree = 1100,
        { key = "HOLY", name = "Holy", group = 11486, skill = 594 },
        { key = "PROTECTION", name = "Protection", group = 11541, skill = 267 },
        { key = "RETRIBUTION", name = "Retribution", group = 11559, skill = 184 },
    },
    HUNTER = {
        tree = 1091,
        { key = "BEASTMASTERY", name = "Beast Mastery", group = 11372, skill = 50 },
        { key = "MARKSMANSHIP", name = "Marksmanship", group = 11371, skill = 163 },
        { key = "SURVIVAL", name = "Survival", group = 11370, skill = 51 },
    },
    ROGUE = {
        tree = 1111,
        { key = "ASSASSINATION", name = "Assassination", group = 11580, skill = 253 },
        { key = "COMBAT", name = "Combat", group = 11573, skill = 38 },
        { key = "SUBTLETY", name = "Subtlety", group = 11572, skill = 39 },
    },
    PRIEST = {
        tree = 1114,
        { key = "DISCIPLINE", name = "Discipline", group = 11608, skill = 613 },
        { key = "HOLY", name = "Holy", group = 11615, skill = 56 },
        { key = "SHADOW", name = "Shadow", group = 11622, skill = 78 },
    },
    SHAMAN = {
        tree = 1082,
        { key = "ELEMENTAL", name = "Elemental", group = 11326, skill = 375 },
        { key = "ENHANCEMENT", name = "Enhancement", group = 11363, skill = 373 },
        { key = "RESTORATION", name = "Restoration", group = 11362, skill = 374 },
    },
    MAGE = {
        tree = 1112,
        { key = "ARCANE", name = "Arcane", group = 11582, skill = 237 },
        { key = "FIRE", name = "Fire", group = 11594, skill = 8 },
        { key = "FROST", name = "Frost", group = 11601, skill = 6 },
    },
    WARLOCK = {
        tree = 1116,
        { key = "AFFLICTION", name = "Affliction", group = 11629, skill = 355 },
        { key = "DEMONOLOGY", name = "Demonology", group = 11636, skill = 354 },
        { key = "DESTRUCTION", name = "Destruction", group = 11637, skill = 593 },
    },
    DRUID = {
        tree = 1089,
        { key = "BALANCE", name = "Balance", group = 11328, skill = 574 },
        { key = "FERAL", name = "Feral", group = 11347, skill = 134 },
        { key = "RESTORATION", name = "Restoration", group = 11340, skill = 573 },
    },
}

ns.SayAll(ns.Classes)
