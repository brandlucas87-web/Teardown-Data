local MAX_LAP_HISTORY = 30
local LAP_TIMER_MARGIN = 20
local LAP_LIST_HINT_DURATION = 3
local LAP_LIST_HINT_FADE = 0.3
local TOURNAMENT_INTRO_FADE_OUT_DURATION = 0.75
local TOURNAMENT_INTRO_COUNTDOWN_GAP = 0.75
local LAP_TIMER_LAYOUT = {pad = 8, rowH = 30, lapGapH = 18, headerH = 32, gap = 2, sectionGap = 8}

local function rallyLapPanelTop(showAfterRaceDone)
    return showAfterRaceDone and LAP_TIMER_MARGIN or RALLY_COMPASS_TOP
end

local function rallyLapRowLimit(showAfterRaceDone)
    local layout = LAP_TIMER_LAYOUT
    local heightLimit = math.max(1, (showAfterRaceDone and UiHeight() or UiHeight() / 2)
        - rallyLapPanelTop(showAfterRaceDone) - LAP_TIMER_MARGIN)
    local recordRows = showAfterRaceDone and 2 or 1
    local fixedHeight = layout.pad * 2 + (layout.headerH + layout.gap) * 2
        + layout.sectionGap + recordRows * (layout.rowH + layout.gap)
    return math.max(0, math.floor((heightLimit - fixedHeight) / (layout.rowH + layout.gap))),
        heightLimit, fixedHeight
end
local RESULT_FASTEST_LAP_ICON = "MOD/gfx/time_ico.png"

shared.teamLapStartTime = {}
shared.teamLapNumber = {}
shared.teamLapTimes = {}
shared.teamBestLapTime = {}
shared.teamBestLapNumber = {}
shared.teamFirstCheckpointClears = {}
shared.teamLapRaceStarted = {}
shared.individualBestLapTime = {}
shared.individualBestLapNumber = {}
shared.individualLapStartTime = {}
shared.individualLapTimes = {}

server.individualLapStartTime = {}
server.individualLapNumber = {}
server.individualFirstCheckpointClears = {}
server.individualLapRaceStarted = {}

client.trackName = ""
client.lapStartTime = nil
client.lapNumber = 0
client.lapTimes = {}
client.bestLapTime = nil
client.bestLapNumber = nil
client.lapRaceStarted = false
client.firstCheckpointClears = 0
client.lapRaceFinishedTime = nil
client.recordTrackId = ""
client.newPersonalBestThisSession = false
client.newTeamBestThisSession = false
client.lapListExpanded = false
client.lapListHintTime = 0
client.lapListHintDismissed = false

local function rallyGetRecordTrackId(trackName)
    for id, level in pairs(levelData) do
        if level.name == trackName then
            return id
        end
    end

    local fallback = string.lower(trackName or "track")
    fallback = string.gsub(fallback, "[^%w_%-]", "_")
    fallback = string.gsub(fallback, "_+", "_")
    return fallback
end

local function serverNotifyPersonalLapRecord(player, lapTime)
    local trackName = GetString("savegame.mod.trackName")
    ClientCall(player, "client.recordPersonalLap", rallyGetRecordTrackId(trackName), trackName, lapTime)
end

local function serverNotifyTeamLapRecord(teamId, lapTime)
    local trackName = GetString("savegame.mod.trackName")
    local trackId = rallyGetRecordTrackId(trackName)
    local teamPlayers = teamsGetTeamPlayers(teamId) or {}
    for i = 1, #teamPlayers do
        ClientCall(teamPlayers[i], "client.recordTeamLap", trackId, trackName, lapTime)
    end
end

function server.resetTeamLapTiming()
    shared.teamLapStartTime = {}
    shared.teamLapNumber = {}
    shared.teamLapTimes = {}
    shared.teamBestLapTime = {}
    shared.teamBestLapNumber = {}
    shared.teamFirstCheckpointClears = {}
    shared.teamLapRaceStarted = {}
end

function server.resetIndividualLapTiming()
    server.individualLapStartTime = {}
    server.individualLapNumber = {}
    server.individualFirstCheckpointClears = {}
    server.individualLapRaceStarted = {}
    shared.individualBestLapTime = {}
    shared.individualBestLapNumber = {}
    shared.individualLapStartTime = {}
    shared.individualLapTimes = {}
end

function server.startIndividualLapTiming(player)
    if not rallyUseIndividualLapTiming() or player == nil then return end
    if server.individualLapRaceStarted[player] then return end

    server.individualLapRaceStarted[player] = true
    server.individualLapNumber[player] = 1
    server.individualLapStartTime[player] = shared.time or 0
    shared.individualLapStartTime[player] = shared.time or 0
    shared.individualLapTimes[player] = shared.individualLapTimes[player] or {}
end

function server.startIndividualLapTimingForActivePlayers()
    if not rallyUseIndividualLapTiming() then return end

    for p in Players() do
        server.startIndividualLapTiming(p)
    end
end

function server.updateIndividualLapTiming(player, clearedCheckpointIndex)
    if not rallyUseIndividualLapTiming() or player == nil then return end
    if clearedCheckpointIndex ~= 1 then return end

    server.startIndividualLapTiming(player)
    server.individualFirstCheckpointClears[player] = (server.individualFirstCheckpointClears[player] or 0) + 1
    if server.individualFirstCheckpointClears[player] < 2 then return end

    local lapStartTime = server.individualLapStartTime[player]
    if lapStartTime ~= nil then
        local lapTime = lapStartTime - (shared.time or 0)
        if lapTime >= 0 then
            if shared.individualBestLapTime[player] == nil or lapTime < shared.individualBestLapTime[player] then
                shared.individualBestLapTime[player] = lapTime
                shared.individualBestLapNumber[player] = server.individualLapNumber[player]
                serverNotifyPersonalLapRecord(player, lapTime)
            end

            shared.individualLapTimes[player] = shared.individualLapTimes[player] or {}
            table.insert(shared.individualLapTimes[player], 1, {
                number = server.individualLapNumber[player],
                time = lapTime
            })
            while #shared.individualLapTimes[player] > MAX_LAP_HISTORY do
                table.remove(shared.individualLapTimes[player])
            end
        end
    end

    server.individualLapNumber[player] = (server.individualLapNumber[player] or 0) + 1
    server.individualLapStartTime[player] = shared.time or 0
    shared.individualLapStartTime[player] = shared.time or 0
end

function server.startTeamLapTiming(teamId)
    if not rallyUseTeamLapTiming() or teamId == nil or teamId == 0 then return end
    if shared.teamLapRaceStarted[teamId] then return end

    shared.teamLapRaceStarted[teamId] = true
    shared.teamLapNumber[teamId] = 1
    shared.teamLapStartTime[teamId] = shared.time or 0
    shared.teamLapTimes[teamId] = shared.teamLapTimes[teamId] or {}
end

function server.startTeamLapTimingForActiveTeams()
    if not rallyUseTeamLapTiming() then return end

    for teamId = 1, teamCount do
        local players = teamsGetTeamPlayers(teamId)
        if players and #players > 0 then
            server.startTeamLapTiming(teamId)
        end
    end
end

function server.updateTeamLapTiming(teamId, clearedCheckpointIndex)
    if not rallyUseTeamLapTiming() or teamId == nil or teamId == 0 then return end
    if clearedCheckpointIndex ~= 1 then return end

    server.startTeamLapTiming(teamId)
    shared.teamFirstCheckpointClears[teamId] = (shared.teamFirstCheckpointClears[teamId] or 0) + 1
    if shared.teamFirstCheckpointClears[teamId] < 2 then return end

    local lapStartTime = shared.teamLapStartTime[teamId]
    if lapStartTime ~= nil then
        local lapTime = lapStartTime - (shared.time or 0)
        if lapTime >= 0 then
            if shared.teamBestLapTime[teamId] == nil or lapTime < shared.teamBestLapTime[teamId] then
                shared.teamBestLapTime[teamId] = lapTime
                shared.teamBestLapNumber[teamId] = shared.teamLapNumber[teamId]
                serverNotifyTeamLapRecord(teamId, lapTime)
            end

            shared.teamLapTimes[teamId] = shared.teamLapTimes[teamId] or {}
            table.insert(shared.teamLapTimes[teamId], 1, {
                number = shared.teamLapNumber[teamId],
                time = lapTime
            })
            while #shared.teamLapTimes[teamId] > MAX_LAP_HISTORY do
                table.remove(shared.teamLapTimes[teamId])
            end
        end
    end

    shared.teamLapNumber[teamId] = (shared.teamLapNumber[teamId] or 0) + 1
    shared.teamLapStartTime[teamId] = shared.time or 0
end

function client.setTrackName(name)
    client.trackName = name
    client.recordTrackId = rallyGetRecordTrackId(name)
    client.newPersonalBestThisSession = false
    client.newTeamBestThisSession = false
end

local function rallyFormatLapTime(time)
    time = math.max(time or 0, 0)
    local minutes = math.floor(time / 60)
    local seconds = time - minutes * 60
    return string.format("%d:%05.2f", minutes, seconds)
end

local function clientGetLapRecord(recordType)
    if client.recordTrackId == nil or client.recordTrackId == "" then return 0 end
    return GetFloat("savegame.mod.laptimes." .. client.recordTrackId .. "." .. recordType)
end

local function clientSaveLapRecord(trackId, trackName, recordType, lapTime)
    if trackId == nil or trackId == "" or lapTime == nil or lapTime < 0 then return false end

    local key = "savegame.mod.laptimes." .. trackId
    local previousBest = GetFloat(key .. "." .. recordType)
    if previousBest > 0 and lapTime >= previousBest then return false end

    SetString(key .. ".name", trackName)
    SetFloat(key .. "." .. recordType, lapTime)
    return true
end

function client.recordPersonalLap(trackId, trackName, lapTime)
    if clientSaveLapRecord(trackId, trackName, "personal", lapTime) then
        if client.recordTrackId == trackId then
            client.newPersonalBestThisSession = true
        end
    end
end

function client.recordTeamLap(trackId, trackName, lapTime)
    if clientSaveLapRecord(trackId, trackName, "team", lapTime) then
        if client.recordTrackId == trackId then
            client.newTeamBestThisSession = true
        end
    end
end

function client.getResultBestLapTime(player, teamId)
    if rallyUseIndividualLapTiming() then
        return shared.individualBestLapTime and shared.individualBestLapTime[player] or nil
    end

    return shared.teamBestLapTime and shared.teamBestLapTime[teamId] or nil
end

function client.getResultBestLapText(player, teamId)
    local bestLapTime = client.getResultBestLapTime(player, teamId)

    if bestLapTime == nil then
        return "--"
    end
    return rallyFormatLapTime(bestLapTime)
end

function client.tickLapTimerHUD()
    if not shared.playersReady or not shared.raceStarted or (shared.time or 0) <= 0 then
        client.lapListExpanded = false
        return
    end
    if GetFloat("game.map.fade") > 0 or GetBool("game.player.usescreen") then return end
    if InputPressed("scoreboard") then
        client.lapListExpanded = not client.lapListExpanded
        if client.lapListExpanded then client.lapListHintDismissed = true end
    end
end

function client.resetLapTiming()
    client.lapListExpanded = false
    client.lapListHintTime = 0
    client.lapListHintDismissed = false
    client.lapStartTime = nil
    client.lapNumber = 0
    client.lapTimes = {}
    client.bestLapTime = nil
    client.bestLapNumber = nil
    client.lapRaceStarted = false
    client.firstCheckpointClears = 0
    client.lapRaceFinishedTime = nil
end

function client.startLapTiming()
    if client.lapRaceStarted then return end

    client.lapRaceStarted = true
    client.lapNumber = 1
    client.lapStartTime = GetTime()
end

function client.stopLapTiming()
    if client.lapRaceFinishedTime ~= nil then return end
    client.lapRaceFinishedTime = GetTime()
end

function client.updateLapTiming(previousCheckpointIndex, nextCheckpointIndex)
    if not rallyUseIndividualLapTiming() then return end
    if client.checkpoints == nil or #client.checkpoints < 2 then return end
    if previousCheckpointIndex ~= 1 or nextCheckpointIndex ~= 2 then return end

    client.startLapTiming()
    client.firstCheckpointClears = (client.firstCheckpointClears or 0) + 1
    if client.firstCheckpointClears < 2 then return end

    local now = GetTime()
    if client.lapStartTime ~= nil then
        local lapTime = now - client.lapStartTime
        if lapTime >= 0 then
            if client.bestLapTime == nil or lapTime < client.bestLapTime then
                client.bestLapTime = lapTime
                client.bestLapNumber = client.lapNumber
            end

            table.insert(client.lapTimes, 1, {
                number = client.lapNumber,
                time = lapTime
            })
            while #client.lapTimes > MAX_LAP_HISTORY do
                table.remove(client.lapTimes)
            end
        end
    end

    client.lapNumber = (client.lapNumber or 0) + 1
    client.lapStartTime = now
end

-- Display-only scenarios selected by the debug level's pause-menu button.
local debugLapTimingState = nil
local debugLapTimingMode = nil
local debugLapTimingCount = nil
local function rallyDebugLapTimingState(mode, showAfterRaceDone)
    local limit = rallyLapRowLimit(showAfterRaceDone)
    local count = 60
    if mode == 1 then count = 0
    elseif mode == 2 then count = 3
    elseif mode == 3 then count = math.max(0, limit - 1)
    elseif mode == 4 then count = limit
    elseif mode == 5 then count = limit + 1
    end

    if debugLapTimingMode == mode and debugLapTimingCount == count then return debugLapTimingState end
    local bestNumber = count > 0 and (mode == 7 and 1 or count) or nil
    local times = {}
    for number = count, 1, -1 do
        times[#times + 1] = {number = number, time = number == bestNumber and 62.34 or 70 + (number % 7) * 0.83}
    end
    debugLapTimingMode, debugLapTimingCount = mode, count
    debugLapTimingState = {
        currentTime = 23.45,
        lapNumber = count + 1,
        lapTimes = times,
        bestLapTime = count > 0 and 62.34 or nil,
        bestLapNumber = bestNumber
    }
    return debugLapTimingState
end

function client.getLapTimingState(showAfterRaceDone)
    if not GetBool("game.deploy") and GetBoolParam("debugLapList", false) then
        local mode = GetInt("level.rally.debugLapListPreviewMode")
        if mode >= 1 and mode <= 7 then return rallyDebugLapTimingState(mode, showAfterRaceDone) end
    end

    if rallyUseIndividualLapTiming() then
        local player = GetLocalPlayer()
        local lapTimes = (shared.individualLapTimes and shared.individualLapTimes[player]) or {}
        local currentTime = 0
        local lapStartTime = shared.individualLapStartTime and shared.individualLapStartTime[player] or nil
        if lapStartTime ~= nil then
            currentTime = lapStartTime - math.max(shared.time or 0, 0)
        end

        return {
            currentTime = currentTime,
            lapNumber = lapStartTime ~= nil and ((lapTimes[1] and lapTimes[1].number or 0) + 1) or 0,
            lapTimes = lapTimes,
            bestLapTime = shared.individualBestLapTime and shared.individualBestLapTime[player] or nil,
            bestLapNumber = shared.individualBestLapNumber and shared.individualBestLapNumber[player] or nil
        }
    end

    if not rallyHasTeamState() then return nil end

    local teamId = teamsGetTeamId(GetLocalPlayer())
    if teamId == nil or teamId == 0 then return nil end

    local currentTime = 0
    local lapStartTime = shared.teamLapStartTime and shared.teamLapStartTime[teamId] or nil
    if lapStartTime ~= nil then
        currentTime = lapStartTime - math.max(shared.time or 0, 0)
    end

    return {
        currentTime = currentTime,
        lapNumber = shared.teamLapNumber[teamId] or 0,
        lapTimes = (shared.teamLapTimes and shared.teamLapTimes[teamId]) or {},
        bestLapTime = shared.teamBestLapTime and shared.teamBestLapTime[teamId] or nil,
        bestLapNumber = shared.teamBestLapNumber and shared.teamBestLapNumber[teamId] or nil
    }
end

local function rallyLapRecordMarker(isNewRecord)
    return isNewRecord and ("(" .. GetTranslatedStringByKey("MRALLY_NEW_RECORD") .. ")") or ""
end

-- Both layout passes use FONT_BOLD; measure its glyphs once per font size.
local lapTimeMetricsBySize = {}
local function rallyLapTimeMetrics(fontSize)
    local metrics = lapTimeMetricsBySize[fontSize]
    if metrics then return metrics end

    local digitWidth, digitHeight, _, digitBottom = UiGetTextSize("0")
    for digit = 1, 9 do
        local width = UiGetTextSize(tostring(digit))
        digitWidth = math.max(digitWidth, width)
    end
    metrics = {
        digitWidth = digitWidth,
        colonWidth = UiGetTextSize(":"),
        decimalWidth = UiGetTextSize("."),
        baselineOffset = digitHeight / 2 - digitBottom
    }
    lapTimeMetricsBySize[fontSize] = metrics
    return metrics
end

-- Reserve the widest digit in the current font for each numeric position.
local function rallyLapTimeLayout(timeText, fontSize)
    if not string.match(timeText, "^%d+:%d%d%.%d%d$") then
        local width = UiGetTextSize(timeText)
        return width
    end

    local metrics = rallyLapTimeMetrics(fontSize)
    return (#timeText - 2) * metrics.digitWidth + metrics.colonWidth + metrics.decimalWidth,
        metrics
end

-- The caller's origin is the right edge of the time column.
local function rallyDrawLapTime(timeText, timeWidth, metrics)
    if metrics == nil then
        UiText(timeText)
        return
    end

    UiPush()
        -- Center the digits as a group, then draw every glyph on their shared baseline.
        UiTranslate(-timeWidth, metrics.baselineOffset)
        UiAlign("center")
        for i = 1, #timeText do
            local character = string.sub(timeText, i, i)
            local cellWidth = character == ":" and metrics.colonWidth
                or character == "." and metrics.decimalWidth or metrics.digitWidth
            UiTranslate(cellWidth / 2, 0)
            UiText(character)
            UiTranslate(cellWidth / 2, 0)
        end
    UiPop()
end

-- Draw every row at its normal font size with the same time column.
local function rallyDrawLapRow(label, timeText, width, height, color, isHeader, highlight, isNewRecord)
    UiPush()
        UiAlign("left top")
        if isHeader then
            UiColor(color)
            UiRoundedRect(width, height, 4)
            UiColor(COLOR_WHITE)
        else
            UiColor(1, 1, 1, highlight and 0.2 or 0.1)
            UiRoundedRect(width, height, 4)
            UiColor(highlight and COLOR_YELLOW or color)
        end

        local fontSize = isHeader and FONT_SIZE_22 or FONT_SIZE_20
        UiFont(FONT_BOLD, fontSize)
        timeText = timeText or ""
        local timeWidth, metrics = rallyLapTimeLayout(timeText, fontSize)
        local newText = rallyLapRecordMarker(isNewRecord)
        UiTranslate(8, height / 2)
        UiAlign("left middle")
        UiText(label)

        UiFont(FONT_BOLD, fontSize)
        UiTranslate(width - 16, 0)
        UiAlign("right middle")
        rallyDrawLapTime(timeText, timeWidth, metrics)
        if isNewRecord then
            UiTranslate(-timeWidth - 6, 0)
            UiText(newText)
        end
    UiPop()
end

function client.drawLapTimerHUD(showAfterRaceDone)
    if not shared.playersReady or not shared.raceStarted then return end
    if shared.time <= 0 and not showAfterRaceDone then return end

    local lapState = client.getLapTimingState(showAfterRaceDone)
    if lapState == nil then return end

    local lapTimes = lapState.lapTimes or {}
    local panelW = 270
    local pad = LAP_TIMER_LAYOUT.pad
    local rowH = LAP_TIMER_LAYOUT.rowH
    local lapGapH = LAP_TIMER_LAYOUT.lapGapH
    local headerH = LAP_TIMER_LAYOUT.headerH
    local gap = LAP_TIMER_LAYOUT.gap
    local sectionGap = LAP_TIMER_LAYOUT.sectionGap
    local rowLimit, heightLimit, fixedHeight = rallyLapRowLimit(showAfterRaceDone)
    local rowCount = math.min(#lapTimes, rowLimit)

    local bestLapIndex = nil
    for i = 1, #lapTimes do
        if lapTimes[i].number == lapState.bestLapNumber then
            bestLapIndex = i
            break
        end
    end
    local function historyHeight(count)
        local height = count * (rowH + gap)
        if lapState.bestLapTime ~= nil and lapState.bestLapNumber ~= nil
            and (bestLapIndex == nil or bestLapIndex > count) then
            height = height + rowH + gap
            if count > 0 and lapTimes[count].number > lapState.bestLapNumber + 1 then
                height = height + lapGapH + gap
            end
        end
        return height
    end
    -- Reserve room for the older best and separator before choosing recent rows.
    while rowCount > 0 and fixedHeight + historyHeight(rowCount) > heightLimit do
        rowCount = rowCount - 1
    end
    local teamId = rallyHasTeamState() and teamsGetTeamId(GetLocalPlayer()) or 0
    local teamColor = rallyIsSoloMode() and hudGetSoloPanelColor() or rallyGetUiColor(teamId)

    local rows = {}
    local function addRow(label, timeText, color, isHeader, highlight, isNewRecord, gapBefore)
        rows[#rows + 1] = {
            label = label, timeText = timeText, color = color, isHeader = isHeader,
            highlight = highlight, isNewRecord = isNewRecord, gapBefore = gapBefore or 0
        }
    end

    local header = showAfterRaceDone and GetTranslatedStringByKey("MRALLY_LAP_SUMMARY")
        or GetTranslatedStringByKey("MRALLY_CURRENT_LAP," .. tostring(lapState.lapNumber))
    local headerTime = showAfterRaceDone and "" or rallyFormatLapTime(lapState.currentTime)
    addRow(header, headerTime, teamColor, true)

    if showAfterRaceDone or client.lapListExpanded then
        local bestLapVisible = false
        for i = 1, rowCount do
            local lap = lapTimes[i]
            local highlight = lap.number == lapState.bestLapNumber
            bestLapVisible = bestLapVisible or highlight
            addRow(GetTranslatedStringByKey("MRALLY_LAP_LABEL," .. tostring(lap.number)),
                rallyFormatLapTime(lap.time), COLOR_WHITE, false, highlight)
        end

        if not bestLapVisible and lapState.bestLapTime ~= nil and lapState.bestLapNumber ~= nil then
            local oldestVisibleLap = lapTimes[rowCount]
            if oldestVisibleLap and oldestVisibleLap.number > lapState.bestLapNumber + 1 then
                rows[#rows + 1] = {label = "", timeText = "", isLapGap = true, gapBefore = 0}
            end
            addRow(GetTranslatedStringByKey("MRALLY_LAP_LABEL," .. tostring(lapState.bestLapNumber)),
                rallyFormatLapTime(lapState.bestLapTime), COLOR_WHITE, false, true)
        end

        addRow(GetTranslatedStringByKey("MRALLY_ALL_TIME_BEST"), "", teamColor, true, false, false, sectionGap)
        local function addRecord(recordType, labelKey, isNewRecord)
            local record = clientGetLapRecord(recordType)
            local highlight = showAfterRaceDone and isNewRecord
            addRow(GetTranslatedStringByKey(labelKey), record > 0 and rallyFormatLapTime(record) or "--",
                COLOR_WHITE, false, highlight, highlight)
        end
        if showAfterRaceDone or rallyUseIndividualLapTiming() then
            addRecord("personal", "MRALLY_PERSONAL", client.newPersonalBestThisSession)
        end
        if showAfterRaceDone or not rallyUseIndividualLapTiming() then
            addRecord("team", "MRALLY_TEAM", client.newTeamBestThisSession)
        end
    elseif lapState.bestLapTime ~= nil then
        addRow(GetTranslatedStringByKey("MRALLY_BEST_LAP_LABEL," .. tostring(lapState.bestLapNumber or "--")),
            rallyFormatLapTime(lapState.bestLapTime), COLOR_WHITE, false, true)
    end

    local panelH = pad * 2
    for i = 1, #rows do
        local row = rows[i]
        panelH = panelH + row.gapBefore + (row.isLapGap and lapGapH or row.isHeader and headerH or rowH)
        if i < #rows then panelH = panelH + gap end
    end

    UiPush()
        -- Measure the exact strings being drawn, including record markers and row padding.
        for i = 1, #rows do
            local row = rows[i]
            local fontSize = row.isHeader and FONT_SIZE_22 or FONT_SIZE_20
            UiFont(FONT_BOLD, fontSize)
            local labelWidth = UiGetTextSize(row.label)
            local timeWidth = rallyLapTimeLayout(row.timeText, fontSize)
            local markerWidth = UiGetTextSize(rallyLapRecordMarker(row.isNewRecord))
            local contentGap = timeWidth > 0 and 12 or 0
            local markerGap = row.isNewRecord and 6 or 0
            panelW = math.max(panelW, math.ceil(pad * 2 + 16 + labelWidth + contentGap
                + markerWidth + markerGap + timeWidth))
        end
        UiTranslate(LAP_TIMER_MARGIN, rallyLapPanelTop(showAfterRaceDone))
        -- Only scale if the fixed sections cannot fit in an unusually small window.
        if panelH > heightLimit then
            UiScale(heightLimit / panelH)
        end
        UiAlign("left top")
        UiTextShadow(0, 0, 0, 0)
        UiTextOutline(0, 0, 0, 0)
        UiColor(COLOR_BLACK_TRNSP)
        UiRoundedRect(panelW, panelH, 8)
        UiTranslate(pad, pad)
        local rowW = panelW - pad * 2

        for i = 1, #rows do
            local row = rows[i]
            local height = row.isLapGap and lapGapH or row.isHeader and headerH or rowH
            UiTranslate(0, row.gapBefore)
            if row.isLapGap then
                UiPush()
                    UiAlign("left top")
                    UiColor(1, 1, 1, 0.2)
                    UiTranslate(0, height / 2 - 1)
                    UiRect(rowW, 2)
                UiPop()
            else
                rallyDrawLapRow(row.label, row.timeText, rowW, height, row.color, row.isHeader, row.highlight, row.isNewRecord)
            end
            UiTranslate(0, height + gap)
        end
    UiPop()

    if not showAfterRaceDone and not client.lapListExpanded and not client.lapListHintDismissed
        and client.lapListHintTime < LAP_LIST_HINT_DURATION
        and GetFloat("game.map.fade") <= 0 and not GetBool("game.map.enabled")
        and not GetBool("game.player.usescreen") then
        client.lapListHintTime = client.lapListHintTime + GetTimeStep()
        local alpha = math.max(0, math.min(1, (LAP_LIST_HINT_DURATION - client.lapListHintTime) / LAP_LIST_HINT_FADE))
        if alpha > 0 then
            local panelScale = math.min(1, heightLimit / panelH)
            local iconWidth, iconHeight = inputActionsMeasureInline("scoreboard", headerH)
            UiPush()
                UiTranslate(LAP_TIMER_MARGIN + panelW * panelScale + 8, rallyLapPanelTop(showAfterRaceDone))
                UiScale(panelScale)
                UiAlign("left top")
                UiColorFilter(1, 1, 1, alpha)
                UiColor(COLOR_BLACK_TRNSP)
                UiRoundedRect(iconWidth + pad * 2, iconHeight + pad * 2, 8)
                inputActionsDrawInline("scoreboard", {
                    x = pad,
                    y = pad,
                    anchor = "top left",
                    iconSize = headerH
                })
            UiPop()
        end
    end
end

function client.getResultFastestLapHighlight(columns, groups)
    local bestColumnIndex = nil
    for i = 1, #columns do
        if columns[i].name == "loc@MRALLY_COLUMN_BEST" then
            bestColumnIndex = i
            break
        end
    end
    if bestColumnIndex == nil then return nil end

    local fastestLapTime = nil
    for i = 1, #groups do
        local rows = groups[i].rows or {}
        for j = 1, #rows do
            local lapTime = rows[j].bestLapTime
            if lapTime ~= nil and (fastestLapTime == nil or lapTime < fastestLapTime) then
                fastestLapTime = lapTime
            end
        end
    end
    if fastestLapTime == nil then return nil end

    return {
        column = bestColumnIndex,
        rowField = "bestLapTime",
        value = fastestLapTime,
        tolerance = 0.0005,
        color = COLOR_YELLOW,
        icon = RESULT_FASTEST_LAP_ICON,
        iconSize = 32,
        contentOffsetX = 0,
        iconColorField = "bestLapIconColor"
    }
end

-- Display-only results samples; use real player handles for names and avatars.
function client.getDebugRaceResults(mode)
    if mode < 1 or mode > 8 then return nil end
    local players = {}
    for player in Players() do players[#players + 1] = player end
    if #players == 0 then return nil end

    local columns = {
        {name = "loc@UI_TEXT_SCORE", width = 68, align = "center"},
        {name = "loc@MRALLY_COLUMN_BEST", width = 118, align = "center"},
        {name = "loc@UI_TEXT_KILLS", width = 64, align = "center"},
        {name = "loc@UI_TEXT_DEATHS", width = 82, align = "center"}
    }
    local solo = mode == 5 or mode == 8
    local count = solo and 12 or ((mode == 3 or mode == 4 or mode == 7) and 6 or 2)
    local members = mode == 2 and 3 or (mode == 4 and 4 or ((mode == 3 or mode == 6 or mode == 7) and 2 or 1))
    local colors = {{0.8, 0.2, 0.2}, {0.2, 0.55, 0.85}, {0.2, 0.65, 0.3},
        {0.8, 0.7, 0.15}, {0.6, 0.3, 0.75}, {0.9, 0.45, 0.15}}
    local names = {"RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "ORANGE"}
    local groups = {}
    local soloRows = {}
    for team = 1, count do
        local color = solo and hudGetSoloUiColor() or colors[(team - 1) % #colors + 1]
        local rows = {}
        local score, kills, deaths = 0, 0, 0
        local bestLapTime = nil
        for member = 1, members do
            local index = (team - 1) * members + member
            local player = players[(index - 1) % #players + 1]
            local playerScore = mode == 6 and (1000 - index * 7) or (40 - team * 3 - member)
            local playerKills = mode == 6 and (100 + member * 10) or (member * 2)
            local playerDeaths = mode == 6 and (90 + member) or member
            local lap = (mode == 6 and 599.99 or 9.24) + team * 1.13 + member * 0.37
            -- Include a missing lap on the last row.
            if team == count and member == members then lap = nil end
            if lap ~= nil and (bestLapTime == nil or lap < bestLapTime) then bestLapTime = lap end
            score, kills, deaths = score + playerScore, kills + playerKills, deaths + playerDeaths
            local row = {player = player, place = team, bestLapTime = solo and lap or nil, bestLapIconColor = color,
                columns = {playerScore, solo and (lap ~= nil and rallyFormatLapTime(lap) or "--") or "", playerKills, playerDeaths}}
            rows[#rows + 1] = row
            soloRows[#soloRows + 1] = row
        end
        groups[#groups + 1] = {teamId = team, place = team, outline = true,
            name = "loc@MRALLY_TEAM_"..names[(team - 1) % #names + 1], color = color,
            rows = rows, columns = {score, bestLapTime ~= nil and rallyFormatLapTime(bestLapTime) or "--", kills, deaths}}
    end
    if solo then groups = {{name = "", color = hudGetSoloPanelColor(), outline = true, rows = soloRows}} end

    local tournamentPanel = nil
    if mode == 7 or mode == 8 then
        table.insert(columns, 1, {name = "loc@MRALLY_INFO_POINTS", width = 76, align = "center"})
        tournamentPanel = {names = {}, places = {}, players = solo and {} or nil, localRows = {}, colors = {}, scores = {{}, {}, {}, {}}, totals = {}, round = 3}
        for team = 1, count do
            if solo then
                tournamentPanel.players[team] = soloRows[team].player
                tournamentPanel.names[team] = GetPlayerName(soloRows[team].player)
            else
                tournamentPanel.names[team] = GetTranslatedStringByKey(groups[team].name)
                for _, row in ipairs(groups[team].rows) do
                    if IsPlayerLocal(row.player) then tournamentPanel.localRows[team] = true end
                end
            end
            local color = colors[(team - 1) % #colors + 1]
            tournamentPanel.colors[team] = solo and hudGetSoloPanelColor() or {color[1], color[2], color[3]}
            tournamentPanel.places[team] = team
            local total = 0
            for round = 1, 3 do
                local points = math.max(0, 16 - team - (round - 1) * 2)
                tournamentPanel.scores[round][team] = points
                total = total + points
            end
            tournamentPanel.totals[team] = total
            local pointsText = "+"..tostring(tournamentPanel.scores[3][team])
            if solo then
                table.insert(soloRows[team].columns, 1, pointsText)
            else
                table.insert(groups[team].columns, 1, pointsText)
                for _, row in ipairs(groups[team].rows) do table.insert(row.columns, 1, "") end
            end
        end
    end
    return columns, groups, tournamentPanel
end

function client.drawDebugRaceResults()
    if GetBool("game.deploy") or not GetBoolParam("debugResults", false) then return false end
    local mode = GetInt("level.rally.debugResultsPreviewMode")
    local columns, groups, tournamentPanel = client.getDebugRaceResults(mode)
    if not columns then return false end
    local winnerName = (mode == 5 or mode == 8) and GetPlayerName(groups[1].rows[1].player)
        or GetTranslatedStringByKey(groups[1].name)
    local title = GetTranslatedStringByKey("MRALLY_RESULT_WINS_RACE,"..winnerName)
    hudDrawResults("", COLOR_BLACK_TRNSP, title, columns, groups, nil,
        "loc@UI_BUTTON_CONTINUE", client.getResultFastestLapHighlight(columns, groups), tournamentPanel, true)
    return true
end

function client.getTournamentResultPanel()
    if not shared.tournament or not rallyHasTeamState() then return nil end

    local teamIds = {}
    for teamId = 1, teamCount do
        local players = teamsGetTeamPlayers(teamId)
        if players and #players > 0 then teamIds[#teamIds + 1] = teamId end
    end
    if #teamIds == 0 then return nil end
    table.sort(teamIds, function(a, b)
        local scoreA, scoreB = shared.tournamentScore[a] or 0, shared.tournamentScore[b] or 0
        if scoreA ~= scoreB then return scoreA > scoreB end
        return a < b
    end)

    local panel = {names = {}, places = {}, players = rallyIsSoloMode() and {} or nil, localRows = {}, colors = {}, scores = {}, totals = {}, round = shared.tournamentRound}
    for round = 1, TOURNAMENT_RACE_COUNT do panel.scores[round] = {} end
    local previousScore, place = nil, 0
    for i = 1, #teamIds do
        local teamId = teamIds[i]
        local score = shared.tournamentScore[teamId] or 0
        if score ~= previousScore then place, previousScore = i, score end
        local name = rallyGetTeamDisplayName(teamId)
        if type(name) == "string" and string.sub(name, 1, 4) == "loc@" then
            name = GetTranslatedStringByKey(name)
        end
        panel.names[i] = name
        panel.places[i] = place
        panel.localRows[i] = teamId == teamsGetTeamId(GetLocalPlayer())
        if panel.players then panel.players[i] = teamsGetTeamPlayers(teamId)[1] end
        local color = rallyGetUiColor(teamId)
        if not panel.players and teamId == 4 then
            -- Darken Team Yellow only in the tournament standings for highlight contrast.
            color = {184 / 255, 140 / 255, 18 / 255} -- #B88C12
        end
        panel.colors[i] = panel.players and hudGetSoloPanelColor() or {color[1], color[2], color[3]}
        for round = 1, TOURNAMENT_RACE_COUNT do
            local roundScores = shared.tournamentRoundScore[round]
            panel.scores[round][i] = roundScores and roundScores[teamId] or nil
        end
        panel.totals[i] = score
    end
    return panel
end

function client.drawTournamentIntroStandings()
    if not shared.tournament or not shared.playersReady or shared.raceStarted or shared.countdownActive
        or shared.tournamentRound <= 1 or GetBool("game.map.enabled") then return end
    local panel = client.getTournamentResultPanel()
    if not panel then return end

    local alpha = _titleAlpha or 0
    if shared.introReturnActive then
        -- Leave a clear interval before the centered countdown begins.
        local fadeTime = (shared.introReturnTime or 0) - TOURNAMENT_INTRO_COUNTDOWN_GAP
        local t = math.max(0, math.min(1, fadeTime / TOURNAMENT_INTRO_FADE_OUT_DURATION))
        alpha = alpha * t * t * (3 - 2 * t)
    end
    if alpha <= 0 then return end

    local options = {places = panel.places, players = panel.players, localRows = panel.localRows, currentRace = panel.round, totalScores = panel.totals, emptyText = "--", measureOnly = true}
    UiPush()
        local width, height = hudDrawRoundScroreBreakdown("loc@MRALLY_TOURNAMENT", panel.names,
            panel.colors, panel.scores, true, 0, nil, options)
        local margin = 40
        local bottomMargin = 80
        local scale = math.min(1, math.max(1, UiWidth() - margin * 2) / width,
            math.max(1, UiHeight() - margin - bottomMargin) / height)
        local top = UiHeight() - bottomMargin - height * scale
        UiTranslate(UiCenter(), top)
        UiScale(scale)
        UiColorFilter(1, 1, 1, alpha)
        options.measureOnly = nil
        hudDrawRoundScroreBreakdown("loc@MRALLY_TOURNAMENT", panel.names,
            panel.colors, panel.scores, true, 0, nil, options)
    UiPop()
end

function client.drawRaceResults(bannerLabel, bannerColor, title, columns, groups, continueFunction, continueLabel)
    client.stopLapTiming()

    local highlight = client.getResultFastestLapHighlight(columns, groups)
    local _, _, resultsParam = hudDrawResults(bannerLabel, bannerColor, title, columns, groups, continueFunction, continueLabel, highlight)
    if resultsParam ~= nil and resultsParam > 0 then
        client.drawLapTimerHUD(true)
    end
end
