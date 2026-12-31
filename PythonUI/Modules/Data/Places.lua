-- The world map (WorldMap.lua): the numbers of the zones, the ways from one stop of the route to the next, and the
-- entrances of the dungeons. The positions of the entrances come from
-- the tables of the game, as listed by OpenMap (MIT License, Copyright (c) 2026 OpenMap contributors).
-- Sources: docs/research/world-map.md
local _, ns = ...

ns.Places = {
    maps = {
        ["Durotar"] = 1411, ["Mulgore"] = 1412, ["The Barrens"] = 1413, ["Alterac Mountains"] = 1416, ["Arathi Highlands"] = 1417, ["Badlands"] = 1418,
        ["Blasted Lands"] = 1419, ["Tirisfal Glades"] = 1420, ["Silverpine Forest"] = 1421, ["Western Plaguelands"] = 1422, ["Eastern Plaguelands"] = 1423,
        ["Hillsbrad Foothills"] = 1424, ["The Hinterlands"] = 1425, ["Dun Morogh"] = 1426, ["Searing Gorge"] = 1427, ["Burning Steppes"] = 1428,
        ["Elwynn Forest"] = 1429, ["Duskwood"] = 1431, ["Loch Modan"] = 1432, ["Redridge Mountains"] = 1433, ["Stranglethorn Vale"] = 1434,
        ["Swamp of Sorrows"] = 1435, ["Westfall"] = 1436, ["Wetlands"] = 1437, ["Teldrassil"] = 1438, ["Darkshore"] = 1439, ["Ashenvale"] = 1440,
        ["Thousand Needles"] = 1441, ["Stonetalon Mountains"] = 1442, ["Desolace"] = 1443, ["Feralas"] = 1444, ["Dustwallow Marsh"] = 1445,
        ["Tanaris"] = 1446, ["Azshara"] = 1447, ["Felwood"] = 1448, ["Un'Goro Crater"] = 1449, ["Silithus"] = 1451, ["Winterspring"] = 1452,
        ["Riverglades"] = 2548, ["Zephras Isle"] = 2521,
    },
    -- the number that the game gives a continent -> its map; the map of the whole world
    continents = { [0] = 1415, [1] = 1414 },
    world = 947,

    -- faction -> from -> to
    ways = {
        Alliance = {
            ["Elwynn Forest"] = { ["Westfall"] = "Walk west on the road from Goldshire." },
            ["Westfall"] = { ["Redridge Mountains"] = "Walk back through Elwynn Forest, then east to Lakeshire." },
            ["Redridge Mountains"] = { ["Duskwood"] = "Walk back to the west and take the road south to Darkshire." },
            ["Dun Morogh"] = { ["Loch Modan"] = "Walk through the tunnels in the east." },
            ["Loch Modan"] = { ["Wetlands"] = "Walk north through Dun Algaz." },
            ["Wetlands"] = { ["Duskwood"] = "Take the tram from Ironforge to Stormwind, then walk south-east.",
                ["Stranglethorn Vale"] = "Travel to Darkshire, then follow the road south. Booty Bay is at its end." },
            ["Teldrassil"] = { ["Darkshore"] = "Take the boat from Rut'theran Village." },
            ["Darkshore"] = { ["Ashenvale"] = "Follow the road along the coast to the south." },
            ["Ashenvale"] = { ["Duskwood"] = "Take the boat from Auberdine to Stormwind, then walk south-east." },
            ["Zephras Isle"] = { ["Westfall"] = "Take the airship from Valanaar. Westfall is south-west of Stormwind." },
            ["Duskwood"] = { ["Wetlands"] = "Take the tram from Stormwind to Ironforge, then go north through Loch Modan." },
            ["Stranglethorn Vale"] = { ["Desolace"] = "Take the boat from Booty Bay to Ratchet, then go west through Stonetalon Mountains." },
            ["Desolace"] = { ["Riverglades"] = "Travel to Steamwheedle Port in Tanaris and take the boat to Powderfuse Port." },
            ["Riverglades"] = { ["Tanaris"] = "Take the boat from Powderfuse Port to Steamwheedle Port." },
            ["Tanaris"] = { ["Feralas"] = "Go north-west through Thousand Needles." },
            ["Feralas"] = { ["Searing Gorge"] = "Take the boat from Theramore to Menethil Harbor, then go south through Loch Modan and the Badlands." },
            ["Searing Gorge"] = { ["Un'Goro Crater"] = "Take the boat from Menethil Harbor to Theramore. The crater is west of Tanaris." },
            ["Un'Goro Crater"] = { ["Western Plaguelands"] = "Take the boat from Theramore to Menethil Harbor. The camp is north of Hillsbrad and Alterac." },
            ["Western Plaguelands"] = { ["Eastern Plaguelands"] = "Ride east on the main road." },
        },
        Horde = {
            ["Durotar"] = { ["The Barrens"] = "Walk west over the bridge." },
            ["Mulgore"] = { ["The Barrens"] = "Take the road in the east." },
            ["Tirisfal Glades"] = { ["Silverpine Forest"] = "Walk south-west on the road from Brill." },
            ["Silverpine Forest"] = { ["The Barrens"] = "Take the zeppelin from Undercity to Orgrimmar, then walk south-west." },
            ["Zephras Isle"] = { ["The Barrens"] = "Take the airship from Valanaar to Mulgore, then the road in the east." },
            ["The Barrens"] = { ["The Barrens"] = "Follow the road south to Camp Taurajo.",
                ["Hillsbrad Foothills"] = "Take the zeppelin from Orgrimmar to Undercity, then go south through Silverpine Forest." },
            ["Hillsbrad Foothills"] = { ["Thousand Needles"] = "Take the zeppelin back to Orgrimmar. The way in is at the south end of The Barrens." },
            ["Thousand Needles"] = { ["Desolace"] = "Go back through The Barrens, then west through Stonetalon Mountains." },
            ["Desolace"] = { ["Riverglades"] = "Travel to Steamwheedle Port in Tanaris and take the boat to Powderfuse Port." },
            ["Riverglades"] = { ["Tanaris"] = "Take the boat from Powderfuse Port to Steamwheedle Port." },
            ["Tanaris"] = { ["Feralas"] = "Go north-west through Thousand Needles." },
            ["Feralas"] = { ["The Hinterlands"] = "Take the zeppelin from Orgrimmar to Undercity. The way in is east of Hillsbrad." },
            ["The Hinterlands"] = { ["Un'Goro Crater"] = "Take the zeppelin from Undercity to Orgrimmar. The crater is west of Tanaris." },
            ["Un'Goro Crater"] = { ["Eastern Plaguelands"] = "Take the zeppelin from Orgrimmar to Undercity, then ride east." },
        },
    },

    -- as in Quests.lua -> { continent, north, west } in yards, or { map = , x, y } on the map of a zone, 0 to 1
    entrances = {
        ["Shadowfang Keep"] = { 0, -231, 1571.6 }, ["The Stockade"] = { 0, -8762.4, 848 }, ["The Deadmines"] = { 0, -11207.8, 1681.2 },
        ["Wailing Caverns"] = { 1, -751.1, -2209.2 }, ["Razorfen Kraul"] = { 1, -4459.4, -1660.2 }, ["Blackfathom Deeps"] = { 1, 4249.1, 748.4 },
        ["Uldaman"] = { 0, -6060.2, -2955 }, ["Gnomeregan"] = { 0, -5162.7, 931.6 }, ["Sunken Temple"] = { 0, -10170.1, -3996 },
        ["Razorfen Downs"] = { 1, -4662.9, -2535.9 }, ["Scarlet Monastery"] = { 0, 2892.2, -811.3 }, ["Zul'Farrak"] = { 1, -6790.6, -2891.3 },
        ["Blackrock Spire"] = { 0, -7522.5, -1233 }, ["Blackrock Depths"] = { 0, -7178.1, -928.6 }, ["Scholomance"] = { 0, 1274.8, -2552.6 },
        ["Stratholme"] = { 0, 3392.3, -3378.5 }, ["Maraudon"] = { 1, -1432.7, 2925 }, ["Ragefire Chasm"] = { 1, 1816.8, -4423.4 },
        ["Dire Maul"] = { 1, -3908, 1130 },
        ["City of Dalaran"] = { map = 1416, 0.085, 0.593 }, ["The Drowned City"] = { map = 1434, 0.213, 0.278 }, ["Blackmaw Hold"] = { map = 1447, 0.386, 0.332 },
        ["Alcaz Prison"] = { map = 1445, 0.753, 0.141 }, ["Excavation Site"] = { map = 1437, 0.478, 0.562 }, ["Ruins of Lordaeron"] = { map = 1458, 0.725, 0.114 },
        ["The Shaper's Terrace"] = { map = 1449, 0.481, 0.061 }, ["Krol'dok Stronghold"] = { map = 2548, 0.375, 0.373 }, ["Hall of Thanes"] = { map = 1455, 0.277, 0.479 },
    },
}
