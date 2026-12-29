# Gear recommendations (0.8.0)

Read on 2026-12-28, game version 1.60.1. The lists are in `PythonUI/Modules/Data/Gear.lua`.

| Page | Source |
| --- | --- |
| PvE, before raids, and "Or ..." | Method, class guides, section Pre-Raid BIS: https://www.method.gg/wow-forever/class-guides |
| PvE, raid gear | wowtbc.gg, list "T1" with Barrow Deeps, Hyjal Summit and Onyxia: https://wowtbc.gg/warcraftforever/bis-list/ |
| PvP, both steps | Forever Battlegrounds, "Just dinged 60" and "End-game PvP gear": https://foreverbattlegrounds.com/gearing/ |

- Only facts were taken: item, slot and where it comes from. No texts, scores or data files were copied. ForeverDB and GearQuest Forever were not used, because of their terms.
- Item numbers come from the links of these pages. For 87 raid items they were looked up in Wowhead's search by their exact name.
- Items that exist for one faction only are paired with their twin of the other faction.
- Some items exist with two numbers, so the addon also compares names.
- Not verified in the game: drop places, and the picks themselves. The guides differ in age (November and December 2026).

## Specialization of a target

After `NotifyInspect` and `INSPECT_READY`, `C_Traits` answers for the inspected player with the configuration `Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID` (-1). The three talent trees are three blocks of columns, told apart by `posX`.
