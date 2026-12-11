--[[
    FlightMap: Forever - Wowhead flight master reference data

    Matches the entries in Data/WowheadFlightMasters.lua to the game's own
    flight master nodes by position and faction.  Matching works in every
    client language because it never compares names.

    * A matched node gets its flight master's name in FlightMap tooltips.
    * An entry with no matching node yet can be drawn as a grey icon, so
      the map shows flight masters before the game has reported them.
]]

local _, ns = ...
local L = ns.L
local FACTION = ns.FACTION

local MATCH_DISTANCE = 0.008   -- on the continent map (roughly 80-100 yards)

local seeds          -- processed entries
local seedContinent = {}   -- [seed] = continentID or false
local seedPosCache = {}    -- [seed][mapID] = { x, y } or false
local nodeMatch = {}       -- [nodeID] = seed or false
local seedMatched          -- [seed] = nodeID, rebuilt when nodes change
local matchedVersion = -1

local FACTION_CODE = { A = FACTION.Alliance, H = FACTION.Horde, N = FACTION.Neutral }

function ns.GetSeeds()
    if seeds then return seeds end
    seeds = {}
    for _, row in ipairs(ns.WOWHEAD_FLIGHT_MASTERS or {}) do
        local faction, npc, location, mapID, x, y = row[1], row[2], row[3], row[4], row[5], row[6]
        if C_Map.GetMapInfo(mapID) then
            seeds[#seeds + 1] = {
                faction = FACTION_CODE[faction] or FACTION.Neutral,
                npc = npc,
                name = location,
                map = mapID,
                x = x / 100,
                y = y / 100,
            }
        end
    end
    return seeds
end

local function SeedContinent(seed)
    local c = seedContinent[seed]
    if c == nil then
        c = ns.GetContinent(seed.map) or false
        seedContinent[seed] = c
    end
    return c or nil
end

function ns.GetSeedPos(seed, mapID)
    local byMap = seedPosCache[seed]
    if not byMap then
        byMap = {}
        seedPosCache[seed] = byMap
    end
    local p = byMap[mapID]
    if p == nil then
        local x, y = ns.Translate(seed.map, seed.x, seed.y, mapID)
        p = x and { x, y } or false
        byMap[mapID] = p
    end
    if p then return p[1], p[2] end
    return nil
end

-- Can a node of nodeFaction be the flight master in seed?
local function FactionFits(seed, nodeFaction)
    if not nodeFaction then return true end
    if seed.faction == FACTION.Neutral or nodeFaction == FACTION.Neutral then
        return seed.faction == nodeFaction or seed.faction == FACTION.Neutral
    end
    return seed.faction == nodeFaction
end

-- Visible to the current character (own faction or neutral)
function ns.SeedVisible(seed)
    if seed.faction == FACTION.Neutral then return true end
    local mine = ns.PlayerFaction()
    return not mine or seed.faction == mine
end

local function FindSeedForNode(nodeID)
    local node = ns.GetNode(nodeID)
    if not node then return nil end
    local best, bestDist
    local mine = ns.PlayerFaction()
    for _, seed in ipairs(ns.GetSeeds()) do
        local cont = SeedContinent(seed)
        if cont and FactionFits(seed, node.faction) then
            local nx, ny = ns.GetNodePos(nodeID, cont)
            local sx, sy = ns.GetSeedPos(seed, cont)
            if nx and sx then
                local dx, dy = nx - sx, ny - sy
                local d = math.sqrt(dx * dx + dy * dy)
                -- With an unknown node faction, prefer the player's own side
                if not node.faction and seed.faction ~= FACTION.Neutral and seed.faction ~= mine then
                    d = d + MATCH_DISTANCE * 0.5
                end
                if d <= MATCH_DISTANCE and (not bestDist or d < bestDist) then
                    best, bestDist = seed, d
                end
            end
        end
    end
    return best
end

local nodeMatchVersion = -1

function ns.GetSeedForNode(nodeID)
    if not ns.opts.showWowhead or ns.IsDeprecated(nodeID) then return nil end
    if nodeMatchVersion ~= ns.nodeVersion then
        wipe(nodeMatch)
        nodeMatchVersion = ns.nodeVersion
    end
    local m = nodeMatch[nodeID]
    if m == nil then
        m = FindSeedForNode(nodeID) or false
        nodeMatch[nodeID] = m
    end
    return m or nil
end

-- Forget matches after node data changes
function ns.ResetSeedMatches()
    wipe(nodeMatch)
    seedMatched = nil
end

-- Wowhead entries that no node in FlightMap's data matches yet
function ns.GetUnmatchedSeeds()
    if not ns.opts.showWowhead then return {} end
    if not seedMatched or matchedVersion ~= ns.nodeVersion then
        seedMatched = {}
        matchedVersion = ns.nodeVersion
        for nodeID in pairs(ns.db.nodes) do
            local seed = ns.GetSeedForNode(nodeID)
            if seed then seedMatched[seed] = nodeID end
        end
    end
    local out = {}
    for _, seed in ipairs(ns.GetSeeds()) do
        if not seedMatched[seed] then out[#out + 1] = seed end
    end
    return out
end

-- Which zone (as seen on its continent map) a Wowhead entry is in
function ns.GetSeedZone(seed)
    if seed.zone == nil then
        local cont = SeedContinent(seed)
        local zone = false
        local x, y
        if cont then x, y = ns.GetSeedPos(seed, cont) end
        if x then
            local info = C_Map.GetMapInfoAtPosition(cont, x, y)
            if info and info.mapID ~= cont then zone = info.mapID end
        end
        seed.zone = zone
    end
    return seed.zone or nil
end

function ns.AddSeedToTooltip(tooltip, seed)
    local r, g, b = NORMAL_FONT_COLOR:GetRGB()
    tooltip:AddDoubleLine(seed.name, string.format("%.1f, %.1f", seed.x * 100, seed.y * 100),
        r * 0.7, g * 0.7, b * 0.7, r * 0.7, g * 0.7, b * 0.7)
    tooltip:AddLine("  " .. seed.npc, 0.8, 0.8, 0.8)
    tooltip:AddLine(L.NOT_VISITED, 0.6, 0.6, 0.6, true)
    tooltip:AddLine(L.SOURCE_WOWHEAD, 0.5, 0.5, 0.5)
end
