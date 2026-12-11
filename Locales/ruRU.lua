-- FlightMap: Forever - Russian localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "ruRU" then return end

local _, ns = ...
local L = ns.L

L.BINDING_NAME = "Показать карту полетов"
L.DESCRIPTION = "Информация о точках и путях полета на карте мира"
L.TIMING = "(считаю) %s"
L.NO_COST = "Бесплатно"
L.FLIGHT_TIME = "Время полета: "
L.VIA = "Через "
L.CONFIRM = "Уверены, что хотите лететь к %s?%s"
L.CONFIRM_TIME = " Этот полет займет "
L.TIMER_HELP = "Нажмите SHIFT и двигайте панель левой кнопкой мыши туда, где она вам наиболее удобна."
L.CMD_RESET = "Сбрасывает положение панели времени полета"
L.CMD_OPEN = "Открывает окно карты путей"
L.CMD_HELP = "Показывает этот текст"
L.TIMES_LOCKED = "Время полета более не будет рассчитываться."
L.TIMES_UNLOCKED = "Теперь время полета будет рассчитываться."
L.OPT_showPaths = "Линии путей"
L.OPT_showPaths_DESC = "Показывает на карте мира линии путей сообщения."
L.OPT_showPOIs = "Показывать иконки"
L.OPT_showPOIs_DESC = "Показывает на карте мира иконки полетных станций."
L.OPT_showAllInfo = "Показать неизвестные"
L.OPT_showAllInfo_DESC = "Показывать все полетные станции, даже еще непосещенные персонажем."
L.OPT_useTimer = "Таймер в полете"
L.OPT_useTimer_DESC = "Включить/выключить полоску, показывающую время полета."
L.OPT_showDestinations = "Точки назначения"
L.OPT_showDestinations_DESC = "Показывать точки назначения в подсказках."
L.OPT_showMultiHop = "Включая многопрыжковые"
L.OPT_showMultiHop_DESC = "Показывать в подсказках точки назначения, которые находятся в нескольких станциях от текущей."
L.OPT_showTimes = "Со временем полета"
L.OPT_showTimes_DESC = "Показывать время полета в подсказках."
L.OPT_showCosts = "Со стоимостью полета"
L.OPT_showCosts_DESC = "Показывать стоимость полета в подсказках."
L.OPT_fullTaxiMap = "Улучшенное окно полета"
L.OPT_fullTaxiMap_DESC = "Показывать сеть станций полета в окне полета."
L.OPT_confirmFlights = "Подтверждать полет"
L.OPT_confirmFlights_DESC = "Перед полетом запрашивается подтверждение."
