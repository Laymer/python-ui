# Buff reminder (0.9.0)

`PythonUI/Modules/Data/Buffs.lua` lists the buffs, `PythonUI/Skins/BuffReminder.lua` shows them. The numbers of all spells were checked against the tooltips of Wowhead for Forever on 2026-12-28, game version 1.60.1.

- Aura data is secret while the game restricts it (`C_Secrets.ShouldAurasBeSecret`): in combat, encounters and PvP matches. The reminder only looks outside of combat. If a value is secret, it says nothing.
- It compares names, so every rank and every language works.
- Weapons: `C_Item.GetWeaponEnchantInfo` returns permanent and temporary enchants. Anything that is not permanent counts.
- Omen of Clarity is passive in Forever. Battle Shout, Righteous Fury and Thorns are only asked for in a group or instance.
- Which blessing or armor is named first is our own choice by specialization. Any other one counts too.
