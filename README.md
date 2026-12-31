<img align="right" width="116" alt="Python UI" src="docs/release/PythonUI.png">

# Python UI

Python UI for WoW Forever 1.60.1 selects a theme and stat priorities from the character’s committed talents. A unique positive leader wins. A tie or an empty build selects the class default. The addon supports all nine classes and 27 specializations.

The addon wraps the main action bar, and every bar stacked on it, in themed art with moving smoke, from black smoke and blood to vines or ice. Side bars, bags, micro menu, chat windows and the line you type in, tooltips, experience bars, damage meters (the one of the game and Details!), the whole player frame, the target and focus frames of other players, NPCs and enemies, party frames, your pet, the target of your target, your cast bar and those of your target and focus, the titles of the quest tracker, buffs and debuffs, breath bars, loot and achievement messages and the minimap match it, and so do the controller bars and the controller main menu of the game. A movable window lists the stats your specialization wants, why each one matters and which ones to skip, for PvE and PvP, a third page measures your gold per hour and shows where your class farms gold, a fourth your experience per hour and the time to your next level, a fifth recommends an item for every slot, while leveling for your exact level, a sixth the best enchants, and a seventh where to quest at your level. When a buff of your specialization is missing, a reminder fades in at the top of the screen. Priests, mages, druids and paladins also see which members of their party or raid need their buffs. When you learn a new rank of a spell, it takes the place of the old one on your action bars, and a message tells you when a new level unlocks spells at your trainer. Raid frames wear a slim frame of each member's class, a ready check lists who is not ready, abilities flash when a long cooldown is over, smoke rises around the screen at low health, and the stun alert has art of its own. If you want, the addon also sells gray items and repairs your gear at vendors. The loot window and the need and greed windows wear the same art, flash when an item is an upgrade for you, and show the vendor price when it is not. A dragon that the Mytikas addon puts around your portrait wears [decorations of your specialization](tools/art/preview/J_dragon_decorations.jpg). It ships with 27 specialization themes and nine class defaults. See [player frames and damage meters](tools/art/preview/H_frames.jpg), [the whole interface](tools/art/preview/F_interface_subtlety.jpg), [preview the 0.5.0 themes](tools/art/preview/D_stacked.png) or see [the smoke move](tools/art/preview/E_motion_subtlety.gif).

## The art of 2.0

Every specialization has art of its own, drawn after its place in the lore of Warcraft. The large figures at both ends of the action bar belong to it alone, and portrait, minimap, windows and small frames show other designs of the same specialization. Eyes blink, cloth and flames move calmly, and everything holds still in combat. `/pythonui gallery` shows all 27 looks in the game.

![Player frame, minimap and action bars of all 27 specializations](tools/art/preview/ZF_specs_2.0.jpg)

## Installation and controls

[Python UI on CurseForge](https://www.curseforge.com/wow/addons/python-ui) · [Version 2.6.2 release notes](docs/release/2.6.2.md)

For manual installation, close WoW and copy the **PythonUI** directory into `_forever_\Interface\AddOns\`. Check that `PythonUI.toc` sits directly inside `AddOns\PythonUI`. Enable Python UI at character selection.

- Open **Settings → AddOns → Python UI** with `/pythonui`. Select Automatic, Class default or a specialization. The choice follows the current dual-spec slot. The action bars, minimap, player frame, damage meters, cast bar, controller main menu, window and the art around bags, menu, chat and experience bars each have their own page below it, where you adjust or disable them.
- The settings are in groups. The page of a group switches each part on or off and leads to its settings. Point at a short name to read the whole sentence, or type a word into the search field of the settings. See [the menu](tools/art/preview/ZD_settings.jpg). The whole settings window wears the look of your specialization, also on the pages of the game and of other addons (**Game menu and settings** on the page **Friends and Menus**). See [four looks](tools/art/preview/ZE_settings_look.jpg).
- On the first start a small window asks how much art you want: **Full**, **Calm** (nothing moves, no large ornaments) or **Minimal** (themed buttons and slim frames). New characters get the same choice. `/pythonui setup` opens it again, and **Art style** on the main settings page has the same three styles.
- Party, pet and target of target frames come in three styles: **Slim**, **Medium** and **Full**. Party frames start as Medium, the others as Slim. A style sets the switches for ornaments, emblem, smoke, glow and movement, and you can change each of them afterwards. To see the party frames without a group, open the Edit Mode of the game and turn on its party frames. Raid frames and raid-style party frames keep the look of the game. See [all styles](tools/art/preview/K_small_frames.jpg).
- **Glow and smoke brightness** on the main settings page dims or lifts both for the whole addon.
- The light around your portrait is steady and flashes only while a creature is attacking you. **Flash when you have aggro** on the **Player Frame** page switches the flash off. Party members and the players in your target and focus frames flash in the color of their own specialization while they have aggro, each with a switch on the page of the frame.
- Drag the need, greed and pass windows by a free spot, the loot window by its title, and the messages about won items and achievements anywhere to move them. The page **Loot and Rolls** shows an example of each to drag, and puts them back.
- Key names on the ability buttons are short: C1 for c-1, M4 for Mouse Button 4. The page **Action Bars** switches that off, hides the key names, or gives them the color of your specialization.
- `/pythonui welcome` opens the window that shows what is new and offers its choices again.
- **Big Moments** shows a banner for a new level, an epic or better item, a dungeon or raid boss, a won battleground and a new rank. Never in combat and without sound. Each kind has a switch, and the banner can be moved.
- **Art that grows with you** on the main settings page (off at first) starts with a portrait frame, small figures and an emblem, and all of it gets larger and richer at level 20, 40 and 60.
- **Profiles** on the same page (or `/pythonui profiles`) saves your setup under a name for all your characters, copies the setup of another character, switches by itself between open world, dungeons and battlegrounds, and turns a setup into one line of text for others. See [the window](tools/art/preview/X_profiles.jpg).
- **Quests** has its own [quest tracker and a guide on the minimap](tools/art/preview/ZG_quests_2.1.jpg): your quests by zone with progress and distance, the same quest signs in the list, on the minimap and on the world map, the one you follow lit up, and below the minimap what to do next and how far it is. Click a quest to open it, click its sign or right click to follow it, Shift and click stops following it. It works on the data of the game alone; if you have Questie, it takes the exact places from there. Every part can be switched off, and then the tracker of the game or of Questie is back.
- **Quest areas** on the minimap have an outline and a ground [in the color of your specialization](tools/art/preview/ZK_quest_area_2.3.8.jpg) instead of blue. The page **Quest Guide** can switch back or hide them.
- **World Map** draws the leveling route for your level on the map, and "Your way" beside it tells you what to do now, how to get to the next zone, and which dungeons fit. It works on the map of the game and in OpenMap. Without OpenMap the map also gets flight points, dungeon entrances, zone levels, coordinates, fading while you walk, and a window you can move and resize. One switch turns all of it off. Inside a dungeon the map shows its bosses, a "!" where your quests need something, and what is done; with OpenMap the marks stand on its dungeon maps.
- **Proc Timers** shows [one row of timers](tools/art/preview/ZI_procs_2.3.jpg) on top of the action bars: procs of your abilities at the left, your effect on the target in the middle, weapon and gear at the right. Three at most, or one or six if you like, and nothing at all while nothing is running. **Bars and Casting** has its switches, and the row can be moved.
- **Disable borders during PvP** on the main settings page (off at first) fades out the art around bars, unit frames, chat, cast bar and meters in battlegrounds and arenas, and while you fight another player anywhere else. Button frames, the minimap ring, windows and tooltips stay.
- **Chat Window** gives the tabs, background and icons of the chat [the look of your specialization](tools/art/preview/ZJ_chat_2.3.5.jpg), in the game's own chat and in Chattynator. **Chat Helpers** highlight your name and your own words (`/pythonui words`), hide repeated channel messages and tell you after a fight who whispered. The game's own chat also gets item tooltips under the mouse, web links to copy, fast scrolling and `/pythonui copy`. Each has a switch, and nothing is read in battlegrounds and arenas.
- **Chat Text Bar** and **Tooltips** each have a page with four designs (**Slim**, **Classic**, **Ornate**, **Royal**), a switch for each part of them, and the strength of the background. Smoke of your specialization drifts through the chat text bar (off: one plain color), and it also has the size and color of your text. See [examples](tools/art/preview/R_text_bar_and_tooltips.jpg).
- In combat the art around the action bars turns darker and its smoke fainter, so that the buttons stand out. **Calmer in combat** in the action bar settings switches that off. See [a comparison](tools/art/preview/L_combat.jpg).
- The character window, spellbook and talents, map and quest log, professions, legacy, collections, and the quest and conversation windows wear a frame that belongs to your specialization alone, with a medallion on top and a figure at each lower corner. The **Windows** page of the settings has a switch for each window, and for the large ornaments (off: a slim border), the ring ornaments and the crest. Gear slots, side tabs and the spells in the profession book have ornate frames of their own, and the character stats have a panel in the colors of your specialization with its emblem on every title; all three can be switched off. The other character pages, the profession pages, the open bags and the bank (also those of Baganator, in its Blizzard look) match them, each with a switch. See [pages and bags](tools/art/preview/Q_pages_and_bags.jpg), [the character window](tools/art/preview/P_character_window.jpg), [examples](tools/art/preview/M_windows.jpg) and [the frames of all looks](tools/art/preview/N_window_frames.jpg).
- The friends list with the icons beside it, the guild window and guild bank, the group finder, mailbox, vendors, trade, auction house, trainers, stables, flight maps, inspect, dressing room, game menu, settings, addon list, macros and the small pop-up windows match them. The page **Friends and Menus** has a switch for each group; ornaments, crest, ring and side tab frames follow the page **Windows**. The calendar and the achievement window keep the look of the game. See [friends list, game menu and a pop-up](tools/art/preview/S_menus.jpg).
- With a controller, turn on the interface of the game under **Options → Gameplay → Gamepad**. Its action bars take the theme by themselves; **Controller bars** in the action bar settings switches that off. See [the 0.5.0 controller overview](tools/art/preview/G_controller.jpg).
- The stat window opens in the upper left corner, or below the button list of the controller interface. Its − button folds it into its title, + opens it again.
- The tabs **PvE**, **PvP**, **Gold**, **XP**, **Gear**, **Enchants** and **Quests** switch its pages. The window remembers the last one.
- **Start** on the Gold page begins to count your gold per hour: looted and quest gold and the vendor price of your loot. Reset keeps a session of five minutes or more for the list of your best places. While the window is minimized, one line shows the session.
- The XP page counts by itself from the first experience you gain: experience per hour, time to the next level, about how many more kills that takes, and rested experience. It waits after a login and after 15 minutes without experience. **Experience per hour** on the page of the window adds a line for it.
- The fill of your cast bar is the material of your specialization, such as ice, fel fire or holy light. **Bar in your spec's style** on its page switches it off.
- The cast bars of your target and focus wear the art of whoever is casting. **Target Cast Bars** in the settings has a switch for each. See [examples](tools/art/preview/V_enemy_cast_bars.jpg).
- The scoreboard of battlegrounds, the end screen and the score at the top of the screen wear the art of your specialization. **PvP Scoreboard** in the settings has a switch for each. See [examples](tools/art/preview/W_scoreboard.jpg).
- When a battleground ends, the **Match Summary** shows your honor, kills, deaths, damage and healing, and your place in the team. It can be moved. See [examples](tools/art/preview/W_summary.jpg).
- The **Dungeon Window** opens in dungeons and raids with the time of the run, your quests here, the bosses with a "!" where a quest needs one, deaths, and the items from this dungeon that your gear list recommends and you do not have yet. `/pythonui dungeon` shows [an example](tools/art/preview/Y_dungeon.jpg).
- The **Run Summary** opens at the end of a dungeon with the time, bosses, deaths, experience, gold and your best time. The XP page lists your last ten dungeons. The **Ready List** tells you on the way in about damaged gear, missing buffs, little ammunition or full bags. See [both](tools/art/preview/Z_run.jpg).
- The **Skills** page shows your professions with a bar each, how far it is until the limit can be raised, craft cooldowns, crafts that bring gold at the prices of your realm, and what you gather in a session. See [three specs](tools/art/preview/ZB_crafts.jpg).
- Short notes tell you about little food, water, ammunition or reagents when you leave town, about full bags, and about crafts that are ready again.
- The PvP page counts honor per hour, kills and the way to your next PvP rank, and lists your last ten battlegrounds.
- The **Battleground Window** opens in Warsong Gulch, Arathi Basin, Alterac Valley and the Darkspear Islands with the owners of all bases, flags, timers and who wins when. Drag it by its title. `/pythonui battle` shows [an example](tools/art/preview/U_battlegrounds.jpg), and its settings page has a switch for each battleground and each kind of timer. `/pythonui record` writes down one match for each map to check the timers, without names of players or chat.
- The Quests page shows the stop of a leveling route for your race and level, the next one, other zones and dungeons that fit. See [the new pages and the art on the screen](tools/art/preview/T_gold_quests_hud.jpg).
- The bar for mana, rage or energy carries a pattern of your specialization and keeps its color. Combo points of rogues and druids stand in a row above the name of the target. They, active totems of shamans and the soul shards of warlocks have art of their own. The page **Class Resources** has a switch for each.
- The **Info Plate** below the minimap shows coordinates, the state of your gear and free bag space, and the **Button Drawer** keeps the minimap buttons of other addons behind one emblem.
- The **Quest Helper** marks the best quest reward for your specialization and the one that sells for most. If you want, it also takes quests and gives them back by itself (both off at first), but it never picks a reward. `/pythonui cleanup` lists the quests in your log that are too low for you.
- The **Flight Timer** counts down to your landing, and the minimap leads the way to your body.
- **Town and Leveling** has the message about new spells at the trainer, selling gray items and repairing at vendors (both off at first), and a list of old spell ranks on your bars that you can update (`/pythonui ranks`).
- **Raid and Healing** has six parts, each with a switch: a ring and sign for debuffs you can remove, your own heals with their seconds, **Healer Mana**, **Tanks and Targets**, the **Raid Check** (`/pythonui raidcheck`) and the **Raid Leader Bar** (in dungeons and raids; elsewhere with `/pythonui leader`).
- **Group on the Maps** draws party and raid members in the colors of their classes above all other marks, on the minimap and the world map.
- The addon follows the language of the game: English, German, French, Spanish, Portuguese, Russian, Korean and Chinese. The long guides are in English.
- **Raid Frames**, **Ready Check** and **Combat Signals** switch the art on raid frames, the list of who is not ready, the flash of a finished cooldown and its shortest cooldown, a big icon for long cooldowns, the smoke at low health and the strength of the red warning, and the art and size of the stun alert.
- **Quests and Buffs** has a switch for the titles of the quest tracker, the frames around buffs and debuffs, the bars for breath and fatigue, and the messages for loot, achievements and a new level.
- Unlock the Stat Window to drag its header outside combat. Reset position restores automatic placement. Component preferences and positions follow the character.
- Choose a variant when prompted. Scroll with the mouse wheel for the full list. Select **Show source** for the date, game version and guide. The level-60 preview is optional when no leveling list applies.
- Run `/pythonui speed` to record short stops of the picture and which addon was busy at that moment, and once more to see the result.
- Run `/pythonui status` for the build, class, active configuration, totals, override, theme, fallback and pending state. During combat the last requested settings take effect once combat ends.

## Testing

From the repository root with Python 3.10+ and Lua 5.1 on PATH, run the core and window tests. Install the [art pipeline dependencies](tools/art/README.md) to check theme registration, texture files and layout.

```sh
python3 .github/ws1/validate.py
tools/art/.venv/bin/python tools/art/validate.py
tools/art/.venv/bin/python tools/art/test_art.py
```

The optional `--stage /tmp/python-ui-ws1` argument to the core test script creates two isolated **core-only** test copies. Neither includes the production skins or artwork. The QA copy includes temporary manifests and a simulated identity selector. Use `/pythonuiqa all` for the matrix and `/pythonuiqa stop` to return to live detection.

For full client testing, install the complete `PythonUI` directory and follow the [core](docs/plans/ws1.md#103-in-game-acceptance-procedure), [skin](docs/plans/ws2.md#verification) and [art](docs/plans/ws3.md#in-game-tests-you-run-these) checks.

## Reference

- [Integration notes for WS2 and WS3](docs/ws1-integration.md)
- [Approved WS1 plan](docs/plans/ws1.md)
- [Forever API](docs/research/ws1-forever-api.md) and [specialization IDs](docs/research/ws1-specializations.md)
- [Stat priorities, source dates and conditions](docs/research/ws1-stat-priorities.md)
- [Why each stat matters](docs/research/ws1-stat-reasons.md)
- [Controller bars of the game](docs/research/ws2-controller.md)
- [PvP stats and gold farms, with sources](docs/research/ws1-pvp-and-gold.md)
- [Quest routes, with sources and limits](docs/research/quest-routes.md)
- [Gear recommendations, with sources](docs/research/gear.md)
- [Gear while leveling: rules, source and limits](docs/research/leveling-gear.md)
- [Enchants](docs/research/enchants.md), [buff reminder](docs/research/buffs.md) and [loot hints](docs/research/loot.md)
- [Glade UI research](docs/research/ws1-glade-ui.md)
- [Laymer on CurseForge](https://www.curseforge.com/members/laymer/projects)
