--[[
    FlightMap: Forever - DataBroker launcher and minimap button

    Two separate things, each with its own option:

    * The DataBroker launcher, for Titan Panel, Arcana, Bazooka and
      other broker displays.  Broker displays can't remove a launcher while
      the game is running, so switching it off takes effect at the next
      /reload; switching it on works straight away.
    * The minimap button, built with LibDBIcon-1.0 (which is what lets
      minimap-button managers such as Leatrix Plus and MinimapButtonButton
      find and arrange it).  It doesn't depend on the broker launcher.

    Left-click: open the options window.  Right-click: show every known
    flight route on the world map.
]]

local _, ns = ...
local L = ns.L

local NAME = "FlightMap: Forever"

local ldb = LibStub and LibStub:GetLibrary("LibDataBroker-1.1", true)
local dbicon = LibStub and LibStub:GetLibrary("LibDBIcon-1.0", true)

local function OnClick(_, button)
    if button == "RightButton" then
        if ns.ToggleRouteMap then ns.ToggleRouteMap() end
    elseif ns.OpenOptions then
        ns.OpenOptions()
    end
end

local function OnTooltipShow(tooltip)
    tooltip:AddLine(ns.TITLE)
    tooltip:AddLine(L.TOOLTIP_OPEN_OPTIONS, 1, 1, 1)
    tooltip:AddLine(L.TOOLTIP_ROUTE_MAP, 1, 1, 1)
end

local function NewLauncher()
    return {
        type = "launcher",
        text = "FlightMap",
        label = ns.TITLE,
        icon = ns.ICON_ADDON,
        OnClick = OnClick,
        OnTooltipShow = OnTooltipShow,
    }
end

------------------------------------------------------------------------
-- Broker launcher
------------------------------------------------------------------------

local brokerObj

local function CreateBroker()
    if brokerObj or not ldb then return end
    brokerObj = ldb:GetDataObjectByName(NAME) or ldb:NewDataObject(NAME, NewLauncher())
end

function ns.IsBrokerShown()
    return not (ns.db.broker and ns.db.broker.hide)
end

function ns.SetBrokerShown(show)
    ns.db.broker.hide = not show
    if show then
        CreateBroker()
    elseif brokerObj then
        ns.Print(L.BROKER_RELOAD)
    end
end

------------------------------------------------------------------------
-- Minimap button (its own launcher table, not the broker object)
------------------------------------------------------------------------

local minimapLauncher

local function CreateMinimapButton()
    if not dbicon then return end
    if not dbicon:IsRegistered(NAME) then
        minimapLauncher = minimapLauncher or NewLauncher()
        dbicon:Register(NAME, minimapLauncher, ns.db.minimap)
    end
end

function ns.IsMinimapButtonShown()
    return not (ns.db.minimap and ns.db.minimap.hide)
end

function ns.SetMinimapButtonShown(show)
    ns.db.minimap.hide = not show
    if not dbicon then return end
    if show then
        CreateMinimapButton()
        dbicon:Show(NAME)
    else
        dbicon:Hide(NAME)
    end
end

ns.OnInit(function()
    ns.db.minimap = ns.db.minimap or { hide = false }
    ns.db.broker = ns.db.broker or { hide = false }
    if ns.IsBrokerShown() then CreateBroker() end
    -- Registered even when hidden, so LibDBIcon keeps its saved position
    CreateMinimapButton()
end)
