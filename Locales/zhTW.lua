-- FlightMap: Forever - Traditional Chinese localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "zhTW" then return end

local _, ns = ...
local L = ns.L

L.BINDING_HEADER = "飛行地圖"
L.BINDING_NAME = "顯示飛行地圖"
L.DESCRIPTION = "在世界地圖上顯示飛行路線資訊"
L.TIMING = "(計時中) %s"
L.NO_COST = "免費"
L.FLIGHT_TIME = "飛行時間: "
L.VIA = "經由 "
L.CONFIRM = "你確定你要飛到 %s?%s"
L.CONFIRM_TIME = " 這飛行將會費時 "
L.TIMER_HELP = "按住 SHIFT 鍵並拖曳計時列來移動位置"
L.SEP = "，"
L.CMD_RESET = "重設計時列的位置"
L.CMD_OPEN = "打開飛行地圖視窗"
L.CMD_HELP = "顯示這個內容"
L.TIMES_LOCKED = "飛行時間將不再被記錄."
L.TIMES_UNLOCKED = "飛行時間現在起將會被記錄."
L.OPT_showPaths = "飛行路線"
L.OPT_showPaths_DESC = "在世界地圖的飛行點之間顯示飛行線路."
L.OPT_showPOIs = "管理員POI"
L.OPT_showPOIs_DESC = "為飛行管理員設置額外的POI按鈕"
L.OPT_showAllInfo = "顯示未知飛行點"
L.OPT_showAllInfo_DESC = "顯示全部資訊，甚至包含未開啟的飛行節點"
L.OPT_useTimer = "飛行計時器顯示"
L.OPT_useTimer_DESC = "啟動/取消飛行時顯示時間計時"
L.OPT_showDestinations = "顯示目的地"
L.OPT_showDestinations_DESC = "在提示訊息裡顯示飛行目的地"
L.OPT_showMultiHop = "包含轉運點"
L.OPT_showMultiHop_DESC = "在提示訊息裡顯示中途的飛行點"
L.OPT_showTimes = "顯示飛行時間"
L.OPT_showTimes_DESC = "在提示訊息中顯示飛行所需時間"
L.OPT_showCosts = "顯示飛行費用"
L.OPT_showCosts_DESC = "在提示訊息中顯示飛行所需花費"
L.OPT_fullTaxiMap = "全飛行地圖"
L.OPT_fullTaxiMap_DESC = "在飛行路線地圖上顯示所有飛行網路"
L.OPT_confirmFlights = "確認飛行路線"
L.OPT_confirmFlights_DESC = "在起飛前再次提示確認"
