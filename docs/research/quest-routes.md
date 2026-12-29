# Quest routes

Data: `PythonUI/Modules/Data/Quests.lua`. All texts are our own wording. Read on 2026-12-29, for patch 1.60.1.

- **Main route for each race:** [Ranked Boost](https://rankedboost.com/world-of-warcraft/forever/leveling/). It gives zone and town for each level range.
- **Zones that also fit, coordinates, what to do first and what to avoid:** wow.gg for the [Alliance](https://wow.gg/guides/wow-forever-leveling-alliance) and the [Horde](https://wow.gg/guides/wow-forever-leveling-horde).
- **Dungeon levels, entrances and attunements:** [GamingCY](https://gamingcy.com/blog/wow-forever-leveling-guide), compared with Ranked Boost and [WoW Forever Leveling](https://wowforeverleveling.com/guides/wow-forever-leveling-guide).

## Limits

- These are routes of guides, not measured by us. Guides disagree on the order of zones, above all from level 30 on.
- The zones of the starting levels stand in the route up to level 9 (Zephras Isle 12), because the next town is worth the walk at level 10.
- The first full run of a dungeon pays the most experience (GamingCY), so the page suggests each dungeon once, with all of its quests.
- Mount Hyjal is for level 60 only. One guide calls it a zone for 55 to 60; two others say no leveling there.
- A race that the game reports under an unknown name gets the usual start of its faction: Human or Orc.

Check the route again with each patch that changes zones or experience.

## Gold per hour

`PythonUI/Modules/GoldTracker.lua` has no data of its own. It counts increases of the character's money while no vendor, mailbox, trade, auction house or bank is open, and the vendor price of items from "You receive loot" messages. Quest rewards that are items are not loot and do not count.
