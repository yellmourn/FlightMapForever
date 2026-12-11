--[[
    FlightMap: Forever
    Provides and records all information you need about flight paths and
    times, on the world map, on the flight master window and while flying.

    Originally written by dhask of Uther (Byron Ellacott), 2005-2007.
    Continued by Moncai, 2010-2016.
    Rebuilt for World of Warcraft: Forever (interface 16001) by Yellmourn.

    Core: saved data, shared helpers, map maths and slash commands.
]]

local ADDON, ns = ...
local L = ns.L

ns.TITLE = L.ADDON_TITLE
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "1.60.1"

-- Key binding labels (Bindings.xml)
BINDING_HEADER_FLIGHTMAP = L.BINDING_HEADER
BINDING_NAME_FLIGHTMAP   = L.BINDING_NAME

------------------------------------------------------------------------
-- Constants
------------------------------------------------------------------------

local ART = "Interface\\AddOns\\" .. ADDON .. "\\art\\"
-- FlightMap: Forever logo (addon list, options title, minimap button, broker)
ns.ICON_ADDON = "Interface\\AddOns\\" .. ADDON .. "\\Icon"
ns.ICON_ALLIANCE = ART .. "UI-Taxi-Icon-Deepblue"
ns.ICON_HORDE    = ART .. "UI-Taxi-Icon-Red"
ns.ICON_NEUTRAL  = ART .. "UI-Taxi-Icon-Green"
ns.ICON_CURRENT  = ART .. "UI-Taxi-Icon-Yellow"
ns.ICON_UNREACHABLE = ns.ICON_CURRENT   -- learned, but can't be reached right now
ns.UNREACHABLE_TINT = { 1.0, 0.85, 0.15 } -- same yellow, for Blizzard's markers

-- Flight lines use a soft-edged white texture (tinted to the line's colour,
-- with fading sides), the way Blizzard's own route line is drawn, so they
-- come out smooth rather than jagged.  The whole texture is drawn
-- LINE_TEXTURE_HEIGHT pixels tall; the visible line is about 2 pixels.
ns.LINE_TEXTURE = ART .. "FlightLine"
ns.LINE_TEXTURE_HEIGHT = 8

local FACTION = (Enum and Enum.FlightPathFaction) or { Neutral = 0, Horde = 1, Alliance = 2 }
ns.FACTION = FACTION

local STATE = (Enum and Enum.FlightPathState) or { Current = 0, Reachable = 1, Unreachable = 2 }
ns.STATE = STATE

local MAPTYPE = (Enum and Enum.UIMapType) or { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 }
ns.MAPTYPE = MAPTYPE

ns.DEFAULTS = {
    showPaths        = true,
    showPOIs         = true,
    showAllInfo      = true,
    noZoneTip        = false,
    showDestinations = true,
    showMultiHop     = false,
    showTimes        = true,
    showCosts        = false,
    fullTaxiMap      = true,
    confirmFlights   = false,
    useTimer         = true,
    largerTimer      = false,
    xlTimer          = false,
    lockFlightTimes  = false,
    showWowhead      = true,
    colorRoutes      = true,
}

------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffFlightMap:|r " .. tostring(msg))
end

-- Midnight-era clients can hand out "secret" values for some unit data.
-- Treat those as unavailable rather than tripping over them.
local issecretvalue = issecretvalue
function ns.SafeString(value)
    if value == nil then return nil end
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) ~= "string" then return nil end
    return value
end

-- "Town, Zone" -> "Town"
function ns.ShortName(name)
    if not name then return "?" end
    local sep = L.SEP or ", "
    local i = string.find(name, sep, 1, true)
    if i and i > 1 then
        return string.sub(name, 1, i - 1)
    end
    return name
end

-- Seconds -> "m:ss" (or "h:mm:ss"); "-:--" for zero/unknown unless showZero
function ns.FormatTime(secs, showZero)
    if not secs or (secs <= 0 and not showZero) then return "-:--" end
    if secs < 0 then secs = 0 end
    secs = math.floor(secs + 0.5)
    local h = math.floor(secs / 3600)
    local m = math.floor((secs % 3600) / 60)
    local s = secs % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, s)
    end
    return string.format("%d:%02d", m, s)
end

local function CoinText(copper)
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        return C_CurrencyInfo.GetCoinTextureString(copper)
    elseif GetCoinTextureString then
        return GetCoinTextureString(copper)
    end
    local g = math.floor(copper / 10000)
    local s = math.floor(copper / 100) % 100
    local c = copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = string.format("|cffddbb00%dg|r", g) end
    if s > 0 then out[#out + 1] = string.format("|cffcccccc%ds|r", s) end
    if c > 0 or #out == 0 then out[#out + 1] = string.format("|cffcc9010%dc|r", c) end
    return table.concat(out, " ")
end

function ns.FormatMoney(copper)
    if not copper then return "" end
    if copper == 0 then return L.NO_COST end
    return CoinText(copper)
end

function ns.CharKey()
    local name = ns.SafeString(UnitName("player")) or "?"
    local realm = GetRealmName() or "?"
    return name .. "-" .. realm
end

function ns.PlayerFaction()
    local faction = UnitFactionGroup("player")
    if faction == "Horde" then return FACTION.Horde end
    if faction == "Alliance" then return FACTION.Alliance end
    return nil
end

------------------------------------------------------------------------
-- Saved data
--
-- FlightMapForeverDB = {
--   schema    = 1,
--   opts      = { option = value },
--   nodes     = { [nodeID] = { name, faction, map, x, y } },
--   flights   = { [fromID] = { [toID] = { time = secs, cost = copper,
--                                         hops = { nodeID, ... } } } },
--   gossip    = { [npcName] = { [optionText] = secs } },
--   knowledge = { ["Name-Realm"] = { [nodeID] = true } },
--   timer     = { point, relativePoint, x, y },
-- }
--
-- Nodes are keyed by the game's own taxi node ID, which is stable, so
-- flight data is shared between factions and characters.  A flight with
-- "hops" is a multi-hop route; one without is a direct flight.
------------------------------------------------------------------------

local SCHEMA = 1

local function InitDB()
    local db = FlightMapForeverDB
    if type(db) ~= "table" or db.schema ~= SCHEMA then
        db = { schema = SCHEMA }
        FlightMapForeverDB = db
    end
    db.opts      = db.opts or {}
    db.nodes     = db.nodes or {}
    db.flights   = db.flights or {}
    db.gossip    = db.gossip or {}
    db.knowledge = db.knowledge or {}
    db.unreachable = db.unreachable or {}
    for k, v in pairs(ns.DEFAULTS) do
        if db.opts[k] == nil then db.opts[k] = v end
    end
    -- Earlier test builds marked unlearned flight points as learned (they
    -- trusted the world map's "discovered" flag, then the flight master's
    -- hidden "DISTANT" entries).  Start over; one visit to a flight master
    -- per continent fills it back in.
    if (db.knowledgeVersion or 1) < 3 then
        wipe(db.knowledge)
        wipe(db.unreachable)
        for _, node in pairs(db.nodes) do node.seenBy = nil end
        db.knowledgeVersion = 3
    end
    ns.db = db
    ns.opts = db.opts
    ns.PurgeDeprecated(db)
end

function ns.WipeData()
    local db = ns.db
    wipe(db.nodes)
    wipe(db.flights)
    wipe(db.gossip)
    wipe(db.knowledge)
    wipe(db.unreachable)
    ns.ClearCaches()
    ns.RefreshAll()
end

-- Knowledge: which flight masters the current character has discovered
function ns.IsKnown(nodeID)
    local k = ns.db.knowledge[ns.charKey]
    return k and k[nodeID] or false
end

function ns.SetKnown(nodeID, known)
    local key = ns.charKey
    local k = ns.db.knowledge[key]
    if not k then
        k = {}
        ns.db.knowledge[key] = k
    end
    k[nodeID] = known and true or nil
end

-- Learned flight points the last flight master couldn't fly to
function ns.IsUnreachable(nodeID)
    local u = ns.db.unreachable[ns.charKey]
    return u and u[nodeID] or false
end

function ns.SetUnreachable(nodeID, unreachable)
    local key = ns.charKey
    local u = ns.db.unreachable[key]
    if not u then
        if not unreachable then return end
        u = {}
        ns.db.unreachable[key] = u
    end
    u[nodeID] = unreachable and true or nil
end

-- Nodes
function ns.GetNode(nodeID)
    return ns.db.nodes[nodeID]
end

-- Bumped whenever a node is added, moved or changes faction, so data
-- derived from node positions (Wowhead matches) can be rebuilt.
ns.nodeVersion = 0

function ns.UpdateNode(nodeID, name, mapID, x, y, faction, preferPosition)
    if not nodeID then return end
    local node = ns.db.nodes[nodeID]
    local changed = false
    if not node then
        node = {}
        ns.db.nodes[nodeID] = node
        changed = true
    end
    if name and name ~= "" then node.name = name end
    if faction and node.faction ~= faction then
        node.faction = faction
        changed = true
    end
    if mapID and x and y and (preferPosition or not node.map) then
        if node.map ~= mapID or node.x ~= x or node.y ~= y then
            node.map, node.x, node.y = mapID, x, y
            ns.ForgetNodePosition(nodeID)
            changed = true
        end
    end
    if changed then ns.nodeVersion = ns.nodeVersion + 1 end
    return node
end

-- Retired flight points that are still in the game's data, e.g.
-- "zzOLDPowderfuse Port, Riverglades" sitting on top of Ratchet.
local DEPRECATED_PATTERNS = { "^zz", "deprecated", "%[unused%]", "%[ph%]", "^test " }

function ns.IsDeprecatedName(name)
    if type(name) ~= "string" then return false end
    local lower = string.lower(name)
    for _, pattern in ipairs(DEPRECATED_PATTERNS) do
        if string.find(lower, pattern) then return true end
    end
    return false
end

function ns.IsDeprecated(nodeID)
    local node = ns.db.nodes[nodeID]
    return node and ns.IsDeprecatedName(node.name) or false
end

-- Remember which faction's characters have used a flight master.  The
-- flight master window doesn't say which faction a node belongs to, and
-- the data is shared by all characters, so this keeps an Alliance
-- character's flight points off a Horde character's map and vice versa.
function ns.MarkSeenByPlayerFaction(nodeID)
    local node = ns.db.nodes[nodeID]
    local mine = ns.PlayerFaction()
    if not node or not mine then return end
    node.seenBy = node.seenBy or {}
    node.seenBy[mine] = true
end

-- Neutral, or the player's own faction?
function ns.NodeFactionOK(nodeID)
    local mine = ns.PlayerFaction()
    if not mine then return true end
    local node = ns.db.nodes[nodeID]
    if not node then return false end

    -- 1. The game's own faction for the node (from the world map data)
    local f = node.faction
    if f ~= nil then return f == FACTION.Neutral or f == mine end

    -- 2. Which factions' characters have used it
    local seen = node.seenBy
    if seen and next(seen) then
        return seen[mine] and true or false
    end

    -- 3. The matching Wowhead entry
    local seed = ns.GetSeedForNode and ns.GetSeedForNode(nodeID)
    if seed then return seed.faction == FACTION.Neutral or seed.faction == mine end

    return true
end

-- Should this node be shown to the current character at all?  Only
-- neutral flight points and the player's own faction's are shown.
function ns.NodeVisible(nodeID)
    if ns.IsDeprecated(nodeID) then return false end
    if not ns.NodeFactionOK(nodeID) then return false end
    if ns.IsKnown(nodeID) then return true end
    return ns.opts.showAllInfo and true or false
end

-- Drop retired flight points saved by earlier versions
local function PurgeDeprecated(db)
    local removed = {}
    for nodeID, node in pairs(db.nodes) do
        if ns.IsDeprecatedName(node.name) then removed[nodeID] = true end
    end
    if not next(removed) then return end
    for nodeID in pairs(removed) do
        db.nodes[nodeID] = nil
        db.flights[nodeID] = nil
    end
    for _, dests in pairs(db.flights) do
        for nodeID in pairs(removed) do dests[nodeID] = nil end
    end
    for _, known in pairs(db.knowledge) do
        for nodeID in pairs(removed) do known[nodeID] = nil end
    end
end
ns.PurgeDeprecated = PurgeDeprecated

-- Flights
function ns.GetFlight(fromID, toID)
    local f = ns.db.flights[fromID]
    return f and f[toID]
end

function ns.EnsureFlight(fromID, toID)
    local f = ns.db.flights[fromID]
    if not f then
        f = {}
        ns.db.flights[fromID] = f
    end
    local e = f[toID]
    if not e then
        e = {}
        f[toID] = e
    end
    return e
end

local function DirectTime(a, b)
    local e = ns.GetFlight(a, b)
    if e and not e.hops and e.time then return e.time, true end
    local r = ns.GetFlight(b, a)
    if r and not r.hops and r.time then return r.time, false end
    return nil
end

-- Returns seconds, exact.  "exact" is false when the time is borrowed from
-- the return flight or added up from the legs of a multi-hop route.
function ns.GetFlightTime(fromID, toID)
    if not fromID or not toID then return nil end
    local e = ns.GetFlight(fromID, toID)
    if e and e.time then return e.time, true end
    local r = ns.GetFlight(toID, fromID)
    if r and r.time and not (e and e.hops) then return r.time, false end
    if e and e.hops then
        local total, prev = 0, fromID
        for _, hop in ipairs(e.hops) do
            local t = DirectTime(prev, hop)
            if not t then return nil end
            total = total + t
            prev = hop
        end
        return total, false
    end
    return nil
end

function ns.FormatFlightTime(fromID, toID)
    local t, exact = ns.GetFlightTime(fromID, toID)
    if not t then return nil end
    return (exact and "" or L.ESTIMATE_MARK) .. ns.FormatTime(t)
end

------------------------------------------------------------------------
-- Map maths
------------------------------------------------------------------------

local posCache = {}      -- [nodeID][mapID] = { x, y } or false
local zoneCache = {}     -- [nodeID][continentID] = zoneMapID or false
local contCache = {}     -- [mapID] = continentID or false
ns.livePositions = {}    -- [mapID][nodeID] = { x, y }  (this session, from the game)

function ns.ClearCaches()
    ns.nodeVersion = (ns.nodeVersion or 0) + 1
    wipe(posCache)
    wipe(zoneCache)
    wipe(ns.livePositions)
end

function ns.ForgetNodePosition(nodeID)
    posCache[nodeID] = nil
    zoneCache[nodeID] = nil
end

-- Translate a normalised position from one map onto another via world
-- coordinates.  Returns nil if the maps don't share a continent.
function ns.Translate(fromMap, x, y, toMap)
    if fromMap == toMap then return x, y end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, continentID, worldPos = pcall(C_Map.GetWorldPosFromMapPos, fromMap, CreateVector2D(x, y))
    if not ok or not continentID or not worldPos then return nil end
    local ok2, _, mapPos = pcall(C_Map.GetMapPosFromWorldPos, continentID, worldPos, toMap)
    if not ok2 or not mapPos then return nil end
    return mapPos:GetXY()
end

-- Position of a node on the given map (normalised 0-1), or nil
function ns.GetNodePos(nodeID, mapID)
    local live = ns.livePositions[mapID]
    if live and live[nodeID] then
        return live[nodeID][1], live[nodeID][2]
    end
    local byMap = posCache[nodeID]
    if byMap and byMap[mapID] ~= nil then
        local p = byMap[mapID]
        if p then return p[1], p[2] end
        return nil
    end
    local node = ns.db.nodes[nodeID]
    local x, y
    if node and node.map and node.x then
        x, y = ns.Translate(node.map, node.x, node.y, mapID)
    end
    if not byMap then
        byMap = {}
        posCache[nodeID] = byMap
    end
    byMap[mapID] = x and { x, y } or false
    return x, y
end

-- The continent a map belongs to (or the map itself if it is one)
function ns.GetContinent(mapID)
    if not mapID then return nil end
    local cached = contCache[mapID]
    if cached ~= nil then return cached or nil end
    local id, result = mapID, false
    for _ = 1, 10 do
        local info = C_Map.GetMapInfo(id)
        if not info then break end
        if info.mapType == MAPTYPE.Continent then
            result = info.mapID
            break
        end
        if not info.parentMapID or info.parentMapID == 0 then break end
        id = info.parentMapID
    end
    contCache[mapID] = result
    return result or nil
end

-- Which zone (as seen on the continent map) a node sits in
function ns.GetNodeZone(nodeID, continentID)
    if not continentID then return nil end
    local byCont = zoneCache[nodeID]
    if byCont and byCont[continentID] ~= nil then
        return byCont[continentID] or nil
    end
    local zone = false
    local x, y = ns.GetNodePos(nodeID, continentID)
    if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        local info = C_Map.GetMapInfoAtPosition(continentID, x, y)
        if info and info.mapID ~= continentID then zone = info.mapID end
    end
    if not byCont then
        byCont = {}
        zoneCache[nodeID] = byCont
    end
    byCont[continentID] = zone
    return zone or nil
end

-- Read the game's own list of flight masters for a map, remembering
-- names, factions and positions.
function ns.ScanMapNodes(mapID)
    if not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) or not mapID then return {} end
    local ok, nodes = pcall(C_TaxiMap.GetTaxiNodesForMap, mapID)
    if not ok or type(nodes) ~= "table" then return {} end
    local live = ns.livePositions[mapID] or {}
    ns.livePositions[mapID] = live
    for _, info in ipairs(nodes) do
        local id = info.nodeID
        if id and info.position and not ns.IsDeprecatedName(info.name) then
            local x, y = info.position:GetXY()
            live[id] = { x, y }
            ns.UpdateNode(id, info.name, mapID, x, y, info.faction, false)
            -- Not used for "learned": on WoW: Forever the world map reports
            -- nearly every flight point as discovered.  Only the flight
            -- master window decides what a character has learned.
        end
    end
    return nodes
end

-- Fill in every flight master on a continent from its zone maps.  Done
-- once per continent per session; it lets the continent map show flight
-- masters you have not visited with this addon yet.
local scannedContinents = {}
function ns.ScanContinent(continentID)
    if not continentID or scannedContinents[continentID] then return end
    scannedContinents[continentID] = true
    ns.ScanMapNodes(continentID)
    local ok, children = pcall(C_Map.GetMapChildrenInfo, continentID, nil, true)
    if not ok or type(children) ~= "table" then return end
    for _, child in ipairs(children) do
        if child.mapType == MAPTYPE.Zone or child.mapType == MAPTYPE.Micro then
            ns.ScanMapNodes(child.mapID)
        end
    end
end

function ns.ResetContinentScans()
    wipe(scannedContinents)
end

-- All visible nodes that have a position on the given map, as
-- { [nodeID] = { x, y } }.  Positions slightly outside the map are dropped.
function ns.CollectNodes(mapID)
    local out = {}
    for nodeID in pairs(ns.db.nodes) do
        if ns.NodeVisible(nodeID) then
            local x, y = ns.GetNodePos(nodeID, mapID)
            if x and x >= -0.01 and x <= 1.01 and y >= -0.01 and y <= 1.01 then
                out[nodeID] = { x, y }
            end
        end
    end
    return out
end

------------------------------------------------------------------------
-- Tooltip text for a flight master (port of the original
-- lAddFlightsForNode).  If sourceID is given, show the flight time and
-- stop-offs from that node; otherwise list the node's destinations.
------------------------------------------------------------------------

local function FormatExtra(cost, timeText)
    local parts = {}
    if cost and ns.opts.showCosts then parts[#parts + 1] = ns.FormatMoney(cost) end
    if timeText and ns.opts.showTimes then parts[#parts + 1] = timeText end
    return table.concat(parts, "  ")
end

local function NodeCoords(nodeID)
    local node = ns.db.nodes[nodeID]
    if not node or not node.map then return "" end
    -- Prefer coordinates on the zone map, as the original did
    local cont = ns.GetContinent(node.map)
    local zone = cont and ns.GetNodeZone(nodeID, cont)
    local x, y
    if zone then x, y = ns.GetNodePos(nodeID, zone) end
    if not x then
        local info = C_Map.GetMapInfo(node.map)
        if info and info.mapType ~= MAPTYPE.Continent then x, y = node.x, node.y end
    end
    if not x then return "" end
    return string.format("%.1f, %.1f", x * 100, y * 100)
end

function ns.AddNodeToTooltip(tooltip, nodeID, prefix, sourceID, skipHeader)
    local node = ns.db.nodes[nodeID]
    if not node then return 0 end
    prefix = prefix or ""

    local nr, ng, nb = NORMAL_FONT_COLOR:GetRGB()
    if skipHeader then
        -- The caller's tooltip already names the flight master
    elseif ns.IsKnown(nodeID) then
        tooltip:AddDoubleLine(prefix .. (node.name or "?"), NodeCoords(nodeID), nr, ng, nb, nr, ng, nb)
    else
        tooltip:AddDoubleLine(prefix .. (node.name or "?"), NodeCoords(nodeID),
            nr * 0.7, ng * 0.7, nb * 0.7, nr * 0.7, ng * 0.7, nb * 0.7)
    end

    prefix = prefix .. "  "
    if ns.IsKnown(nodeID) and ns.IsUnreachable(nodeID) then
        tooltip:AddLine(prefix .. L.UNREACHABLE, 1.0, 0.85, 0.15, true)
    end
    local seed = ns.GetSeedForNode and ns.GetSeedForNode(nodeID)
    if seed then
        tooltip:AddLine(prefix .. seed.npc, 0.8, 0.8, 0.8)
    end
    if sourceID then
        local t = ns.FormatFlightTime(sourceID, nodeID)
        if t then tooltip:AddLine(prefix .. L.FLIGHT_TIME .. t, 1, 1, 1) end
        local e = ns.GetFlight(sourceID, nodeID)
        if e and e.hops then
            for i = 1, #e.hops - 1 do
                local hop = ns.db.nodes[e.hops[i]]
                if hop then tooltip:AddLine(prefix .. L.VIA .. (hop.name or "?"), 0.7, 0.7, 0.7) end
            end
        end
    elseif ns.opts.showDestinations then
        local list = {}
        for destID, e in pairs(ns.db.flights[nodeID] or {}) do
            local dest = ns.db.nodes[destID]
            if dest and (not e.hops or ns.opts.showMultiHop) then
                local known = ns.IsKnown(destID)
                if ns.NodeVisible(destID) then
                    list[#list + 1] = {
                        name = ns.ShortName(dest.name),
                        extra = FormatExtra(e.cost, ns.FormatFlightTime(nodeID, destID)),
                        known = known,
                    }
                end
            end
        end
        table.sort(list, function(a, b) return a.name < b.name end)
        for _, d in ipairs(list) do
            if d.known then
                tooltip:AddDoubleLine(prefix .. d.name, d.extra, 1, 1, 1, 1, 1, 1)
            else
                tooltip:AddDoubleLine(prefix .. d.name, d.extra, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
            end
        end
    end
    return 1
end

------------------------------------------------------------------------
-- Flight line colours
--
-- Light, bright colours that stand out on the parchment-coloured maps.
-- Lines that meet at the same flight
-- master always get different colours, and a line keeps its colour
-- between visits (the choice only depends on the two node IDs).
------------------------------------------------------------------------

ns.LINE_PALETTE = {
    { 0.45, 0.89, 1.00 },   -- sky blue
    { 1.00, 0.48, 0.89 },   -- magenta
    { 0.51, 1.00, 0.48 },   -- lime
    { 1.00, 0.59, 0.33 },   -- orange
    { 0.70, 0.59, 1.00 },   -- violet
    { 1.00, 1.00, 1.00 },   -- white
    { 0.33, 0.96, 0.81 },   -- teal
    { 1.00, 0.44, 0.44 },   -- red
}
ns.LINE_SINGLE  = { 0.45, 0.89, 1.00 }   -- when "Multi-coloured flight lines" is off
ns.LINE_UNKNOWN = { 0.80, 0.80, 0.80 }   -- flights involving an undiscovered master

local function EdgeKey(a, b)
    if type(a) == type(b) and a > b then a, b = b, a end
    return tostring(a) .. ":" .. tostring(b), a, b
end
ns.EdgeKey = EdgeKey

-- Every direct flight between two nodes of the given set, once each:
-- { { a = id, b = id, key = "a:b", known = bool }, ... }
function ns.CollectEdges(nodeSet)
    local edges, seen = {}, {}
    for fromID, dests in pairs(ns.db.flights) do
        if nodeSet[fromID] then
            for toID, e in pairs(dests) do
                if nodeSet[toID] and not e.hops and fromID ~= toID then
                    local key, a, b = EdgeKey(fromID, toID)
                    if not seen[key] then
                        seen[key] = true
                        edges[#edges + 1] = {
                            a = a, b = b, key = key,
                            known = ns.IsKnown(a) and ns.IsKnown(b),
                        }
                    end
                end
            end
        end
    end
    table.sort(edges, function(x, y) return x.key < y.key end)
    return edges
end

local function KeyHash(key)
    local h = 0
    for i = 1, #key do h = (h * 31 + string.byte(key, i)) % 1000003 end
    return h
end

-- Fills in edge.color for every edge; returns { [key] = color }
function ns.ColorEdges(edges)
    local palette = ns.LINE_PALETTE
    local n = #palette
    local usedAt = {}
    local byKey = {}
    for _, e in ipairs(edges) do
        if not e.known then
            e.color = ns.LINE_UNKNOWN
        elseif not ns.opts.colorRoutes then
            e.color = ns.LINE_SINGLE
        else
            local ua = usedAt[e.a] or {}
            local ub = usedAt[e.b] or {}
            usedAt[e.a], usedAt[e.b] = ua, ub
            local start = KeyHash(e.key) % n
            local pick
            for i = 0, n - 1 do
                local idx = (start + i) % n + 1
                if not ua[idx] and not ub[idx] then
                    pick = idx
                    break
                end
            end
            pick = pick or (start + 1)
            ua[pick], ub[pick] = true, true
            e.color = palette[pick]
        end
        byKey[e.key] = e.color
    end
    return byKey
end

------------------------------------------------------------------------
-- Refreshing everything after an option or data change
------------------------------------------------------------------------

ns.refreshers = {}

function ns.RegisterRefresher(fn)
    ns.refreshers[#ns.refreshers + 1] = fn
end

function ns.RefreshAll(changedOption)
    for _, fn in ipairs(ns.refreshers) do
        local ok, err = pcall(fn, changedOption)
        if not ok then geterrorhandler()(err) end
    end
end

function ns.SetOption(key, value)
    ns.opts[key] = value
    ns.RefreshAll(key)
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------

local events = CreateFrame("Frame")
ns.eventFrame = events
local handlers = {}

function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        events:RegisterEvent(event)
    end
    table.insert(handlers[event], fn)
end

events:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, event, ...)
        if not ok then geterrorhandler()(err) end
    end
end)

-- Code that has to wait for a Blizzard load-on-demand addon
local waiting = {}
function ns.OnAddOnLoaded(name, fn)
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name)
    if loaded then
        fn()
    else
        waiting[name] = waiting[name] or {}
        table.insert(waiting[name], fn)
    end
end

ns.initCallbacks = {}
function ns.OnInit(fn)
    table.insert(ns.initCallbacks, fn)
end

ns.On("ADDON_LOADED", function(_, name)
    if name == ADDON then
        InitDB()
        ns.charKey = ns.CharKey()
        for _, fn in ipairs(ns.initCallbacks) do
            local ok, err = pcall(fn)
            if not ok then geterrorhandler()(err) end
        end
    end
    local list = waiting[name]
    if list then
        waiting[name] = nil
        for _, fn in ipairs(list) do
            local ok, err = pcall(fn)
            if not ok then geterrorhandler()(err) end
        end
    end
end)

ns.On("PLAYER_LOGIN", function()
    -- The realm name is reliable by now
    ns.charKey = ns.CharKey()
end)

------------------------------------------------------------------------
-- Slash commands: /fmap, /flightmap
------------------------------------------------------------------------

local function ShowHelp()
    ns.Print(ns.TITLE .. " " .. ns.VERSION)
    local cmds = {
        { "open", L.CMD_OPEN },
        { "reset", L.CMD_RESET },
        { "lock", L.CMD_LOCK },
        { "options", L.CMD_OPTIONS },
        { "status", L.CMD_STATUS },
        { "hardreset", L.CMD_HARDRESET },
        { "help", L.CMD_HELP },
    }
    for _, c in ipairs(cmds) do
        DEFAULT_CHAT_FRAME:AddMessage("  |cffcc9010/fmap " .. c[1] .. "|r  " .. c[2])
    end
end

SLASH_FLIGHTMAP1 = "/fmap"
SLASH_FLIGHTMAP2 = "/flightmap"
SlashCmdList.FLIGHTMAP = function(msg)
    local cmd, rest = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "reset" then
        if ns.ResetTimerPosition then ns.ResetTimerPosition() end
        ns.Print(L.TIMER_RESET)
    elseif cmd == "open" or cmd == "map" then
        if ns.ToggleRouteMap then ns.ToggleRouteMap() end
    elseif cmd == "lock" then
        ns.SetOption("lockFlightTimes", not ns.opts.lockFlightTimes)
        ns.Print(ns.opts.lockFlightTimes and L.TIMES_LOCKED or L.TIMES_UNLOCKED)
    elseif cmd == "status" then
        local learned = 0
        for _ in pairs(ns.db.knowledge[ns.charKey] or {}) do learned = learned + 1 end
        local total = 0
        for _ in pairs(ns.db.nodes) do total = total + 1 end
        ns.Print(string.format(L.STATUS_LEARNED, ns.charKey, learned, total))
        local c = ns.lastTaxiCounts
        if c then
            ns.Print(string.format(L.STATUS_TAXI, c.CURRENT, c.REACHABLE, c.DISTANT + c.OTHER))
        else
            ns.Print(L.STATUS_NO_TAXI)
        end
    elseif cmd == "hardreset" then
        if rest == "confirm" then
            ns.WipeData()
            ns.Print(L.HARDRESET_OK)
        else
            ns.Print(L.HARDRESET_ASK)
        end
    elseif cmd == "help" or cmd == "?" then
        ShowHelp()
    elseif cmd == "options" or cmd == "config" or cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() end
    else
        ShowHelp()
    end
end

-- Key binding: show every known flight route on the world map
function FlightMapForever_ToggleRouteMap()
    if ns.ToggleRouteMap then ns.ToggleRouteMap() end
end

-- Addon compartment (the addon button on the minimap)
function FlightMapForever_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then
        if ns.ToggleRouteMap then ns.ToggleRouteMap() end
    elseif ns.OpenOptions then
        ns.OpenOptions()
    end
end
