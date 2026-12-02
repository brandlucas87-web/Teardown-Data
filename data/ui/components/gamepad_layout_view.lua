#include "ui/options_style.lua"
#include "ui/ui_extensions.lua"
#include "gamepad_layout_logic.lua"

function drawGpLayoutCheckBox(isChecked, labelText)
    local cbWidth = 100
    local cbHeight = 60

    local cbId = UiNavGroupBegin()
    UiNavGroupSize(cbWidth, cbHeight)
    local cbIsFocused = UiReceivesInput() and (UiIsMouseInRect(cbWidth, cbHeight) or UiIsComponentInFocus(cbId))
    if cbIsFocused then
        -- draw frame F366_517_item
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiNavComponent(cbWidth, cbHeight)
                local isClicked = cbIsFocused and (InputPressed("menu_accept") or InputPressed("lmb"))
                UiIgnoreNavigation()
                if isClicked then
                    isChecked = not isChecked
                end
                if isChecked then
                    -- draw frame FI366_517_359_1089_Checked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(60, 20)
                            UiImageBox("common/img_I218_284_388_987_359_1037.png", 22, 22, 0, 0)
                        UiPop()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiImageBox("common/rect_c#ffffff_o0.15_cr8.png", cbWidth, cbHeight, 9, 9)
                        UiPop()
                        UiPush()
                            UiTranslate(10, 10)
                            UiColor(1.0, 1.0, 0.6, 1)
                            UiFont("regular_sc.ttf", 30)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                else
                    -- draw frame FI366_517_359_1185_Unchecked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(60, 20)
                            UiImageBox("common/img_I218_284_388_987_359_1042.png", 22, 22, 0, 0)
                        UiPop()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiImageBox("common/rect_c#ffffff_o0.15_cr8.png", cbWidth, cbHeight, 9, 9)
                        UiPop()
                        UiPush()
                            UiTranslate(10, 10)
                            UiColor(1.0, 1.0, 0.6, 1)
                            UiFont("regular_sc.ttf", 30)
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
                UiNavComponent(cbWidth, cbHeight)
                UiIgnoreNavigation()
                if isChecked then
                    -- draw frame FI366_517_359_1036_Checked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(60, 20)
                            UiImageBox("common/img_I218_284_388_987_359_1037.png", 22, 22, 0, 0)
                        UiPop()
                        UiPush()
                            UiTranslate(10, 10)
                            UiColor(1, 1, 1, 1)
                            UiFont("regular_sc.ttf", 30)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                else
                    -- draw frame FI366_517_359_1041_Unchecked
                    UiPush()
                        UiPush()
                            UiColor(1, 1, 1, 1)
                            UiTranslate(60, 20)
                            UiImageBox("common/img_I218_284_388_987_359_1042.png", 22, 22, 0, 0)
                        UiPop()
                        UiPush()
                            UiTranslate(10, 10)
                            UiColor(1, 1, 1, 1)
                            UiFont("regular_sc.ttf", 30)
                            UiText(labelText)
                        UiPop()
                    UiPop()
                end
            UiPop()
        UiPop()
    end
    UiNavGroupEnd()
end

function drawGpLayoutDropdown(dropdownState, isInFocus)
    local mainW = 72
    local mainH = 42
    UiPush()
        local ddMainView = 
        {
            w = 100,
            h = 40,
        
            drawOpened = function(self, labelText)
                UiPush()
                    UiPush()
                        UiAlign("top left")
                        UiColor(1, 1, 0.6, 1)
                        UiTranslate(self.w - 18, 0)
                        UiImageBox("common/img_I218_284_388_980.png", 18, 12, 0, 0)
                    UiPop()
                    UiPush()
                        UiAlign("top right")
                        UiTranslate(self.w - 28, -15)
                        UiColor(1, 1, 0.6, 1)
                        UiFont("regular.ttf", 30)
                        UiText(labelText)
                    UiPop()
                    UiNavComponent(mainW, mainH)
                UiPop()
            end,
        
            drawClosed = function(self, labelText)
                if isInFocus then
                    UiPush()
                        UiPush()
                            UiAlign("top left")
                            UiColor(1, 1, 1, 1)
                            UiTranslate(self.w - 18, 0)
                            UiImageBox("common/img_I218_284_388_1401.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(self.w - 28, -15)
                            UiColor(1.0, 1.0, 0.5, 1)
                            UiFont("regular.ttf", 30)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(mainW, mainH)
                    UiPop()
                else
                    UiPush()
                        UiPush()
                            UiAlign("top left")
                            UiColor(1, 1, 1, 1)
                            UiTranslate(self.w - 18, 0)
                            UiImageBox("common/img_I218_284_388_973.png", 18, 12, 0, 0)
                        UiPop()
                        UiPush()
                            UiAlign("top right")
                            UiTranslate(self.w - 28, -15)
                            UiColor(1.0, 1.0, 1.0)
                            UiFont("regular.ttf", 30)
                            UiText(labelText)
                        UiPop()
                        UiNavComponent(mainW, mainH)
                    UiPop()
                end
            end,
        }
        local ddListView = 
        {
            w = 120,
            h = 330,
            list = UiDropDown.listView,
            offsetX = -33,
            offsetY = mainH,
        
            draw = function()
                -- draw frame FI218_284_388_1413_List
                UiPush()
                    UiPush()
                        UiColor(0.65, 0.65, 0.65)
                        UiBackgroundBlur(0.5)
                        UiRoundedRect(135, 350, 8)
                    UiPop()
                    UiPush()
                        UiTranslate(10.0, 12.0)
                        UiList(100, 330, UiDropDown.listView.listItems, UiDropDown.listView.scrollBar)
                    UiPop()
                UiPop()
            end,
        }

        UiDropDown.listView.backGround.h = 330

        local itemTemplate = 
        {
            w = 100,
            h = 60,
        
            draw = function(self, isChecked, labelText)
                drawGpLayoutCheckBox(isChecked, labelText)
            end,
        }
        UiDropDownList(ddMainView, ddListView, itemTemplate, dropdownState)
    UiPop()
end

function drawComponent_f590_2296_Console_layout_(p0)
    -- draw frame F590_2296_Console_layout
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 0.699999988079071)
        UiPush()
            UiTranslate(1.947021484375, 3.563979339599655)
            UiColor(1.0, 1.0, 1.0, 1)
            UiFont("regular.ttf", 27)
            UiText(p0)
        UiPop()
    UiPop()
end


function drawButtonHint(hintInfo)
    if not hintInfo.active then
        return
    end
    -- draw frame F597_3666_map_item
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiColor(1.0, 1.0, 1.0, 0.8)
        UiFont("regular.ttf", 25)

        local wrapWidth = 140

        UiText(hintInfo.icon)

        if hintInfo.leftAlign == true then
            UiTranslate(36, 0)
            UiAlign("top left")
            UiTextAlignment("left")
        else
            UiTranslate(-4, 0)
            UiAlign("top right")
            UiTextAlignment("right")
        end

        UiTranslate(0, 5)
        UiWordWrap(wrapWidth)
        UiText(hintInfo.txt)
    UiPop()
end


function drawMapping()
    if IsRunningOnPlaystation() then
        UiPush()
            local leftHintOffset = 98
            local rightHintOffset = 790
            local arrowsOffset = -20
            UiColorFilter(1.0, 1.0, 1.0, 1)

            if GamepadLayout.hint["gamepad_right_stick"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 637.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_right_stick"]) -- right stick
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(578 + arrowsOffset, 489.25)
                    UiImageBox("common/img_640_1614.png", 220, 166, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r3"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 700)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r3"]) -- R3
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_x"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 485.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_x"]) -- x
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(629 + arrowsOffset, 419.2499084472656)
                    UiImageBox("common/img_640_1647.png", 168, 84, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_a"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 413.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_a"]) -- a
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(696 + arrowsOffset, 428.25)
                    UiImageBox("common/img_640_1611.png", 102, 2, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_b"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 341.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_b"]) -- b
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(741 + arrowsOffset, 356.25)
                    UiImageBox("common/img_640_1674.png", 56, 44, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_y"].active then 
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 269.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_y"]) -- y
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(696 + arrowsOffset, 284.25)
                    UiImageBox("common/img_640_1670.png", 102, 66, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r1"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 197.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r1"]) -- RB
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(704 + arrowsOffset, 214.25)
                    UiImageBox("common/img_640_1671.png", 94, 66, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r2"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 125.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r2"]) -- RT
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(668 + arrowsOffset, 140.25)
                    UiImageBox("common/img_640_1607.png", 130, 92, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_menu"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 54.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_menu"]) -- start
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(615 + arrowsOffset, 68.25)
                    UiImageBox("common/img_640_1608.png", 182, 264, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_right"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 483.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_right"]) -- right
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 418.2498779296875)
                    UiImageBox("common/img_640_1646.png", 162, 84, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_down"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 410.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_down"]) -- down
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 428.25)
                    UiImageBox("common/img_640_1611.png", 102, 2, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_left"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 341.5)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_left"]) -- left
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 356.25)
                    UiImageBox("common/img_640_1673.png", 68, 44, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_up"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 269.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_up"]) -- up
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 284.25)
                    UiImageBox("common/img_640_1669.png", 126, 66, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_l3"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 565.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l3"])
                UiPop()         
            end

            if GamepadLayout.hint["gamepad_left_stick"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 637.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_left_stick"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 489.25)
                    UiImageBox("common/img_640_1613.png", 220, 166, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_l1"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 197.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l1"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 214.25)
                    UiImageBox("common/img_640_1672.png", 94, 66, 0, 0)
                UiPop()
            end
           
            if GamepadLayout.hint["gamepad_button_l2"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 125.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l2"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 140.25)
                    UiImageBox("common/img_640_1610.png", 130, 92, 0, 0)
                UiPop()
            end
            
            if GamepadLayout.hint["gamepad_button_back"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 53.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_back"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 68.25)
                    UiImageBox("common/img_640_1609.png", 320, 264, 0, 0)
                UiPop()
            end

            UiPush()
                UiColor(1, 1, 1, 1)
                UiTranslate(176 + arrowsOffset, 219.0)
                UiImageBox("common/sony_gp.png", 604, 340, 0, 0)
            UiPop()
        UiPop()
    elseif IsRunningOnXbox() or IsRunningOnPC() or IsRunningOnApple() then
        UiPush()
            local leftHintOffset = 98
            local rightHintOffset = 790
            local arrowsOffset = -20
            UiColorFilter(1.0, 1.0, 1.0, 1)

            if GamepadLayout.hint["gamepad_right_stick"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 637.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_right_stick"]) -- right stick
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(557.25, 496.25)
                    UiImageBox("common/img_634_1636.png", 240, 158, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r3"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 700)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r3"]) -- R3
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_x"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 485.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_x"]) -- x
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(612 + arrowsOffset, 401.2498779296875)
                    UiImageBox("common/img_634_1668.png", 186, 102, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_a"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 413.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_a"]) -- a
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(686 + arrowsOffset, 428.25)
                    UiImageBox("common/img_634_1634.png", 112, 2, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_b"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 341.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_b"]) -- b
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(729 + arrowsOffset, 356.25)
                    UiImageBox("common/img_634_1692.png", 68, 24, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_y"].active then 
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 269.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_y"]) -- y
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(685 + arrowsOffset, 284.25)
                    UiImageBox("common/img_634_1691.png", 112, 44, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r1"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 197.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r1"]) -- RB
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(666 + arrowsOffset, 214.25)
                    UiImageBox("common/img_634_1693.png", 132, 42, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_r2"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 125.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_r2"]) -- RT
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(644 + arrowsOffset, 140.25)
                    UiImageBox("common/img_634_1630.png", 154, 66, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_menu"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(rightHintOffset, 54.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_menu"]) -- start
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(530 + arrowsOffset, 68.25)
                    UiImageBox("common/img_634_1632.png", 268, 290, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_right"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 637.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_right"]) -- right
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 473.25)
                    UiImageBox("common/img_634_1635.png", 260, 182, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_down"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 565.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_down"]) -- down
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 497.25)
                    UiImageBox("common/img_634_1697.png", 230, 86, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_left"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 493.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_left"]) -- left
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 473.2498779296875)
                    UiImageBox("common/img_634_1696.png", 200, 38, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_dpad_up"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 421.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_dpad_up"]) -- up
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 436.25)
                    UiImageBox("common/img_634_1695.png", 230, 10, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_l3"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 311.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l3"])
                UiPop()         
            end

            if GamepadLayout.hint["gamepad_left_stick"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 269.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_left_stick"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 284.25)
                    UiImageBox("common/img_634_1690.png", 134, 124, 0, 0)
                UiPop()
            end

            if GamepadLayout.hint["gamepad_button_l1"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 197.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l1"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 214.25)
                    UiImageBox("common/img_634_1694.png", 132, 42, 0, 0)
                UiPop()
            end
           
            if GamepadLayout.hint["gamepad_button_l2"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 125.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_l2"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 140.25)
                    UiImageBox("common/img_634_1631.png", 154, 66, 0, 0)
                UiPop()
            end
            
            if GamepadLayout.hint["gamepad_button_back"].active then
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(leftHintOffset, 53.0)
                    drawButtonHint(GamepadLayout.hint["gamepad_button_back"])
                UiPop()
                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiTranslate(159 + arrowsOffset, 68.25)
                    UiImageBox("common/img_634_1633.png", 268, 290, 0, 0)
                UiPop()
            end

            UiPush()
                UiColor(1, 1, 1, 1)
                UiTranslate(176.0 + arrowsOffset, 189.0)
                UiImageBox("common/xbox_gp.png", 606, 386, 0, 0)
            UiPop()
        UiPop()
    end
end

function drawLayoutTabs()
    UiPush()
        UiIgnoreNavigation()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        for i=1,#GamepadLayout.tabs do
            UiPush()
                if GamepadLayout.tabs[i].selected then
                    UiButtonHoverColor(1,1,1,1) 
                    UiColor(1,1,0.7)
                    UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 1, 1, 0.7, 0.8)
                else
                    UiButtonImageBox("common/box-outline-fill-6.png", Options.Tabs.Radius, Options.Tabs.Radius, 0.96, 0.96, 0.96, 0.8)
                    UiButtonHoverColor(0.8,0.8,0.4,1)
                end

                UiFont("regular.ttf", 25)
                if UiTextButton(GamepadLayout.tabs[i].locKey, 150.0, 44.0) then
                    GamepadLayout.selectedTab.selected = false
                    GamepadLayout.selectedTab = GamepadLayout.tabs[i]
                    GamepadLayout.selectedTab.selected = true

                    GamepadLayout.onLayoutTabChanged(i)
                end
            UiPop()
            UiTranslate(170, 0)
        end
    UiPop()
end

function drawTabWithHints()
    -- draw frame F590_2563_Frame_37348
    UiBeginFrame()
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiPush()
            UiColor(1, 1, 1, 1)
            UiTranslate(0.0, 1.0)
            UiFont("regular.ttf", 42)
            UiText("[[menu:menu_prev;iconsize=42,42]]")
        UiPop()
        UiTranslate(69.0, 0.0)
        drawLayoutTabs()
        UiPush()
            UiColor(1, 1, 1, 1)
            UiTranslate(513.0, 1.0)
            UiFont("regular.ttf", 42)
            UiText("[[menu:menu_next;iconsize=42,42]]")
        UiPop()
    UiPop()
    return UiEndFrame()
end

function drawGpLayoutItem(item)
    local navId = UiNavGroupBegin()
    local itemWidth = 595
    UiNavGroupSize(itemWidth, 60.0)
    local isFocused = UiReceivesInput() and (UiIsMouseInRect(itemWidth, 60.0) or UiIsComponentInFocus(navId))
    if isFocused or item.dropdownState.isOpened then
        -- draw frame GpLayoutItem
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiColor(1, 1, 1, 1)
                UiImageBox("common/img_I590_2556_1791_42447.png", itemWidth, 50, 0, 0)
            UiPop()
            UiPush()
                UiTranslate(11.947021484375, 15)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(item.text)
            UiPop()
            UiPush()
                UiTranslate(482, 20)
                drawGpLayoutDropdown(item.dropdownState, isFocused)
            UiPop()
        UiPop()
    else
        -- draw frame GpLayoutItem
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiTranslate(11.947021484375, 15)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(item.text)
            UiPop()
            UiPush()
                UiTranslate(482, 20)
                drawGpLayoutDropdown(item.dropdownState, isFocused)
            UiPop()
        UiPop()
    end
    UiNavGroupEnd()
end

ListOfMappings.backGround = 
{
    w = 12.0,
    h = 432.0,

    draw = function(self)
        UiPush()
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#525252_o1.00_cr4.png", self.w, self.h, 4, 4)
        UiPop()
    end,
}
ListOfMappings.thumb = 
{
    w = 8.0,
    h = 127.0,

    draw = function(self)
        UiPush()
            UiTranslate(2.0, 2.0)
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", self.w, self.h, 3, 3)
        UiPop()
    end,
}
ListOfMappings.scrollBar = UiCreateScrollBar(ListOfMappings.thumb, ListOfMappings.backGround)

GamepadLayout.mappingViewW = 956

GamepadLayout.actionIcons = nil
GamepadLayout.alternateIcons = nil

function gpLayoutGamepadHint(resetCallback)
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
            
            local icons = GamepadLayout.actionIcons
            table.insert(icons, { ico = "[[menu:interact;iconsize=42,42]]", txt = "loc@UI_BUTTON_RESET_TO" })
            table.insert(icons, { ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = "loc@UI_BACK" })

            UiDrawHintsCentered(icons)

            if InputPressed("interact") then
                resetCallback()
            end
        UiPop()
    end
end

function navigateTabs()
    if InputPressed("menu_next") then
        local idx = GamepadLayout.indexOfTab(GamepadLayout.selectedTab)
        GamepadLayout.selectedTab.selected = false
        local newIdx = math.clamp(idx + 1, 1, #GamepadLayout.tabs)
        GamepadLayout.selectedTab = GamepadLayout.tabs[newIdx]
        GamepadLayout.selectedTab.selected = true
        UiSound("common/click.ogg")

        GamepadLayout.onLayoutTabChanged(newIdx)
    end

    if InputPressed("menu_prev") then
        local idx = GamepadLayout.indexOfTab(GamepadLayout.selectedTab)
        GamepadLayout.selectedTab.selected = false
        local newIdx = math.clamp(idx - 1, 1, #GamepadLayout.tabs)
        GamepadLayout.selectedTab = GamepadLayout.tabs[newIdx]
        GamepadLayout.selectedTab.selected = true
        UiSound("common/click.ogg")

        GamepadLayout.onLayoutTabChanged(newIdx)
    end
end

function drawTabWithHintsCentered()
    local tw
    UiPush()
        -- NOTE: We must have skip drawing for it
        UiColorFilter(0,0,0,0)
        tw,_ = drawTabWithHints()
    UiPop()
    UiTranslateToWindowTopLeft(UiCenter() - tw /2, 73)
    drawTabWithHints()
    navigateTabs()
end

function drawGpLayoutDialog()
    local bgw = 1690
    local bgh = 862

    local cx = UiCenter() - bgw / 2
    local cy = UiMiddle() - bgh / 2

    -- determine correct action ico for gamepad hint
    GamepadLayout.actionIcons = {{ ico = "[[menu:menu_accept;iconsize=42,42]]", txt = "loc@UI_CHANGE" }}
    if GamepadLayout.alternateIcons ~= nil then
        GamepadLayout.actionIcons = GamepadLayout.alternateIcons
        GamepadLayout.alternateIcons = nil
    end

    UiTranslate(cx, cy)
    UiWindow(bgw, bgh)

    UiAlign("top left")
    UiColorFilter(1.0, 1.0, 1.0, 1)

    -- draw frame F590_2293_gp_layout
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiPush()
        UiColor(.0, .0, .0, 0.55)
        UiImageBox("common/box-solid-shadow-50.png", bgw, bgh, -50, -50)
    UiPop()

    UiPush()
        UiAlign("top center")
        UiTranslate(UiCenter(), 20)
        UiColor(1.0, 1.0, 1.0, 1)
        UiFont("bold.ttf", 36)
        UiText(GamepadLayout.dialogLabel)
    UiPop()
   
    if GamepadLayout.selectedTab.name ~= "menu" then 
        UiTranslateToWindowTopLeft(845, 1060)
        UiPush()
            UiTranslate(0, -240)
            gpLayoutGamepadHint(GamepadLayout.onResetRequested)
        UiPop()
        UiTranslate(-135.0, -962)
        drawMapping()
        UiTranslate(-151.0, -53.0)
        drawTabWithHintsCentered()
        UiPush()
            UiTranslate(-493.0, 73.0)
            UiList(594.0, 450.0, ListOfMappings.listItems, ListOfMappings.scrollBar)
        UiPop()
    else
        drawTabWithHintsCentered()

        UiTranslateToScreenCenter(-GamepadLayout.mappingViewW / 2, -50)

        UiBeginFrame()
        drawMapping()
        GamepadLayout.mappingViewW = UiEndFrame()

        if LastInputDevice() == UI_DEVICE_GAMEPAD then
            UiTranslateToScreenCenter(0, 797)
            UiColor(1, 1, 1, 1)
            UiDrawHintsCentered({{ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = "loc@UI_BACK"}})
        end
    end
end

function gamepad_layout_view_init()
    GamepadLayout.dialog = UiCreateDialogState()
    GamepadLayout.dialog.onDraw = function(self)
        UiPush()
            drawGpLayoutDialog()
        UiPop()
    end

    GamepadLayout.dialog.onShow = function(self)
        ListOfMappings.scrollBar:scrollToItem(1)
    end

    GamepadLayout.dialog.onClose = function(self)
        ListOfMappings.scrollBar:scrollToItem(1)
    end

    GamepadLayout.onLayoutTabChanged = function(tabIdx)
        local mode = GamepadLayout.tabs[tabIdx].name
        ListOfMappings.listItems = {}
        GamepadLayout.hint = {}
        local actionsToShow = GetLayoutActions(mode)
        local items = {}

        for i=1,#actionsToShow do
            if ActionsMetainfo[actionsToShow[i]] ~= nil and ActionsMetainfo[actionsToShow[i]].isRemappable then
                local button = GetButtonsByAction(mode, actionsToShow[i])[1]
                local ddState = deepcopy(GamepadLayout.dropDownState)
                ddState.action = actionsToShow[i]
                -- fill dropdown with available values
                local selectedIndex = 1
                for name, value in pairs(ButtonsMetainfo) do
                    if value.isRemappable then  
                        table.insert(ddState.values, "[[" .. name .. ";iconsize=42,42" .. "]]")
                        table.insert(ddState.srcButtons, name)

                        if button == name then
                            ddState.selectedIdx = selectedIndex
                        end 

                        selectedIndex = selectedIndex + 1
                    end
                end

                items[#items + 1] = { text = ActionsMetainfo[actionsToShow[i]].locKey, dropdownState = ddState }
            end
        end

        for i=1,#items do
            local listItem =
            {
                w = 594.0,
                h = 60.0,
                draw = function(self)
                    if items[i].dropdownState.isOpened then
                        GamepadLayout.alternateIcons = 
                        {
                            { ico = "[[menu:menu_accept;iconsize=42,42]]", txt = "loc@UI_BUTTON_SELECT" },
                            { ico = "[[menu:gamepad_dpad_updown;iconsize=42,42]]", txt = "loc@UI_CHANGE" }
                        }
                    end

                    drawGpLayoutItem(items[i])
                end,
            }

            table.insert(ListOfMappings.listItems, listItem)
        end

        for name, value in pairs(ButtonsMetainfo) do
            local act = GetActionByButton(mode, name)
            local hintInfo = {}
            if act ~= "none" and ActionsMetainfo[act] ~= nil then

                --special case for menu mode
                if mode == "menu" and not string.find(act, "menu") then
                    --pass
                else
                    hintInfo.active = true
                    local locKey = ActionsMetainfo[act].exLocKey ~= nil and ActionsMetainfo[act].exLocKey[mode] or ActionsMetainfo[act].locKey
                    hintInfo.txt =  GetTranslatedStringByKey(locKey)
                    hintInfo.icon = "[[" .. name .. ";iconsize=32,32" .."]] "
                    hintInfo.leftAlign = value.isIconLeft
                end
            else
                hintInfo.active = false
                hintInfo.txt = "[FIXME]Action not binded"
            end

            GamepadLayout.hint[name] = hintInfo
        end
    end

    GamepadLayout.onLayoutTabChanged(1)
end

gamepad_layout_view_init()
