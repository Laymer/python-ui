-- Spells that only a talent teaches, and how many points in that tree it takes at least to have them.
-- Casting one, or wearing its buff, gives a specialization away (Inspect.lua). docs/research/enemy-specs.md
local _, ns = ...

ns.Signatures = {
    WARRIOR = {
        ARMS = {
            [1310222] = 16, -- Spearing Strike
            [12292] = 21, -- Sweeping Strikes
            [12294] = 31, -- Mortal Strike
        },
        FURY = {
            [12323] = 11, -- Piercing Howl
            [1329555] = 16, -- Reckless Swings
            [12328] = 21, -- Death Wish
            [23881] = 31, -- Bloodthirst
        },
        PROTECTION = {
            [12975] = 11, -- Last Stand
            [12809] = 21, -- Concussion Blow
            [23922] = 31, -- Shield Slam
        },
    },
    PALADIN = {
        HOLY = {
            [20216] = 11, -- Divine Favor
            [1328548] = 16, -- Oath of Light
            [1311606] = 21, -- Holy Shock
            [1310911] = 31, -- Light's Vigil
        },
        PROTECTION = {
            [1311015] = 11, -- Templar's Bulwark
            [1310994] = 16, -- Swift Judgement
            [20925] = 21, -- Holy Shield
        },
        RETRIBUTION = {
            [20375] = 11, -- Seal of Command
            [20066] = 21, -- Repentance
        },
    },
    HUNTER = {
        BEASTMASTERY = {
            [1293241] = 16, -- Summon Hawk
            [19577] = 21, -- Intimidation
            [19574] = 31, -- Bestial Wrath
        },
        MARKSMANSHIP = {
            [1299346] = 16, -- Trueshot Aura
            [19503] = 21, -- Scatter Shot
            [1310687] = 31, -- Sniper Shot
        },
        SURVIVAL = {
            [19263] = 11, -- Deterrence
            [19306] = 16, -- Counterattack
            [1317257] = 21, -- Strider Kick
        },
    },
    ROGUE = {
        ASSASSINATION = {
            [14177] = 16, -- Cold Blood
            [399956] = 31, -- Mutilate
        },
        COMBAT = {
            [14251] = 11, -- Riposte
            [13877] = 21, -- Blade Flurry
            [13750] = 31, -- Adrenaline Rush
        },
        SUBTLETY = {
            [14183] = 11, -- Premeditation
            [14278] = 16, -- Ghostly Strike
            [14185] = 21, -- Preparation
            [16511] = 21, -- Hemorrhage
            [1316709] = 31, -- Death Mark
        },
    },
    PRIEST = {
        DISCIPLINE = {
            [14751] = 11, -- Inner Focus
            [402174] = 21, -- Penance
            [10060] = 31, -- Power Infusion
        },
        HOLY = {
            [15237] = 11, -- Holy Nova
            [401859] = 31, -- Prayer of Mending
        },
        SHADOW = {
            [15407] = 11, -- Mind Flay
            [15286] = 16, -- Vampiric Embrace
            [15487] = 21, -- Silence
            [15473] = 31, -- Shadowform
        },
    },
    SHAMAN = {
        ELEMENTAL = {
            [16166] = 31, -- Lightning Mastery
        },
        ENHANCEMENT = {
            [17364] = 16, -- Stormstrike
            [425336] = 31, -- Rage of the Farseer
        },
        RESTORATION = {
            [408510] = 11, -- Water Shield
            [16190] = 16, -- Mana Tide Totem
            [16188] = 21, -- Nature's Swiftness
            [408521] = 31, -- Riptide
        },
    },
    MAGE = {
        ARCANE = {
            [400574] = 11, -- Arcane Blast
            [1326079] = 16, -- Arcane Wrath
            [12043] = 21, -- Presence of Mind
            [12042] = 31, -- Arcane Power
        },
        FIRE = {
            [11366] = 11, -- Pyroblast
            [11113] = 21, -- Blast Wave
            [11129] = 31, -- Combustion
        },
        FROST = {
            [1312002] = 11, -- Ice Lance
            [11958] = 16, -- Ice Block
            [12472] = 21, -- Cold Snap
            [11426] = 31, -- Ice Barrier
        },
    },
    WARLOCK = {
        AFFLICTION = {
            [18288] = 11, -- Amplify Curse
            [18223] = 16, -- Curse of Exhaustion
            [18265] = 21, -- Siphon Life
            [1316697] = 31, -- Wrack
        },
        DEMONOLOGY = {
            [18788] = 11, -- Demonic Sacrifice
            [18708] = 16, -- Fel Domination
            [19028] = 21, -- Soul Link
        },
        DESTRUCTION = {
            [17877] = 11, -- Shadowburn
            [1293817] = 16, -- Conflagrate
            [1225228] = 21, -- Bane of Havoc
            [412758] = 31, -- Incinerate
        },
    },
    DRUID = {
        BALANCE = {
            [5570] = 16, -- Insect Swarm
            [24858] = 31, -- Moonkin Form
        },
        FERAL = {
            [1238122] = 11, -- Feral Charge
            [1328617] = 16, -- Lacerate
            [407995] = 31, -- Primal Bite
            [1322605] = 31, -- Shifting Power
        },
        RESTORATION = {
            [18562] = 16, -- Swiftmend
            [17116] = 21, -- Nature's Swiftness
            [408120] = 31, -- Wild Growth
        },
    },
}
