-- FlightMap: Forever - German localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "deDE" then return end

local _, ns = ...
local L = ns.L

L.BINDING_HEADER = "Flugkarte"
L.BINDING_NAME = "Zeige Flugkarte"
L.DESCRIPTION = "Fluglinieninfos auf der Weltkarte"
L.TIMING = "(Zeitberechnung) %s"
L.NO_COST = "Kostenlos"
L.FLIGHT_TIME = "Flugzeit: "
L.VIA = "über "
L.CONFIRM = "Bist du sicher dass du nach %s fliegen willst?%s"
L.CONFIRM_TIME = " Dieser Flug dauert "
L.TIMER_HELP = "Halte die SHIFT-Taste gedrückt und verschiebe die Zeitleiste zum neuanordnen."
L.CMD_RESET = "Setze die Position der Zeitleiste zurück"
L.CMD_OPEN = "öffne de Flugkarte"
L.CMD_HELP = "Zeige diesen Text"
L.TIMES_LOCKED = "Flugzeiten werden nicht länger aufgezeichnet."
L.TIMES_UNLOCKED = "Flugzeiten werden nun aufgezeichnet."
L.OPT_showPaths = "Flugrouten-Linien"
L.OPT_showPaths_DESC = "Flougrouten auf der Karte mit Linien anzeigen."
L.OPT_showPOIs = "Flugmeister-Symbole"
L.OPT_showPOIs_DESC = "Flugmeister auf der Karte mit Symbolen anzeigen."
L.OPT_showAllInfo = "Zeige alles Infos"
L.OPT_showAllInfo_DESC = "Alle Infos auf der Weltkarte anzeigen (auch für unbesuchte Flugpunkte)."
L.OPT_useTimer = "Restdauer-Anzeige"
L.OPT_useTimer_DESC = "Zeitanzeige im Flugmodus ein-/ausschalten."
L.OPT_showDestinations = "Zeige Zielorte"
L.OPT_showDestinations_DESC = "Zeige Flugziele im Tooltip"
L.OPT_showMultiHop = "Multi-hop einbeziehen"
L.OPT_showMultiHop_DESC = "Zeige multi-hop Ziele in den Tootips"
L.OPT_showTimes = "Zeige Flugdauer"
L.OPT_showTimes_DESC = "Flugzeiten im Tooltip anzeigen."
L.OPT_showCosts = "Zeige Flugkosten"
L.OPT_showCosts_DESC = "Flugkosten im Tooltip anzeigen."
L.OPT_fullTaxiMap = "Vollständige Flugkarte"
L.OPT_fullTaxiMap_DESC = "Zeige alle Flugpunkte im Flugmeister-Fenster."
L.OPT_confirmFlights = "Flüge bestätigen"
L.OPT_confirmFlights_DESC = "Nachfragen bevor die Flüge starten"
