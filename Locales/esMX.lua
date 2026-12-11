-- FlightMap: Forever - Spanish (Mexico) localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "esMX" then return end

local _, ns = ...
local L = ns.L

L.BINDING_NAME = "Mostrar mapa de vuelo"
L.DESCRIPTION = "Información ruta de vuelo en el Mapa del Mundo"
L.TIMING = "(cronometrando) %s"
L.NO_COST = "Gratis"
L.FLIGHT_TIME = "Duración del vuelo: "
L.VIA = "Por "
L.CONFIRM = "¿Estas seguro que desas volar a %s?%s"
L.CONFIRM_TIME = " Este vuelo tardarà "
L.TIMER_HELP = "Pulsa MAYÚS y arrastra la barra de tiempo para cambiar su posición."
L.CMD_RESET = "Reinicia la posicion de la barra de vuelo"
L.CMD_OPEN = "Abir el mapa de vuelos"
L.CMD_HELP = "Mostrar este texto"
L.TIMES_LOCKED = "Los tiempos de vuelo dejaran de ser guardados."
L.TIMES_UNLOCKED = "Los tiempos de vuelo ahora serán guardados."
L.OPT_showPaths = "Líneas ruta de vuelo"
L.OPT_showPaths_DESC = "Dibuja líneas de las rutas de vuelo en el mapa del mundo."
L.OPT_showPOIs = "Iconos maestros vuelo"
L.OPT_showPOIs_DESC = "Muestra iconos extra en el mapa para los maestros de vuelo."
L.OPT_showAllInfo = "Vuelos desconocidos"
L.OPT_showAllInfo_DESC = "Muestra toda la información, incluso para los maestros de vuelo no visitados."
L.OPT_useTimer = "Tiempo de vuelo"
L.OPT_useTimer_DESC = "Activar/desactivar la barra de tiempo de vuelo."
L.OPT_showDestinations = "Mostrar destino"
L.OPT_showDestinations_DESC = "Muestra destinos de vuelo en los cuadros de texto"
L.OPT_showMultiHop = "Incluir multisalto"
L.OPT_showMultiHop_DESC = "Opción no válida actualmente"
L.OPT_showTimes = "Con tiempos de vuelo"
L.OPT_showTimes_DESC = "Muestra los tiempos de vuelo en los cuadros de texto."
L.OPT_showCosts = "Con costes de vuelo"
L.OPT_showCosts_DESC = "Muestra costes de vuelo en los cuadros de texto."
L.OPT_fullTaxiMap = "Ventana de vuelo avanzado"
L.OPT_fullTaxiMap_DESC = "Mostrar red de vuelo en la venta de selección del vuelo"
L.OPT_confirmFlights = "Confirmar vuelos"
L.OPT_confirmFlights_DESC = "Pedir confirmación antes de coger un vuelo"
