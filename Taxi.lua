--[[
    FlightMap: Forever - flight master window support

    * Learns flight masters, routes and costs whenever a flight master
      window opens (TAXIMAP_OPENED).
    * Starts the flight recorder when you take a flight, including flights
      offered through gossip options.
    * Adds flight times and stop-offs to the flight master tooltips.
    * Optional confirmation before taking a flight.
    * "Enhanced flight window": draws the whole known flight network on
      the flight master map (see MapOverlay.lua).
]]

local _, ns = ...
local L = ns.L
local STATE = ns.STATE

-- What the currently open flight master window contains
local snap = { bySlot = {}, byNode = {} }
ns.taxiSnapshot = snap

local function SameRoute(a, b)
    if a == nil or b == nil then return a == b end
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

-- Record that a and b are joined by a direct flight
local function MarkDirect(a, b)
    if not a or not b or a == b then return end
    local e = ns.EnsureFlight(a, b)
    if e.hops then
        -- Used to be a multi-hop route; the old time is for a different flight
        e.hops = nil
        e.time = nil
    end
end

local function GetTaxiNodeList()
    local mapID = GetTaxiMapID and GetTaxiMapID()
    if mapID and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
        local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
        if ok and type(nodes) == "table" and #nodes > 0 then
            return mapID, nodes
        end
    end
    return mapID, nil
end

local function TakeSnapshot()
    wipe(snap.bySlot)
    wipe(snap.byNode)
    snap.current = nil
    snap.mapID = nil

    local mapID, nodes = GetTaxiNodeList()
    snap.mapID = mapID
    if not nodes then return false end

    for _, n in ipairs(nodes) do
        if n.slotIndex then snap.bySlot[n.slotIndex] = n end
        if n.nodeID then snap.byNode[n.nodeID] = n end
        if n.state == STATE.Current then snap.current = n end
    end
    return true
end

local function LearnTaxiMap()
    if not TakeSnapshot() then return end
    local mapID = snap.mapID

    local counts = { CURRENT = 0, REACHABLE = 0, DISTANT = 0, OTHER = 0 }
    ns.lastTaxiCounts = counts
    for _, n in pairs(snap.byNode) do
        if not ns.IsDeprecatedName(n.name) then
            local x, y
            if n.position then x, y = n.position:GetXY() end
            ns.UpdateNode(n.nodeID, n.name, mapID, x, y, nil, true)
            -- On WoW: Forever the flight master's list also includes flight
            -- points the character hasn't learned, as "DISTANT" entries
            -- (Blizzard's window hides those).  Only the flight master
            -- you're at ("CURRENT") and the ones you can fly to
            -- ("REACHABLE") are certainly learned.
            local learned
            local kind = n.slotIndex and TaxiNodeGetType and TaxiNodeGetType(n.slotIndex)
            if kind then
                learned = (kind == "CURRENT" or kind == "REACHABLE")
            else
                learned = (n.state == STATE.Current or n.state == STATE.Reachable)
            end
            if n.isUndiscovered then learned = false end
            if learned then
                ns.SetKnown(n.nodeID, true)
                ns.SetUnreachable(n.nodeID, false)
            elseif ns.IsKnown(n.nodeID) then
                -- Learned on an earlier visit, but this flight master can't
                -- fly there: learned but unreachable (shown in yellow)
                ns.SetUnreachable(n.nodeID, true)
            end
            local bucket = counts[kind or ""] and kind or "OTHER"
            counts[bucket] = counts[bucket] + 1
            if learned then
                -- Only flight points this character can use show up here
                ns.MarkSeenByPlayerFaction(n.nodeID)
            end
        end
    end

    local current = snap.current
    if not current then return end
    local fromID = current.nodeID

    for slot, n in pairs(snap.bySlot) do
        if n.state == STATE.Reachable and n.nodeID ~= fromID then
            local numRoutes = GetNumRoutes(slot) or 0
            local hops = {}
            local complete = true
            for r = 1, numRoutes do
                local srcSlot = TaxiGetNodeSlot(slot, r, true)
                local dstSlot = TaxiGetNodeSlot(slot, r, false)
                local src = snap.bySlot[srcSlot]
                local dst = snap.bySlot[dstSlot]
                if src and dst then
                    -- Every leg of a route is itself a direct flight
                    MarkDirect(src.nodeID, dst.nodeID)
                    hops[#hops + 1] = dst.nodeID
                else
                    complete = false
                end
            end

            local route = nil
            if numRoutes > 1 and complete then route = hops end

            local e = ns.EnsureFlight(fromID, n.nodeID)
            if not SameRoute(e.hops, route) then
                -- A different route from last time means a different flight time
                e.time = nil
                e.hops = route
            end
            local cost = TaxiNodeCost(slot)
            if cost then e.cost = cost end
        end
    end
end

------------------------------------------------------------------------
-- Taking flights
------------------------------------------------------------------------

local function ArmTaxiFlight(slot)
    local dest = snap.bySlot[slot]
    local src = snap.current
    if not dest then
        -- Not on the map we scanned (e.g. another map layer): still show
        -- the timer, but there is no node to file the time under.
        local name = TaxiNodeName and TaxiNodeName(slot)
        if not name or name == "" then return end
        dest = { name = name }
    end
    local fromID = src and src.nodeID
    local duration, exact = ns.GetFlightTime(fromID, dest.nodeID)
    ns.ArmRecorder({
        kind     = "taxi",
        fromID   = fromID,
        toID     = dest.nodeID,
        destName = ns.ShortName(dest.name),
        duration = duration,
        exact    = exact,
        timeout  = 15,
    })
end

-- Gossip flights (NPCs that fly you somewhere from a dialogue option)
local gossipOptions = {}

local function CacheGossipOptions()
    wipe(gossipOptions)
    if not (C_GossipInfo and C_GossipInfo.GetOptions) then return end
    for i, opt in ipairs(C_GossipInfo.GetOptions() or {}) do
        gossipOptions[i] = opt
    end
end

local function OnGossipSelect(optionID, index)
    local options = gossipOptions
    if #options == 0 then
        CacheGossipOptions()
        options = gossipOptions
    end
    local title
    for i, opt in ipairs(options) do
        if (optionID and opt.gossipOptionID == optionID) or (index and (opt.orderIndex == index or i == index)) then
            title = ns.SafeString(opt.name)
            break
        end
    end
    if not title then return end
    local npc = ns.SafeString(UnitName("npc")) or "?"
    local times = ns.db.gossip[npc]
    local duration = times and times[title]
    ns.ArmRecorder({
        kind     = "gossip",
        npc      = npc,
        option   = title,
        destName = ns.ShortName(title),
        duration = duration,
        exact    = duration ~= nil,
        timeout  = 5,
        weak     = true,  -- a taxi flight armed afterwards takes priority
    })
end

------------------------------------------------------------------------
-- Optional flight confirmation
------------------------------------------------------------------------

local originalTakeTaxiNode

-- Registered the first time it's needed, and only as a new entry in
-- Blizzard's table.  Never assign the StaticPopupDialogs global itself
-- (not even "StaticPopupDialogs = StaticPopupDialogs or {}"): writing a
-- Blizzard global from an addon taints it, and Blizzard's Escape key
-- handler reads it, which makes Escape fail with "AddOn 'FlightMap' tried
-- to call the protected function 'SpellStopCasting()'".
local function RegisterConfirmDialog()
    local dialogs = _G.StaticPopupDialogs
    if type(dialogs) ~= "table" or not StaticPopup_Show then return false end
    if not dialogs.FLIGHTMAP_FOREVER_CONFIRM then
        dialogs.FLIGHTMAP_FOREVER_CONFIRM = {
            text = L.CONFIRM,
            button1 = YES,
            button2 = NO,
            OnAccept = function(_, data)
                if originalTakeTaxiNode and data then originalTakeTaxiNode(data) end
            end,
            timeout = 0,
            whileDead = false,
            hideOnEscape = true,
            preferredIndex = 3,
        }
    end
    return true
end

local function ConfirmingTakeTaxiNode(slot, ...)
    local dest = snap.bySlot[slot]
    if not ns.opts.confirmFlights or not dest or dest.state ~= STATE.Reachable or not RegisterConfirmDialog() then
        return originalTakeTaxiNode(slot, ...)
    end
    local name = dest.name or "?"
    local extra = ""
    local t = ns.FormatFlightTime(snap.current and snap.current.nodeID, dest.nodeID)
    if t then extra = L.CONFIRM_TIME .. t end
    StaticPopup_Show("FLIGHTMAP_FOREVER_CONFIRM", name, extra, slot)
end

-- The confirmation has to sit in front of TakeTaxiNode, so it is only
-- installed while the option is switched on (it's off by default).  This
-- is the one Blizzard global FlightMap ever replaces; only the flight
-- master window reads it, and it isn't a protected function.
local function UpdateConfirmHook()
    if ns.opts.confirmFlights then
        if _G.TakeTaxiNode ~= ConfirmingTakeTaxiNode then
            originalTakeTaxiNode = _G.TakeTaxiNode
            _G.TakeTaxiNode = ConfirmingTakeTaxiNode
        end
    elseif _G.TakeTaxiNode == ConfirmingTakeTaxiNode and originalTakeTaxiNode then
        _G.TakeTaxiNode = originalTakeTaxiNode
    end
end

------------------------------------------------------------------------
-- Flight master tooltips
------------------------------------------------------------------------

local function AddTaxiTooltipInfo(tooltip, nodeID, state)
    if not nodeID or state ~= STATE.Reachable then return end
    local fromID = snap.current and snap.current.nodeID
    if not fromID then return end
    local t = ns.FormatFlightTime(fromID, nodeID)
    tooltip:AddLine(L.FLIGHT_TIME .. (t or "-:--"), 1, 1, 1)
    local e = ns.GetFlight(fromID, nodeID)
    if e and e.hops then
        for i = 1, #e.hops - 1 do
            local hop = ns.GetNode(e.hops[i])
            if hop then tooltip:AddLine(L.VIA .. (hop.name or "?"), 0.7, 0.7, 0.7) end
        end
    end
    tooltip:Show()
end

-- Blizzard flight map (FlightMapFrame) pins
local hookedPins = setmetatable({}, { __mode = "k" })

local function OnFlightPinEnter(pin)
    if GameTooltip:GetOwner() ~= pin then return end
    local data = pin.taxiNodeData
    if data then AddTaxiTooltipInfo(GameTooltip, data.nodeID, data.state) end
end

function ns.HookFlightMapPins()
    local map = _G.FlightMapFrame
    if not map or not map.EnumeratePinsByTemplate then return end
    for pin in map:EnumeratePinsByTemplate("FlightMap_FlightPointPinTemplate") do
        if not hookedPins[pin] then
            hookedPins[pin] = true
            pin:HookScript("OnEnter", OnFlightPinEnter)
        end
    end
end

-- Classic-style flight master window (TaxiFrame)
local hookedButtons = {}

local function OnTaxiButtonEnter(button)
    if GameTooltip:GetOwner() ~= button then return end
    local slot = button:GetID()
    local n = snap.bySlot[slot]
    if n then
        local state = (TaxiNodeGetType(slot) == "REACHABLE") and STATE.Reachable or n.state
        AddTaxiTooltipInfo(GameTooltip, n.nodeID, state)
    end
end

local function HookTaxiButtons()
    for i = 1, (NUM_TAXI_BUTTONS or 0) do
        local b = _G["TaxiButton" .. i]
        if b and not hookedButtons[b] then
            hookedButtons[b] = true
            b:HookScript("OnEnter", OnTaxiButtonEnter)
        end
    end
end

------------------------------------------------------------------------
-- Enhanced classic TaxiFrame: faint lines for the known flight network
------------------------------------------------------------------------

local taxiLines = {}


local function HideTaxiFrameLines()
    for _, line in ipairs(taxiLines) do line:Hide() end
end

local function DrawTaxiFrameNetwork()
    HideTaxiFrameLines()
    local routeMap = _G.TaxiRouteMap
    if not routeMap or not ns.opts.fullTaxiMap then return end

    -- Map node IDs to the buttons Blizzard placed
    local buttons = {}
    for slot, n in pairs(snap.bySlot) do
        local b = _G["TaxiButton" .. slot]
        if b and TaxiNodeGetType(slot) ~= "NONE" then buttons[n.nodeID] = b end
    end

    local edges = ns.CollectEdges(buttons)
    ns.ColorEdges(edges)

    for i, e in ipairs(edges) do
        local line = taxiLines[i]
        if not line then
            -- Below Blizzard's own route line; same soft texture style
            line = routeMap:CreateLine(nil, "BACKGROUND", nil, -8)
            line:SetTexture(ns.LINE_TEXTURE)
            line:SetThickness(ns.LINE_TEXTURE_HEIGHT)
            taxiLines[i] = line
        end
        line:SetVertexColor(e.color[1], e.color[2], e.color[3], e.known and 0.9 or 0.6)
        line:SetStartPoint("CENTER", buttons[e.a])
        line:SetEndPoint("CENTER", buttons[e.b])
        line:Show()
    end
end

------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------

ns.On("TAXIMAP_OPENED", function()
    LearnTaxiMap()
    ns.RefreshAll("taxi")
    -- Blizzard builds its pins/buttons as the window shows; hook them after
    C_Timer.After(0, function()
        ns.HookFlightMapPins()
        if _G.TaxiFrame and _G.TaxiFrame:IsShown() then
            HookTaxiButtons()
            DrawTaxiFrameNetwork()
        end
    end)
end)

ns.On("GOSSIP_SHOW", CacheGossipOptions)

ns.On("TAXIMAP_CLOSED", function()
    HideTaxiFrameLines()
end)

ns.OnInit(function()
    if type(TakeTaxiNode) == "function" then
        hooksecurefunc("TakeTaxiNode", ArmTaxiFlight)
    end
    if C_GossipInfo then
        if C_GossipInfo.SelectOption then
            hooksecurefunc(C_GossipInfo, "SelectOption", function(optionID) OnGossipSelect(optionID, nil) end)
        end
        if C_GossipInfo.SelectOptionByIndex then
            hooksecurefunc(C_GossipInfo, "SelectOptionByIndex", function(index) OnGossipSelect(nil, index) end)
        end
    end
    if type(TaxiRequestEarlyLanding) == "function" then
        hooksecurefunc("TaxiRequestEarlyLanding", function() ns.CancelRecording() end)
    end
    UpdateConfirmHook()

    if _G.TaxiFrame then
        _G.TaxiFrame:HookScript("OnShow", function()
            HookTaxiButtons()
            DrawTaxiFrameNetwork()
        end)
    end

    ns.OnAddOnLoaded("Blizzard_FlightMap", function()
        local map = _G.FlightMapFrame
        if not map then return end
        ns.taxiOverlay = ns.CreateMapOverlay(map, "taxi")
        map:HookScript("OnShow", function() C_Timer.After(0, ns.HookFlightMapPins) end)
    end)
end)

ns.RegisterRefresher(function(option)
    if option == "confirmFlights" or option == nil then UpdateConfirmHook() end
    if option == "fullTaxiMap" or option == "showAllInfo" or option == "colorRoutes" then
        if _G.TaxiFrame and _G.TaxiFrame:IsShown() then DrawTaxiFrameNetwork() end
    end
end)
