--[[
    FlightMap: Forever - map overlays

    One data provider type, used on two Blizzard map canvases:

    "world"  (WorldMapFrame)
        Continent map: flight master icons; hovering a zone draws the flight
        lines from that zone's flight masters and shows the zone's flights
        in a tooltip in the bottom-left corner of the map (the original
        FlightMap behaviour).  "Route map" mode (key binding or /fmap open)
        draws every known route on the continent.
        Zone map: flight master icons with destination tooltips.

    "taxi"   (FlightMapFrame, the flight master window)
        The "Enhanced flight window" option: faint lines for the whole known
        flight network, plus icons for flight masters the Blizzard window
        leaves out (unreachable ones, and ones this character has not found).
]]

local _, ns = ...
local L = ns.L
local MAPTYPE, STATE, FACTION = ns.MAPTYPE, ns.STATE, ns.FACTION

-- Line styles: on-screen thickness (regardless of zoom) and opacity
-- (width is a multiple of the normal ~2 pixel line)
local STYLE_ROUTE   = { width = 1.2, alpha = 0.92 }    -- hovered zone's flights
local STYLE_NETWORK = { width = 1.0, alpha = 0.9 }    -- whole network
local PIN_SIZE_WORLD = 16
local PIN_SIZE_TAXI  = 14
local HOVER_THROTTLE = 0.05


function ns.FactionIcon(faction)
    if faction == FACTION.Alliance then return ns.ICON_ALLIANCE end
    if faction == FACTION.Horde then return ns.ICON_HORDE end
    return ns.ICON_NEUTRAL
end

-- Best guess at a node's faction: the game's own value, else which
-- faction's characters have used it, else the Wowhead entry
function ns.NodeFaction(nodeID)
    local node = ns.GetNode(nodeID)
    if not node then return nil end
    if node.faction ~= nil then return node.faction end
    local seen = node.seenBy
    if seen and next(seen) then
        if seen[FACTION.Alliance] and seen[FACTION.Horde] then return FACTION.Neutral end
        return seen[FACTION.Alliance] and FACTION.Alliance or FACTION.Horde
    end
    local seed = ns.GetSeedForNode and ns.GetSeedForNode(nodeID)
    return seed and seed.faction or nil
end

-- Icon for a node, and whether to show it desaturated.  Every marker uses
-- its faction's icon (blue Alliance, red Horde, green neutral) when
-- learned, yellow when learned but currently unreachable, and the
-- faction icon fully desaturated when not learned yet.
function ns.NodeIcon(nodeID)
    if not ns.IsKnown(nodeID) then
        return ns.FactionIcon(ns.NodeFaction(nodeID)), true
    end
    if ns.IsUnreachable(nodeID) then
        return ns.ICON_UNREACHABLE, false
    end
    return ns.FactionIcon(ns.NodeFaction(nodeID)), false
end

------------------------------------------------------------------------
-- Zone tooltip (bottom-left of the world map)
------------------------------------------------------------------------

local zoneTip
local function GetZoneTooltip()
    if not zoneTip then
        zoneTip = CreateFrame("GameTooltip", "FlightMapForeverZoneTooltip", UIParent, "GameTooltipTemplate")
        zoneTip:SetFrameStrata("TOOLTIP")
    end
    return zoneTip
end

------------------------------------------------------------------------
-- Overlay data provider
------------------------------------------------------------------------

local OverlayMixin = {}

function OverlayMixin:OnAdded(map)
    MapCanvasDataProviderMixin.OnAdded(self, map)
    local canvas = map:GetCanvas()

    self.lineFrame = CreateFrame("Frame", nil, canvas)
    self.lineFrame:SetAllPoints(canvas)
    self.pinFrame = CreateFrame("Frame", nil, canvas)
    self.pinFrame:SetAllPoints(canvas)

    self.lines, self.numLines = {}, 0
    self.pins, self.numPins = {}, 0
    self.nodes = {}

    if self.kind == "world" then
        self.lineFrame:SetScript("OnUpdate", function(_, elapsed) self:OnUpdateHover(elapsed) end)
    end
    self:UpdateFrameLevels()
end

function OverlayMixin:UpdateFrameLevels()
    local map = self:GetMap()
    local canvasLevel = map:GetCanvas():GetFrameLevel()
    local base
    local mgr = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
    if mgr and mgr.GetValidFrameLevel then
        local ok, level = pcall(mgr.GetValidFrameLevel, mgr, "PIN_FRAME_LEVEL_FLIGHT_POINT")
        if ok and type(level) == "number" then base = level end
    end
    base = base or (canvasLevel + 500)
    self.lineFrame:SetFrameLevel(math.max(canvasLevel + 1, base - 2))
    self.pinFrame:SetFrameLevel(base + 1)
end

-- Lines -----------------------------------------------------------------

function OverlayMixin:ReleaseLines()
    for i = 1, self.numLines do self.lines[i]:Hide() end
    self.numLines = 0
end

function OverlayMixin:PlaceLine(line)
    local map = self:GetMap()
    local canvas = map:GetCanvas()
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    local scale = math.max(map:GetCanvasScale() or 1, 0.01)
    local c = line.coords
    line:SetStartPoint("TOPLEFT", canvas, c[1] * w, -c[2] * h)
    line:SetEndPoint("TOPLEFT", canvas, c[3] * w, -c[4] * h)
    line:SetThickness(ns.LINE_TEXTURE_HEIGHT * line.width / scale)
end

-- A smooth coloured line (no outline)
function OverlayMixin:AddLine(x1, y1, x2, y2, color, style)
    self.numLines = self.numLines + 1
    local line = self.lines[self.numLines]
    if not line then
        line = self.lineFrame:CreateLine(nil, "ARTWORK")
        line:SetTexture(ns.LINE_TEXTURE)
        line.coords = {}
        self.lines[self.numLines] = line
    end
    local c = line.coords
    c[1], c[2], c[3], c[4] = x1, y1, x2, y2
    line.width = style.width
    line:SetVertexColor(color[1], color[2], color[3], style.alpha)
    self:PlaceLine(line)
    line:Show()
end

-- Pins ------------------------------------------------------------------

local function Pin_OnEnter(pin)
    local overlay = pin.overlay
    local x = pin:GetCenter()
    local mx = overlay:GetMap():GetCanvasContainer():GetCenter()
    GameTooltip:SetOwner(pin, (x and mx and x > mx) and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    if pin.seed then
        ns.AddSeedToTooltip(GameTooltip, pin.seed)
    else
        ns.AddNodeToTooltip(GameTooltip, pin.nodeID, "", nil)
    end
    GameTooltip:Show()
end

local function Pin_OnLeave(pin)
    if GameTooltip:GetOwner() == pin then GameTooltip:Hide() end
end

function OverlayMixin:ReleasePins()
    for i = 1, self.numPins do self.pins[i]:Hide() end
    self.numPins = 0
end

function OverlayMixin:PlacePin(pin)
    local map = self:GetMap()
    local canvas = map:GetCanvas()
    -- Constant size on screen, times the map's own pin scale (which map
    -- addons may change)
    local pinScale = (map.GetGlobalPinScale and map:GetGlobalPinScale()) or 1
    local scale = pinScale / math.max(map:GetCanvasScale() or 1, 0.01)
    pin:SetScale(scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", pin.x * canvas:GetWidth() / scale, -pin.y * canvas:GetHeight() / scale)
end

function OverlayMixin:AddPin(nodeID, x, y, icon, size, alpha, seed, desaturated)
    self.numPins = self.numPins + 1
    local pin = self.pins[self.numPins]
    if not pin then
        pin = CreateFrame("Button", nil, self.pinFrame)
        pin.overlay = self
        pin.Icon = pin:CreateTexture(nil, "ARTWORK")
        pin.Icon:SetAllPoints()
        local hl = pin:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Icon-Highlight")
        hl:SetBlendMode("ADD")
        hl:SetPoint("CENTER")
        pin.Highlight = hl
        pin:SetScript("OnEnter", Pin_OnEnter)
        pin:SetScript("OnLeave", Pin_OnLeave)
        -- Let clicks fall through to the map (zooming, navigating)
        if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end
        if pin.SetMouseMotionEnabled then pin:SetMouseMotionEnabled(true) end
        self.pins[self.numPins] = pin
    end
    pin.nodeID, pin.x, pin.y, pin.seed = nodeID, x, y, seed
    pin:SetSize(size, size)
    pin.Highlight:SetSize(size * 2, size * 2)
    pin.Icon:SetTexture(icon)
    pin.Icon:SetDesaturated(desaturated and true or false)
    pin:SetAlpha(alpha or 1)
    self:PlacePin(pin)
    pin:Show()
end

-- Map canvas callbacks ----------------------------------------------------

function OverlayMixin:RemoveAllData()
    self:ReleaseLines()
    self:ReleasePins()
    wipe(self.nodes)
    self.mapType = nil
    self.continent = nil
    self.hoverZone = nil
    if self.kind == "world" and zoneTip then zoneTip:Hide() end
end

function OverlayMixin:Relayout()
    for i = 1, self.numLines do self:PlaceLine(self.lines[i]) end
    for i = 1, self.numPins do self:PlacePin(self.pins[i]) end
end

function OverlayMixin:OnCanvasScaleChanged() self:Relayout() end
function OverlayMixin:OnCanvasSizeChanged() self:Relayout() end

function OverlayMixin:OnShow()
    self:UpdateFrameLevels()
end

function OverlayMixin:OnHide()
    if self.kind == "world" then
        self.showAll = false
        if zoneTip then zoneTip:Hide() end
    end
end

function OverlayMixin:RefreshAllData()
    self:RemoveAllData()
    local map = self:GetMap()
    local mapID = map and map:GetMapID()
    if not mapID or not ns.db then return end
    if self.kind == "taxi" then
        self:RefreshTaxi(mapID)
    else
        self:RefreshWorld(mapID)
    end
end

------------------------------------------------------------------------
-- Network lines between a set of positioned nodes
------------------------------------------------------------------------

-- Work out the network and its colours once per map refresh, so a line
-- keeps the same colour whether it's drawn on hover or in route map mode
function OverlayMixin:BuildEdges()
    self.edges = ns.CollectEdges(self.nodes)
    ns.ColorEdges(self.edges)
end

-- filter(edge) -> style or nil
function OverlayMixin:DrawEdges(filter)
    local nodes = self.nodes
    for _, e in ipairs(self.edges or {}) do
        local style = filter(e)
        local p1, p2 = nodes[e.a], nodes[e.b]
        if style and p1 and p2 then
            self:AddLine(p1[1], p1[2], p2[1], p2[2], e.color, style)
        end
    end
end

------------------------------------------------------------------------
-- World map
------------------------------------------------------------------------

local function InBounds(x, y)
    return x and x >= 0 and x <= 1 and y >= 0 and y <= 1
end

function OverlayMixin:RefreshWorld(mapID)
    local info = C_Map.GetMapInfo(mapID)
    if not info then return end
    self.mapType = info.mapType
    local opts = ns.opts

    -- On WoW: Forever, Blizzard's own map draws flight points on continent
    -- maps too.  Those keep Blizzard's marker (FlightMap greys out the
    -- unlearned ones and adds to their tooltips); FlightMap only draws
    -- markers for flight points Blizzard leaves out.
    local blizzardDraws = self:GetBlizzardDrawnNodes(mapID)
    if next(blizzardDraws) or (C_TaxiMap.ShouldMapShowTaxiNodes and C_TaxiMap.ShouldMapShowTaxiNodes(mapID)) then
        C_Timer.After(0, function() self:HookBlizzardFlightPins() end)
    end

    if info.mapType == MAPTYPE.Continent then
        ns.ScanContinent(mapID)
        ns.ScanMapNodes(mapID)
        blizzardDraws = self:GetBlizzardDrawnNodes(mapID)
        self.continent = mapID
        self.nodes = ns.CollectNodes(mapID)
        self:BuildEdges()
        if opts.showPOIs then
            for nodeID, p in pairs(self.nodes) do
                if InBounds(p[1], p[2]) and not blizzardDraws[nodeID] then
                    local icon, unlearned = ns.NodeIcon(nodeID)
                    self:AddPin(nodeID, p[1], p[2], icon, PIN_SIZE_WORLD, nil, nil, unlearned)
                end
            end
            self:AddSeedPins(mapID, function() return true end)
        end
        self.hoverDirty = true
        self:RedrawContinentLines()

    elseif info.mapType == MAPTYPE.Zone or info.mapType == MAPTYPE.Micro then
        if not opts.showPOIs then return end
        ns.ScanMapNodes(mapID)
        local cont = ns.GetContinent(mapID)
        local shown = {}

        -- Flight masters the Blizzard map already draws keep their own icon;
        -- FlightMap adds its destination list to that icon's tooltip instead.
        local blizzardShows = {}
        local blizzardActive = C_TaxiMap.ShouldMapShowTaxiNodes and C_TaxiMap.ShouldMapShowTaxiNodes(mapID)
        local live = ns.livePositions[mapID]
        if live then
            local myFaction = ns.PlayerFaction()
            for nodeID, p in pairs(live) do
                local node = ns.GetNode(nodeID)
                local f = node and node.faction
                if ns.IsDeprecated(nodeID) or not ns.NodeFactionOK(nodeID) then
                    -- Retired or the other faction's: never drawn by FlightMap
                elseif blizzardActive and (not f or f == FACTION.Neutral or f == myFaction) then
                    blizzardShows[nodeID] = true
                elseif ns.NodeVisible(nodeID) and InBounds(p[1], p[2]) then
                    shown[nodeID] = p
                end
            end
        end
        if blizzardActive then
            C_Timer.After(0, function() self:HookBlizzardFlightPins() end)
        end
        if cont then
            for nodeID in pairs(ns.db.nodes) do
                if not shown[nodeID] and not blizzardShows[nodeID] and ns.NodeVisible(nodeID)
                    and ns.GetNodeZone(nodeID, cont) == mapID then
                    local x, y = ns.GetNodePos(nodeID, mapID)
                    if InBounds(x, y) then shown[nodeID] = { x, y } end
                end
            end
        end
        for nodeID, p in pairs(shown) do
            local icon, unlearned = ns.NodeIcon(nodeID)
            self:AddPin(nodeID, p[1], p[2], icon, PIN_SIZE_WORLD, nil, nil, unlearned)
        end
        self:AddSeedPins(mapID, function(seed)
            return seed.map == mapID or ns.GetSeedZone(seed) == mapID
        end)
    end
end

-- Grey icons for Wowhead flight masters the game hasn't reported yet
function OverlayMixin:AddSeedPins(mapID, filter)
    if not ns.opts.showAllInfo or not ns.GetUnmatchedSeeds then return end
    for _, seed in ipairs(ns.GetUnmatchedSeeds()) do
        if ns.SeedVisible(seed) and filter(seed) then
            local x, y = ns.GetSeedPos(seed, mapID)
            if InBounds(x, y) then
                self:AddPin(nil, x, y, ns.FactionIcon(seed.faction), PIN_SIZE_WORLD, 0.85, seed, true)
            end
        end
    end
end

-- Flight points Blizzard's own FlightPointDataProvider draws on this map
-- (same rule as Blizzard: neutral plus the player's faction)
function OverlayMixin:GetBlizzardDrawnNodes(mapID)
    local set = {}
    if not (C_TaxiMap.ShouldMapShowTaxiNodes and C_TaxiMap.ShouldMapShowTaxiNodes(mapID)) then
        return set
    end
    local mine = ns.PlayerFaction()
    for nodeID in pairs(ns.livePositions[mapID] or {}) do
        local node = ns.GetNode(nodeID)
        local f = node and node.faction
        if f == nil or f == FACTION.Neutral or f == mine then set[nodeID] = true end
    end
    return set
end

local hookedWorldPins = setmetatable({}, { __mode = "k" })

-- Grey out Blizzard's marker for a flight point this character hasn't
-- learned (Forever reports every flight point as discovered, so Blizzard
-- would otherwise colour them all), and hide retired "zz" flight points.
local function StyleBlizzardFlightPin(pin)
    local info = pin.poiInfo
    local nodeID = info and info.nodeID
    if not nodeID then return end
    if ns.IsDeprecatedName(info.name) then
        pin:SetAlpha(0)
        if pin.SetMouseMotionEnabled then pin:SetMouseMotionEnabled(false) end
        return
    end
    pin:SetAlpha(1)
    if pin.SetMouseMotionEnabled then pin:SetMouseMotionEnabled(true) end
    local unlearned = not ns.IsKnown(nodeID)
    local unreachable = not unlearned and ns.IsUnreachable(nodeID)
    local tint = ns.UNREACHABLE_TINT
    for _, region in ipairs({ pin:GetRegions() }) do
        if region.SetDesaturated and region:IsObjectType("Texture") then
            -- Yellow for learned-but-unreachable: drain the colour, then tint
            region:SetDesaturated(unlearned or unreachable)
            if unreachable then
                region:SetVertexColor(tint[1], tint[2], tint[3])
            else
                region:SetVertexColor(1, 1, 1)
            end
        end
    end
end

local function BlizzardFlightPin_OnEnter(pin)
    if not ns.opts.showPOIs or GameTooltip:GetOwner() ~= pin then return end
    local nodeID = pin.poiInfo and pin.poiInfo.nodeID
    if nodeID and ns.GetNode(nodeID) then
        ns.AddNodeToTooltip(GameTooltip, nodeID, "", nil, true)
        GameTooltip:Show()
    end
end

function OverlayMixin:HookBlizzardFlightPins()
    local map = self:GetMap()
    if not map or not map.EnumeratePinsByTemplate then return end
    for pin in map:EnumeratePinsByTemplate("FlightPointPinTemplate") do
        if not hookedWorldPins[pin] then
            hookedWorldPins[pin] = true
            pin:HookScript("OnEnter", BlizzardFlightPin_OnEnter)
        end
        StyleBlizzardFlightPin(pin)
    end
end

function OverlayMixin:RedrawContinentLines()
    self:ReleaseLines()
    local cont = self.continent
    if not cont then return end
    local zone = self.hoverZone

    local hovered = function(e)
        return zone and ns.opts.showPaths
            and (ns.GetNodeZone(e.a, cont) == zone or ns.GetNodeZone(e.b, cont) == zone)
    end

    if self.showAll then
        -- The hovered zone's flights are drawn on top, below
        self:DrawEdges(function(e)
            if not hovered(e) then return STYLE_NETWORK end
        end)
    end

    if zone and ns.opts.showPaths then
        self:DrawEdges(function(e)
            if hovered(e) then return STYLE_ROUTE end
        end)
    end
end

function OverlayMixin:UpdateZoneTooltip()
    local tip = GetZoneTooltip()
    local zone, cont = self.hoverZone, self.continent
    if not zone or not cont or ns.opts.noZoneTip then
        tip:Hide()
        return
    end

    local list = {}
    for nodeID in pairs(self.nodes) do
        if ns.GetNodeZone(nodeID, cont) == zone then
            local node = ns.GetNode(nodeID)
            list[#list + 1] = { id = nodeID, name = node and node.name or "" }
        end
    end
    if #list == 0 then
        tip:Hide()
        return
    end
    table.sort(list, function(a, b) return a.name < b.name end)

    local container = self:GetMap():GetCanvasContainer()
    tip:SetOwner(container, "ANCHOR_NONE")
    tip:ClearAllPoints()
    tip:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 6, 6)
    local info = C_Map.GetMapInfo(zone)
    tip:SetText(info and info.name or "", NORMAL_FONT_COLOR:GetRGB())
    for _, entry in ipairs(list) do
        ns.AddNodeToTooltip(tip, entry.id, "", nil)
    end
    tip:Show()
end

function OverlayMixin:OnUpdateHover(elapsed)
    self.throttle = (self.throttle or 0) + elapsed
    if self.throttle < HOVER_THROTTLE then return end
    self.throttle = 0
    if self.mapType ~= MAPTYPE.Continent or not self.continent then return end

    local map = self:GetMap()
    local zone
    local container = map:GetCanvasContainer()
    if container and container:IsMouseOver() then
        local cx, cy = self:GetCursorOnCanvas()
        if InBounds(cx, cy) then
            local info = C_Map.GetMapInfoAtPosition(self.continent, cx, cy)
            if info and info.mapID ~= self.continent then zone = info.mapID end
        end
    end

    if zone ~= self.hoverZone or self.hoverDirty then
        self.hoverZone = zone
        self.hoverDirty = false
        self:RedrawContinentLines()
        self:UpdateZoneTooltip()
    end

    -- Fade the zone panel along with the map (e.g. Mapster's fade while moving)
    if zoneTip and zoneTip:IsShown() then
        zoneTip:SetAlpha(map:GetEffectiveAlpha() or 1)
    end
end

-- Cursor position on the canvas (0-1), worked out directly from the screen
-- position so it stays right however map addons scale or move the map.
function OverlayMixin:GetCursorOnCanvas()
    local canvas = self:GetMap():GetCanvas()
    local left, top = canvas:GetLeft(), canvas:GetTop()
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    if not left or not top or not w or w == 0 or not h or h == 0 then return nil end
    local cx, cy = GetCursorPosition()
    local s = canvas:GetEffectiveScale()
    cx, cy = cx / s, cy / s
    return (cx - left) / w, (top - cy) / h
end

------------------------------------------------------------------------
-- Flight master window ("Enhanced flight window")
------------------------------------------------------------------------

function OverlayMixin:RefreshTaxi(mapID)
    if not ns.opts.fullTaxiMap or not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes) then return end
    local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
    if not ok or type(list) ~= "table" then return end

    local nodes = self.nodes
    local extraPins = {}
    for _, n in ipairs(list) do
        if n.nodeID and n.position and not ns.IsDeprecatedName(n.name) then
            local x, y = n.position:GetXY()
            nodes[n.nodeID] = { x, y }
            -- Blizzard hides flight masters you can't currently reach
            if n.state == STATE.Unreachable and not n.isMapLayerTransition then
                local icon, unlearned = ns.NodeIcon(n.nodeID)
                extraPins[#extraPins + 1] = { n.nodeID, x, y, icon, 0.8, unlearned }
            end
        end
    end

    if ns.opts.showAllInfo then
        for nodeID in pairs(ns.db.nodes) do
            if not nodes[nodeID] and ns.NodeVisible(nodeID) then
                local x, y = ns.GetNodePos(nodeID, mapID)
                if InBounds(x, y) then
                    nodes[nodeID] = { x, y }
                    local icon, unlearned = ns.NodeIcon(nodeID)
                    extraPins[#extraPins + 1] = { nodeID, x, y, icon, 0.8, unlearned }
                end
            end
        end
    end

    self:BuildEdges()
    self:DrawEdges(function() return STYLE_NETWORK end)

    for _, p in ipairs(extraPins) do
        self:AddPin(p[1], p[2], p[3], p[4], PIN_SIZE_TAXI, p[5], nil, p[6])
    end
end

------------------------------------------------------------------------
-- Creation and public helpers
------------------------------------------------------------------------

function ns.CreateMapOverlay(map, kind)
    local overlay = CreateFromMixins(MapCanvasDataProviderMixin, OverlayMixin)
    overlay.kind = kind
    map:AddDataProvider(overlay)
    if map:IsShown() then overlay:RefreshAllData() end
    return overlay
end

-- Key binding / "/fmap open": show every known route on the world map
function ns.ToggleRouteMap()
    local map = _G.WorldMapFrame
    local overlay = ns.worldOverlay
    if not map or not overlay then return end

    if map:IsShown() and overlay.showAll then
        HideUIPanel(map)
        return
    end

    local cont = ns.GetContinent(C_Map.GetBestMapForUnit("player"))
    if not map:IsShown() then
        if ToggleWorldMap then
            ToggleWorldMap()
        else
            ShowUIPanel(map)
        end
    end
    overlay.showAll = true
    if cont and map:GetMapID() ~= cont then
        map:SetMapID(cont)   -- triggers a refresh
    else
        overlay:RefreshAllData()
    end
end

ns.On("TAXI_NODE_STATUS_CHANGED", function()
    local overlay = ns.worldOverlay
    if overlay and overlay:GetMap():IsShown() then
        C_Timer.After(0, function() overlay:HookBlizzardFlightPins() end)
    end
end)

ns.OnInit(function()
    ns.OnAddOnLoaded("Blizzard_WorldMap", function()
        if _G.WorldMapFrame and not ns.worldOverlay then
            ns.worldOverlay = ns.CreateMapOverlay(_G.WorldMapFrame, "world")
        end
    end)
end)

ns.RegisterRefresher(function(option)
    -- Timer-only options don't affect the maps
    if option == "useTimer" or option == "largerTimer" or option == "xlTimer"
        or option == "lockFlightTimes" or option == "confirmFlights" then
        return
    end
    for _, overlay in ipairs({ ns.worldOverlay, ns.taxiOverlay }) do
        local map = overlay and overlay:GetMap()
        if map and map:IsShown() then overlay:RefreshAllData() end
    end
end)
