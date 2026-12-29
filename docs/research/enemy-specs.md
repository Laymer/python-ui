# How the target frame finds out a specialization

| Source | When it works |
| --- | --- |
| Inspection (`NotifyInspect`, `INSPECT_READY`) | Players of your own side, close by. Exact: every talent names the group of its tree (`TraitNodeInfo.groupIDs`), the same groups as in [ClassSpecs.lua](../../PythonUI/Core/ClassSpecs.lua). |
| A spell that takes a talent (`UNIT_SPELLCAST_SUCCEEDED`) | Everybody, as soon as it is cast by the target or anyone with a name plate. The game may hide the spell (`SecretWhenUnitSpellCastRestricted`). |
| A buff that takes a talent (`C_UnitAuras.GetAuraDataByIndex`) | When the player is targeted, if the game does not hide auras. Only buffs the target has cast itself. |

Not used: `C_PvP.GetScoreInfo` has a `talentSpec`, but it is secret during a match (`SecretInActivePvPMatch`).

[Signatures.lua](../../PythonUI/Core/Signatures.lua) lists the castable talents with one rank from [Wowhead's talent trees for Forever](https://www.wowhead.com/forever/talent-calc), read on 2026-12-28. The number is the least a player must have spent in that tree: five for each row above, and one for the talent. The deepest talent seen decides. At 31 points no other tree can have more, because there are 51 in all. Below that it is a good guess that a deeper talent corrects. Two equally deep ones show the art of the class.
