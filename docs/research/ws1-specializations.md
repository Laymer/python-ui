# Forever specialization detection

## Build 1.60.1.71619

I joined [TraitNodeGroupDisplayInfo, records 1–27](https://wago.tools/db2/TraitNodeGroupDisplayInfo/csv?build=1.60.1.71619) to [SkillLine](https://wago.tools/db2/SkillLine/csv?build=1.60.1.71619) on `SkillLineID = ID`. The table shows each group ID followed by its skill line ID in `OrderIndex` order. Display names are for humans. The game calls three of these lines Shadow Magic, Elemental Combat and Feral Combat. The addon uses Shadow, Elemental and Feral.

| Class | Tree | First | Second | Third |
| --- | ---: | --- | --- | --- |
| Warrior | 1117 | Arms 11650 / 26 | Fury 11657 / 256 | Protection 11670 / 257 |
| Paladin | 1100 | Holy 11486 / 594 | Protection 11541 / 267 | Retribution 11559 / 184 |
| Hunter | 1091 | Beast Mastery 11372 / 50 | Marksmanship 11371 / 163 | Survival 11370 / 51 |
| Rogue | 1111 | Assassination 11580 / 253 | Combat 11573 / 38 | Subtlety 11572 / 39 |
| Priest | 1114 | Discipline 11608 / 613 | Holy 11615 / 56 | Shadow 11622 / 78 |
| Shaman | 1082 | Elemental 11326 / 375 | Enhancement 11363 / 373 | Restoration 11362 / 374 |
| Mage | 1112 | Arcane 11582 / 237 | Fire 11594 / 8 | Frost 11601 / 6 |
| Warlock | 1116 | Affliction 11629 / 355 | Demonology 11636 / 354 | Destruction 11637 / 593 |
| Druid | 1089 | Balance 11328 / 574 | Feral 11347 / 134 | Restoration 11340 / 573 |

## Active character and committed points

1. Read the player's [active group](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpecializationInfoDocumentation.lua#L41-L55) without inspect or pet flags. Check [active config](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/ClassTalentsDocumentation.lua#L73-L80) against the [slot mapping](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpecializationInfoDocumentation.lua#L90-L103). Either may be nil. A disagreement means the transition is incomplete. Never use an event's config ID as the active one.
2. Check [config ID, type and tree membership](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua#L1013-L1022). Accept [CamelotCombat or Combat](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/TraitConstantsDocumentation.lua#L127-L139), subject to the same group validation. The visible talent tab can be inactive, so no frame state enters the calculation.
3. [ConfigHasStagedChanges](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua#L107-L120) gates reads because [GetGroupCurrencyInfo](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua#L281-L310) has no argument for excluding previews. During a preview the detector reuses a committed result only when class, slot and config ID all match. With no matching result, it reports `PREVIEW_NO_CACHE` and uses `DEFAULT`.
4. Validate the [display records](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua#L1080-L1091) against all three group and skill pairs. Follow the [Camelot talent frame's ID lookup](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua#L82-L121) and [header calculation](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua#L331-L344). A missing currency row contributes zero. A present row must contain the first currency and a readable nonnegative integer `spent`. Duplicate, unknown or incomplete records fail closed.
5. The unique largest positive total wins. Ties for first place and all-zero totals select `DEFAULT`. A hybrid build of 20 / 15 / 16 selects the first tree. Druid form never affects the result.

The numeric identities and call signatures are checked against build data and published source. Actual event ordering, dual-spec transitions, staged respec behavior and totals still require testing with live characters. For a future build, repeat the table join and compare the IDs before updating the registry and independent test data.
