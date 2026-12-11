-- FlightMap: Forever - French localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "frFR" then return end

local _, ns = ...
local L = ns.L

L.BINDING_NAME = "Montre la carte des chemins aériens"
L.DESCRIPTION = "Informations des chemins aériens sur la carte du monde"
L.TIMING = "(ajustement) %s"
L.NO_COST = "Gratuit"
L.FLIGHT_TIME = "Temps de vol: "
L.CONFIRM = "Voulez-vous vraiment rejoindre %s?%s"
L.CONFIRM_TIME = " Ce vol devrait prendre "
L.TIMER_HELP = "Maintenir la touche SHIFT et déplacer la barre de temps de vol pour la déplacer."
L.CMD_RESET = "Remettre la bar de temps de vol dans sa position d'origine"
L.CMD_OPEN = "Ouvrir la fenêtre des chemins aériens"
L.CMD_HELP = "Montrer ce texte"
L.TIMES_LOCKED = "Les temps de vol ne seront plus enregistrés."
L.TIMES_UNLOCKED = "Les temps de vol seront à présent enregistrés."
L.OPT_showPaths = "Afficher les lignes"
L.OPT_showPaths_DESC = "Dessine les lignes des chemins aériens sur la carte du monde."
L.OPT_showPOIs = "Maître sur la carte"
L.OPT_showPOIs_DESC = "Affiche l'emplacement des maîtres de vol sur la carte des zones par une icône."
L.OPT_showAllInfo = "Montrer tous les vols"
L.OPT_showAllInfo_DESC = "Montre tous les points de vol, même ceux qui ne sont pas découvert."
L.OPT_useTimer = "Bar de temps de vol"
L.OPT_useTimer_DESC = "Active/Supprime la barre de progression du trajet."
L.OPT_showDestinations = "Montrer les destinations"
L.OPT_showDestinations_DESC = "Affiche les destinations de vol dans les bulles d'aide."
L.OPT_showMultiHop = "Inclure les multi-hop"
L.OPT_showMultiHop_DESC = "Affiche les destinations multi-hop dans les bulles d'aide."
L.OPT_showTimes = "Afficher la durée"
L.OPT_showTimes_DESC = "Affiche le temps de vol pour chaque destination dans les bulles d'aide."
L.OPT_showCosts = "Afficher le prix"
L.OPT_showCosts_DESC = "Affiche le prix des vols dans les bulles d'aide."
L.OPT_fullTaxiMap = "Fenêtre de vol amélioré"
L.OPT_fullTaxiMap_DESC = "Affiche sur la fenêtre de vol les interconnections entre les différentes destinations."
L.OPT_confirmFlights = "Confirmation de vol"
L.OPT_confirmFlights_DESC = "Demande confirmation avant de prendre un vol."
