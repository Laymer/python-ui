-- Why each stat is worth having, or not, for every specialization.
-- Notes and sources: docs/research/ws1-stat-reasons.md
--
--   ns:StatReasons(class, key, entry, text)  text: one line of entry.stats
--       -> list of { label, reason }, one for each stat named in the line
--   ns:SkippedStats(class, key, entry)       -> list of { label, reason }
local _, ns = ...

-- Names in the data files -> key in the tables below.
local KEYS = {
    ["spell damage"] = "spell", ["spell power"] = "spell",
    ["fire damage"] = "school", ["shadow damage"] = "school",
    ["arcane damage"] = "school", ["nature damage"] = "school",
    ["healing power"] = "heal", ["spell crit"] = "crit",
    ["melee hit"] = "hit", ["spell hit"] = "hit",
    ["spell pierce"] = "piercing", ["spell piercing"] = "piercing",
    ["attack power"] = "power", ap = "power",
    ["weapon dps"] = "weapon", ["weapon damage"] = "weapon", ["wand dps"] = "wand",
    ["block chance"] = "block", ["block value"] = "blockvalue",
}

local ROLES = {
    caster = {
        why = {
            spell = "Adds damage to every spell you cast.",
            school = "Works like spell damage, but only for spells of this school.",
            hit = "Raid bosses resist spells until you reach 17%. A miss wastes the cast and its mana.",
            crit = "More spells land as critical strikes for bonus damage.",
            haste = "Shorter casts, so more spells in the same time.",
            piercing = "Cuts through resistance. Does nothing once the target has none left.",
            intellect = "A larger mana pool and a little spell crit.",
            spirit = "Brings mana back while you are not casting.",
            mp5 = "Steady mana, even while you are casting.",
            stamina = "More health. Keeps you alive but adds no damage.",
            armor = "Softens melee hits while you quest alone.",
            wand = "Your wand finishes enemies and saves mana at low level.",
        },
        leveling = { hit = "Fewer resisted spells, most of all against enemies above your level." },
        skip = {
            { "Strength", "Only helps melee attacks." },
            { "Agility", "Dodge, armor and melee crit. Nothing for your spells." },
            { "Expertise", "Only stops melee attacks from being dodged or parried." },
            { "Defense", "A tank stat. You should not be the one getting hit." },
        },
    },
    healer = {
        why = {
            heal = "Makes every heal bigger. Your strongest stat.",
            intellect = "15 mana per point, plus a little spell crit.",
            spirit = "Brings mana back while you are not casting.",
            mp5 = "Steady mana, whether you are casting or not.",
            crit = "Critical heals restore far more for the same mana.",
            haste = "Heals land sooner, but mana also runs out sooner.",
            stamina = "More health, so you survive long enough to heal.",
            armor = "Softens melee hits while you are out in the world.",
        },
        skip = {
            { "Hit", "Heals cannot miss." },
            { "Spell piercing", "Friends do not resist your heals." },
            { "Strength", "Only helps melee attacks." },
            { "Agility", "Dodge, armor and melee crit. Nothing for your heals." },
            { "Defense", "A tank stat. It does not help you heal." },
        },
    },
    melee = {
        why = {
            weapon = "Most of your attacks are built on weapon damage.",
            strength = "Attack power for every swing and ability.",
            agility = "Adds attack power or crit, and some dodge.",
            power = "Raises all of your physical damage.",
            hit = "Removes misses on raid bosses. Special attacks need no more than 8%.",
            expertise = "Stops bosses from dodging your attacks. Dodges are gone at 6.5%.",
            crit = "Critical strikes deal double damage.",
            haste = "Faster auto attacks.",
            stamina = "More health. Good to have, but adds no damage.",
            spirit = "Restores health between fights, so you rest less.",
        },
        leveling = { hit = "Fewer misses, most of all against enemies above your level." },
    },
}

local function healing(why) return { role = "healer", why = why } end

local HUNTER = {
    role = "melee",
    why = {
        agility = "Your best stat: attack power and crit, and your pet inherits your crit.",
        intellect = "Careful Aim turns all of it into attack power, on top of the extra mana.",
        strength = "A little attack power, but no crit. Agility does more.",
    },
    variants = { ["No Careful Aim"] = { intellect = "Only mana until you learn Careful Aim, so it comes last." } },
    skip = {
        { "Spirit", "Slow mana recovery that adds no damage." },
        { "Healing power", "You do not cast heals." },
        { "Defense", "Your pet or the tank should be taking the hits." },
        { "Block value", "You do not carry a shield." },
    },
}

local function rogue(expertise)
    return {
        role = "melee",
        why = {
            agility = "Your main stat: attack power, crit and dodge in one.",
            strength = "Attack power like Agility, but without the crit.",
            hit = "Removes misses. Count the 3% from Precision toward the 8%.",
            expertise = expertise or "Bosses stop dodging you. A dodged finisher is lost damage.",
            stamina = "More health for longer fights while you level.",
        },
        skip = {
            { "Stamina", "Only health. Take it when it is free, do not chase it." },
            { "Intellect", "Rogues use energy, not mana." },
            { "Spirit", "Only restores health out of combat." },
            { "Spell power", "Your damage comes from your weapons." },
            { "Defense", "A tank stat. The tank should be taking the hits." },
        },
    }
end

local function warrior(why)
    why.spirit = "Restores health between fights, so you eat less and pull more."
    why.intellect = "Warriors have no mana. Take it only when nothing else is offered."
    return {
        role = "melee", why = why,
        skip = {
            { "Intellect", "Warriors use rage, not mana." },
            { "Spirit", "Only restores health out of combat." },
            { "Spell power", "Your damage comes from your weapons." },
            { "MP5", "You have no mana to restore." },
        },
    }
end

local LIFE_TAP = "Health is mana for you: Life Tap turns one into the other."
local ANTI_CRIT = "At 440 bosses can no longer land critical hits on you."
local HEALS_ONLY = { "Healing power", "Only strengthens heals, not your damage." }

local SPECS = {
    DRUID = {
        BALANCE = {
            role = "caster",
            why = {
                piercing = "Strong per point, but it uses up item budget. The first 5 points do nothing.",
                haste = "More Wraths and Starfires in the same time.",
                school = "Works like spell damage, but only for this half of your spells.",
            },
            skip = { HEALS_ONLY },
        },
        FERAL = {
            role = "melee",
            why = {
                weapon = "Your claws take over your weapon's DPS, so a better weapon hits harder.",
                strength = "2 attack power per point, and Heart of the Wild adds more.",
                agility = "Attack power in Cat Form, crit and dodge.",
                power = "Raises all Cat and Bear damage.",
                spirit = "Mana and health back between fights.",
                intellect = "Mana for shapeshifting and heals between fights.",
                spell = "Only helps the few spells you cast outside your forms.",
                heal = "Only helps the heals you cast outside your forms.",
                hit = "Removes misses. Nature's Reach can give up to 4% of the 8%.",
                expertise = "Bosses stop dodging at 6.5%. From behind they do not parry, so stop there.",
                stamina = "More health, multiplied again in Bear Form.",
            },
            variants = {
                Bear = {
                    weapon = "Your paws take over 2.5 times your weapon's DPS: the biggest gain in threat.",
                    expertise = "6.5% stops dodges and 14% stops parries. You face the boss, so you want both.",
                    strength = "Attack power for damage and threat.",
                    agility = "Dodge, armor and crit: protection and threat in one stat.",
                    armor = "Less damage from every physical hit. Bear Form multiplies it, up to the cap.",
                    defense = ANTI_CRIT,
                    stamina = "Your health pool, the buffer against heavy hits.",
                    dodge = "Avoids whole hits, and gains value the more you have.",
                },
            },
            skip = {
                { "Intellect", "Your forms fight with energy and rage, not mana." },
                { "Spirit", "Only for recovery. It adds nothing to a fight in Cat or Bear Form." },
                { "Spell power", "Claws and bites do not scale with it." },
                { "Block value", "Druids cannot use shields." },
            },
        },
        RESTORATION = healing({
            heal = "Directly raises every heal, including each tick of your heals over time.",
            spirit = "Living Spirit and Bloom make it worth more to you.",
            crit = "Your heals over time can crit too, which raises your total healing.",
            haste = "Faster casts, but your heals over time do not tick any faster.",
        }),
    },
    HUNTER = { BEASTMASTERY = HUNTER, MARKSMANSHIP = HUNTER, SURVIVAL = HUNTER },
    MAGE = {
        ARCANE = {
            role = "caster",
            why = { haste = "More casts, and more of them fit into Arcane Power." },
        },
        FIRE = {
            role = "caster",
            why = {
                crit = "Ignite and Heating Up both feed on crits. Most of your damage starts here.",
                piercing = "Cuts through Fire resistance. Does nothing against targets without it.",
            },
        },
        FROST = {
            role = "caster",
            why = {
                crit = "Ice Shards doubles the bonus damage of Frost crits.",
                piercing = "Cuts through Frost resistance. Does nothing against targets without it.",
            },
        },
    },
    PALADIN = {
        HOLY = healing({
            heal = "Directly raises the healing of all your spells.",
            crit = "Bigger heals, and Illumination gives mana back on every crit.",
            spirit = "Reverence keeps 30% of this mana recovery going while you cast.",
            haste = "Heals land sooner, but it does nothing for your mana.",
        }),
        PROTECTION = {
            role = "melee",
            why = {
                defense = ANTI_CRIT,
                stamina = "Your health pool, the buffer against heavy hits.",
                hit = "A miss is lost threat. Precision covers 3% of the 8%.",
                expertise = "Fewer dodged and parried attacks, so your threat is steadier.",
                spell = "Your main source of threat: Holy damage scales with it.",
                block = "Blocks more hits, but loses value if crush immunity is out of reach.",
                blockvalue = "Each block stops a little more damage.",
                crit = "A little extra threat, nothing for survival.",
                strength = "Some attack power and block value.",
                intellect = "Mana to keep your abilities going.",
            },
            leveling = { defense = "Fewer hits and crits taken. Matters more in dungeons than alone." },
            skip = {
                { "Strength", "One of your weakest stats: it only adds a little block value." },
                { "Agility", "Hardly found on your gear, and of little use." },
                { "Spirit", "Pleasant, but not worth giving up protection for." },
                { "Healing power", "Only strengthens heals, not your threat." },
            },
        },
        RETRIBUTION = {
            role = "melee",
            why = {
                weapon = "Seal of Command and your swings build on it. Take slow weapons.",
                hit = "Removes misses. Precision covers 3% of the 8%.",
                expertise = "6.5% stops dodges. Past that it only stops parries.",
                spell = "Seals, Judgement, Holy Strike and Exorcism all scale with it.",
                strength = "2 attack power per point for your weapon swings.",
                intellect = "Mana, plus spell crit for your Holy damage.",
                crit = "Counts for weapon and Holy attacks alike. Great once hit is covered.",
                spirit = "Health and mana back between fights.",
                agility = "A little crit and dodge, but nothing worth chasing.",
                heal = "Only helps when you heal yourself between fights.",
            },
            variants = {
                ["Full Champion"] = { intellect = "Worth picking up from level 40, once Champion of the Light is maxed." },
            },
            skip = {
                { "Agility", "Too little crit per point to go looking for it." },
                { "Spirit", "Pleasant, but not worth giving up damage for." },
                HEALS_ONLY,
                { "Defense", "A tank stat. The tank should be taking the hits." },
            },
        },
    },
    PRIEST = {
        DISCIPLINE = healing({
            heal = "Raises shields, Penance and every heal, so cheaper ranks go further.",
            intellect = "15 mana per point, and Mental Strength adds another 10%.",
            spirit = "Meditation keeps half of this mana recovery going while you cast.",
            crit = "Crits trigger Divine Aegis and Inspiration, protecting your target.",
        }),
        HOLY = healing({
            heal = "Raises every heal, so cheaper ranks go further.",
            spirit = "Spiritual Guidance turns 25% into healing power. Meditation keeps mana coming.",
            crit = "Bigger heals that also trigger Inspiration on your target.",
        }),
        SHADOW = {
            role = "caster",
            why = {
                spell = "Your main source of damage.",
                hit = "A missed spell is a big loss. Shadow Focus covers 5%.",
                crit = "Your damage over time can crit, and Shadowform doubles the crit bonus.",
                intellect = "Mana and a little crit. It adds little damage by itself.",
                spirit = "Only mana recovery. It adds little damage by itself.",
            },
            skip = { HEALS_ONLY, { "Stamina", "Useful to stay alive, but it adds no damage." } },
        },
    },
    ROGUE = {
        ASSASSINATION = rogue("Bosses stop dodging you. Worth as much as hit for you."),
        COMBAT = rogue(),
        SUBTLETY = rogue(),
    },
    SHAMAN = {
        ELEMENTAL = {
            role = "caster",
            why = {
                spell = "You need a lot of it. Take as much as you can once hit is covered.",
                haste = "More lightning in the same time. Superb whenever you find it.",
                crit = "Elemental Fury makes crits hit harder, and Water Shield gains from them too.",
                mp5 = "Helps in long fights, but adds no damage.",
                spirit = "Only mana while you are not casting. Not useless, just last.",
            },
            skip = { HEALS_ONLY },
        },
        ENHANCEMENT = {
            role = "melee",
            why = {
                hit = "8% removes misses on weapon skills. Up to 17% still helps your spells.",
                strength = "Attack power for every weapon swing. Stack it after hit.",
                intellect = "Mana for your shocks, plus a little spell crit.",
                crit = "Critical strikes start Flurry for faster swings.",
                agility = "The next best way to get crit when an item has no plain crit.",
                spell = "Strengthens your shocks and other spells.",
                spirit = "Mana recovery that keeps your spells coming.",
                mp5 = "Steady mana for your spells. Adds no damage itself.",
            },
            skip = {
                HEALS_ONLY,
                { "Defense", "A tank stat. The tank should be taking the hits." },
                { "Block value", "You are not the one who should be blocking." },
            },
        },
        RESTORATION = healing({
            heal = "A flat gain on every heal you cast.",
            crit = "Crits give mana through Water Shield and armor through Ancestral Healing.",
            spirit = "Mana while you are not casting. Mindfulness makes it more useful.",
        }),
    },
    WARLOCK = {
        AFFLICTION = {
            role = "caster",
            why = {
                haste = "Your damage over time does not tick faster, so it does little for you.",
                school = "Works like spell damage for your Shadow spells, which are most of them.",
                stamina = LIFE_TAP,
            },
        },
        DEMONOLOGY = {
            role = "caster",
            why = {
                school = "Boosts the school of the Brand you picked. Match it to your build.",
                haste = "More casts, but gear with it may be rare.",
                stamina = LIFE_TAP,
            },
        },
        DESTRUCTION = {
            role = "caster",
            why = {
                haste = "More casts in the same time, but gear with it may be rare.",
                crit = "Your talents already give plenty, so more is worth less.",
                stamina = LIFE_TAP,
            },
        },
    },
    WARRIOR = {
        ARMS = warrior({
            hit = "Removes misses. A missed special attack is lost damage.",
            crit = "Double damage, and your big weapon makes every crit count.",
            expertise = "Stops bosses from dodging your attacks.",
            haste = "Faster swings, which also bring in more rage.",
            strength = "2 attack power per point.",
            agility = "Mostly a source of extra crit.",
        }),
        FURY = warrior({
            hit = "Removes misses from your special attacks. The first thing to cover.",
            ["hit+"] = "Past 8% only auto attacks still gain, so other stats come first.",
            crit = "Double damage, and it keeps Flurry running.",
            haste = "Faster swings with both weapons and more rage.",
            strength = "2 attack power per point.",
            agility = "Mostly a source of extra crit.",
        }),
        PROTECTION = warrior({
            stamina = "Your health pool, the buffer against heavy hits.",
            expertise = "Stops dodges, so your threat attacks land. Dodges are gone at 6.5%.",
            ["expertise+"] = "Now only removes parries. Still threat, but slower to pay off.",
            hit = "A miss is lost threat. Special attacks need no more than 8%.",
            defense = ANTI_CRIT,
            ["defense+"] = "A little less chance to be hit. No longer urgent.",
            armor = "Reduces every physical hit you take.",
            crit = "More threat from your attacks.",
            agility = "A little armor, dodge and crit.",
            strength = "Attack power for threat and a little block value.",
            parry = "Avoids a hit now and then, but you cannot count on it.",
            dodge = "Avoids a hit now and then, but you cannot count on it.",
        }),
    },
}

-- "Hit above 8%" -> "hit+", "Spell pierce (6+)" -> "piercing"
local function parse(text)
    local list = {}
    text = text:gsub("%s*%b()", ""):gsub(" >?= ", " / ")
    for label in (text .. " / "):gmatch("(.-) / ") do
        local key = label:lower()
        local above = key:find(" above ", 1, true)
        key = key:gsub(" above .*$", ""):gsub(" to .*$", "")
        list[#list + 1] = { label = label, key = (KEYS[key] or key) .. (above and "+" or "") }
    end
    return list
end

local function lookup(info, entry, key)
    for name, why in pairs(info.variants or {}) do
        if why[key] and entry.variant:find(name, 1, true) then return why[key] end
    end
    local role = ROLES[info.role]
    if entry.maxLevel < 60 then
        local reason = info.leveling and info.leveling[key] or role.leveling and role.leveling[key]
        if reason then return reason end
    end
    return info.why[key] or role.why[key]
end

function ns:StatReasons(class, spec, entry, text)
    local info, list = (SPECS[class] or {})[spec], parse(text)
    for _, item in ipairs(list) do item.reason = info and lookup(info, entry, item.key) end
    return list
end

function ns:SkippedStats(class, spec, entry)
    local info = (SPECS[class] or {})[spec]
    local used, list = {}, {}
    if not info then return list end
    for _, text in ipairs(entry.stats) do
        for _, item in ipairs(parse(text)) do used[item.key] = true end
    end
    for _, source in ipairs({ info.skip or {}, ROLES[info.role].skip or {} }) do
        for _, item in ipairs(source) do
            local key = parse(item[1])[1].key
            if not used[key] then
                used[key] = true
                list[#list + 1] = { label = item[1], reason = item[2] }
            end
        end
    end
    return list
end
