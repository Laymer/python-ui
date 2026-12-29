# Gear while leveling

`PythonUI/Modules/Data/Leveling.lua` holds the best item for every slot at every level from 1 to 59, for all 27 specializations and both factions. `tools/leveling.py` writes it; do not edit it by hand.

## Source

The item table of the Wowhead gear planner for WoW Forever (<https://www.wowhead.com/forever/gear-planner>), read on 2026-12-28 for game version 1.60.1: stats, required level, and where an item comes from. Zone names come from the same site. Neither file is part of this project.

## Method

- Every item gets a number: its stats, weighted for the specialization and the level with the weights of the addon itself (`PythonUI/Modules/Upgrade.lua`). The loot hints use the same, so page and hints agree.
- The first choice can be planned: a named enemy, chest or dungeon, a quest, or crafting that is not bound to the crafter. The second choice is a world drop from the auction house, shown when it is at least 8% better.
- A new item replaces the last one when it is at least 3% better. Otherwise the list would change for nothing.
- A quest item counts from the level at which the quest can be done, where the source knows it.
- Mail and plate count from level 40 for the classes that learn them then.
- Weapons: Arms, Retribution and Enhancement use a two-hander, Fury two weapons from level 40, rogues a pair from level 10, hunters from 20 if it is better, Protection a shield, Assassination daggers. For all others the better of the two ways counts.
- Dungeons in the middle of the other faction's land do not count.

## Left out

Raids, PvP and reputation rewards, vendors, items that need a profession, items with random suffixes, trinkets, relics, grey items, and items without a known source.

## Limits

An estimate, not a simulation. Effects ("chance on hit", "use") and set bonuses do not count. The source can be wrong or change with a patch. The addon compares what you wear in the same way, so an item with a strong effect can look weaker than it is.
