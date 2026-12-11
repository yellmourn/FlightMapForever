-- FlightMap: Forever - Simplified Chinese localisation
-- Translations carried over from the original FlightMap (dhask / Moncai and its translators).
-- Strings that are missing here fall back to English.

if GetLocale() ~= "zhCN" then return end

local _, ns = ...
local L = ns.L

L.DESCRIPTION = "在世界地图上显示飞行路线"
L.TIMING = "(计时) %s"
L.NO_COST = "免费"
L.SEP = "，"
L.OPT_showPaths = "飞行路线"
L.OPT_showPaths_DESC = "在世界地图上画出飞行路线."
L.OPT_showPOIs = "飞行管理员图标"
L.OPT_showPOIs_DESC = "在地图上显示飞行管理员的坐标."
L.OPT_showAllInfo = "显示所有信息"
L.OPT_showAllInfo_DESC = "显示所有数据, 包括还未访问的飞行点."
L.OPT_useTimer = "飞行计时器"
L.OPT_useTimer_DESC = "启用/禁用 飞行进度监视器."
L.OPT_showTimes = "显示飞行时间"
L.OPT_showTimes_DESC = "在提示框中显示飞行时间."
L.OPT_showCosts = "显示飞行费用"
L.OPT_showCosts_DESC = "在提示框中显示飞行费用."
