--[[
    FlightMap: Forever - options window

    Its own movable window (like the other Smart Addons), opened with
    /fmap, the minimap button, the DataBroker launcher or the addon
    compartment.  Title with the FlightMap icon beside it, two columns of
    options, and a footer with the credit and the addon version.
]]

local _, ns = ...
local L = ns.L

local WIDTH, HEIGHT = 600, 470
local COLUMN_WIDTH = 270
local ROW_HEIGHT = 24
local INDENT = 22

-- { option key, parent key (child options grey out when it's off) }
-- "minimap" and "broker" are the minimap button and the broker launcher,
-- which live outside ns.opts
local COLUMNS = {
    {
        { L.SECTION_WORLDMAP, {
            { "showPaths" },
            { "colorRoutes" },
            { "showPOIs" },
            { "showAllInfo" },
            { "noZoneTip" },
            { "showWowhead" },
        } },
        { L.SECTION_TOOLTIPS, {
            { "showDestinations" },
            { "showMultiHop", "showDestinations" },
            { "showTimes", "showDestinations" },
            { "showCosts", "showDestinations" },
        } },
    },
    {
        { L.SECTION_TAXI, {
            { "fullTaxiMap" },
            { "confirmFlights" },
        } },
        { L.SECTION_TIMER, {
            { "useTimer" },
            { "largerTimer" },
            { "xlTimer", "largerTimer" },
            { "lockFlightTimes" },
        } },
        { L.SECTION_BROKER, {
            { "minimap" },
            { "broker" },
        } },
    },
}

local frame
local checks = {}

local function GetValue(key)
    if key == "minimap" then return ns.IsMinimapButtonShown() end
    if key == "broker" then return ns.IsBrokerShown() end
    return ns.opts[key] and true or false
end

local function SetValue(key, value)
    if key == "minimap" then
        ns.SetMinimapButtonShown(value)
    elseif key == "broker" then
        ns.SetBrokerShown(value)
    else
        ns.SetOption(key, value)
    end
end

local function RefreshValues()
    for key, cb in pairs(checks) do
        cb:SetChecked(GetValue(key))
        local enabled = not cb.parentKey or GetValue(cb.parentKey)
        if enabled then
            cb:Enable()
            cb.Label:SetTextColor(1, 1, 1)
        else
            cb:Disable()
            cb.Label:SetTextColor(0.5, 0.5, 0.5)
        end
    end
end

local function Check_OnEnter(cb)
    local desc = L["OPT_" .. cb.key .. "_DESC"]
    if not desc or desc == "OPT_" .. cb.key .. "_DESC" then return end
    GameTooltip:SetOwner(cb, "ANCHOR_RIGHT")
    GameTooltip:SetText(cb.Label:GetText(), 1, 1, 1)
    GameTooltip:AddLine(desc, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, true)
    GameTooltip:Show()
end

local function Check_OnLeave(cb)
    if GameTooltip:GetOwner() == cb then GameTooltip:Hide() end
end

local function CreateCheck(parent, key, parentKey, x, y, indent)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    -- Our own label, so wrapping and greying work the same on every client
    for _, existing in ipairs({ cb.Text, cb.text }) do
        if type(existing) == "table" and existing.Hide then existing:Hide() end
    end
    local label = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", cb, "TOPRIGHT", 2, -5)
    -- Width within this column (indent = how far the box sits in from the
    -- column's left edge), so labels fit in either column
    label:SetWidth(COLUMN_WIDTH - (indent or 0) - 30)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    label:SetText(L["OPT_" .. key])
    cb.Label = label
    cb.key, cb.parentKey = key, parentKey
    -- Let the label be clicked and hovered too
    cb:SetHitRectInsets(0, -(label:GetWidth() + 4), 0, 0)
    cb:SetScript("OnClick", function(self)
        SetValue(key, self:GetChecked() and true or false)
        RefreshValues()
    end)
    cb:SetScript("OnEnter", Check_OnEnter)
    cb:SetScript("OnLeave", Check_OnLeave)
    checks[key] = cb
    local height = math.max(ROW_HEIGHT, (label:GetStringHeight() or 12) + 10)
    return height
end

local function CreateWindow()
    frame = CreateFrame("Frame", "FlightMapForeverOptions", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.8)
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
    end

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -5, -5)

    -- Title with the FlightMap icon beside it
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.OPTIONS_TITLE)

    local titleIcon = frame:CreateTexture(nil, "ARTWORK")
    titleIcon:SetSize(20, 20)
    titleIcon:SetPoint("LEFT", title, "RIGHT", 6, 0)
    titleIcon:SetTexture(ns.ICON_ADDON)

    -- Two columns of sections
    local lowest = 0
    for col, sections in ipairs(COLUMNS) do
        local x = 16 + (col - 1) * (COLUMN_WIDTH + 30)
        local y = -50
        for _, section in ipairs(sections) do
            local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            header:SetPoint("TOPLEFT", x, y)
            header:SetText(section[1])
            local rule = frame:CreateTexture(nil, "ARTWORK")
            rule:SetColorTexture(1, 0.82, 0, 0.25)
            rule:SetHeight(1)
            rule:SetPoint("TOPLEFT", x, y - 16)
            rule:SetWidth(COLUMN_WIDTH)
            y = y - 22
            for _, entry in ipairs(section[2]) do
                local key, parentKey = entry[1], entry[2]
                local indent = parentKey and INDENT or 0
                y = y - CreateCheck(frame, key, parentKey, x + indent, y, indent)
            end
            y = y - 10
        end
        lowest = math.min(lowest, y)
    end
    -- Fit the window to the longer column plus the footer
    frame:SetHeight(math.max(-lowest + 50, 300))

    -- Footer: credit, then the version line used by the other Smart Addons
    local version = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    version:SetPoint("BOTTOMLEFT", 16, 12)
    version:SetText(string.format(L.FOOTER, ns.VERSION, "WoW: Forever"))

    local credit = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("BOTTOMLEFT", version, "TOPLEFT", 0, 4)
    credit:SetText(L.BASED_ON)

    frame:SetScript("OnShow", RefreshValues)
end

function ns.OpenOptions()
    if not frame then CreateWindow() end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

-- Keep the window in step when options change elsewhere (/fmap lock etc.)
ns.RegisterRefresher(function()
    if frame and frame:IsShown() then RefreshValues() end
end)
