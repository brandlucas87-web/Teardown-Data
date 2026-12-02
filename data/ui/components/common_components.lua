#include "script/common.lua"
#include "ui/ui_extensions.lua"
#include "ui/components/buttons.lua"

Teardown = Teardown or {}

local activeSlider = nil
function setActiveSlider(slider)
    activeSlider = slider
end
function getActiveSlider()
    return activeSlider
end

local focusedSliderConfig = {
    thumb = "common/thumb_I218_249_2430_49029.png",
    thumbWidth = 8,
    thumbHeight = 20,
    background = "common/rect_c#ffffff_o0.10_cr3.png",
    backgroundBorder = 4,
    bar = "common/rect_c#ffff7f_o1.00_crs2-0-0-2.png",
    width = 301,
    barBorder = 3,
    barThickness = 8,
}

local sliderConfig = {
    thumb = "common/thumb_I218_252_2430_48962.png",
    thumbWidth = 8,
    thumbHeight = 20,
    background = "common/rect_c#ffffff_o0.10_cr3.png",
    backgroundBorder = 4,
    bar = "common/rect_c#868686_o1.00_crs2-0-0-2.png",
    barBorder = 3,
    width = 301,
    barThickness = 8,
}

function drawCheckBox(isChecked, labelText)
    local f366_517_item_navId = UiNavGroupBegin()
    UiNavGroupSize(232.0, 42.0)
    local f366_517_item_isFocued = UiReceivesInput() and (UiIsMouseInRect(232.0, 42.0) or UiIsComponentInFocus(f366_517_item_navId))
    if f366_517_item_isFocued then
        -- draw frame F366_517_item
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                local navId = UiNavComponent(232.0, 42.0)
                local isFocused = UiIsMouseInRect(232.0, 42.0) or UiIsComponentInFocus(navId)
                local isClicked = isFocused and (InputPressed("menu_accept") or InputPressed("lmb"))
                UiIgnoreNavigation()
                if isClicked and LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN then
                    isChecked = not isChecked
                end
                if isChecked then
                    -- draw frame FI366_517_359_1089_Checked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(199.0, 10.0)
                            UiCircleOutline(11, 1)
                            UiTranslate(3.0, 3.0)
                            UiCircle(8)
                        UiPop()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiImageBox("common/rect_c#ffffff_o0.15_cr8.png", 232.0, 42.0, 9, 9)
                        UiPop()
                        UiPush()
                            UiTranslate(10.947021484375, 7)
                            UiColor(1.0, 1.0, 0.49803921580314636, 1)
                            UiFont("regular_sc.ttf", 26)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                else
                    -- draw frame FI366_517_359_1185_Unchecked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(199.0, 10.0)
                            UiCircleOutline(11, 1)
                        UiPop()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiImageBox("common/rect_c#ffffff_o0.15_cr8.png", 232.0, 42.0, 9, 9)
                        UiPop()
                        UiPush()
                            UiTranslate(10.947021484375, 7)
                            UiColor(1.0, 1.0, 0.49803921580314636, 1)
                            UiFont("regular_sc.ttf", 26)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                end
            UiPop()
        UiPop()
    else
        -- draw frame F366_517_item
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                local navId = UiNavComponent(232.0, 42.0)
                local isFocused = UiIsMouseInRect(232.0, 42.0) or UiIsComponentInFocus(navId)
                local isClicked = isFocused and (InputPressed("menu_accept") or InputPressed("lmb"))
                UiIgnoreNavigation()
                if isClicked and LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN then
                    isChecked = not isChecked
                end
                if isChecked then
                    -- draw frame FI366_517_359_1036_Checked
                    UiPush()
                        UiTranslate(9.0, 8.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(190.0, 2.0)
                            UiCircleOutline(11, 1)
                            UiTranslate(3.0, 3.0)
                            UiCircle(8)
                        UiPop()
                        UiPush()
                            UiTranslate(1.947021484375, -1)
                            UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                            UiFont("regular_sc.ttf", 26)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                else
                    -- draw frame FI366_517_359_1041_Unchecked
                    UiPush()
                        UiTranslate(9.0, 8.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(190.0, 2.0)
                            UiCircleOutline(11, 1)
                        UiPop()
                        UiPush()
                            UiTranslate(1.947021484375, -1)
                            UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                            UiFont("regular_sc.ttf", 26)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                end
            UiPop()
        UiPop()
    end
    UiNavGroupEnd()
end

UiDropDown = {}
UiDropDown.listView = {}
UiDropDown.listView.listItems = {}
UiDropDown.listView.backGround = 
{
    w = 12.0,
    h = 473.0,

    draw = function(self)
        UiPush()
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#525252_o1.00_cr4.png", self.w, self.h, 4, 4)
        UiPop()
    end,
}
UiDropDown.listView.thumb = 
{
    w = 8.0,
    h = 127.0,

    draw = function(self)
        UiPush()
            UiTranslate(2, 0)
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", self.w, self.h, 3, 3)
        UiPop()
    end,
}
UiDropDown.listView.scrollBar = UiCreateScrollBar(UiDropDown.listView.thumb, UiDropDown.listView.backGround)
UiDropDown.listView.scrollBar.lerpSpeed = 15


function drawDropdown(dropdownState, isInFocus)
    UiPush()
        local ddMainView = 
        {
            w = 341.0,
            h = 27.0,
        
            drawOpened = function(self, labelText)
                if isInFocus or dropdownState.isOpened then
                    UiPush()
                        UiTranslate(235.0, 0.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(82.258544921875, 10.486610412597656)
                            UiImageBox("common/img_I218_284_388_1408.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(72.5999755859375, 3.123999786376956)
                            UiColor(1.0, 1.0, 0.49803921580314636, 1)
                            UiFont("regular.ttf", 27)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(101.0, 27.0)
                    UiPop()
                else
                    UiPush()
                        UiTranslate(235.0, 0.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(82.258544921875, 10.486610412597656)
                            UiImageBox("common/img_I218_284_388_980.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(72.5999755859375, 3.123999786376956)
                            UiColor(1.0, 1.0, 1.0, 0.6499999761581421)
                            UiFont("regular.ttf", 27)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(101.0, 27.0)
                    UiPop()
                end
            end,
        
            drawClosed = function(self, labelText)
                if isInFocus then
                    UiPush()
                        UiTranslate(235.0, 0.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(82.258544921875, 10.0)
                            UiImageBox("common/img_I218_284_388_1401.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(72.5999755859375, 3.123999786376956)
                            UiColor(1.0, 1.0, 0.49803921580314636, 1)
                            UiFont("regular.ttf", 27)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(101.0, 27.0)
                    UiPop()
                else
                    UiPush()
                        UiTranslate(235.0, 0.0)
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(82.258544921875, 10.0)
                            UiImageBox("common/img_I218_284_388_973.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(72.5999755859375, 3.123999786376956)
                            UiColor(1.0, 1.0, 1.0, 0.6499999761581421)
                            UiFont("regular.ttf", 27)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(101.0, 27.0)
                    UiPop()
                end
            end,
        }
        local ddListView = 
        {
            w = 253.0,
            h = 489.0,
            list = UiDropDown.listView,
            offsetX = 97,
            offsetY = 50,
        
            draw = function()
                -- draw frame FI218_284_388_1413_List
                UiPush()
                    UiPush()
                        UiTranslate(0.0, 1.0)
                        UiColor(0.65, 0.65, 0.65)
                        UiBackgroundBlur(0.5)
                        UiRoundedRect(252, 402, 8)
                    UiPop()
                    UiPush()
                        UiTranslate(10.0, 12.0)
                        UiList(232.0, 455.0, UiDropDown.listView.listItems, UiDropDown.listView.scrollBar)
                    UiPop()
                UiPop()
            end,
        }
        local itemTemplate = 
        {
            w = 232.0,
            h = 42.0,
        
            draw = function(self, isChecked, labelText)
                drawCheckBox(isChecked, labelText)
            end,
        }
        UiDropDownList(ddMainView, ddListView, itemTemplate, dropdownState)
    UiPop()
end


function drawComponent_f218_285_Settings_layout_218_273(p0, p1)
    local f218_284_Settings_layout_navId = UiNavGroupBegin()
    UiNavGroupSize(1008.0, 50.0)
    local isInFocus = UiReceivesInput() and (UiIsMouseInRect(1008.0, 50.0) or UiIsComponentInFocus(f218_284_Settings_layout_navId))
    if isInFocus or p1.isOpened then
        -- draw frame F218_284_Settings_layout
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiColor(1, 1, 1, 1)
                UiImageBox("common/rect_c#d9d9d9_o1.00_cr8.png", 1008.0, 50.0, 9, 9)
            UiPop()
            UiPush()
                UiTranslate(11.947021484375, 15.123999786376956)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            -- draw frame FI218_284_388_1316_UiSettingSwitch
            UiPush()
                UiTranslate(660.0, 10.0)
                drawDropdown(p1, isInFocus)
            UiPop()
        UiPop()
    else
        -- draw frame F218_284_Settings_layout
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiTranslate(11.947021484375, 15.123999786376956)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            -- draw frame FI218_284_388_890_UiSettingSwitch
            UiPush()
                UiTranslate(660.0, 10.0)
                drawDropdown(p1, isInFocus)
            UiPop()
        UiPop()
    end
    UiNavGroupEnd()
end


gTooltipCurW = 0
gTooltipCurH = 0
function drawTooltip(params)
    local cx,cy = UiGetCursorPos()
    local obj = 
    {
        x = cx,
        y = cy,

        draw = function(self) 
            UiPush()
                if self.colorFilter then
                    UiColorFilter(unpack(self.colorFilter))
                end

                local scaleX = 1
                local scaleY = 1
                if self.scale then
                    UiScale(unpack(self.scale))
                    scaleX = self.scale[1]
                    scaleY = self.scale[2] or self.scale[1]
                end

                UiTranslate(self.x / scaleX, self.y / scaleY)

                local pad = 15
                local addLeftPad = self.showProtrusion and 20 or 0
                local totalW = self.adaptWidth and gTooltipCurW + pad or 340
                local totalH = gTooltipCurH + pad
                local txtWrap = 340 - 2 * pad

                if self.anchorInMiddle then
                    UiTranslate(0, -(gTooltipCurH + pad) / 2)
                end
               
                    UiPush()
                    UiTranslate(addLeftPad, 0)
                        UiAlign("top left")
                        UiColor(0, 0, 0, 0.55)
                    UiImageBox("common/tooltip_rrect.png", totalW, totalH, 8, 8)
                UiPop()
               
                if self.showProtrusion then
                    UiPush()
                        UiTranslate(0, (gTooltipCurH + pad) / 2 - 17)
                        UiAlign("top left")
                        UiColor(0, 0, 0, 0.55)
                        UiImage("common/tooltip_arrow.png")
                    UiPop()
                end

                UiBeginFrame()
                UiPush()
                    UiAlign("top left")
                    UiTranslate(pad + addLeftPad, pad)
                    UiColor(1, 1, 1, 1)
                    UiFont("regular.ttf", 27)
                    UiPush()
                       
                        UiWordWrap(txtWrap)
                        local _, hh = UiText(self.header)
                    UiPop()
                UiPop()
                UiPush()
                    UiAlign("top left")
                    UiTranslate(pad + addLeftPad, hh + 20)
                    local txtColor = self.txtColor or { 0.8, 0.8, 0.8, 0.8 }
                    UiColor(unpack(txtColor))
                    UiFont("regular.ttf", 24)
                    UiPush()
                        UiWordWrap(txtWrap)
                        UiRichText(self.description)
                    UiPop()
                UiPop()
                local fw, fh = UiEndFrame()
                gTooltipCurW = fw / scaleX
                gTooltipCurH = fh / scaleY
            UiPop()
        end
    }

    for k, v in pairs(params) do
        -- skip this fields to support legacy code
        if k ~= "x" and k ~= "y" then
            obj[k] = v
        end   
    end

    UiDrawLater(function() obj:draw() end)
end

function sliderBehaviourUpdate(p1, isInFocus)
    local newSliderp1Value = roundMultiple(p1.rawVal * p1.span, p1.step) + p1.minVal
    newSliderp1Value = clamp(newSliderp1Value, p1.minVal, p1.maxVal)

    if newSliderp1Value ~= p1.currentVal then
        p1.currentVal = newSliderp1Value
        p1:onValueChanged()
    end

    local waitTime = 0.5
    local repeatPeriod = 0.05

    if isInFocus and InputPressed("menu_right") then
        UiNavSkipUpdate()
        p1.currentVal = p1.currentVal + p1.step
        p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
        p1:onValueChanged()
        p1.rightIsPressed = true
        p1.leftIsPressed = false
        p1.waitStartTime = GetTime()
    end

    if isInFocus and p1.rightIsPressed and InputDown("menu_right") then
        UiNavSkipUpdate()
        if GetTime() - p1.waitStartTime > waitTime and not p1.repeatEvent then
            p1.repeatEvent = true
            p1.waitStartTime = GetTime()
            p1.currentVal = p1.currentVal + p1.step
            p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
            p1:onValueChanged()
        end

        if p1.repeatEvent then
            if GetTime() - p1.waitStartTime > repeatPeriod then
                p1.waitStartTime = GetTime()
                p1.currentVal = p1.currentVal + p1.step
                p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
                p1:onValueChanged()
            end
        end
    elseif not isInFocus or (p1.rightIsPressed and not InputDown("menu_right")) then
        p1.rightIsPressed = false
        p1.repeatEvent = false
    end

    if isInFocus and InputPressed("menu_left") then
        UiNavSkipUpdate()
        p1.currentVal = p1.currentVal - p1.step
        p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
        p1:onValueChanged()
        p1.rightIsPressed = false
        p1.leftIsPressed = true
        p1.waitStartTime = GetTime()
    end

    if isInFocus and p1.leftIsPressed and InputDown("menu_left") then
        UiNavSkipUpdate()
        if GetTime() - p1.waitStartTime > waitTime and not p1.repeatEvent then
            p1.repeatEvent = true
            p1.waitStartTime = GetTime()
            p1.currentVal = p1.currentVal - p1.step
            p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
            p1:onValueChanged()
        end

        if p1.repeatEvent then
            if GetTime() - p1.waitStartTime > repeatPeriod then
                p1.waitStartTime = GetTime()
                p1.currentVal = p1.currentVal - p1.step
                p1.currentVal = clamp(p1.currentVal, p1.minVal, p1.maxVal)
                p1:onValueChanged()
            end
        end
    elseif not isInFocus or (p1.leftIsPressed and not InputDown("menu_left")) then
        p1.leftIsPressed = false
        p1.repeatEvent = false
    end

    p1.rawVal = (p1.currentVal - p1.minVal) / p1.span
end

local function drawVerticalSlider(config, value, height, range)
    local thikness = config.barThickness or 8
    local barBorder = config.barBorder or 3
    local backgroundBorder = config.backgroundBorder or 4
    local offset = config.extend or 2
    local barOffset = config.thumbWidth / 2
    local fullThikness = config.barThickness + offset * 2
    local usefulArea = height - offset * 3
    local thumbOffset = Remap(value, 0, range, 0, usefulArea)
    UiPush()
        UiAlign("top center")
        Ui.ColorFilter(config.backgroundColor or 0xFFFFFF)
        UiImageBox(config.background, fullThikness, height, backgroundBorder, backgroundBorder)
        Ui.ColorFilter(config.barColor or 0xFFFFFF)
        UiTranslate(0, offset + barOffset + thumbOffset)
        UiAlign("center middle")
        UiImageBox(config.thumb, config.thumbWidth, config.thumbHeight)
        UiTranslate(0, -barOffset - thumbOffset)
        UiAlign("left middle")
        UiImageBox(config.bar, thikness, barOffset + thumbOffset, barBorder, barBorder)
        UiTranslate(0, barOffset)
        if InputDown("lmb") and config.active then
            local _, my = UiGetMousePos()
            value = Remap(my, 0, usefulArea, 0, range)
        end
    UiPop()
    return value
end

local function drawHorizontalSlider(config, value, width, range)
    local thikness = config.barThickness or 8
    local barBorder = config.barBorder or 3
    local backgroundBorder = config.backgroundBorder or 4
    local offset = config.extend or 2
    local barOffset = config.thumbWidth / 2
    local fullThikness = config.barThickness + offset * 2
    local usefulArea = width - offset * 3
    local thumbOffset = Remap(value, 0, range, 0, usefulArea)
    UiPush()
        UiAlign("left middle")
        Ui.ColorFilter(config.backgroundColor or 0xFFFFFF)
        UiImageBox(config.background, width, fullThikness, backgroundBorder, backgroundBorder)
        Ui.ColorFilter(config.barColor or 0xFFFFFF)
        UiTranslate(offset + barOffset + thumbOffset, 0)
        UiAlign("center middle")
        UiImageBox(config.thumb, config.thumbWidth, config.thumbHeight)
        UiTranslate(-barOffset - thumbOffset, 0)
        UiAlign("left middle")
        UiImageBox(config.bar, barOffset + thumbOffset, thikness, barBorder, barBorder)
        UiTranslate(barOffset, 0)
        if InputDown("lmb") and config.active then
            local mx, _ = UiGetMousePos()
            value = Remap(mx, 0, usefulArea, 0, range)
        end
    UiPop()
    return value
end

--- @param p1 Slider
--- @param config table
--- @param focus boolean
function Slider(p1, config, focus)
    local length = p1.maxVal - p1.minVal
    local width = config.width or not config.vertical and length or config.thumbHeight
    local height = config.height or not config.vertical and config.thumbWidth or length
    local maxValue = config.vertical and height or width
    local lastPosition = p1.rawVal * maxValue
    local current = lastPosition
    config.active = p1 == activeSlider
    UiPush()
        if config.vertical then
            current = drawVerticalSlider(config, p1.rawVal * maxValue, width, maxValue)
        else
            current = drawHorizontalSlider(config, p1.rawVal * maxValue, width, maxValue)
        end
    UiPop()

    if focus then
        p1.rawVal = current / maxValue
        p1.currentVal = Remap(current, 0, maxValue, p1.minVal, p1.maxVal)
        if lastPosition ~= current then
            p1:onValueChanged()
        end
    end
    sliderBehaviourUpdate(p1, focus)
end


function drawFocusedSlider(p1)
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)

        local navId = UiNavComponent(346.0, 26.0)
        local isInFocus = UiIsMouseInRect(363.3, 27.3) or UiIsComponentInFocus(navId)
        UiIgnoreNavigation()
        UiColor(1, 1, 1, 1)
        UiPush()
            UiPush()
                UiAlign("top right")
                UiTranslate(40, 3.4)
                UiColor(1.0, 1.0, 0.49803921580314636, 1)
                UiFont("regular.ttf", 27)
                UiText(p1:indicatorGetter())
            UiPop()
            UiTranslate(45.0, 13)
            if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
                UiPush()
                    local minTouchHitbox = UiGetTouchHitboxMinSize()
                    local config = focusedSliderConfig
                    local length = p1.maxVal - p1.minVal
                    local width = config.width or not config.vertical and length or config.thumbHeight
                    local height = config.height or not config.vertical and config.thumbWidth or length
                    UiTranslate(width / 2, height / 2)
                    UiAlign("center middle")
                    width = math.max(minTouchHitbox, width)
                    height = math.max(minTouchHitbox, height)
                    isInFocus = isInFocus or UiGetScreenTouchIdStartedInRect(width, height) ~= 0
                UiPop()
            end
            if isInFocus then
                if InputPressed("lmb") then
                    setActiveSlider(p1)
                end
            else
                setActiveSlider(nil)
            end
            if InputReleased("lmb") then
                setActiveSlider(nil)
            end
            Slider(p1, focusedSliderConfig, true)
        UiPop()
    UiPop()
end


function drawSlider(p1)
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)

        UiNavComponent(346.0, 26.0)
        UiIgnoreNavigation()
        UiColor(1, 1, 1, 1)
        UiPush()
            UiPush()
                UiAlign("top right")
                UiTranslate(40, 3.4)
                UiColor(0.5291666388511658, 0.5291666388511658, 0.5291666388511658, 1)
                UiFont("regular.ttf", 27)
                UiText(p1:indicatorGetter())
            UiPop()
            UiTranslate(45.0, 13)
            Slider(p1, sliderConfig, false)
        UiPop()
    UiPop()
end

function drawFocusedStepper(p1)
    -- draw frame FI519_1008_388_1316_UiSettingSwitch
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiPush()
            UiTranslate(0, 4.26)
            local navId = UiNavComponent(340.0, 26.0)
            local leftArrow = "common/stepper_l_btn_I218_299_218_249_2430_49039.png"
            local rightArrow = "common/stepper_r_btn_I218_299_218_249_2430_49039.png"
            local isInFocus = UiIsMouseInRect(340.0, 26.0) or UiIsComponentInFocus(navId)
            UiColor(1, 1, 1, 1)
            UiIgnoreNavigation()
            UiPush()
                local canMoveLeft = not (p1.currentIdx <= 1 and not p1.isCyclic)
                if canMoveLeft then
                    UiTranslate(0, -6)
                    local isTouched = false
                    if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
                        local minTouchHitbox = UiGetTouchHitboxMinSize()
                        local w, h = UiGetImageSize(leftArrow)
                        UiTranslate(w / 2, h / 2)
                        UiAlign("middle center")
                        isTouched = UiWasScreenTouchCompletedWithoutLeavingRect(minTouchHitbox, minTouchHitbox)
                        UiScale(1.25)
                    end
                    if UiImageButton(leftArrow) or isTouched then
                        UiSound("common/click.ogg")
                        p1:onPrev()
                    end
                end
            UiPop()
            if isInFocus and InputPressed("menu_left") and not (not p1.isCyclic and p1.currentIdx <= 1) then
                UiSound("common/click.ogg")
                UiNavSkipUpdate()
                p1:onPrev()
            end
            UiPush()
                UiAlign("middle center")
                UiPush()
                    UiTranslate(164, 9)
                    UiColor(1.0, 1.0, 0.5, 1)
                    UiFont("regular.ttf", 27)
                    UiText(p1:getCurrentValue())
                UiPop()
            UiPop()
            UiTranslate(319, 0.0)
            UiPush()
                local canMoveRight = not(p1.currentIdx >= #p1.allValues and not p1.isCyclic)
                if canMoveRight then
                    UiTranslate(0, -6)
                    local isTouched = false
                    if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
                        local minTouchHitbox = UiGetTouchHitboxMinSize()
                        local w, h = UiGetImageSize(rightArrow)
                        UiTranslate(w / 2, h / 2)
                        UiAlign("middle center")
                        isTouched = UiWasScreenTouchCompletedWithoutLeavingRect(minTouchHitbox, minTouchHitbox)
                        UiScale(1.25)
                    end
                    if UiImageButton(rightArrow) or isTouched then
                        UiSound("common/click.ogg")
                        p1:onNext()
                    end
                end
            UiPop()
            if canMoveRight and isInFocus and InputPressed("menu_right") and not (not p1.isCyclic and p1.currentIdx >= #p1.allValues) then
                UiSound("common/click.ogg")
                UiNavSkipUpdate()
                p1:onNext()
            end
        UiPop()
    UiPop()
end


function drawStepper(p1)
    -- draw frame FI519_1008_388_890_UiSettingSwitch
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiPush()
            UiTranslate(0, 4.26)
            local navId = UiNavComponent(340.0, 26.0)
            local leftArrow = "common/stepper_l_btn_I218_299_218_252_2430_49022.png"
            local rightArrow = "common/stepper_r_btn_I218_299_218_252_2430_49022.png"
            local isInFocus = UiIsMouseInRect(340.0, 26.0) or UiIsComponentInFocus(navId)
            UiColor(1, 1, 1, 1)
            UiIgnoreNavigation()
            UiPush()
                local canMoveLeft = not (p1.currentIdx <= 1 and not p1.isCyclic)
                if canMoveLeft then
                    UiTranslate(0, -6)
                    local isTouched = false
                    if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
                        local minTouchHitbox = UiGetTouchHitboxMinSize()
                        local w, h = UiGetImageSize(leftArrow)
                        UiTranslate(w / 2, h / 2)
                        UiAlign("middle center")
                        isTouched = UiWasScreenTouchCompletedWithoutLeavingRect(minTouchHitbox, minTouchHitbox)
                        UiScale(1.25)
                    end
                    if UiImageButton(leftArrow) or isTouched then
                        UiSound("common/click.ogg")
                        p1:onPrev()
                    end
                end
            UiPop()
            if canMoveLeft and isInFocus and InputPressed("menu_left") and not (not p1.isCyclic and p1.currentIdx <= 1) then
                UiSound("common/click.ogg")
                UiNavSkipUpdate()
                p1:onPrev()
            end
            UiPush()
                UiAlign("middle center")
                UiPush()
                    UiTranslate(164, 9)
                    UiColor(0.5291666388511658, 0.5291666388511658, 0.5291666388511658, 1)
                    UiFont("regular.ttf", 27)
                    UiText(p1:getCurrentValue())
                UiPop()
            UiPop()
            UiTranslate(319, 0.0)
            UiPush()
                local canMoveRight = not(p1.currentIdx >= #p1.allValues and not p1.isCyclic)
                if canMoveRight then
                    UiTranslate(0, -6)
                    local isTouched = false
                    if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
                        local minTouchHitbox = UiGetTouchHitboxMinSize()
                        local w, h = UiGetImageSize(rightArrow)
                        UiTranslate(w / 2, h / 2)
                        UiAlign("middle center")
                        isTouched = UiWasScreenTouchCompletedWithoutLeavingRect(minTouchHitbox, minTouchHitbox)
                        UiScale(1.25)
                    end
                    if UiImageButton(rightArrow) or isTouched then
                        UiSound("common/click.ogg")
                        p1:onNext()
                    end
                end
            UiPop()
            if canMoveRight and isInFocus and InputPressed("menu_right") and not (not p1.isCyclic and p1.currentIdx >= #p1.allValues) then
                UiSound("common/click.ogg")
                UiNavSkipUpdate()
                p1:onNext()
            end
        UiPop()
    UiPop()
end


function drawOptionsListItemWithSlider(p0, p1, p2)
    local f458_6537_item_navId = UiNavGroupBegin()
    UiNavGroupSize(1008.0, 50.0)
    local f458_6537_item_isFocued = UiReceivesInput() and (UiIsMouseInRect(1008.0, 50.0) or UiIsComponentInFocus(f458_6537_item_navId))
    if f458_6537_item_isFocued then
          -- drawTooltip
        if p2 ~= nil then
            UiPush()
                UiTranslate(p2.x, p2.y)
                drawTooltip(p2)
            UiPop()
        end
        -- draw frame F458_6537_item
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiColor(1, 1, 1, 1)
                UiImageBox("common/rect_c#d9d9d9_o1.00_cr8.png", 1008.0, 50.0, 9, 9)
            UiPop()
            UiPush()
                UiTranslate(11.947006225585938, 15.12399215698241)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiTranslate(650.0, 12.0)
            drawFocusedSlider(p1)
        UiPop()
    else
        -- draw frame F458_6537_item
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiTranslate(11.947006225585938, 15.12399215698241)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiTranslate(650.0, 12.0)
            drawSlider(p1)
        UiPop()
    end
    UiNavGroupEnd()
end


function drawOptionsListItemWithStepper(p0, p1, p2)
    local f519_1008_item_navId = UiNavGroupBegin()
    UiNavGroupSize(1008.0, 50.0)
    local f519_1008_item_isFocued = UiReceivesInput() and (UiIsMouseInRect(1008.0, 50.0) or UiIsComponentInFocus(f519_1008_item_navId))
    if f519_1008_item_isFocued then
        if p2 ~= nil then
            UiPush()
                UiTranslate(p2.x, p2.y)
                drawTooltip(p2)
            UiPop()
        end
        -- draw frame F519_1008_item
        UiPush()
            if p1.canChange == nil or p1.canChange then
                UiColorFilter(1.0, 1.0, 1.0, 1)
            else
                UiColorFilter(1.0, 1.0, 1.0, 0.5)
            end
            UiPush()
                UiColor(1, 1, 1, 1)
                UiImageBox("common/rect_c#d9d9d9_o1.00_cr8.png", 1008.0, 50.0, 9, 9)
            UiPop()
            UiPush()
                UiTranslate(11.947006225585938, 15.12399215698241)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiTranslate(665.0, 12.0)
            drawFocusedStepper(p1)
        UiPop()
    else
        -- draw frame F519_1008_item
        UiPush()
            if p1.canChange == nil or p1.canChange then
                UiColorFilter(1.0, 1.0, 1.0, 1)
            else
                UiColorFilter(1.0, 1.0, 1.0, 0.5)
            end
            UiPush()
                UiTranslate(11.947006225585938, 15.12399215698241)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiTranslate(665.0, 12.0)
            drawStepper(p1)
        UiPop()
    end
    UiNavGroupEnd()
end


Teardown.WarningDialog = function(obj)
    local dialog = Ui.Window
    {
        fitToContent = true,
        onTop = true,

        Ui.Frame
        {
            w = 520,
            adaptSize = Ui.Adapt.Height,

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 16,
                color = { 0, 0, 0, 0.75 }
            },

            Ui.VerticalLayout
            {
                hAlign = Ui.H.Center,
                margin = { top = 20, bottom = 20 },
                padding = 20,
                alignment = Ui.H.Center,

                Ui.Image
                {
                    id = "warningIcon",
                    hAlign = Ui.H.Center,
                    w = 54,
                    h = 54,
                    path = "common/img_540_1106.png"
                },

                Ui.Text
                {
                    id = "warningNote",
                    hAlign = Ui.H.Center,
                    font = { "bold.ttf", 30 },
                    wrapWidth = Ui.bind().root.w - 40,
                    linesAlignment = Ui.TextAlignment.Center,
                    text = "Note",
                    visible = Ui.bind():call(function(it, _) return it.text ~= nil and it.text ~= "" end)
                },

                Ui.Text
                {
                    id = "warningDetails",
                    hAlign = Ui.H.Center,
                    font = { "regular.ttf", 22 },
                    color = { 1, 1, 1, 0.8 },
                    wrapWidth = Ui.bind().root.w - 40,
                    linesAlignment = Ui.TextAlignment.Center,
                    text = "Details",
                    visible = Ui.bind():call(function(it, _) return it.text ~= nil and it.text ~= "" end)
                },

                Ui.HorizontalLayout
                {
                    padding = 15,

                    visible = Ui.bind():call(function() return LastInputDevice() ~= UI_DEVICE_GAMEPAD end),

                    Teardown.GenericButton
                    {
                        id = "cancelButton",

                        w = 230,
                        h = 38,
                        fontSize = 25,
                        text = "loc@UI_BUTTON_CANCEL",
		                overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
                            self.root:onCancel()
                            self.root:hide()
                        end
                    },

                    Teardown.GenericButton
                    {
                        id = "acceptButton",

                        w = 230,
                        h = 38,
                        fillColor = {0.71, 0.2, 0.2, 0.4},
                        fontSize = 25,
                        text = "loc@UI_BUTTON_ACCEPT",
		                overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
                            self.root:onAccept()
                        end
                    },
                },

                Ui.HorizontalLayout
                {
                    padding = 30,

                    visible = Ui.bind():call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end),

                    Teardown.GamePadHint
                    {
                        id = "acceptHint",
                        action = "menu_accept",
                        icon = Ui.ActionIcons["menu:menu_accept"],
                        text = "loc@UI_BUTTON_ACCEPT",
                        color = 0xE63B3BB2,
                        visible = Ui.bind().root.acceptButton.visible,

                        onAction = function(self)
                            self.root:onAccept()
                        end
                    },

                    Teardown.GamePadHint
                    {
                        id = "cancelHint",
                        action = "menu_cancel",
                        icon = Ui.ActionIcons["menu:menu_cancel"],
                        text = "loc@UI_BUTTON_CANCEL",
                        visible = Ui.bind().root.cancelButton.visible,

                        onAction = function(self)
                            self.root:onCancel()
                            self.root:hide()
                        end
                    }
                }
            }
        },

        animator = 
        { 
            playTime = 0.1,
            onAnimationUpdate = function(self, factor)
                local canvas = UiCanvasSize()
                self.parent.x = canvas.w / 2 - self.parent.w / 2
                self.parent.y = canvas.h / 2 - self.parent.h / 2

                if self.parent.blur then
                    UiBlur(factor)
                end

                UiColorFilter(1, 1, 1, factor)
                UiWindow(self.parent.w, self.parent.h, self.parent.clip)
                UiAlign("top left")
                UiTranslateToWindowTopLeft()
            end
        },

        onAccept = function(self) end,
        onCancel = function(self) end
    }

    return dialog:new(obj)
end


function drawGenericOptionHint(resetCallback, alternateIcons)
    if LastInputDevice() == UI_DEVICE_MOUSE or LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
        UiPush()        
            UiAlign("middle center")
            UiColor(0.8, 0.8, 0.8, 1)
            UiButtonHoverColor(1.25, 1.25, 0.625, 1)
            UiButtonImageBox("common/rect_c#000000_o0.00_sw1.50_sc#ffffff_so0.30_cr4.png", 6, 6, 1, 1, 1)        
            UiFont("regular.ttf", 27)
            if UiTextButton("loc@UI_BUTTON_RESET_TO", 271.5, 39.5) then
                resetCallback()
            end
        UiPop()
    else
        UiPush()
            UiColor(1, 1, 1, 1)

            local icons = {}

            if alternateIcons ~= nil then
                icons = alternateIcons
            else
                local change_ico = "[[menu:gamepad_dpad_leftright;iconsize=42,42]]"
                if IsRunningOnSteam() then
                    change_ico = "[[menu:gamepad_dpad_left;iconsize=42,42]], [[menu:gamepad_dpad_right;iconsize=42,42]] "
                end 
                icons = { { ico = change_ico, txt = "loc@UI_CHANGE" } }
            end

            table.insert(icons, { ico = "[[menu:interact;iconsize=42,42]]", txt = "loc@UI_BUTTON_RESET_TO" })
            table.insert(icons, { ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = "loc@UI_BACK" })
        
            UiDrawHintsCentered(icons)

            if InputPressed("interact") then
                resetCallback()
            end
        UiPop()
    end
end


Teardown.CheckBox = function(obj)
    local f = Ui.Frame
    {
        isChecked = false,

        w = 20,
        h = 20,

        Ui.Circle
        {
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,

            radius = Ui.bind().parent.w / 2 - 4,
            visible = Ui.bind().parent.isChecked
        },

        Ui.CircleOutline
        {
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,

            radius = Ui.bind().parent.w / 2,
            thickness = 2
        },

        onPressed = function(self)
            self.isChecked = not self.isChecked
            if self.isChecked then
                self:onChecked()
            else
                self:onUnchecked()
            end
        end,

        onChecked = function(self) end,

        onUnchecked = function(self) end
    }

    return f:new(obj)
end