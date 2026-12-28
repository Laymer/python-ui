-- Stats for fights against other players, for every specialization.
-- Order and notes: docs/research/ws1-pvp-and-gold.md
--
--   ns:PvpStats(class, spec) -> { stats = list of { label, reason }, skip = the same, source = } or nil
local _, ns = ...

local LABELS = {
    weapon = "Weapon DPS", ranged = "Ranged weapon DPS", hit = "Hit to 5%", crit = "Crit",
    haste = "Haste", stamina = "Stamina", strength = "Strength", agility = "Agility",
    intellect = "Intellect", spirit = "Spirit", power = "Attack Power", rangedpower = "Ranged Attack Power",
    spell = "Spell Power", shadow = "Shadow damage", heal = "Healing Power", mp5 = "MP5",
    armor = "Armor", defense = "Defense", dodge = "Dodge", parry = "Parry", block = "Block",
}

-- There is no resilience in Forever, so Stamina does its job.
local STAMINA = "Nothing reduces crits or damage from players, so health is your best defense."

local ROLES = {
    melee = {
        why = {
            weapon = "Most of your attacks are built on weapon damage. Upgrade it first.",
            hit = "Removes misses against players of your level. A miss can cost you the kill.",
            crit = "Crits hit players at full strength, so they win short fights.",
            stamina = STAMINA,
            strength = "Attack power for every swing and ability.",
            agility = "Attack power or crit, plus some dodge.",
            power = "Raises all of your physical damage.",
            haste = "Faster auto attacks.",
            armor = "Softens rogues, warriors and hunters. Does nothing against spells.",
            dodge = "Avoids whole melee attacks, but only from the front.",
            parry = "Avoids whole melee attacks, but only from the front.",
            block = "Softens physical hits from the front.",
            intellect = "Mana for your spells.",
        },
    },
    caster = {
        why = {
            stamina = STAMINA,
            spell = "Adds damage to every spell you land.",
            crit = "Crits hit players at full strength. Great burst for a short fight.",
            hit = "Fewer resisted spells, which matters most for your crowd control.",
            haste = "Shorter casts give enemies less time to interrupt you.",
            intellect = "A larger mana pool and a little spell crit.",
            spirit = "Brings mana back between fights.",
            mp5 = "Steady mana for long battlegrounds.",
        },
        skip = {
            { "Hit above 5%", "Made for raid bosses. Players are easier to hit." },
            { "Strength", "Only helps melee attacks." },
        },
    },
    healer = {
        why = {
            stamina = "Healers are attacked first, and nothing reduces crits from players.",
            heal = "Bigger heals keep up with sudden damage.",
            mp5 = "Steady mana, even while you are casting.",
            intellect = "A larger mana pool for long fights.",
            spirit = "Brings mana back while you are not casting.",
            crit = "Now and then a much bigger heal for the same mana.",
            haste = "Shorter casts give enemies less time to interrupt you.",
            spell = "Helps the damage spells you cast between heals.",
        },
        skip = {
            { "Hit", "Heals cannot miss." },
            { "Strength", "Only helps melee attacks." },
        },
    },
}

local HIT = { "Hit above 5%", "Made for raid bosses. Players are easier to hit." }
local NO_MANA = { "Intellect", "You have no mana to fill." }
local NO_REGEN = { "Spirit", "Only restores health out of combat." }
local SUREFOOTED = "Removes misses against players. Surefooted already gives 3% of the 5%."

local function rogue(hit)
    return {
        role = "melee",
        why = {
            hit = hit, agility = "Attack power, crit and dodge in one.",
            stamina = "Lets you survive when Vanish is not ready.",
        },
        skip = { NO_MANA, NO_REGEN, { "Spell Power", "Your damage comes from your weapons." } },
    }
end

local function warrior(why)
    return { role = "melee", why = why, skip = { NO_MANA, NO_REGEN, { "Spell Power", "Your damage comes from your weapon." } } }
end

local function hunter(why)
    why.ranged = why.ranged or "Your shots are built on it. Upgrade it first."
    why.agility = "Your main stat: ranged attack power and crit."
    why.hit = SUREFOOTED
    why.intellect = "More mana for long battlegrounds."
    why.rangedpower = "Raises the damage of your shots."
    return { role = "melee", why = why, skip = { HIT, { "Spirit", "Slow mana recovery that adds no damage." } } }
end

local function healer(why) return { role = "healer", why = why } end
local function caster(why) return { role = "caster", why = why or {} } end

local SPECS = {
    WARRIOR = {
        ARMS = warrior({
            weapon = "Mortal Strike hits as hard as your weapon. Take the biggest one.",
            hit = "Missing Mortal Strike or Hamstring can cost you the kill.",
        }),
        FURY = warrior({
            strength = "2 attack power per point.",
            hit = "Past 5% only auto attacks with two weapons still gain.",
        }),
        PROTECTION = warrior({
            stamina = "Health helps against every class and every kind of damage.",
            hit = "Fewer missed stuns and interrupts. Low, but not worthless.",
        }),
    },
    PALADIN = {
        HOLY = healer({ intellect = "More mana and a little spell crit." }),
        PROTECTION = {
            role = "melee",
            why = {
                stamina = "Health helps against every class and every kind of damage.",
                defense = "Enemies hit and crit you less, and you block, dodge and parry more.",
                dodge = "Avoids whole melee attacks from the front.",
            },
            skip = { HIT, { "Healing Power", "Only strengthens heals, not your damage." } },
        },
        RETRIBUTION = {
            role = "melee",
            why = {
                weapon = "Seal of Command builds on it. Take a slow, heavy weapon.",
                hit = "Removes misses against players. Precision already gives 3% of the 5%.",
                strength = "2 attack power per point.",
            },
            skip = { HIT, { "Healing Power", "Only strengthens heals, not your damage." } },
        },
    },
    HUNTER = {
        BEASTMASTERY = hunter({ crit = "Bigger burst while your pet keeps up the pressure." }),
        MARKSMANSHIP = hunter({ crit = "Aimed Shot crits decide fights before they reach you." }),
        SURVIVAL = hunter({ weapon = "Your strikes are built on it. Upgrade it first." }),
    },
    ROGUE = {
        ASSASSINATION = rogue("Removes misses against players. Precision counts toward the 5%."),
        COMBAT = rogue("Removes misses against players. Precision already gives 3% of the 5%."),
        SUBTLETY = rogue("A missed opener wastes your stealth. Past 5% only auto attacks gain."),
    },
    PRIEST = {
        DISCIPLINE = healer({ heal = "Bigger shields and heals in the few seconds that count." }),
        HOLY = healer({}),
        SHADOW = caster({
            shadow = "Raises all of your main damage.",
            hit = "Low need: Shadow Focus covers most of it for Shadow spells.",
        }),
    },
    SHAMAN = {
        ELEMENTAL = caster({ spell = "Your burst with Lightning Bolt and shocks grows with it." }),
        ENHANCEMENT = {
            role = "melee",
            why = {
                weapon = "Stormstrike and Windfury hit as hard as your weapon.",
                strength = "2 attack power per point.",
                intellect = "Mana for shocks, totems and emergency heals.",
            },
            skip = { HIT, { "Defense", "A tank stat. Take Stamina instead." } },
        },
        RESTORATION = healer({}),
    },
    MAGE = {
        ARCANE = caster(),
        FIRE = caster({ crit = "Crits set off Ignite, so one lucky cast can win the fight." }),
        FROST = caster({
            hit = "A resisted Frost Nova or Polymorph can lose you the fight.",
            crit = "Frozen targets take crits often, and those hit very hard.",
        }),
    },
    WARLOCK = {
        AFFLICTION = caster({ shadow = "Raises every curse, drain and damage over time." }),
        DEMONOLOGY = caster({ stamina = "Health is also mana through Life Tap, and it outlasts burst." }),
        DESTRUCTION = caster({ crit = "Your big fire and shadow spells win fights with crits." }),
    },
    DRUID = {
        BALANCE = caster(),
        FERAL = {
            role = "melee",
            why = {
                stamina = "Nothing reduces crits from players, and Bear Form multiplies it.",
                agility = "Attack power in Cat Form, crit and dodge.",
                strength = "2 attack power per point.",
            },
            skip = { HIT, { "Spell Power", "Claws and bites do not scale with it." } },
        },
        RESTORATION = healer({
            mp5 = "Steady mana, since you outlast enemies instead of racing them.",
            heal = "Raises every heal, including each tick over time.",
        }),
    },
}

-- Most important first. Each word is a key of LABELS.
local ORDER = {
    WARRIOR = {
        ARMS = "weapon strength stamina hit crit agility",
        FURY = "strength stamina hit crit weapon agility",
        PROTECTION = "stamina armor strength dodge parry block hit",
    },
    PALADIN = {
        HOLY = "stamina heal mp5 intellect crit",
        PROTECTION = "stamina defense hit strength dodge armor",
        RETRIBUTION = "weapon strength stamina hit crit",
    },
    HUNTER = {
        BEASTMASTERY = "ranged agility hit stamina crit haste rangedpower intellect",
        MARKSMANSHIP = "ranged hit agility crit stamina haste rangedpower intellect",
        SURVIVAL = "weapon hit agility stamina crit power dodge parry",
    },
    ROGUE = {
        ASSASSINATION = "weapon hit agility crit stamina power",
        COMBAT = "weapon hit agility crit stamina dodge",
        SUBTLETY = "weapon hit agility crit stamina power",
    },
    PRIEST = {
        DISCIPLINE = "stamina heal mp5 intellect spirit",
        HOLY = "stamina heal mp5 intellect spirit",
        SHADOW = "stamina shadow hit crit intellect",
    },
    SHAMAN = {
        ELEMENTAL = "spell stamina crit hit intellect mp5",
        ENHANCEMENT = "weapon strength stamina crit hit intellect agility",
        RESTORATION = "heal stamina mp5 intellect crit spirit",
    },
    MAGE = {
        ARCANE = "stamina spell crit hit intellect mp5",
        FIRE = "stamina spell crit hit intellect mp5",
        FROST = "stamina spell hit crit intellect mp5",
    },
    WARLOCK = {
        AFFLICTION = "shadow stamina intellect spirit",
        DEMONOLOGY = "stamina spell intellect spirit",
        DESTRUCTION = "spell crit stamina intellect",
    },
    DRUID = {
        BALANCE = "stamina spell crit hit haste mp5 intellect",
        FERAL = "stamina agility crit hit strength power dodge",
        RESTORATION = "mp5 stamina heal spell haste intellect crit",
    },
}

local PAGE = "https://foreverbattlegrounds.com/gearing/%s/%s/"
ns.PvpDate, ns.PvpVersion = "2026-12-28", "1.60.1"

local function list(source)
    local out = {}
    for _, item in ipairs(source) do out[#out + 1] = { label = item[1], reason = item[2] } end
    return out
end

function ns:PvpStats(class, spec)
    local info, order = (SPECS[class] or {})[spec], (ORDER[class] or {})[spec]
    if not info or not order then return end
    local role = ROLES[info.role]
    local stats = {}
    for key in order:gmatch("%S+") do
        stats[#stats + 1] = { label = LABELS[key], reason = info.why[key] or role.why[key] }
    end
    local slug = spec == "BEASTMASTERY" and "beast-mastery" or spec:lower()
    return { stats = stats, skip = list(info.skip or role.skip), source = PAGE:format(class:lower(), slug) }
end
