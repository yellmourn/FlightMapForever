--[[
    FlightMap: Forever - flight master reference data

    Source: Wowhead, "Flight Points, Zeppelins, and Ships - WoW: Forever"
    https://www.wowhead.com/forever/guide/flight-points-zeppelins-and-ships
    (patch 1.60.1).  Zone map IDs are the game's uiMapIDs for the map the
    coordinates are given on (city flight masters use the city map).

    What this is used for:
      * The flight master's name is added to FlightMap's tooltips.
      * Flight masters the game hasn't reported yet still get a grey icon on
        the world map (when "Show unknown flights" is on).
    Anything the game itself reports always takes priority over this list.

    faction: "A" = Alliance, "H" = Horde, "N" = both factions
    { faction, npc, location, mapID, x, y }
]]

local _, ns = ...

ns.WOWHEAD_FLIGHT_MASTERS = {
    -- Kalimdor: Alliance
    { "A", "Daelyshia",            "Astranaar, Ashenvale",                  1440, 34.4, 48.0 },
    { "A", "Jarrodenus",           "Talrendis Point, Azshara",              1447, 11.8, 77.6 },
    { "A", "Caylais Moonfeather",  "Auberdine, Darkshore",                  1439, 36.4, 45.6 },
    { "A", "Baritanas Skyriver",   "Nijel's Point, Desolace",               1443, 64.6, 10.6 },
    { "A", "Baldruc",              "Theramore, Dustwallow Marsh",           1445, 67.4, 51.4 },
    { "A", "Mishellena",           "Talonbranch Glade, Felwood",            1448, 62.4, 24.2 },
    { "A", "Fyldren Moonfeather",  "Feathermoon Stronghold, Feralas",       1444, 30.2, 43.2 },
    { "A", "Thyssiana",            "Thalanaar, Feralas",                    1444, 89.4, 45.8 },
    { "A", "Sindrayl",             "Moonglade",                             1450, 48.2, 67.2 },
    { "A", "Cloud Skydancer",      "Cenarion Hold, Silithus",               1451, 50.6, 34.4 },
    { "A", "Teloren",              "Stonetalon Peak, Stonetalon Mountains", 1442, 36.4,  7.2 },
    { "A", "Bera Stonehammer",     "Gadgetzan, Tanaris",                    1446, 51.0, 29.2 },
    { "A", "Vesprystus",           "Rut'theran Village, Teldrassil",        1438, 58.4, 94.0 },
    { "A", "Maethrya",             "Everlook, Winterspring",                1452, 62.2, 36.6 },

    -- Kalimdor: Horde
    { "H", "Vhulgra",              "Splintertree Post, Ashenvale",          1440, 73.2, 61.6 },
    { "H", "Andruk",               "Zoram'gar, Ashenvale",          1440, 12.2, 33.8 },
    { "H", "Kroum",                "Valormok, Azshara",                     1447, 22.0, 49.6 },
    { "H", "Thalon",               "Shadowprey Village, Desolace",          1443, 21.6, 74.0 },
    { "H", "Doras",                "Orgrimmar, Durotar",                    1454, 45.2, 63.8 },
    { "H", "Shardi",               "Brackenwall Village, Dustwallow Marsh", 1445, 35.6, 31.8 },
    { "H", "Brakkar",              "Bloodvenom Post, Felwood",              1448, 34.4, 53.8 },
    { "H", "Shyn",                 "Camp Mojache, Feralas",                 1444, 75.4, 44.2 },
    { "H", "Faustron",             "Moonglade",                             1450, 32.2, 66.4 },
    { "H", "Tal",                  "Thunder Bluff, Mulgore",                1456, 46.8, 50.0 },
    { "H", "Runk Windtamer",       "Cenarion Hold, Silithus",               1451, 48.8, 36.6 },
    { "H", "Tharm",                "Sun Rock Retreat, Stonetalon Mountains", 1442, 45.2, 59.8 },
    { "H", "Bulkrek Ragefist",     "Gadgetzan, Tanaris",                    1446, 51.6, 25.4 },
    { "H", "Devrak",               "The Crossroads, The Barrens",           1413, 51.6, 30.4 },
    { "H", "Omusa Thunderhorn",    "Camp Taurajo, The Barrens",             1413, 44.4, 59.2 },
    { "H", "Nyse",                 "Freewind Post, Thousand Needles",       1441, 45.2, 49.2 },
    { "H", "Yugrek",               "Everlook, Winterspring",                1452, 60.4, 36.4 },

    -- Kalimdor: both factions
    { "N", "Bragok",               "Ratchet, The Barrens",                  1413, 63.0, 37.2 },
    { "N", "Gryfe",                "Marshal's Refuge, Un'Goro Crater",      1449, 45.2,  5.8 },
    { "N", "Bluebell",             "Mount Hyjal",        2482, 55.0, 82.8 },
    { "N", "Fayran Elthas",        "Mount Hyjal",       2482, 68.6, 44.0 },

    -- Eastern Kingdoms: Alliance
    { "A", "Cedrik Prose",         "Refuge Point, Arathi Highlands",        1417, 45.8, 46.2 },
    { "A", "Alexandra Constantine", "Nethergarde Keep, Blasted Lands",      1419, 65.6, 24.4 },
    { "A", "Borgus Stoutarm",      "Morgan's Vigil, Burning Steppes",       1428, 84.4, 68.2 },
    { "A", "Gryth Thurden",        "Ironforge, Dun Morogh",                 1455, 55.6, 47.8 },
    { "A", "Felicia Maline",       "Darkshire, Duskwood",                   1431, 77.6, 44.4 },
    { "A", "Khaelyn Steelwing",    "Light's Hope Chapel, Eastern Plaguelands", 1423, 71.8, 49.6 },
    { "A", "Dungar Longdrink",     "Stormwind City, Elwynn Forest",                     1453, 71.0, 72.6 },
    { "A", "Darla Harris",         "Southshore, Hillsbrad Foothills",                 1424, 49.4, 52.4 },
    { "A", "Guthrum Thunderfist",  "Aerie Peak, Hinterlands",           1425, 11.0, 46.2 },
    { "A", "Thorgrum Borrelson",   "Thelsamar, Loch Modan",                 1432, 33.8, 50.8 },
    { "A", "Ariena Stormfeather",  "Lakeshire, Redridge Mountains",                   1433, 25.6, 59.6 },
    { "A", "Gretchen Mayberry",    "Farholde Keep, Riverglades",            2548, 60.6, 81.6 },
    { "A", "Lanie Reed",           "Thorium Point, Searing Gorge",          1427, 37.8, 30.6 },
    { "A", "Gyll",                 "Booty Bay, Stranglethorn Vale",              1434, 27.6, 77.6 },
    { "A", "Bibilfaz Featherwhistle", "Chillwind Camp, Western Plaguelands", 1422, 42.8, 85.2 },
    { "A", "Thor",                 "Sentinel Hill, Westfall",               1436, 56.6, 52.6 },
    { "A", "Shellei Brondir",      "Menethil Harbor, Wetlands",             1437,  9.6, 59.6 },

    -- Eastern Kingdoms: Horde
    { "H", "Urda",                 "Hammerfall, Arathi Highlands",                    1417, 73.4, 36.8 },
    { "H", "Gorrik",               "Kargath, Badlands",                     1418,  2.4, 44.0 },
    { "H", "Vahgruk",              "Flame Crest, Burning Steppes",          1428, 65.6, 24.2 },
    { "H", "Georgia",              "Light's Hope Chapel, Eastern Plaguelands", 1423, 70.6, 47.6 },
    { "H", "Zarise",               "Tarren Mill, Hillsbrad Foothills",                1424, 60.2, 18.6 },
    { "H", "Gorkas",               "Revantusk Village, Hinterlands",    1425, 81.6, 81.8 },
    { "H", "Grakna",               "Rog'mar, Riverglades",                  2548, 59.6, 45.0 },
    { "H", "Grisha",               "Thorium Point, Searing Gorge",          1427, 34.8, 30.8 },
    { "H", "Karos Razok",          "The Sepulcher, Silverpine Forest",      1421, 45.6, 42.6 },
    { "H", "Thysta",               "Grom'gol Base Camp, Stranglethorn Vale",               1434, 32.6, 28.4 },
    { "H", "Gringer",              "Booty Bay, Stranglethorn Vale",              1434, 26.8, 77.2 },
    { "H", "Breyk",                "Stonard, Swamp of Sorrows",             1435, 46.0, 54.6 },
    { "H", "Michael Garrett",      "Undercity, Tirisfal Glades",            1458, 63.6, 48.6 },
}
