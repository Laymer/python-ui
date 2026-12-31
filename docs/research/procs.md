# Procs of WoW Forever 1.60.1 (build 71619)

What `PythonUI/Skins/ProcData.lua` times and where the numbers come from: the client tables `TraitDefinition`, `SpellEffect` (`EffectTriggerSpell`), `SpellMisc`, `SpellDuration`, `SpellAuraOptions`, `ItemEffect`, `ItemXItemEffect`, `ItemSetSpell` and `SpellItemEnchantment`, read on wago.tools.

- Only effects with a time between 3 and 60 seconds. Damage at once, like Fiery Weapon, leaves nothing to time.
- Effects that only wait for the next spell, like Presence of Mind or Combustion, have no time and are left out.
- Left out on purpose: Ignite (4 seconds, renewed all the time), stuns and roots, pressed abilities other than those named as main of a specialization.
- The time until an effect may start again is not known to addons.

## Warrior

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Enrage | 12 | 12880 |
| own | Flurry | 15 | 12966 |
| own | Bloodthrill | 5 | 1289681 |
| own | Gore Drinker | 8 | 1323969 |
| own | Blood Craze | 6 | 16488 |
| target | Deep Wound | 12 | 412609 |
| arms | Bloodthrill | 5 | 1289681 |
| arms | Sweeping Strikes | 20 | 12292 |
| fury | Enrage | 12 | 12880 |
| protection | Last Stand | 20 | 12976 |
| protection | Shield Block | 7 | 2565 |

## Paladin

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Redoubt | 10 | 20128 |
| own | Infusion of Light | 15 | 437063 |
| own | Iron Creed | 6 | 1311033 |
| own | Shieldsworn | 6 | 1328551 |
| own | Guarded by the Light | 15 | 415058 |
| own | Vengeance | 30 | 20050 |
| own | Echo of Fury | 15 | 1311701 |
| own | Echo of Command | 15 | 1311703 |
| own | Echo of Righteousness | 15 | 1311704 |
| own | Echo of Justice | 15 | 1311705 |
| own | Echo of Light | 15 | 1328198 |
| own | Echo of Wisdom | 15 | 1328206 |
| target | Vindication | 30 | 440667 |
| friend | Light's Vigil | 30 | 1310909, 1311593, 1311597 |
| holy | Infusion of Light | 15 | 437063 |
| protection | Holy Shield | 10 | 20925, 20927, 20928, 1239570 |
| retribution | Vengeance | 30 | 20050 |

## Hunter

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Quick Shots | 12 | 6150 |
| own | Quick Strikes | 12 | 1299448 |
| own | Rapid Killing | 20 | 415407 |
| own | Rapid Recuperation | 15 | 1242512 |
| own | Expose Prey | 10 | 1310726 |
| own | Resourcefulness | 30 | 1242688 |
| target | Lacerating Strikes | 21 | 1310536 |
| pet | Frenzy | 8 | 19615 |
| pet | Bestial Wrath | 18 | 19574 |
| beastmastery | Quick Shots | 12 | 6150 |
| beastmastery | Quick Strikes | 12 | 1299448 |
| marksmanship | Rapid Killing | 20 | 415407 |
| marksmanship | Rapid Fire | 15 | 3045 |
| survival | Expose Prey | 10 | 1310726 |

## Rogue

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Remorseless | 20 | 14143 |
| own | Venom | 6 | 1310703 |
| own | Boot Knife | 10 | 1329285 |
| own | Ghostly Strike | 7 | 1329326 |
| target | Hemorrhage | 15 | 16511 |
| target | Death Mark | 6 | 1316709, 1325756, 1325757, 1325758 |
| assassination | Venom | 6 | 1310703 |
| combat | Blade Flurry | 15 | 13877 |
| combat | Adrenaline Rush | 15 | 13750 |
| subtlety | Ghostly Strike | 7 | 1329326 |

## Priest

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Focused Casting | 6 | 27828 |
| own | Blessed Recovery | 6 | 27813 |
| own | Dark Inspiration | 10 | 1326168 |
| own | Spirit Tap | 15 | 15271 |
| own | Holy Purpose | 10 | 1284536 |
| target | Shadow Weaving | 15 | 15258 |
| friend | Inspiration | 15 | 14893 |
| friend | Divine Aegis | 12 | 431624 |
| discipline | Focused Casting | 6 | 27828 |
| discipline | Power Infusion | 15 | 10060 |
| holy | Holy Purpose | 10 | 1284536 |
| shadow | Dark Inspiration | 10 | 1326168 |

## Shaman

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Maelstrom Weapon | 30 | 408505 |
| own | Improved Stormstrike | 15 | 1238931 |
| own | Flurry | 15 | 16257 |
| own | Elemental Devastation | 10 | 30165 |
| own | Clearcasting | 15 | 16246 |
| target | Stormstrike | 12 | 17364 |
| friend | Ancestral Fortitude | 15 | 16177 |
| elemental | Clearcasting | 15 | 16246 |
| elemental | Lightning Mastery | 15 | 16166 |
| enhancement | Maelstrom Weapon | 30 | 408505 |
| restoration | Clearcasting | 15 | 16246 |

## Mage

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Clearcasting | 15 | 12536 |
| own | Arcane Blast | 18 | 400573 |
| own | Missile Barrage | 15 | 400589 |
| own | Heating Up | 20 | 400625 |
| own | Fingers of Frost | 15 | 400669, 400670 |
| own | Impact | 15 | 1239832 |
| target | Fire Vulnerability | 30 | 22959 |
| target | Winter's Chill | 15 | 12579 |
| arcane | Arcane Blast | 18 | 400573 |
| fire | Heating Up | 20 | 400625 |
| frost | Fingers of Frost | 15 | 400669, 400670 |

## Warlock

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Shadow Trance | 10 | 17941 |
| own | Soul Harvest | 10 | 1242853 |
| own | Decimation | 10 | 440873 |
| own | Shadow | 20 | 1293816 |
| own | Flame | 20 | 426311 |
| target | Shadow Vulnerability | 12 | 17794 |
| target | Demonic Brand | 10 | 1293696 |
| affliction | Shadow Trance | 10 | 17941 |
| demonology | Decimation | 10 | 440873 |
| destruction | Shadow | 20 | 1293816 |
| destruction | Flame | 20 | 426311 |

## Druid

| Kind | Effect | Seconds | Spells |
| --- | --- | --- | --- |
| own | Eclipse | 15 | 408255 |
| own | Nature's Grace | 3 | 16886 |
| own | Clearcasting | 15 | 16870 |
| target | Lacerate | 15 | 1328617, 1328616, 414644, 1235826, 1235827 |
| target | Insect Swarm | 12 | 5570, 24974, 24975, 24976, 24977 |
| balance | Eclipse | 15 | 408255 |
| feral | Clearcasting | 15 | 16870 |
| feral | Berserk | 15 | 417141 |
| restoration | Nature's Grace | 3 | 16886 |

## Weapons and their enchants

| Effect | Seconds | Spell |
| --- | --- | --- |
| Zeal | 15 | 8191 |
| Julie's Blessing | 12 | 8348 |
| Bladestorm | 9 | 9632 |
| Holy Shield | 60 | 9800 |
| Basilisk Skin | 5 | 10351 |
| Jang'thraze | 20 | 11657 |
| Enrage | 15 | 12686 |
| Haste | 10 | 13533 |
| Fury of Forgewright | 10 | 15494 |
| Lord General's Sword | 10 | 15602 |
| Felstriker | 3 | 16551 |
| Flame Wrath | 15 | 16560 |
| Strength of the Champion | 30 | 16916 |
| Destiny | 12 | 17152 |
| Argent Avenger | 10 | 17352 |
| Skullforge Brand | 10 | 17484 |
| Surge of Strength | 20 | 17499 |
| Focus | 4 | 18803 |
| Holy Strength | 15 | 20007 |
| Bonereaver's Edge | 10 | 21153 |
| Haste | 10 | 21165 |
| Eskhandar's Rage | 6 | 22640 |
| Sanctuary | 10 | 22850 |
| Speed | 10 | 22863 |
| Untamed Fury | 8 | 23719 |
| Enrage | 15 | 446327 |
| Troll Speed | 10 | 446729 |
| Flame Wrath | 15 | 461152 |
| Sanctuary | 10 | 463105 |
| Crusader's Zeal | 8 | 465414 |
| Kestrel | 10 | 469148 |
| Untamed Fury | 8 | 469828 |
| Blessing of Ji'zhi | 6 | 474236 |
| Unholy Might | 10 | 1220668 |
| Eskhandar's Rage | 5 | 1223975 |
| Righteous Strength | 20 | 1231124 |
| Righteous Fire | 20 | 1231138 |
| Righteous Blasting | 20 | 1231162 |
| Scarlet Bulwark | 10 | 1231254 |
| Avatar of the Mountain | 15 | 1231289 |
| Corrupted Strength | 20 | 1231339 |
| Lightfist Flurry | 15 | 1231402 |
| Bladestorm | 9 | 1231547 |
| Holy Might | 15 | 1231548 |
| Holy Might | 15 | 1231551 |
| Righteous Inquisition | 20 | 1232169 |
| Searing Wound | 12 | 1282482 |
| Deflecting | 9 | 1294243 |
| Reforged Spear | 14 | 1297357 |
| Insight | 10 | 1299796 |
| Hexcalibur | 10 | 1308843 |
| Avatar of Vengeance | 10 | 1309318 |
| Quickening | 10 | 1309761 |

## Other gear and sets

| Effect | Seconds | Spell |
| --- | --- | --- |
| Uther's Light Effect | 15 | 10368 |
| Fade | 10 | 12685 |
| Force of Will | 10 | 15595 |
| Self Invulnerability | 3 | 16621 |
| Ancestor's Vengeance | 20 | 16939 |
| The Green Tower | 30 | 17154 |
| Argent Dawn | 10 | 17351 |
| Bone Armor | 20 | 18828 |
| The Lion Horn of Stormwind | 30 | 18946 |
| Mark of the Chosen | 60 | 21970 |
| Reactive Fade | 4 | 21976 |
| Netherwind Focus | 10 | 22008 |
| Greater Heal | 15 | 22009 |
| Bloodfang | 6 | 23580 |
| Aura of the Blue Dragon | 15 | 23684 |
| Primal Blessing | 12 | 24255 |
| Mystical Disjunction | 8 | 25768 |
| Spell Blasting | 10 | 25907 |
| Stormcaller's Wrath | 8 | 26121 |
| Enigma's Answer | 20 | 26129 |
| Crusader's Wrath | 10 | 27499 |
| Fire Resistance | 6 | 27533 |
| The Furious Storm | 10 | 27775 |
| Divine Protection | 30 | 27779 |
| Nature's Bounty | 5 | 27784 |
| Stalker's Ally | 4 | 28758 |
| Not There | 8 | 28762 |
| Arcane Resistance | 30 | 28770 |
| Epiphany | 30 | 28804 |
| Armor of Faith | 30 | 28810 |
| Cheat Death | 5 | 28846 |
| Failsafe Phylactery | 3 | 370417 |
| Cheating Death | 3 | 400024 |
| Savage Defense | 10 | 410144 |
| Energized Hyperconductor | 10 | 435978 |
| Infernal Pact | 4 | 436374 |
| Tigerblood Talisman | 4 | 436378 |
| Bloodlash | 15 | 436471 |
| Infernal Armor | 10 | 440882 |
| Cries of Corrupted Ancestry | 12 | 446219 |
| Serpent's Ascension | 12 | 446231 |
| Echoes of Madness | 10 | 446528 |
| Echoes of Insanity | 10 | 446541 |
| Echoes of the Depraved | 10 | 446572 |
| Echoes of Dread | 10 | 446577 |
| Echoes of Fear | 10 | 446597 |
| Echoes of of the Damned | 10 | 446618 |
| Anguish of the Dream | 20 | 446687 |
| Roar of the Dream | 10 | 446706 |
| Call of the Arena | 15 | 446722 |
| Benevolence | 15 | 449923 |
| Power Shredder | 10 | 449925 |
| Fiery Strength | 12 | 449932 |
| The Furious Storm | 10 | 449934 |
| Stalwart Block | 6 | 449975 |
| Libram of Holy Alacrity | 10 | 449982 |
| Shadow Spark | 12 | 450013 |
| Rapid Cutting | 15 | 450084 |
| Magmadar's Return | 20 | 461270 |
| Libram of the Consecrated | 10 | 461290 |
| Totem of Raging Fire | 12 | 461297 |
| Brood Boon: Red | 10 | 467414 |
| Primal Blessing | 12 | 467742 |
| Scythe of Chaos | 20 | 469220 |
| Totem of Raging Storms | 3 | 470082 |
| Libram of Wrath | 15 | 470271 |
| Totem of Conductive Currents | 15 | 470272 |
| Immersed | 10 | 474126 |
| Swarming Thoughts | 15 | 474146 |
| Swarming Thoughts | 15 | 474148 |
| Resolve of the Battleguard | 15 | 1213240 |
| Resolve of the Battleguard | 15 | 1213241 |
| Aura of the Blue Dragon | 15 | 1213422 |
| Spell Blasting | 10 | 1214279 |
| Fire Resistance | 6 | 1215509 |
| Undead Slaying | 30 | 1218479 |
| Undead Slaying | 30 | 1218587 |
| Overclocked | 15 | 1218695 |
| Evoker | 45 | 1218701 |
| Mind's Eye | 15 | 1219232 |
| Undead Slaying | 30 | 1219291 |
| Undead Slaying | 30 | 1219370 |
| Undead Slaying | 30 | 1219375 |
| Undead Slaying | 30 | 1219485 |
| Scarlet Inquisition | 15 | 1223342 |
| Swiftbloom | 15 | 1226035 |
| Sunsurge | 15 | 1226105 |
| Moonsurge | 15 | 1226106 |
| Savage Flurry | 10 | 1226127 |
| Wicked Shot | 10 | 1226136 |
| Wicked Fast | 10 | 1226357 |
| Arcane Tunneling | 20 | 1226406 |
| Temporal Anchor | 8 | 1226414 |
| Emergency | 30 | 1226451 |
| Holy Power | 15 | 1226461 |
| Templar | 10 | 1226464 |
| Righteous Shield | 6 | 1226466 |
| Undead Slaying | 30 | 1226739 |
| Wickedness | 15 | 1227200 |
| Ashbringer | 30 | 1230596 |
| En Garde! | 15 | 1231266 |
| Bestial Focus | 20 | 1231591 |
| Strand of Fate | 20 | 1231601 |
| Tyr's Return | 15 | 1231623 |
| Flames of the Red | 15 | 1231625 |
| Fealty | 7 | 1231700 |
| Crimson Crusade | 12 | 1232893 |
| Strand of Fate | 20 | 1232959 |
| Trick Shots | 12 | 1233451 |
| Avenging Shield | 35 | 1233525 |
| Thunder and Lava | 15 | 1233835 |
| Infernalist Armor | 20 | 1233988 |
| Slammin' | 15 | 1234005 |
| Gladiator's Cunning | 15 | 1234067 |
| Punch Harder | 30 | 1234069 |
| Crimson Crusade | 12 | 1235336 |
| Crimson Crusade | 12 | 1235341 |
| Crimson Crusade | 12 | 1235348 |
| Mercy by Fire | 12 | 1235353 |
| Mercy by Fire | 12 | 1235355 |
| Mercy by Fire | 12 | 1235359 |
| Mercy by Fire | 12 | 1235361 |
| Templar | 10 | 1240574 |
| Eternal Power | 15 | 1249119 |
| Awakened Wisp | 18 | 1278877 |
| Embrace of the Viper | 5 | 1291797 |
| Gold-plated | 20 | 1291908 |
| Debt Collection | 15 | 1292598 |
| Guardian's Durability | 12 | 1293345 |
| Enraging Light | 10 | 1293673 |
| Painwalker Buckler | 10 | 1293700 |
| Scarlet Guardian | 10 | 1293733 |
| White Obsidian | 10 | 1294058 |
| Rock Sentinel | 10 | 1294065 |
| Wisdom of the Timbermaw | 15 | 1294070 |
| Ferocity of the Barkskin | 15 | 1294071 |
| Stoneform Shoulders | 20 | 1298231 |
| Deathbone Surge | 10 | 1299746 |
| Wit's End | 15 | 1300140 |
| Roar of the Crowd | 10 | 1301124 |
| Return to Sender | 6 | 1302378 |
| Wild Heart | 8 | 1302707 |
| Steadfast | 10 | 1306749 |
| Angry | 10 | 1317040 |
| Draconic Infused Emblem | 10 | 1318930 |
| Waning Moon | 10 | 1319382 |
| Siphon the Grave | 10 | 1321558 |
| Rotmending | 15 | 1321586 |
| Ogre Dominance | 30 | 1324308 |
| Violet Meditation | 15 | 1324315 |
| Ogre Dominance | 30 | 1324682 |
| Defias Juggernaut | 20 | 1324683 |
| Perfected Form | 20 | 1325508 |
