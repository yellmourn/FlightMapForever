-- FlightMap: Forever - English (default) strings
-- Every other locale file only overrides what it has translated; anything
-- missing falls back to the strings below.

local _, ns = ...

local L = setmetatable({}, {
    __index = function(_, key) return key end,
})
ns.L = L

L.ADDON_TITLE   = "FlightMap: Forever"
L.DESCRIPTION   = "Flight path info on the World Map"

-- Key bindings
L.BINDING_HEADER = "FlightMap"
L.BINDING_NAME   = "Show flight map"

-- General strings
L.TIMING        = "(timing) %s"
L.NO_COST       = "Free"
L.FLIGHT_TIME   = "Flight time: "
L.VIA           = "Via "
L.CONFIRM       = "Are you sure you wish to fly to %s?%s"
L.CONFIRM_TIME  = " This flight will take "
L.ESTIMATE_MARK = "~"

-- "Town, Zone" separator used in flight master names
L.SEP           = ", "

-- Slash commands (the command words themselves are always English)
L.CMD_RESET     = "Reset timer bar position"
L.CMD_OPEN      = "Open the world map showing every known flight route"
L.CMD_HELP      = "Show this text"
L.CMD_LOCK      = "Toggle recording of flight times"
L.CMD_OPTIONS   = "Open the options panel"
L.CMD_STATUS    = "Show how many flight points this character has learned"
L.STATUS_LEARNED = "%s has learned %d of the %d flight points FlightMap knows about."
L.STATUS_TAXI    = "Last flight master visit this session: %d current, %d reachable (learned), %d others not counted as learned."
L.STATUS_NO_TAXI = "No flight master visited this session yet."
L.CMD_HARDRESET = "Forget every learned flight path, cost and time"

L.TIMES_LOCKED   = "Flight times will no longer be recorded."
L.TIMES_UNLOCKED = "Flight times will now be recorded."
L.TIMER_RESET    = "Timer bar position reset."
L.HARDRESET_ASK  = "This erases all learned flight data for every character. Type |cffffd200/fmap hardreset confirm|r to go ahead."
L.HARDRESET_OK   = "All learned flight data has been erased."
L.NOT_RECORDED   = "Flight time of %s not recorded: you are in an instance (%s)."

L.NOT_VISITED    = "Not discovered yet"
L.UNREACHABLE    = "Learned, but your last flight master couldn't fly here"
L.SOURCE_WOWHEAD = "Location from Wowhead"
L.OPT_showWowhead      = "Use Wowhead flight master data"
L.OPT_showWowhead_DESC = "Add flight master names to tooltips, and show flight masters the game hasn't reported yet as grey icons (with \"Show unknown flights\")."

L.TIMER_HELP    = "Hold down SHIFT and drag the timer bar to reposition."

-- Options panel
L.SECTION_WORLDMAP = "World Map"
L.SECTION_TOOLTIPS = "Tooltips"
L.SECTION_TAXI     = "Flight Master"
L.SECTION_TIMER    = "Flight Timer"
L.SECTION_BROKER   = "Minimap & Broker"
L.OPTIONS_TITLE    = "FlightMap: Forever Options"
L.FOOTER           = "Version %s   |   Client: %s"
L.BASED_ON         = "Based on FlightMap by dhask"
L.TOOLTIP_OPEN_OPTIONS = "Left-click: open options"
L.TOOLTIP_ROUTE_MAP    = "Right-click: show every known flight route"
L.OPT_minimap      = "Show minimap button"
L.OPT_minimap_DESC = "Show the FlightMap: Forever button on the minimap."
L.OPT_broker       = "Show broker launcher"
L.OPT_broker_DESC  = "Add FlightMap: Forever to broker displays such as Titan Panel, Arcana and Bazooka. Turning this off takes effect after /reload."
L.BROKER_RELOAD    = "The broker launcher will be removed after you /reload."

L.OPT_showPaths            = "Flight path lines"
L.OPT_showPaths_DESC       = "Draw lines on the world map for flight paths."
L.OPT_colorRoutes          = "Multi-coloured flight lines"
L.OPT_colorRoutes_DESC     = "Give each flight line its own colour, on the world map and the flight master window. Lines that meet at the same flight master always get different colours. When off, all lines are light blue."
L.OPT_showPOIs             = "Flight master icons"
L.OPT_showPOIs_DESC        = "Show extra world map icons for flight masters."
L.OPT_showAllInfo          = "Show unknown flights"
L.OPT_showAllInfo_DESC     = "Show all data, even for unvisited flight masters."
L.OPT_noZoneTip            = "Do not show the zone tooltip overlay with flight information"
L.OPT_noZoneTip_DESC       = "The overlay tooltip will not be shown on the continent map"
L.OPT_showDestinations     = "Show destinations"
L.OPT_showDestinations_DESC = "Show flight destinations on tooltips"
L.OPT_showMultiHop         = "Including multi-hop"
L.OPT_showMultiHop_DESC    = "Show multi-hop destinations on tooltips"
L.OPT_showTimes            = "With flight times"
L.OPT_showTimes_DESC       = "Show flight times on tooltips."
L.OPT_showCosts            = "With flight costs"
L.OPT_showCosts_DESC       = "Show flight costs on tooltips."
L.OPT_fullTaxiMap          = "Enhanced flight window"
L.OPT_fullTaxiMap_DESC     = "Show flight network on flight selection window"
L.OPT_confirmFlights       = "Confirm flights"
L.OPT_confirmFlights_DESC  = "Prompt for confirmation before taking a flight"
L.OPT_useTimer             = "In-flight timers"
L.OPT_useTimer_DESC        = "Enable/disable the flight duration meter."
L.OPT_largerTimer          = "Larger Timer Window"
L.OPT_largerTimer_DESC     = "Use a larger timer window"
L.OPT_xlTimer              = "Extra large Timer Window"
L.OPT_xlTimer_DESC         = "Use an even larger timer window"
L.OPT_lockFlightTimes      = "Stop recording flight times"
L.OPT_lockFlightTimes_DESC = "Keep the flight times you already have and stop updating them (same as /fmap lock)."
