# FlightMap: Forever

**Version 1.60.1 for World of Warcraft: Forever (interface 16001)**

FlightMap is all about the flights you take in World of Warcraft. It records every flight master, route, cost and flight time you come across, and shows them where you need them: on the world map, on the flight master window and while you are in the air.

FlightMap: Forever is a rebuild of the classic FlightMap addon for WoW: Forever's modern interface. It works the same way the original did.

## Credits

- **dhask** of Uther (Byron Ellacott): original author of FlightMap.
- **Moncai**: continued and maintained FlightMap from 2010 to 2016.
- **Yellmourn**: rebuilt for World of Warcraft: Forever.

Thanks also to Thorarin (Marcel Veldhuizen), who reported bugs with their fixes and supplied the original Alliance flight data; Simon, for the German translation; Krwaz, author of FlightPath, for early flight times; and Brad Morgan, Urbin, blankstare2, stevenlamberson and every translator who contributed over the years. The translations in this version come from the original addon.

## Features

**Flight lines on the world map.** On a continent map, hover over a zone to see lines to every flight from that zone's flight masters. Lines are drawn in light, bright colours with smooth edges so they stand out on the map. Each line gets its own colour, and lines that meet at the same flight master never share one.

**Destination list on the world map.** While you hover over a zone, a panel in the bottom-left corner of the map lists that zone's flight masters and where they fly, with costs and/or flight times.

**Flight master icons.** Flight masters appear on continent and zone maps. Hover over one for its coordinates and destinations. Each marker uses its faction's icon (blue for Alliance, red for Horde, green for neutral). Only flight masters your character has learned are shown in colour; ones you haven't learned yet are fully desaturated. Flight masters you've learned but can't currently fly to from your last flight master are shown in yellow. Where the game's own map already draws a flight point marker, FlightMap uses that marker and greys it out the same way, rather than drawing a second one. The map only shows flight masters your character can use: neutral ones plus your own faction's. Retired flight points the game still keeps in its data (names starting with "zz") are never shown.

**In-flight timer.** A progress bar shows where you are flying and how long the flight has left. On a flight FlightMap hasn't timed yet, the bar counts up instead. Hold **Shift** and drag the bar to move it.

**Enhanced flight master window.** The flight master map shows your whole known flight network as faint lines. It also shows the flight masters that the default window hides: ones you can't reach right now, and ones you haven't discovered yet. Hovering over a destination adds its flight time and its stops along the way.

**Show every route, anywhere.** Use the key binding (Key Bindings > AddOns > FlightMap) or `/fmap open` to open the world map with every known route on your continent drawn in.

**Wowhead flight master data.** FlightMap includes Wowhead's list of WoW: Forever flight masters. It adds the flight master's name to tooltips, and puts grey icons on the map for flight masters the game hasn't reported yet. Anything the game reports takes priority. Entries are matched by position and faction, so this works in every client language. You can turn it off in the options.

**Optional flight confirmation.** FlightMap can ask "Are you sure?" before taking off, and tells you how long the flight will take.

## How it learns

FlightMap starts with an empty database and learns as you play:

- **Talk to a flight master** to record that master, every master it can reach, the cost of each flight and the stops on multi-hop routes. Each leg of a multi-hop route is also recorded as a direct flight.
- **Take a flight** to record how long it took. Flight times are shared by all of your characters, so each one only needs to be flown once.
- **Open the world map** to fill in flight master locations for your faction automatically.

Until a flight has been timed, FlightMap estimates it from the return flight or from the legs of a multi-hop route. Estimated times are marked with `~`.

## Works with other map addons

FlightMap adds its lines and icons through the world map's standard data provider system, the same way Blizzard's own map features are added. It doesn't replace or move any part of the map, so it works alongside addons that change the map:

- **Mapster:** FlightMap's lines and icons follow Mapster's map scaling and fade. The zone panel fades with the map while you move. Mapster's coordinates (below the map) and FlightMap's zone panel (inside the bottom-left corner) don't overlap.
- **Leatrix Maps, HandyNotes, TomTom, Questie** and other addons that add map pins: FlightMap's icons don't block clicks on the map, so map navigation and click-to-place waypoints keep working.
- **Addons that resize, rescale or unlock the map:** zone hover detection works from the cursor's screen position, and lines and icons are laid out again whenever the map's size or zoom changes.
- **Addons that change the map's pin scale:** FlightMap's icons follow the map's global pin scale.
- **Addons that replace the flight master window** with the world map: FlightMap still learns routes, times your flights and records times, because it reads the game's flight data rather than one particular window.

If another addon also shows flight master icons on the world map, turn off **Flight master icons** to avoid doubled icons. If you use another flight timer, turn off **In-flight timers**.

## Commands

| Command | What it does |
|---|---|
| `/fmap` or `/flightmap` | Open the options window |
| `/fmap help` | Show the command list |
| `/fmap open` | Show every known flight route on the world map |
| `/fmap reset` | Put the timer bar back in its default position |
| `/fmap status` | Show how many flight points this character has learned |
| `/fmap lock` | Stop (or resume) recording flight times |
| `/fmap options` | Open the options panel |
| `/fmap hardreset` | Erase all learned flight data (asks you to confirm) |

FlightMap: Forever has its own options window. Open it with `/fmap`, the FlightMap minimap button, a DataBroker display (Titan Panel, Arcana, Bazooka and others) or the minimap's addon menu. On the minimap button, broker launcher and addon menu, left-click opens the options and right-click shows the route map. The minimap button works with minimap-button managers such as Leatrix Plus. The minimap button and the broker launcher can each be turned off separately in the options; turning the broker launcher off takes effect after a /reload.

## Options

- **World Map:** flight path lines, multi-coloured flight lines, flight master icons, show unknown flights, hide the zone panel, use Wowhead flight master data
- **Tooltips:** show destinations (including multi-hop), with flight times, with flight costs
- **Flight Master:** enhanced flight window, confirm flights
- **Flight Timer:** in-flight timer, larger or extra large timer, stop recording flight times
- **Minimap & Broker:** show the minimap button, show the broker launcher

## For alternate casting bar authors

As in the original FlightMap, you can replace these two global functions to show the flight in your own bar:

```lua
-- Called when the player takes off. duration is in seconds, or nil if unknown.
function FlightMapTimes_BeginFlight(duration, destination) end

-- Called when the player is no longer on a flight path.
function FlightMapTimes_EndFlight() end
```

## Localisation

English, German, French, Spanish (EU and Latin America), Italian, Russian, Korean, and Simplified and Traditional Chinese. Translations come from the original addon. Strings added in this version fall back to English until they are translated.
