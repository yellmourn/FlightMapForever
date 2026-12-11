--[[
    FlightMap: Forever - flight recorder and in-flight timer bar

    The recorder is armed when a flight is taken (Taxi.lua).  It waits for
    the player to get airborne, shows the timer bar, and when the player
    lands it saves how long the flight took so every character benefits.

    Alternate casting bar authors: as in the original FlightMap, these two
    global functions can be replaced to show the flight in your own bar.

    FlightMapTimes_BeginFlight(duration, destination)
        Called when the player becomes airborne.  duration is in seconds,
        or nil if it isn't known yet.  destination is the short name of
        where the flight ends.

    FlightMapTimes_EndFlight()
        Called when the player is no longer on a flight path.
]]

local _, ns = ...
local L = ns.L

local FADE_IN_RATE   = 4.0   -- alpha per second
local FADE_OUT_RATE  = 1.5
local FLASH_RATE     = 1.5
local BASE_WIDTH     = 195
local MIN_RECORDABLE = 3     -- seconds; anything shorter is a glitch

------------------------------------------------------------------------
-- Timer bar
------------------------------------------------------------------------

local bar = CreateFrame("StatusBar", "FlightMapForeverTimerBar", UIParent)
bar:Hide()
bar:SetSize(BASE_WIDTH, 13)
bar:SetPoint("CENTER")
bar:SetFrameStrata("MEDIUM")
bar:SetToplevel(true)
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
bar:SetStatusBarColor(1.0, 0.7, 0.0)

local bg = bar:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.5)

local text = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
text:SetPoint("TOP", 0, 5)
text:SetSize(BASE_WIDTH - 10, 16)
text:SetWordWrap(false)

local border = bar:CreateTexture(nil, "ARTWORK")
border:SetTexture("Interface\\CastingBar\\UI-CastingBar-Border")
border:SetSize(256, 64)
border:SetPoint("TOP", 0, 28)

local spark = bar:CreateTexture(nil, "OVERLAY")
spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
spark:SetBlendMode("ADD")
spark:SetSize(32, 32)
spark:SetPoint("CENTER")

local flash = bar:CreateTexture(nil, "OVERLAY")
flash:SetTexture("Interface\\CastingBar\\UI-CastingBar-Flash")
flash:SetBlendMode("ADD")
flash:SetSize(256, 64)
flash:SetPoint("TOP", 0, 28)
flash:SetAlpha(0)

ns.timerBar = bar

-- UTF-8 aware shortening so long destination names keep the time visible
local function Utf8Chars(s)
    local chars = {}
    for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
    return chars
end

local function FitLabel(destination, timing)
    local maxWidth = text:GetWidth()
    text:SetText(destination .. ": " .. timing)
    if (text:GetUnboundedStringWidth() or 0) <= maxWidth then return destination end
    local chars = Utf8Chars(destination)
    while #chars > 1 do
        chars[#chars] = nil
        local short = table.concat(chars) .. "..."
        text:SetText(short .. ": " .. timing)
        if (text:GetUnboundedStringWidth() or 0) <= maxWidth then return short end
    end
    return destination
end

local function ApplySize()
    local opts = ns.opts
    local width = BASE_WIDTH
    if opts and opts.xlTimer then
        width = 300
    elseif opts and opts.largerTimer then
        width = 250
    end
    bar:SetWidth(width)
    text:SetWidth(width - 10)
    local tex = 256 * (width / BASE_WIDTH)
    border:SetWidth(tex)
    flash:SetWidth(tex)
    bar.fittedName = nil
end

local function SavePosition()
    local point, _, relPoint, x, y = bar:GetPoint(1)
    if point and ns.db then
        ns.db.timer = { point, relPoint, x, y }
    end
end

local function RestorePosition()
    local p = ns.db and ns.db.timer
    bar:ClearAllPoints()
    if type(p) == "table" and p[1] then
        bar:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        bar:SetPoint("CENTER")
    end
end

function ns.ResetTimerPosition()
    if ns.db then ns.db.timer = nil end
    RestorePosition()
end

bar:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then self:StartMoving() end
end)
bar:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePosition()
end)
bar:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(ns.TITLE, 1, 1, 1)
    GameTooltip:AddLine(L.TIMER_HELP, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, true)
    GameTooltip:Show()
end)
bar:SetScript("OnLeave", function(self)
    if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end)

local function SetUnknownStyle()
    bar.endTime = nil
    bar.fittedName = nil
    bar:SetMinMaxValues(0, 100)
    bar:SetValue(100)
    bar:SetStatusBarColor(0.0, 0.0, 1.0)
    spark:Hide()
end

bar:SetScript("OnUpdate", function(self, elapsed)
    if not UnitOnTaxi("player") then
        -- Landed: flash the bar, then fade it away
        local f = flash:GetAlpha()
        if f < 1 then
            flash:SetAlpha(math.min(1, f + FLASH_RATE * elapsed))
        else
            local a = self:GetAlpha() - FADE_OUT_RATE * elapsed
            if a > 0 then
                self:SetAlpha(a)
            else
                self:Hide()
                self:SetAlpha(1)
                flash:SetAlpha(0)
            end
        end
        return
    end

    local now = GetTime()
    -- The known time was too short: switch to counting up
    if self.endTime and self.endTime < now then
        SetUnknownStyle()
    end

    local timing
    if self.endTime then
        local remains = self.endTime - now
        timing = ns.FormatTime(remains, true)
        local span = self.endTime - self.startTime
        local pos = span > 0 and ((now - self.startTime) / span) * self:GetWidth() or 0
        spark:SetPoint("CENTER", self, "LEFT", pos, 2)
        self:SetValue(now)
    else
        timing = string.format(L.TIMING, ns.FormatTime(now - self.startTime, true))
    end

    if not self.fittedName then
        -- Fit against a wide time string so the label doesn't jump about
        local sample = self.endTime and "00:00" or string.format(L.TIMING, "00:00")
        self.fittedName = FitLabel(self.destination or "", sample)
    end
    text:SetText(self.fittedName .. ": " .. timing)

    local a = self:GetAlpha()
    if a < 1 then self:SetAlpha(math.min(1, a + FADE_IN_RATE * elapsed)) end
end)

-- Hookable: show the flight bar
function FlightMapTimes_BeginFlight(duration, destination)
    if not ns.opts or not ns.opts.useTimer then return end
    bar.destination = destination or "?"
    bar.fittedName = nil
    bar.startTime = GetTime()
    if duration and duration > 0 then
        bar.endTime = bar.startTime + duration
        bar:SetMinMaxValues(bar.startTime, bar.endTime)
        bar:SetValue(bar.startTime)
        bar:SetStatusBarColor(1.0, 0.7, 0.0)
        spark:Show()
    else
        SetUnknownStyle()
    end
    flash:SetAlpha(0)
    bar:SetAlpha(0)
    bar:Show()
end

-- Hookable: the flight is over (the built-in bar watches UnitOnTaxi itself)
function FlightMapTimes_EndFlight()
end

------------------------------------------------------------------------
-- Recorder
------------------------------------------------------------------------

local recorder = CreateFrame("Frame")
recorder:Hide()
local flight   -- the armed or running flight

function ns.ArmRecorder(info)
    -- Never interrupt a flight that's already under way
    if flight and flight.started then return end
    -- A real flight master flight outranks a "maybe" gossip flight,
    -- unless it has already timed out without taking off
    if flight and info.weak and not flight.weak then
        local expired = flight.timeout and (GetTime() - flight.armedAt > flight.timeout)
        if not expired then return end
    end
    flight = info
    flight.armedAt = GetTime()
    recorder:Show()
end

function ns.CancelRecording()
    if flight then flight.noSave = true end
end

local function SaveFlightTime(f, length)
    if ns.opts.lockFlightTimes or f.noSave then return end
    if length < MIN_RECORDABLE then return end
    local inInstance, instanceType = IsInInstance()
    if inInstance then
        ns.Print(string.format(L.NOT_RECORDED, ns.FormatTime(length, true), instanceType or "?"))
        return
    end
    length = math.floor(length + 0.5)
    if f.kind == "gossip" then
        if f.npc and f.option then
            ns.db.gossip[f.npc] = ns.db.gossip[f.npc] or {}
            ns.db.gossip[f.npc][f.option] = length
        end
    elseif f.fromID and f.toID then
        local e = ns.EnsureFlight(f.fromID, f.toID)
        e.time = length
    end
end

recorder:SetScript("OnUpdate", function(self)
    local f = flight
    if not f then
        self:Hide()
        return
    end
    local now = GetTime()
    if not f.started then
        if UnitOnTaxi("player") then
            f.started = true
            f.startTime = now
            local begin = _G.FlightMapTimes_BeginFlight
            if begin then
                local ok, err = pcall(begin, f.duration, f.destName)
                if not ok then geterrorhandler()(err) end
            end
        elseif f.timeout and now - f.armedAt > f.timeout then
            -- Never took off (cancelled, not enough money, not a flight...)
            flight = nil
            self:Hide()
        end
    elseif not UnitOnTaxi("player") then
        flight = nil
        self:Hide()
        SaveFlightTime(f, now - f.startTime)
        local finish = _G.FlightMapTimes_EndFlight
        if finish then
            local ok, err = pcall(finish)
            if not ok then geterrorhandler()(err) end
        end
    end
end)

------------------------------------------------------------------------
-- Setup
------------------------------------------------------------------------

ns.OnInit(function()
    ApplySize()
    RestorePosition()
end)

ns.RegisterRefresher(function(option)
    if option == "largerTimer" or option == "xlTimer" or option == nil then
        ApplySize()
    end
    if option == "useTimer" and not ns.opts.useTimer then
        bar:Hide()
    end
end)
