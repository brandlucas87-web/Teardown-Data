#version 2

#include "script/include/common.lua"
#include "script/mp/lib/mp.lua"
#include "tournamentdata.lua"
#include "leveldata.lua"

local levelSelectView = "race_type"
local viewTransition = nil
local VIEW_TRANSITION_DURATION = 0.32
local VIEW_TRANSITION_DISTANCE = 32

local function easeTransition(t)
    return t * t * (3 - 2 * t)
end

local function entryNavId(entry)
    return "levelSelectCard_" .. tostring(entry.view or entry.action or entry.tournamentId or entry.trackId)
end

local quickPreviewImage = "MOD/ui/cards/fallback.png"
local trackCardMask = "ui/menu/200x200_rcorners-alpha.png"
local menuCameraOffset = Vec(1.7, 0, 0)
local CARD_GAP = 20
local CARD_START_Y = 118
local WIDE_CARD_W = 864
local TRACK_CARD_W = 200
local TRACK_COLUMNS = 4
local HEADER_DESC_Y = 74
local viewDescriptions = {
    race_type = "loc@MRALLY_SELECT_RACE_TYPE_DESC",
    quick_play = "loc@MRALLY_QUICK_PLAY_DESC",
    tournament = "loc@MRALLY_SELECT_TOURNAMENT_INFO",
    track = "loc@MRALLY_SELECT_TRACK_INFO",
}
local cardGradientImages = {
    left = "ui/common/hgradient-left-64.png",
    bottom = "ui/common/vgradient-bottom-64.png",
}

local wideCardOptions = {
    gradient = "left",
    gradientWidthFraction = 0.6,
    titleFontSize = FONT_SIZE_30,
    descFontSize = FONT_SIZE_20,
    titleX = 28,
    titleY = 54,
    descY = 98,
    titleAlign = "left top",
    textWidth = 440,
    radius = 8,
}

local raceTypeCardOptions = wideCardOptions

local trackCardOptions = {
    cropImage = true,
    gradient = "bottom",
    gradientHeightFraction = 0.4,
    titleFontSize = FONT_SIZE_22,
    titleX = TRACK_CARD_W * 0.5,
    titleY = 156,
    titleAlign = "center bottom",
    titleWrapWidth = TRACK_CARD_W - 24,
    radius = 8,
}

local raceTypeEntries = {
    {
        title = "loc@MRALLY_QUICK_PLAY",
        description = "loc@MRALLY_SELECT_QUICK_DESC",
        image = "MOD/ui/cards/race_types/quick_play.png",
        view = "quick_play",
    },
    {
        title = "loc@MRALLY_PLAY_TOURNAMENT",
        description = "loc@MRALLY_SELECT_TOURNAMENT_DESC",
        image = "MOD/ui/cards/race_types/tournament.png",
        view = "tournament",
    },
    {
        title = "loc@MRALLY_PLAY_SINGLE_TRACK",
        description = "loc@MRALLY_SELECT_TRACK_DESC",
        image = "MOD/ui/cards/race_types/single_track.png",
        view = "track",
    },
}

local quickPlayEntries = {
    {
        title = "loc@MRALLY_TRACK",
        description = "loc@MRALLY_QUICK_TRACK_DESC",
        image = "MOD/ui/cards/quick_play/random_track.png",
        action = "quick_race",
    },
    {
        title = "loc@MRALLY_TOURNAMENT",
        description = "loc@MRALLY_QUICK_TOURNAMENT_DESC",
        image = "MOD/ui/cards/quick_play/random_tournament.png",
        action = "quick_tournament",
    },
}

local tournamentEntries = {
    {
        title = "loc@MRALLY_CUP_WOO_RALLY",
        description = "loc@MRALLY_CUP_WOO_RALLY_DESC",
        image = "MOD/ui/cards/tournaments/woo_rally.png",
        tournamentId = 1,
    },
    {
        title = "loc@MRALLY_CUP_GUBBGRILL",
        description = "loc@MRALLY_CUP_GUBBGRILL_DESC",
        image = "MOD/ui/cards/tournaments/gubbgrill.png",
        tournamentId = 2,
    },
}

local preferredTrackOrder = {
    "woodways",
    "quarry",
    "woocircut",
    "driftwood",
    "junkyard",
    "frozenlake",
    "figureeigth",
    "monsterwood",
}

function server.init()
    hudInit(true)
    spawnInit()
    spawnSetRespawnTime(2.0)
end

local function drawImageCardButton(entry, width, height, options)
    options = options or {}

    local pressed = false
    local radius = options.radius or 4
    local gradient = options.gradient
    local titleFontSize = options.titleFontSize or FONT_SIZE_30
    local descFontSize = options.descFontSize or FONT_SIZE_20
    local titleX = options.titleX or 20
    local titleY = options.titleY or (entry.description and 24 or height * 0.5)
    local titleAlign = options.titleAlign or "left middle"
    local descY = options.descY or (titleY + 28)
    local textW = options.textWidth or (width * 0.46)

    UiPush()
        UiAlign("left top")
        local navId = UiNavGroupBegin(entryNavId(entry))
        UiNavGroupSize(width, height)
        local focused = UiReceivesInput() and (UiIsMouseInRect(width, height) or UiIsComponentInFocus(navId))

        UiPush()
            local imageBrightness = focused and 0.8 or 1
            UiColor(imageBrightness, imageBrightness, imageBrightness, 1)
            local image = entry.image or quickPreviewImage
            local imageW, imageH = UiGetImageSize(image)
            if options.cropImage and imageW > 0 and imageH > 0 then
                local scale = math.max(width / imageW, height / imageH)
                local cropW = math.min(imageW, math.floor(width / scale + 0.5))
                local cropH = math.min(imageH, math.floor(height / scale + 0.5))
                local cropX = math.floor((imageW - cropW) * 0.5)
                local cropY = math.floor((imageH - cropH) * 0.5)
                UiScale(width / cropW, height / cropH)
                UiImageAlpha(image, trackCardMask,
                    cropX, cropY, cropX + cropW, cropY + cropH, 0, 0, 200, 200)
            else
                UiFillImage(image)
                UiRoundedRect(width, height, radius)
            end
        UiPop()

        if gradient and cardGradientImages[gradient] then
            UiPush()
                UiColor(0, 0, 0, options.gradientAlpha or 0.86)
                if gradient == "bottom" then
                    local gradientW, gradientH = UiGetImageSize(cardGradientImages[gradient])
                    local sourceHeight = math.floor(gradientH / (options.gradientHeightFraction or 1) + 0.5)
                    -- Sampling above the texture clamps to its transparent top edge.
                    -- Use the image's mask and bounds so the overlay reaches the same edges.
                    UiScale(width / gradientW, height / sourceHeight)
                    UiImageAlpha(cardGradientImages[gradient], trackCardMask,
                        0, gradientH - sourceHeight, gradientW, gradientH, 0, 0, 200, 200)
                else
                    UiFillImage(cardGradientImages[gradient])
                    UiRoundedRect(width * (options.gradientWidthFraction or 1), height, radius)
                end
            UiPop()
        end

        UiPush()
            UiTranslate(titleX, titleY)
            UiAlign(titleAlign)
            UiFont(FONT_BOLD, titleFontSize)
            UiColor(focused and COLOR_YELLOW or COLOR_WHITE)
            if options.titleWrapWidth then
                UiWordWrap(options.titleWrapWidth)
            end
            UiText(entry.title)

            if entry.description then
                UiTranslate(0, descY - titleY)
                UiFont(FONT_MEDIUM, descFontSize)
                UiColor(1, 1, 1, 0.9)
                UiWordWrap(textW)
                UiText(entry.description)
            end
        UiPop()

        if focused then
            UiPush()
                UiColor(COLOR_YELLOW)
                UiRoundedRectOutline(width, height, radius, 2)
            UiPop()
        end

        UiPush()
            UiButtonImageBox("ui/common/box-solid-10.png", 8, 8, 0, 0, 0, 0)
            UiButtonHoverColor(1, 1, 1, 0)
            UiButtonPressColor(1, 1, 1, 0)
            pressed = UiBlankButton(width, height) and UiReceivesInput()
        UiPop()
        UiNavGroupEnd()
    UiPop()

    if pressed then
        UiSound("ui/common/click.ogg")
    end

    return pressed
end

local function drawBackButton(width)
    return uiDrawSecondaryButton("loc@UI_BUTTON_BACK", width)
end

local function shouldShowDebugTracks()
    return not GetBool("game.deploy")
end

local function getSingleTrackEntries()
    local entries = {}
    local used = {}
    local debugEntries = {}

    for _, id in ipairs(preferredTrackOrder) do
        local level = levelData[id]
        if level and not level.debug then
            table.insert(entries, {
                title = level.name,
                image = level.image,
                trackId = id,
            })
            used[id] = true
        end
    end

    local remaining = {}
    for id, level in pairs(levelData) do
        if not used[id] and not level.debug then
            table.insert(remaining, id)
        elseif level.debug and shouldShowDebugTracks() then
            table.insert(debugEntries, id)
        end
    end
    table.sort(remaining)
    table.sort(debugEntries)

    for _, id in ipairs(remaining) do
        local level = levelData[id]
        table.insert(entries, {
            title = level.name,
            image = level.image,
            trackId = id,
        })
    end

    for _, id in ipairs(debugEntries) do
        local level = levelData[id]
        table.insert(entries, {
            title = level.name,
            image = level.image,
            trackId = id,
        })
    end

    return entries
end

local function changeLevelSelectView(view)
    if viewTransition or view == levelSelectView then return end

    local focusEntry
    if view == "race_type" then
        focusEntry = {view = levelSelectView}
    elseif view == "quick_play" then
        focusEntry = quickPlayEntries[1]
    elseif view == "tournament" then
        focusEntry = tournamentEntries[1]
    else
        focusEntry = getSingleTrackEntries()[1]
    end

    viewTransition = {
        from = levelSelectView,
        elapsed = 0,
        direction = view == "race_type" and -1 or 1,
        focusId = focusEntry and entryNavId(focusEntry),
    }
    levelSelectView = view
end

local function activateLevelSelectEntry(entry)
    if viewTransition then return end
    if entry.view then
        changeLevelSelectView(entry.view)
    elseif entry.action == "quick_race" then
        ServerCall("server.quickRace")
    elseif entry.action == "quick_tournament" then
        ServerCall("server.quickTournament")
    elseif entry.tournamentId then
        ServerCall("server.startTournament", entry.tournamentId)
    elseif entry.trackId then
        local level = levelData[entry.trackId]
        ServerCall("server.startLevel", entry.trackId, level.file)
    end
end

local function getCardStartY(panelW, description)
    if not description then return CARD_START_Y end

    UiPush()
        UiFont(FONT_MEDIUM, FONT_SIZE_20)
        UiWordWrap(panelW - CARD_GAP * 2)
        local _, textH = UiGetTextSize(description)
    UiPop()

    return math.max(CARD_START_Y, HEADER_DESC_Y + textH + CARD_GAP)
end

local function drawCardListView(config)
    UiPush()
        UiTranslate(config.panelW * 0.5, 30)
        UiAlign("center top")
        UiFont(FONT_BOLD, FONT_SIZE_30)
        UiColor(COLOR_WHITE)
        UiText(config.title)

        if config.description then
            UiTranslate(0, HEADER_DESC_Y - 30)
            UiFont(FONT_MEDIUM, FONT_SIZE_20)
            UiColor(1, 1, 1, 0.85)
            UiWordWrap(config.panelW - CARD_GAP * 2)
            UiText(config.description)
        end
    UiPop()

    local selected = nil
    local cardW = config.cardW or 864
    local cardH = config.cardH or 168
    local columns = config.columns or 1
    local columnGap = config.columnGap or config.gap or CARD_GAP
    local rowGap = config.rowGap or config.gap or CARD_GAP
    local cardOptions = config.cardOptions or {}
    local gridW = cardW * columns + columnGap * (columns - 1)
    local startX = (config.panelW - gridW) * 0.5
    local rows = math.max(1, math.ceil(#config.entries / columns))
    local cardStartY = config.cardStartY or getCardStartY(config.panelW, config.description)

    for i, entry in ipairs(config.entries) do
        local column = (i - 1) % columns
        local row = math.floor((i - 1) / columns)

        UiPush()
            UiTranslate(startX + column * (cardW + columnGap), cardStartY + row * (cardH + rowGap))
            if drawImageCardButton(entry, cardW, cardH, cardOptions) then
                selected = entry
            end
        UiPop()
    end

    if config.showBackButton then
        local backY = cardStartY + rows * cardH + (rows - 1) * rowGap + (config.backOffsetY or rowGap)
        UiTranslate(startX, backY)
        if (drawBackButton(config.backW or 200) or InputPressed("menu_cancel")) and UiReceivesInput() then
            changeLevelSelectView("race_type")
        end
    end

    if selected then
        activateLevelSelectEntry(selected)
    end
end

local function drawRaceTypeView(panelW)
    drawCardListView({
        panelW = panelW,
        title = "loc@MRALLY_SELECT_RACE_TYPE",
        description = viewDescriptions.race_type,
        entries = raceTypeEntries,
        cardOptions = raceTypeCardOptions,
    })
end

local function drawSubmenuCardList(panelW, title, description, entries, cardConfig)
    cardConfig = cardConfig or {}

    drawCardListView({
        panelW = panelW,
        title = title,
        description = description,
        entries = entries,
        cardW = cardConfig.cardW,
        cardH = cardConfig.cardH,
        columns = cardConfig.columns,
        columnGap = cardConfig.columnGap,
        rowGap = cardConfig.rowGap,
        cardOptions = cardConfig.cardOptions,
        showBackButton = true,
        backW = 200,
    })
end

local function drawQuickPlayView(panelW)
    drawSubmenuCardList(panelW, "loc@MRALLY_QUICK_PLAY", viewDescriptions.quick_play, quickPlayEntries, {
        cardOptions = wideCardOptions,
    })
end

local function drawTournamentView(panelW)
    drawSubmenuCardList(panelW, "loc@MRALLY_SELECT_TOURNAMENT", viewDescriptions.tournament, tournamentEntries, {
        cardOptions = wideCardOptions,
    })
end

local function drawTrackView(panelW)
    drawSubmenuCardList(panelW, "loc@MRALLY_SELECT_TRACK", viewDescriptions.track, getSingleTrackEntries(), {
        cardW = TRACK_CARD_W,
        columns = TRACK_COLUMNS,
        cardOptions = trackCardOptions,
    })
end

local function getLevelSelectPanelHeight(view, panelW)
    local cardStartY = getCardStartY(panelW, viewDescriptions[view])
    local cardH = 168
    local rowGap = CARD_GAP
    local backH = 40
    local rows = 2

    if view == "race_type" then
        rows = 3
        return cardStartY + rows * cardH + (rows - 1) * rowGap + rowGap
    end

    if view == "track" then
        rows = math.ceil(#getSingleTrackEntries() / TRACK_COLUMNS)
    end

    return cardStartY + rows * cardH + (rows - 1) * rowGap + rowGap + backH + rowGap
end

local function drawLevelSelect(dt)
    local panelW = WIDE_CARD_W + CARD_GAP * 2
    local anchorPanelH = 0
    for view in pairs(viewDescriptions) do
        anchorPanelH = math.max(anchorPanelH, getLevelSelectPanelHeight(view, panelW))
    end
    local panelH = getLevelSelectPanelHeight(levelSelectView, panelW)
    local visibleView = levelSelectView
    local contentAlpha, contentOffset = 1, 0
    if viewTransition then
        viewTransition.elapsed = math.min(VIEW_TRANSITION_DURATION, viewTransition.elapsed + dt)
        local t = viewTransition.elapsed / VIEW_TRANSITION_DURATION
        local fromH = getLevelSelectPanelHeight(viewTransition.from, panelW)
        panelH = fromH + (panelH - fromH) * easeTransition(t)

        -- Fade out before revealing the next page, keeping overlapping text out of the transition.
        if t < 0.5 then
            local progress = easeTransition(t * 2)
            visibleView = viewTransition.from
            contentAlpha = 1 - progress
            contentOffset = -viewTransition.direction * VIEW_TRANSITION_DISTANCE * progress
        else
            local progress = easeTransition((t - 0.5) * 2)
            contentAlpha = progress
            contentOffset = viewTransition.direction * VIEW_TRANSITION_DISTANCE * (1 - progress)
        end

        if t == 1 then
            if viewTransition.focusId and LastInputDevice() == UI_DEVICE_GAMEPAD then
                UiForceFocus(viewTransition.focusId)
            end
            viewTransition = nil
        end
    end
    local scale = math.min(1, (UiWidth() - 32) / panelW, (UiHeight() - 32) / anchorPanelH)

    UiPush()
        UiTranslate(UiCenter(), UiMiddle() - anchorPanelH * scale * 0.5)
        UiScale(scale)
        UiTranslate(-panelW * 0.5, 0)
        UiAlign("left top")
        UiMakeInteractive()
        UiColor(0, 0, 0, 0.78)
        UiRoundedRect(panelW, panelH, 16)

        UiPush()
        UiClipRect(panelW, panelH)
        UiTranslate(contentOffset, 0)
        UiColorFilter(1, 1, 1, contentAlpha)
        if viewTransition then
            UiDisableInput()
            UiNavSkipUpdate()
        end
        UiNavGroupBegin(visibleView)
        if visibleView == "quick_play" then
            drawQuickPlayView(panelW)
        elseif visibleView == "tournament" then
            drawTournamentView(panelW)
        elseif visibleView == "track" then
            drawTrackView(panelW)
        else
            drawRaceTypeView(panelW)
        end
        UiNavGroupEnd()
        UiPop()
    UiPop()
end

function client.tick(dt)
    SetBool("game.disablemap", true)
    hudTick(dt)

    if IsPlayerHost(GetLocalPlayer()) then
        local camera = GetPlayerCameraTransform(GetLocalPlayer())
        camera.pos = TransformToParentPoint(camera, menuCameraOffset)
        SetCameraTransform(camera)
        SetCameraDof(0, 0)
    end
end

function client.draw(dt)
    UiWindow(UiWidth(), UiHeight())

    if LastInputDevice() == UI_DEVICE_GAMEPAD then
        UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
    end

    hudDrawPlayerWorldMarkers(GetAllPlayers(), false, 9999.0, COLOR_WHITE)

    if IsPlayerHost(GetLocalPlayer()) then
        drawLevelSelect(dt)
        if not GetBool("game.deploy") then
            UiPush()
                UiTranslate(20, UiHeight() - 60)
                UiAlign("left top")
                if uiDrawSecondaryButton("Reset Progress (DEBUG)", 300) then
                    ClearKey("savegame.mod.playerstats")
                    ClearKey("savegame.mod.laptimes")
                end
            UiPop()
        end
    end
end

function server.startLevel(id, file)
    ClearKey("savegame.mod.tournament")
    ClearKey("savegame.mod.user")

    if levelData[id] then
        SetString("savegame.mod.trackName", levelData[id].name)
    end
    StartLevel(id .. "_rally", file, "rally")
end

function server.startTournament(id)
    ClearKey("savegame.mod.tournament")
    ClearKey("savegame.mod.user")
    SetBool("savegame.mod.tournament", true)
    SetBool("savegame.mod.tournament.hudSetup", false)
    SetInt("savegame.mod.tournament.id", id)
    SetInt("savegame.mod.tournament.trackIndex", 1)

    local firstTrackId = tournamentData[id][1]
    local firstTrack = levelData[firstTrackId]
    SetString("savegame.mod.trackName", firstTrack.name)
    StartLevel(firstTrackId .. "_rally", firstTrack.file, "rally")
end

function server.quickRace()
    local ids = {}
    for id, level in pairs(levelData) do
        if not level.debug then
            table.insert(ids, id)
        end
    end

    local id = ids[math.random(#ids)]
    local level = levelData[id]

    ClearKey("savegame.mod.tournament")
    ClearKey("savegame.mod.user")
    SetString("savegame.mod.trackName", level.name)
    StartLevel(id .. "_rally", level.file, "rally")
end

function server.quickTournament()
    ClearKey("savegame.mod.tournament")
    ClearKey("savegame.mod.user")

    local randomLevels = getRandomLevelIds()

    SetString("savegame.mod.tournament.quicktournament", table.concat(randomLevels, ", "))
    SetBool("savegame.mod.tournament", true)
    SetBool("savegame.mod.tournament.hudSetup", false)
    SetInt("savegame.mod.tournament.id", 0)
    SetInt("savegame.mod.tournament.trackIndex", 1)

    local firstTrackId = randomLevels[1]
    local firstTrack = levelData[firstTrackId]
    SetString("savegame.mod.trackName", firstTrack.name)
    StartLevel(firstTrackId .. "_rally", firstTrack.file, "rally")
end

function getRandomLevelIds(count)
    count = count or 4

    local keys = {}
    for id, level in pairs(levelData) do
        if not level.debug then
            table.insert(keys, id)
        end
    end

    for i = #keys, 2, -1 do
        local j = math.random(i)
        keys[i], keys[j] = keys[j], keys[i]
    end

    local result = {}
    for i = 1, math.min(count, #keys) do
        table.insert(result, keys[i])
    end

    return result
end

-- GG, you found it! /ONSVRG
local buttons = {
    menu_up = "U",
    menu_down = "D",
    menu_left = "L",
    menu_right = "R",
    scroll_up = "U",
    scroll_down = "D",
    tool_group_prev = "L",
    tool_group_next = "R",
    interact = "X",
    mmb = "Y",
    flashlight = "Y",
    vehicle_action = "Y",
}

local seq = {}
local inputstring = ""

function server.tick(dt)
    spawnTick(dt)

    local key = InputLastPressedKey()
    if key ~= "" then
        inputstring = (inputstring .. key):sub(-3)
        if inputstring == "LEE" or inputstring == "WOO" then
            server.startHiddenLevel(inputstring)
        end
    end

    for input, char in pairs(buttons) do
        if InputPressed(input) then
            seq[#seq + 1] = char
            if #seq > 10 then
                table.remove(seq, 1)
            end

            local code = table.concat(seq)
            if code == "UUDDLRLRXY" then
                server.startHiddenLevel("LEE")
            elseif code == "UUDDLRLRYX" then
                server.startHiddenLevel("WOO")
            end
            break
        end
    end
end

function server.startHiddenLevel(str)
    ClearKey("savegame.mod.tournament")
    ClearKey("savegame.mod.user")

    if str == "LEE" then
        SetString("savegame.mod.trackName", "loc@MRALLY_TRACK_LEE_CHEMICALS")
        StartLevel("landmark_rally", "MOD/landmark.xml", "rally")
    elseif str == "WOO" then
        SetString("savegame.mod.trackName", "loc@MRALLY_TRACK_WOO_RACING_RING")
        StartLevel("woo_rally", "MOD/woo.xml", "rally")
    end
end
