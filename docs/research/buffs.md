# Buff reminder (0.9.0)

`PythonUI/Modules/Data/Buffs.lua` lists the buffs, `PythonUI/Skins/BuffReminder.lua` shows them. The numbers of all spells were checked against the tooltips of Wowhead for Forever on 2026-12-28, game version 1.60.1.

- Aura data is secret while the game restricts it (`C_Secrets.ShouldAurasBeSecret`): in combat, encounters and PvP matches. The reminder only looks outside of combat. If a value is secret, it says nothing.
- It compares names, so every rank and every language works.
- Weapons: `C_Item.GetWeaponEnchantInfo` returns permanent and temporary enchants. Anything that is not permanent counts.
- Omen of Clarity is passive in Forever. Battle Shout, Righteous Fury and Thorns are only asked for in a group or instance.
- Which blessing or armor is named first is our own choice by specialization. Any other one counts too.

## Party members (1.4.3)

- `ns.PartyBuffs` lists what a class casts on others: Power Word: Fortitude and Divine Spirit, Arcane Intellect, Mark of the Wild and Thorns, and the blessings. The tooltips of Wowhead for Forever were checked on 2026-12-29: each of them can be cast on a friendly target.
- Shouts, auras and totems reach the whole party on their own. Shadow Protection, Dampen Magic, Amplify Magic and Unending Breath depend on the fight or the place. None of these is asked for.
- Divine Spirit and Arcane Intellect: only members with mana. Thorns: only tanks, by the role of the group or an inspection.
- Any blessing counts, also one of another paladin. Which one is suggested is our own choice: Kings for tanks, Might for melee, Wisdom for all others.
- Only party1 to party4, so in a raid the own group. Members who are offline, dead, out of sight or out of range are left out. `UnitInRange` returns secret values, `C_Spell.IsSpellInRange` is used where it can be read.
