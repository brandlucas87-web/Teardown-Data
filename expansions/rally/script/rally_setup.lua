local rallySetup = {
    initiated = false,
    sliderDirection = 0,
    sliderNextRepeat = 0,
    exitElapsed = nil,
    completed = false
}

local RALLY_SETUP_REPEAT_DELAY = 0.5
local RALLY_SETUP_REPEAT_INTERVAL = 0.05
local RALLY_SETUP_EXIT_DURATION = 0.25
local RALLY_SETUP_EXIT_SCALE = 0.94

local RALLY_SETUP_PADDING = 20
local RALLY_SETUP_CARD_GAP = 20
local RALLY_SETUP_CARD_W = 422
local RALLY_SETUP_CARD_H = 168
local RALLY_SETUP_CARD_RADIUS = 8
local RALLY_SETUP_GRID_COLS = 2
local RALLY_SETUP_GRID_ROWS = 2
local RALLY_SETUP_HEADER_H = 72
local RALLY_SETUP_FOOTER_GAP = 20
local RALLY_SETUP_BUTTON_H = 40
local RALLY_SETUP_BUTTON_W = 240
local RALLY_SETUP_POWERUPS_GAP = 20
local RALLY_SETUP_TOGGLE_ROW_H = 116
local RALLY_SETUP_CONTROL_W = 412
local RALLY_SETUP_TOGGLE_H = 34
local RALLY_SETUP_DURATION_H = 94
local RALLY_SETUP_SLIDER_H = 34
local RALLY_SETUP_SLIDER_LABEL_W = 96
local RALLY_SETUP_CONTENT_W = RALLY_SETUP_CARD_W * RALLY_SETUP_GRID_COLS + RALLY_SETUP_CARD_GAP * (RALLY_SETUP_GRID_COLS - 1)
local RALLY_SETUP_GRID_H = RALLY_SETUP_CARD_H * RALLY_SETUP_GRID_ROWS + RALLY_SETUP_CARD_GAP * (RALLY_SETUP_GRID_ROWS - 1)
local RALLY_SETUP_CONTENT_H = RALLY_SETUP_HEADER_H + RALLY_SETUP_GRID_H + RALLY_SETUP_POWERUPS_GAP + RALLY_SETUP_TOGGLE_ROW_H * 2 + RALLY_SETUP_DURATION_H + RALLY_SETUP_FOOTER_GAP + RALLY_SETUP_BUTTON_H
local RALLY_SETUP_PANEL_W = RALLY_SETUP_CONTENT_W + RALLY_SETUP_PADDING * 2
local RALLY_SETUP_PANEL_H = RALLY_SETUP_CONTENT_H + RALLY_SETUP_PADDING * 2
local RALLY_SETUP_MODE_KEY = "savegame.mod.settings.checkpointlogic"
local RALLY_SETUP_POWERUPS_KEY = "savegame.mod.settings.powerups"
local RALLY_SETUP_TOOLS_KEY = "savegame.mod.settings.tools"
local RALLY_SETUP_TIME_KEY = "savegame.mod.settings.time"
local RALLY_SETUP_CARD_SELECTED_COLOR = {80 / 255, 60 / 255, 24 / 255, 1}
local RALLY_SETUP_CARD_SELECTED_TINT = {1, 0.8, 0.4, 1}

local function rallySetupFindItem(settings, key)
    if settings == nil then return nil end

    for i = 1, #settings do
        local group = settings[i]
        for j = 1, #group.items do
            if group.items[j].key == key then
                return group.items[j]
            end
        end
    end

    return nil
end

local function rallySetupSetSettingValue(item, value)
    if item == nil then return end

    local valid = false
    if item.options then
        for i = 1, #item.options do
            if item.options[i].value == value then
                valid = true
                break
            end
        end
    else
        valid = value >= item.min and value <= item.max
            and (value - item.min) % item.step == 0
    end

    -- Persist values, so changing the option order cannot change saved settings.
    SetFloat(item.key, valid and value or item.default)
end

local function rallySetupDrawPanel()
    UiPush()
        UiAlign("left top")
        UiColor(0.035, 0.035, 0.035, 0.96)
        UiRoundedRect(RALLY_SETUP_PANEL_W, RALLY_SETUP_PANEL_H, 16)
    UiPop()
end

local function rallySetupEnsureDefaults(settings)
    if settings == nil or rallySetup.initiated then return end

    for i = 1, #settings do
        local group = settings[i]
        for j = 1, #group.items do
            local item = group.items[j]
            local value = item.default
            if HasKey(item.key) then
                value = GetFloat(item.key)
            end
            rallySetupSetSettingValue(item, value)
        end
    end

    rallySetup.initiated = true
end

local function rallySetupGetModeEntries()
    return {
        {
            title = "loc@MRALLY_MODE_TEAM",
            description = "loc@MRALLY_SETUP_MODE_TEAM_DESC",
            image = "MOD/ui/cards/modes/team.png",
            value = CHECKPOINT_LOGIC_TEAM
        },
        {
            title = "loc@MRALLY_MODE_DESIGNATED_DRIVER",
            description = "loc@MRALLY_SETUP_MODE_DRIVER_DESC",
            image = "MOD/ui/cards/modes/designated_driver.png",
            value = CHECKPOINT_LOGIC_DESIGNATED_DRIVER
        },
        {
            title = "loc@MRALLY_MODE_WEAKEST_LINK",
            description = "loc@MRALLY_SETUP_MODE_WEAKEST_DESC",
            image = "MOD/ui/cards/modes/weakest_link.png",
            value = CHECKPOINT_LOGIC_WEAKEST_LINK
        },
        {
            title = "loc@MRALLY_MODE_SOLO",
            description = "loc@MRALLY_SETUP_MODE_SOLO_DESC",
            image = "MOD/ui/cards/modes/solo.png",
            value = CHECKPOINT_LOGIC_SOLO
        }
    }
end

local function rallySetupDrawModeCard(entry, selected)
    local pressed = false
    local pad = RALLY_SETUP_PADDING
    local navId = UiNavGroupBegin("rallySetupMode" .. entry.value)
    UiNavGroupSize(RALLY_SETUP_CARD_W, RALLY_SETUP_CARD_H)
    local focused = UiReceivesInput() and (UiIsMouseInRect(RALLY_SETUP_CARD_W, RALLY_SETUP_CARD_H) or UiIsComponentInFocus(navId))

    UiPush()
        UiAlign("left top")
        UiColor(selected and RALLY_SETUP_CARD_SELECTED_TINT or COLOR_WHITE)
        UiFillImage(entry.image)
        UiRoundedRect(RALLY_SETUP_CARD_W, RALLY_SETUP_CARD_H, RALLY_SETUP_CARD_RADIUS)
    UiPop()

    UiPush()
        UiAlign("left top")
        UiTranslate(pad, pad)
        UiFont(FONT_BOLD, FONT_SIZE_22)
        UiColor(focused and COLOR_YELLOW or COLOR_WHITE)
        UiText(entry.title)
    UiPop()

    UiPush()
        UiAlign("left top")
        UiTranslate(pad, 54)
        UiFont(FONT_MEDIUM, FONT_SIZE_18)
        UiColor(1, 1, 1, 0.9)
        UiWordWrap(RALLY_SETUP_CARD_W - pad * 2)
        UiText(entry.description)
    UiPop()

    if focused then
        UiPush()
            UiAlign("left top")
            UiColor(COLOR_YELLOW)
            UiRoundedRectOutline(RALLY_SETUP_CARD_W, RALLY_SETUP_CARD_H, RALLY_SETUP_CARD_RADIUS, 2)
        UiPop()
    end

    UiPush()
        UiAlign("left top")
        UiButtonImageBox("ui/common/box-solid-10.png", 8, 8, 0, 0, 0, 0)
        UiButtonHoverColor(1, 1, 1, 0)
        UiButtonPressColor(1, 1, 1, 0)
        pressed = UiBlankButton(RALLY_SETUP_CARD_W, RALLY_SETUP_CARD_H) and UiReceivesInput()
    UiPop()

    UiNavGroupEnd()
    navigationAddItem(navId)
    if focused then
        navigationMakeLastItemFocused()
    end

    if pressed then
        UiSound("ui/common/click.ogg")
    end

    return pressed
end

local function rallySetupDrawModes(settings)
    local modeItem = rallySetupFindItem(settings, RALLY_SETUP_MODE_KEY)
    local selectedValue = GetFloat(RALLY_SETUP_MODE_KEY)
    local entries = rallySetupGetModeEntries()

    UiPush()
        UiAlign("left top")
        UiFont(FONT_BOLD, FONT_SIZE_22)
        UiColor(COLOR_WHITE)
        UiText("loc@MRALLY_SETUP_MODES")
    UiPop()

    UiTranslate(0, 34)

    for i = 1, #entries do
        local entry = entries[i]
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)

        UiPush()
            UiAlign("left top")
            UiTranslate(col * (RALLY_SETUP_CARD_W + RALLY_SETUP_CARD_GAP), row * (RALLY_SETUP_CARD_H + RALLY_SETUP_CARD_GAP))
            if rallySetupDrawModeCard(entry, selectedValue == entry.value) then
                rallySetupSetSettingValue(modeItem, entry.value)
                selectedValue = entry.value
            end
        UiPop()
    end
end

local function rallySetupDrawToggleSegmentFill(width, height, radius, side)
    local overdraw = radius

    UiPush()
        UiAlign("left top")
        UiClipRect(width, height)
        if side == "left" then
            UiRoundedRect(width + overdraw, height, radius)
        elseif side == "right" then
            UiTranslate(-overdraw, 0)
            UiRoundedRect(width + overdraw, height, radius)
        else
            UiRoundedRect(width, height, radius)
        end
    UiPop()
end

local function rallySetupDrawToggleSegmentOutline(width, height, radius, thickness, side)
    UiPush()
        UiAlign("left top")
        UiClipRect(width, height)
        -- Extend the inner rounded corners beyond the clip, then close that edge.
        if side == "left" then
            UiRoundedRectOutline(width + radius, height, radius, thickness)
            UiTranslate(width - thickness, 0)
            UiRect(thickness, height)
        elseif side == "right" then
            UiPush()
                UiTranslate(-radius, 0)
                UiRoundedRectOutline(width + radius, height, radius, thickness)
            UiPop()
            UiRect(thickness, height)
        else
            UiRoundedRectOutline(width, height, radius, thickness)
        end
    UiPop()
end

local function rallySetupDrawToggleSegment(label, width, height, active, side, navName)
    local pressed = false
    local navId = UiNavGroupBegin(navName)
    UiNavGroupSize(width, height)
    local focused = UiReceivesInput() and (UiIsMouseInRect(width, height) or UiIsComponentInFocus(navId))

    if active then
        UiPush()
            UiAlign("left top")
            UiColor(RALLY_SETUP_CARD_SELECTED_COLOR[1], RALLY_SETUP_CARD_SELECTED_COLOR[2], RALLY_SETUP_CARD_SELECTED_COLOR[3], 1)
            rallySetupDrawToggleSegmentFill(width, height, 6, side)
        UiPop()
    end

    UiPush()
        UiAlign("center middle")
        UiTranslate(width * 0.5, height * 0.5)
        UiFont(FONT_MEDIUM, FONT_SIZE_20)
        UiColor(focused and COLOR_YELLOW or COLOR_WHITE)
        UiText(label)
    UiPop()

    if focused then
        UiPush()
            UiAlign("left top")
            UiColor(COLOR_YELLOW)
            rallySetupDrawToggleSegmentOutline(width, height, 6, 2, side)
        UiPop()
    end

    UiPush()
        UiAlign("left top")
        UiButtonImageBox("ui/common/box-solid-10.png", 8, 8, 0, 0, 0, 0)
        UiButtonHoverColor(1, 1, 1, 0)
        UiButtonPressColor(1, 1, 1, 0)
        pressed = UiBlankButton(width, height) and UiReceivesInput()
    UiPop()

    UiNavGroupEnd()
    navigationAddItem(navId)
    if focused then
        navigationMakeLastItemFocused()
    end

    if pressed then
        UiSound("ui/common/click.ogg")
    end

    return pressed
end

local function rallySetupDrawSettingText(title, description, width, rowHeight)
    UiPush()
        UiAlign("left top")
        UiWordWrap(width)
        UiFont(FONT_BOLD, FONT_SIZE_22)
        local _, titleH = UiGetTextSize(title)
        UiFont(FONT_MEDIUM, FONT_SIZE_18)
        local _, descriptionH = UiGetTextSize(description)
        local gap = 10
        UiTranslate(0, (rowHeight - titleH - gap - descriptionH) * 0.5)

        UiFont(FONT_BOLD, FONT_SIZE_22)
        UiColor(COLOR_WHITE)
        UiText(title)

        UiTranslate(0, titleH + gap)
        UiFont(FONT_MEDIUM, FONT_SIZE_18)
        UiColor(1, 1, 1, 0.9)
        UiText(description)
    UiPop()
end

local function rallySetupDrawToggleSetting(settings, key, offValue, onValue)
    local item = rallySetupFindItem(settings, key)
    if item == nil then return end
    local value = GetFloat(key)
    local segmentW = RALLY_SETUP_CONTROL_W * 0.5

    UiPush()
        UiAlign("left top")
        UiColor(1, 1, 1, 0.35)
        UiRect(RALLY_SETUP_CONTENT_W, 2)
    UiPop()

    local rowHeight = RALLY_SETUP_TOGGLE_ROW_H
    rallySetupDrawSettingText(item.label, item.info,
        RALLY_SETUP_CONTENT_W - RALLY_SETUP_CONTROL_W - RALLY_SETUP_CARD_GAP, rowHeight)

    UiPush()
        UiAlign("left top")
        UiTranslate(RALLY_SETUP_CONTENT_W - RALLY_SETUP_CONTROL_W, (rowHeight - RALLY_SETUP_TOGGLE_H) * 0.5)
        UiColor(0.12, 0.12, 0.12, 1)
        UiRoundedRect(RALLY_SETUP_CONTROL_W, RALLY_SETUP_TOGGLE_H, 6)

        UiPush()
            UiAlign("left top")
            if rallySetupDrawToggleSegment("loc@MRALLY_OFF", segmentW, RALLY_SETUP_TOGGLE_H, value == offValue, "left", key .. ".off") then
                rallySetupSetSettingValue(item, offValue)
                value = offValue
            end
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate(segmentW, 0)
            if rallySetupDrawToggleSegment("loc@MRALLY_ON", segmentW, RALLY_SETUP_TOGGLE_H, value == onValue, "right", key .. ".on") then
                rallySetupSetSettingValue(item, onValue)
                value = onValue
            end
        UiPop()
    UiPop()
end

local function rallySetupSliderInput(focused)
    local direction = 0
    local vertical = InputDown("menu_up") or InputDown("menu_down")
        or InputPressed("menu_up") or InputPressed("menu_down")
        or InputDown("uparrow") or InputDown("downarrow")
    if focused and not vertical then
        local left = InputDown("menu_left") or InputDown("leftarrow")
            or InputPressed("menu_left") or InputPressed("leftarrow")
        local right = InputDown("menu_right") or InputDown("rightarrow")
            or InputPressed("menu_right") or InputPressed("rightarrow")
        if left ~= right then direction = left and -1 or 1 end
    end

    if direction == 0 then
        rallySetup.sliderDirection = 0
        rallySetup.sliderNextRepeat = 0
        return 0
    end

    -- Keep horizontal navigation captured during the delay and at the limits too.
    UiNavSkipUpdate()
    local now = GetTime()
    if direction ~= rallySetup.sliderDirection then
        rallySetup.sliderDirection = direction
        rallySetup.sliderNextRepeat = now + RALLY_SETUP_REPEAT_DELAY
        return direction
    elseif now >= rallySetup.sliderNextRepeat then
        rallySetup.sliderNextRepeat = now + RALLY_SETUP_REPEAT_INTERVAL
        return direction
    end
    return 0
end

local function rallySetupDrawDurationSlider(timeItem)
    if timeItem == nil then return end

    local currentValue = GetFloat(RALLY_SETUP_TIME_KEY)
    local currentIdx = (currentValue - timeItem.min) / timeItem.step + 1
    local navId = UiNavGroupBegin()
    UiNavGroupSize(RALLY_SETUP_CONTROL_W, RALLY_SETUP_SLIDER_H)
    local focused = UiReceivesInput() and (UiIsMouseInRect(RALLY_SETUP_CONTROL_W, RALLY_SETUP_SLIDER_H) or UiIsComponentInFocus(navId))

    UiPush()
        UiAlign("left top")
        UiColor(0.12, 0.12, 0.12, 1)
        UiRoundedRect(RALLY_SETUP_CONTROL_W, RALLY_SETUP_SLIDER_H, 6)
    UiPop()

    UiPush()
        UiAlign("left middle")
        UiTranslate(18, RALLY_SETUP_SLIDER_H * 0.5)
        UiFont(FONT_BOLD, FONT_SIZE_20)
        UiColor(focused and COLOR_YELLOW or COLOR_WHITE)
        UiText(string.format("%02d:%02d", math.floor(currentValue / 60), currentValue % 60))
    UiPop()

    local dotCount = math.floor((timeItem.max - timeItem.min) / timeItem.step) + 1
    local trackX = RALLY_SETUP_SLIDER_LABEL_W + 4
    local trackW = RALLY_SETUP_CONTROL_W - trackX - 18
    local y = RALLY_SETUP_SLIDER_H * 0.5
    local stepW = trackW / math.max(1, dotCount - 1)
    local dotSize = math.min(8, stepW * 0.6)
    local thumbW = math.min(8, stepW * 0.9)

    for i = 1, dotCount do
        local t = dotCount == 1 and 0 or (i - 1) / (dotCount - 1)
        local x = trackX + t * trackW

        UiPush()
            UiAlign("center middle")
            UiTranslate(x, y)
            if i <= currentIdx then
                UiColor(focused and COLOR_YELLOW or COLOR_WHITE)
            else
                UiColor(1, 1, 1, 0.45)
            end
            if i == currentIdx then
                UiRoundedRect(thumbW, 24, thumbW * 0.5)
            else
                UiRoundedRect(dotSize, dotSize, dotSize * 0.5)
            end
        UiPop()
    end

    local step = rallySetupSliderInput(focused)
    if focused then
        local changedIdx = clamp(currentIdx + step, 1, dotCount)

        if InputDown("lmb") and UiIsMouseInRect(RALLY_SETUP_CONTROL_W, RALLY_SETUP_SLIDER_H) then
            local mx = UiGetMousePos()
            local t = clamp((mx - trackX) / trackW, 0, 1)
            changedIdx = clamp(math.floor(t * (dotCount - 1) + 1.5), 1, dotCount)
        end

        if changedIdx ~= currentIdx then
            rallySetupSetSettingValue(timeItem, timeItem.min + (changedIdx - 1) * timeItem.step)
            UiSound("ui/common/click.ogg")
        end
    end

    UiPush()
        UiAlign("left top")
        UiButtonImageBox("ui/common/box-solid-10.png", 8, 8, 0, 0, 0, 0)
        UiButtonHoverColor(1, 1, 1, 0)
        UiButtonPressColor(1, 1, 1, 0)
        UiBlankButton(RALLY_SETUP_CONTROL_W, RALLY_SETUP_SLIDER_H)
    UiPop()

    UiNavGroupEnd()
    navigationAddItem(navId)
    if focused then
        navigationMakeLastItemFocused()
    end
end

local function rallySetupDrawDuration(settings)
    local timeItem = rallySetupFindItem(settings, RALLY_SETUP_TIME_KEY)

    UiPush()
        UiAlign("left top")
        UiColor(1, 1, 1, 0.35)
        UiRect(RALLY_SETUP_CONTENT_W, 2)
    UiPop()

    rallySetupDrawSettingText("loc@MRALLY_RACE_DURATION", "loc@MRALLY_SETTINGS_TIME_INFO",
        RALLY_SETUP_CONTENT_W - RALLY_SETUP_CONTROL_W - RALLY_SETUP_CARD_GAP, RALLY_SETUP_DURATION_H)

    UiPush()
        UiAlign("left top")
        UiTranslate(RALLY_SETUP_CONTENT_W - RALLY_SETUP_CONTROL_W, (RALLY_SETUP_DURATION_H - RALLY_SETUP_SLIDER_H) * 0.5)
        rallySetupDrawDurationSlider(timeItem)
    UiPop()

    UiPush()
        UiAlign("left top")
        UiTranslate(0, RALLY_SETUP_DURATION_H - 2)
        UiColor(1, 1, 1, 0.35)
        UiRect(RALLY_SETUP_CONTENT_W, 2)
    UiPop()
end

local function rallySetupNavigateHorizontally()
    if not UiReceivesInput() then return end
    if InputDown("menu_up") or InputDown("menu_down")
        or InputPressed("menu_up") or InputPressed("menu_down")
        or InputDown("uparrow") or InputDown("downarrow") then return end

    local left = InputPressed("menu_left") or InputPressed("leftarrow")
    local right = InputPressed("menu_right") or InputPressed("rightarrow")
    if not left and not right then return end

    local entries = rallySetupGetModeEntries()
    for i, entry in ipairs(entries) do
        if UiIsComponentInFocus("rallySetupMode" .. entry.value) then
            UiNavSkipUpdate()
            local col = (i - 1) % RALLY_SETUP_GRID_COLS
            if left ~= right then
                local target = left and i - 1 or i + 1
                if (left and col > 0) or (right and col < RALLY_SETUP_GRID_COLS - 1) then
                    UiForceFocus("rallySetupMode" .. entries[target].value)
                end
            end
            return
        end
    end

    for _, key in ipairs({RALLY_SETUP_POWERUPS_KEY, RALLY_SETUP_TOOLS_KEY}) do
        local offFocused = UiIsComponentInFocus(key .. ".off")
        if offFocused or UiIsComponentInFocus(key .. ".on") then
            UiNavSkipUpdate()
            if left ~= right and ((offFocused and right) or (not offFocused and left)) then
                UiForceFocus(key .. (offFocused and ".on" or ".off"))
            end
            return
        end
    end

    if UiIsComponentInFocus("rallySetupStart") then
        UiNavSkipUpdate()
    end
end

function rallyDrawGameSetup(settings, dt)
    SetBool("game.disablemap", true)

    if not IsPlayerHost(GetLocalPlayer()) then
        return false
    end
    if rallySetup.completed then return false end

    local exitProgress = 0
    if rallySetup.exitElapsed ~= nil then
        rallySetup.exitElapsed = math.min(RALLY_SETUP_EXIT_DURATION, rallySetup.exitElapsed + dt)
        local t = rallySetup.exitElapsed / RALLY_SETUP_EXIT_DURATION
        exitProgress = t * t * (3 - 2 * t)
        if t == 1 then
            rallySetup.completed = true
            ServerCall("server.hudPlayPressed")
            return true
        end
    end

    rallySetupEnsureDefaults(settings)

    navigationBeginGroup("rallyGameSetup")
    if LastInputDevice() == UI_DEVICE_GAMEPAD then
        UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
    end
    UiMakeInteractive()
    if rallySetup.exitElapsed ~= nil then
        UiDisableInput()
        UiNavSkipUpdate()
    end

    UiPush()
        UiAlign("left top")
        local scale = math.min(1, (UiWidth() - RALLY_SETUP_PADDING * 2) / RALLY_SETUP_PANEL_W,
            (UiHeight() - RALLY_SETUP_PADDING * 2) / RALLY_SETUP_PANEL_H)
        scale = scale * (1 - (1 - RALLY_SETUP_EXIT_SCALE) * exitProgress)
        UiTranslate(UiCenter() - RALLY_SETUP_PANEL_W * scale * 0.5, UiMiddle() - RALLY_SETUP_PANEL_H * scale * 0.5)
        UiScale(scale)
        UiColorFilter(1, 1, 1, 1 - exitProgress)
        rallySetupDrawPanel()

        UiPush()
            UiTranslate(RALLY_SETUP_PANEL_W * 0.5, 20)
            UiAlign("center top")
            UiFont(FONT_BOLD, FONT_SIZE_30)
            UiColor(COLOR_WHITE)
            UiText("loc@MRALLY_RACE_SETUP")
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate(RALLY_SETUP_PADDING, 58)
            rallySetupDrawModes(settings)
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate(RALLY_SETUP_PADDING, RALLY_SETUP_PADDING + RALLY_SETUP_HEADER_H + RALLY_SETUP_GRID_H + RALLY_SETUP_POWERUPS_GAP)
            rallySetupDrawToggleSetting(settings, RALLY_SETUP_POWERUPS_KEY, 1, 2)
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate(RALLY_SETUP_PADDING, RALLY_SETUP_PADDING + RALLY_SETUP_HEADER_H + RALLY_SETUP_GRID_H + RALLY_SETUP_POWERUPS_GAP + RALLY_SETUP_TOGGLE_ROW_H)
            rallySetupDrawToggleSetting(settings, RALLY_SETUP_TOOLS_KEY, 6, 1)
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate(RALLY_SETUP_PADDING, RALLY_SETUP_PADDING + RALLY_SETUP_HEADER_H + RALLY_SETUP_GRID_H + RALLY_SETUP_POWERUPS_GAP + RALLY_SETUP_TOGGLE_ROW_H * 2)
            rallySetupDrawDuration(settings)
        UiPop()

        UiPush()
            UiAlign("left top")
            UiTranslate((RALLY_SETUP_PANEL_W - RALLY_SETUP_BUTTON_W) * 0.5, RALLY_SETUP_PANEL_H - RALLY_SETUP_PADDING - RALLY_SETUP_BUTTON_H)
            local startNavId = UiNavGroupBegin("rallySetupStart")
            if uiDrawPrimaryButton("loc@UI_BUTTON_START", RALLY_SETUP_BUTTON_W)
                and rallySetup.exitElapsed == nil then
                rallySetup.exitElapsed = 0
                rallySetup.sliderDirection = 0
                rallySetup.sliderNextRepeat = 0
                UiDisableInput()
                UiNavSkipUpdate()
            end
            if rallySetup.exitElapsed == nil and UiReceivesInput() and UiIsComponentInFocus(startNavId)
                and InputPressed("menu_down") then
                UiForceFocus("rallySetupMode" .. CHECKPOINT_LOGIC_TEAM)
                UiNavSkipUpdate()
            end
            UiNavGroupEnd()
        UiPop()
    UiPop()

    if rallySetup.exitElapsed == nil then
        rallySetupNavigateHorizontally()
    end
    navigationEndGroup()

    return false
end
