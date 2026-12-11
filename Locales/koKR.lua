-- FlightMap: Forever - Korean localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "koKR" then return end

local _, ns = ...
local L = ns.L

L.BINDING_NAME = "비행경로 보기"
L.DESCRIPTION = "월드맵에 비행경로를 표시합니다."
L.TIMING = "(측정중) %s"
L.NO_COST = "무료"
L.FLIGHT_TIME = "비행시간 "
L.VIA = "경유: "
L.CONFIRM = "정말 %s(|cff00ff00%s|r)로 이동하시겠습니까?"
L.CONFIRM_TIME = "비행시간 - "
L.TIMER_HELP = "SHIFT키를 누른채로 드래그하여 위치를 이동할 수 있습니다."
L.SEP = " ("
L.CMD_RESET = "이동시간 표시바 위치를 초기화합니다."
L.CMD_OPEN = "플라이트맵 창을 엽니다."
L.CMD_HELP = "도움말을 봅니다."
L.TIMES_LOCKED = "비행시간이 더이상 저장되지 않습니다."
L.TIMES_UNLOCKED = "비행시간을 저장합니다."
L.OPT_showPaths = "비행 경로"
L.OPT_showPaths_DESC = "비행 경로를 월드맵에 표시해줍니다."
L.OPT_showPOIs = "비행장 아이콘 표시"
L.OPT_showPOIs_DESC = "비행장의 위치를 아이콘으로 표시해줍니다."
L.OPT_showAllInfo = "모든 정보 보기"
L.OPT_showAllInfo_DESC = "비행경로를 알 수 없어도 모두 보여줍니다."
L.OPT_useTimer = "비행 시간 타이머"
L.OPT_useTimer_DESC = "비행 시간을 잽니다."
L.OPT_showDestinations = "비행경로 설명 보기"
L.OPT_showDestinations_DESC = "비행경로 툴팁에 시간/비용을 표시합니다."
L.OPT_showMultiHop = "경유 이동경로 표시"
L.OPT_showMultiHop_DESC = "툴팁에 경유 이동경로를 표시합니다."
L.OPT_showTimes = "비행 시간 표시"
L.OPT_showTimes_DESC = "비행 시간을 툴팁에 보여줍니다."
L.OPT_showCosts = "비행료 표시"
L.OPT_showCosts_DESC = "비행료를 툴팁에 보여줍니다."
L.OPT_fullTaxiMap = "전체 비행경로 표시"
L.OPT_fullTaxiMap_DESC = "한 번에 갈 수 없는 비행경로라도 모두 표시합니다."
L.OPT_confirmFlights = "비행경로 확인"
L.OPT_confirmFlights_DESC = "선택한 경로로 날아가기 전에 확인 창을 표시합니다.확인을 눌러야만 비행을 시작합니다."
L.OPT_largerTimer = "타이머창 길게 표시"
L.OPT_largerTimer_DESC = "비행 시간 타이머 창을 길게 표시합니다."
L.OPT_xlTimer = "더 길게 표시"
L.OPT_xlTimer_DESC = "비행 시간 타이머 창을 더 길게 표시합니다."
