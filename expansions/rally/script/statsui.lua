#version 2
#include "script/mp/lib/mp.lua"

local PANEL_MIN_W = 350
local PANEL_MAX_W = 600
local PANEL_PAD_X = 10
local PANEL_PAD_Y = 10
local PANEL_MARGIN = 20
local ICON_SIZE = 28
local PANEL_SLIDE_DELAY = GetFloatParam("statsDelay",6.0)
local PANEL_SLIDE_DURATION = 0.6
local ROW_H = 31
local ROW_GAP = 3
local ROW_PAD = 10
local HEADER_PAD = 6
local COLUMN_GAP = 16
local HEADER_COLOR = {0.54, 0.45, 0.20, 1}
local ROW_COLOR = {0.15, 0.15, 0.15, 1}
local LAP_COLOR = {0.67, 0.67, 0.67, 1}

local function drawRow(width, color)
    UiPush()
        UiAlign("left top")
        UiColor(color)
        UiRoundedRect(width, ROW_H, 4)
    UiPop()
end

local function drawRowText(text, x, width, font, size, color, align)
    UiPush()
        local rightAligned = align == "right middle"
        UiTranslate(rightAligned and x - width or x, 0)
        UiAlign("left top")
        UiClipRect(width, ROW_H)
        UiTranslate(rightAligned and width or 0, ROW_H * 0.5)
        UiAlign(align or "left middle")
        UiFont(font, size)
        UiColor(color)
        UiText(text)
    UiPop()
end

local function drawHeading(text, contentW)
    drawRow(contentW, HEADER_COLOR)
    drawRowText(text, HEADER_PAD, contentW - HEADER_PAD * 2, FONT_BOLD, FONT_SIZE_22, COLOR_WHITE)
    UiTranslate(0, ROW_H + ROW_GAP)
end

local function drawMedal(icon, count, color, contentW)
    local width = (contentW - ROW_GAP * 2) / 3
    drawRow(width, ROW_COLOR)
    UiPush()
        UiTranslate(ROW_PAD, (ROW_H - ICON_SIZE) * 0.5)
        UiAlign("left top")
        UiColor(COLOR_WHITE)
        local iconWidth, iconHeight = UiGetImageSize(icon)
        if iconWidth > 0 and iconHeight > 0 then
            UiScale(ICON_SIZE / iconWidth, ICON_SIZE / iconHeight)
            UiImage(icon)
        end
    UiPop()
    drawRowText(tostring(count), width - ROW_PAD, width - ICON_SIZE - ROW_PAD * 3,
        FONT_BOLD, FONT_SIZE_20, color, "right middle")
end

local function formatLapTime(time)
    local minutes = math.floor(time / 60)
    local seconds = time - minutes * 60
    return string.format("%d:%05.2f", minutes, seconds)
end

local function getRecordDisplayName(name)
    if name == nil or name == "" then
        return "loc@MRALLY_UNKNOWN_TRACK"
    end

    if string.sub(name, 1, 4) == "loc@" then
        local translated = GetTranslatedStringByKey(name)
        if translated ~= nil and translated ~= "" then
            return translated
        end
    end

    return name
end

local function getLapRecords()
    local records = {}
    local personalLabel = getRecordDisplayName("loc@MRALLY_PERSONAL")
    local teamLabel = getRecordDisplayName("loc@MRALLY_TEAM")
    local trackIds = ListKeys("savegame.mod.laptimes")
    for i = 1, #trackIds do
        local key = "savegame.mod.laptimes." .. trackIds[i]
        local personal = GetFloat(key .. ".personal")
        local team = GetFloat(key .. ".team")
        if personal > 0 or team > 0 then
            records[#records + 1] = {
                name = getRecordDisplayName(GetString(key .. ".name")),
                personalText = personalLabel .. "  " .. (personal > 0 and formatLapTime(personal) or "--"),
                teamText = teamLabel .. "  " .. (team > 0 and formatLapTime(team) or "--")
            }
        end
    end

    table.sort(records, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)
    return records
end

local function isLocalPlayerUsingScreenOrVehicle()
    local localPlayer = GetLocalPlayer()
    if not IsPlayerValid(localPlayer) then
        return false
    end
    return GetPlayerScreen(localPlayer) ~= 0 or GetPlayerVehicle(localPlayer) ~= 0
end

local function measureLayout(records, total, gold, silver, bronze)
    -- Retain the largest widths until init, including across language changes.
    local layout = client.statsPanelLayout or {content = 0, personal = 0, team = 0}
    local maxContentW = PANEL_MAX_W - PANEL_PAD_X * 2
    UiPush()
        UiFont(FONT_BOLD, FONT_SIZE_22)
        layout.content = math.max(layout.content, UiGetTextSize("loc@MRALLY_STATS_TOURNAMENT") + HEADER_PAD * 2)
        if #records > 0 then
            layout.content = math.max(layout.content, UiGetTextSize("loc@MRALLY_STATS_BEST_LAPS") + HEADER_PAD * 2)
        end
        UiFont(FONT_BOLD, FONT_SIZE_20)
        layout.content = math.max(layout.content,
            UiGetTextSize("loc@MRALLY_STATS_TOTAL") + UiGetTextSize(tostring(total)) + ROW_PAD * 3)
        for _, count in ipairs({gold, silver, bronze}) do
            local medalW = UiGetTextSize(tostring(count)) + ICON_SIZE + ROW_PAD * 3
            layout.content = math.max(layout.content, medalW * 3 + ROW_GAP * 2)
        end
        for _, record in ipairs(records) do
            UiFont(FONT_BOLD, FONT_SIZE_20)
            layout.content = math.max(layout.content, UiGetTextSize(record.name) + ROW_PAD * 2)
            UiFont(FONT_MEDIUM, FONT_SIZE_20)
            layout.personal = math.max(layout.personal, (UiGetTextSize(record.personalText)))
            layout.team = math.max(layout.team, (UiGetTextSize(record.teamText)))
        end
    UiPop()
    layout.content = math.min(maxContentW, math.max(layout.content,
        layout.personal + layout.team + ROW_PAD * 2 + COLUMN_GAP))
    client.statsPanelLayout = layout

    local availableW = math.max(PANEL_PAD_X * 2 + ROW_PAD * 2 + COLUMN_GAP + 2,
        UiWidth() - PANEL_MARGIN * 2)
    local panelW = math.min(availableW, math.max(PANEL_MIN_W, layout.content + PANEL_PAD_X * 2))
    local contentW = panelW - PANEL_PAD_X * 2
    local columnSpace = contentW - ROW_PAD * 2 - COLUMN_GAP
    local personalW, teamW = layout.personal, layout.team
    if personalW + teamW > columnSpace then
        local fraction = columnSpace / (personalW + teamW)
        personalW, teamW = personalW * fraction, teamW * fraction
    end
    return panelW, contentW, personalW, teamW
end

function client.init()
    client.statsPanelStartTime = GetTime()
    client.statsPanelVisible = false
    client.statsPanelTargetX = nil
    client.statsPanelLayout = nil
    _statsuiPanelX = nil
end

function client.draw()
    local totalTournaments = GetInt("savegame.mod.playerstats.total")
    local goldTournaments = GetInt("savegame.mod.playerstats.gold")
    local silverTournaments = GetInt("savegame.mod.playerstats.silver")
    local bronzeTournaments = GetInt("savegame.mod.playerstats.bronze")
    local lapRecords = getLapRecords()
    local panelW, contentW, personalW, teamW = measureLayout(lapRecords,
        totalTournaments, goldTournaments, silverTournaments, bronzeTournaments)
    local rowCount = 3
    if #lapRecords > 0 then
        rowCount = rowCount + 1 + #lapRecords * 2
    end

    local panelH = PANEL_PAD_Y * 2 + rowCount * ROW_H + (rowCount - 1) * ROW_GAP

    if client.statsPanelStartTime == nil then
        client.statsPanelStartTime = GetTime()
    end

    local onScreenX = UiWidth() - panelW - PANEL_MARGIN
    local offScreenX = UiWidth() + panelW
    local elapsed = GetTime() - client.statsPanelStartTime

    if _statsuiPanelX == nil then
        _statsuiPanelX = offScreenX
    end

    local shouldShowPanel = elapsed >= PANEL_SLIDE_DELAY and not isLocalPlayerUsingScreenOrVehicle()
    local targetX = shouldShowPanel and onScreenX or offScreenX
    if client.statsPanelVisible ~= shouldShowPanel or client.statsPanelTargetX ~= targetX then
        client.statsPanelVisible = shouldShowPanel
        client.statsPanelTargetX = targetX
        SetValue("_statsuiPanelX", targetX, "easeout", PANEL_SLIDE_DURATION)
    end

    local x = _statsuiPanelX or offScreenX
    local y = PANEL_MARGIN

    UiPush()
        UiTranslate(x, y)
        UiAlign("left top")
        UiColor(0.06, 0.06, 0.06, 0.95)
        UiRoundedRect(panelW, panelH, 12)
        UiTranslate(PANEL_PAD_X, PANEL_PAD_Y)

        drawHeading("loc@MRALLY_STATS_TOURNAMENT", contentW)

        drawRow(contentW, ROW_COLOR)
        local totalText = tostring(totalTournaments)
        UiFont(FONT_BOLD, FONT_SIZE_20)
        local totalWidth = math.min(UiGetTextSize(totalText), contentW - ROW_PAD * 3)
        drawRowText("loc@MRALLY_STATS_TOTAL", ROW_PAD, contentW - ROW_PAD * 3 - totalWidth,
            FONT_BOLD, FONT_SIZE_20, COLOR_WHITE)
        drawRowText(totalText, contentW - ROW_PAD, totalWidth,
            FONT_BOLD, FONT_SIZE_20, COLOR_WHITE, "right middle")
        UiTranslate(0, ROW_H + ROW_GAP)

        UiPush()
            local medalStep = (contentW + ROW_GAP) / 3
            drawMedal("MOD/gfx/gold.png", goldTournaments, COLOR_WHITE, contentW)
            UiTranslate(medalStep, 0)
            drawMedal("MOD/gfx/silver.png", silverTournaments, COLOR_WHITE, contentW)
            UiTranslate(medalStep, 0)
            drawMedal("MOD/gfx/bronze.png", bronzeTournaments, COLOR_WHITE, contentW)
        UiPop()
        UiTranslate(0, ROW_H + ROW_GAP)

        if #lapRecords > 0 then
            drawHeading("loc@MRALLY_STATS_BEST_LAPS", contentW)
            local teamLabelX = contentW - ROW_PAD - teamW

            for i = 1, #lapRecords do
                local record = lapRecords[i]
                drawRow(contentW, ROW_COLOR)
                drawRowText(record.name, ROW_PAD, contentW - ROW_PAD * 2,
                    FONT_BOLD, FONT_SIZE_20, COLOR_WHITE)
                UiTranslate(0, ROW_H + ROW_GAP)

                drawRow(contentW, ROW_COLOR)
                drawRowText(record.personalText, ROW_PAD, personalW,
                    FONT_MEDIUM, FONT_SIZE_20, LAP_COLOR)
                drawRowText(record.teamText, teamLabelX, teamW,
                    FONT_MEDIUM, FONT_SIZE_20, LAP_COLOR)
                UiTranslate(0, ROW_H + ROW_GAP)
            end
        end
    UiPop()
end
