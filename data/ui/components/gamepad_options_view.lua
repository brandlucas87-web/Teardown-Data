#include "common_components.lua"
#include "gamepad_options_logic.lua"
#include "ui/ui_extensions.lua"

function drawComponent_GamepadLayout_(p0, p1)
    local GamepadLayout_navId = UiNavGroupBegin()
    UiNavGroupSize(1008.0, 50.0)
    local GamepadLayout_isFocued = UiReceivesInput() and (UiIsMouseInRect(1008.0, 50.0) or UiIsComponentInFocus(GamepadLayout_navId))
    local buttonOffset = 875
    if IsRunningOnSteam() then
        buttonOffset = 955
    end

    if GamepadLayout_isFocued then
        -- draw frame GamepadLayout
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiColor(1, 1, 1, 1)
                UiImageBox("common/rect_c#d9d9d9_o1.00_cr8.png", 1008.0, 50.0, 9, 9)
            UiPop()
            UiPush()
                UiTranslate(11.947021484375, 15)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiPush()
                UiFont("regular.ttf", 27)
                UiAlign("right top")
                UiButtonImageBox("", 0, 0)
                UiTranslate(buttonOffset, 12)
                UiButtonHoverColor(1, 1, 1, 1)
                UiColor(1, 1, 0.65, 1)
                if UiTextButton(p1.text, 431.5, 39.5) then
                    p1:onPressed()
                end
            UiPop()
        UiPop()
    else
        -- draw frame GamepadLayout
        UiPush()
            UiColorFilter(1.0, 1.0, 1.0, 1)
            UiPush()
                UiTranslate(11.947021484375, 15)
                UiColor(1.0, 1.0, 1.0, 0.800000011920929)
                UiFont("regular.ttf", 27)
                UiText(p0)
            UiPop()
            UiPush()
                UiFont("regular.ttf", 27)
                UiAlign("right top")
                UiButtonImageBox("", 0, 0)
                UiTranslate(buttonOffset, 12)
                UiColor(0.5291666388511658, 0.5291666388511658, 0.5291666388511658, 1)
                if UiTextButton(p1.text, 431.5, 39.5) then
                    p1:onPressed()
                end
            UiPop()
        UiPop()
    end
    UiNavGroupEnd()
end


GamepadSettings.backGround = 
{
    w = 12.0,
    h = 432.0,

    draw = function()
        UiPush()
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#525252_o1.00_cr4.png", 12.0, 432.0, 4, 4)
        UiPop()
    end,
}
GamepadSettings.thumb = 
{
    w = 8.0,
    h = 127.0,

    draw = function()
        UiPush()
            UiTranslate(2.0, 2.0)
            UiColor(1, 1, 1, 1)
            UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", 8.0, 127.0, 3, 3)
        UiPop()
    end,
}
GamepadSettings.scrollBar = UiCreateScrollBar(GamepadSettings.thumb, GamepadSettings.backGround)
function drawComponent_f566_1294_Window_ui_()
    -- draw frame F566_1294_Window_ui
    UiPush()
        UiColorFilter(1.0, 1.0, 1.0, 1)
        UiPush()
            UiList(1008.0, 600.0, GamepadSettings.listItems, GamepadSettings.scrollBar)
        UiPop()
    UiPop()
end

GamepadSettings.alternateIcons = nil

function drawGamepadOptions()
    GamepadSettings.alternateIcons = nil

    if not IsRunningOnPC() and not IsRunningOnApple() then
        
        GamepadLayout.dialog:update()
        gamepadLayoutButtonParams:update()

    	UiPush()
    	    UiAlign("top left")
    	    UiTranslate(-482, -50)
    	    UiColorFilter(1.0, 1.0, 1.0, 1)
    	    drawComponent_f566_1294_Window_ui_()
    	UiPop()
        UiPush()
            UiTranslateToScreenCenter(0, 600)
            drawGenericOptionHint(GamepadSettings.onResetRequested)
        UiPop()
    else
        UiPush()
            local windowW = 1184
            local windowH = 862
            UiTranslateToScreenCenter(-windowW / 2, 0)
            UiTranslateToScreenMiddle(0, -windowH / 2)
            UiAlign("top left")
            UiWindow(windowW, windowH)
            UiPush()
                UiColor(.0, .0, .0, 0.55)
                UiImageBox("common/box-solid-shadow-50.png", windowW, windowH, -50, -50)
            UiPop()

            -- draw header text 
            UiPush()
                UiTranslate(0, 30)
                UiAlign("middle center")
                UiFont("bold.ttf", 37)
                local ox,oy = UiCenter()
                UiTranslate(ox, oy)
                local header = GetTranslatedStringByKey("UI_BUTTON_OPTIONS_UPPERCASE")
                UiText(header)
            UiPop()

            UiPush()
                UiTranslate(100, 100)
                UiAlign("top left")
                UiColorFilter(1.0, 1.0, 1.0, 1)
                drawComponent_f566_1294_Window_ui_()
            UiPop()
            UiPush()
                UiTranslateToScreenCenter(0, 820)
                drawGenericOptionHint(GamepadSettings.onResetRequested, GamepadSettings.alternateIcons)
            UiPop()
        UiPop()
    end
end

function gamepad_options_view_init()
    GamepadSettings.dialog = UiCreateDialogState()

    GamepadSettings.dialog.onDraw = function(self)
        drawGamepadOptions()
    end

    GamepadSettings.dialog.onShow = function(self)
        GamepadSettings.scrollBar:scrollToItem(1)
    end

    GamepadSettings.dialog.onClose = function(self)
        GamepadSettings.scrollBar:scrollToItem(1)
    end

    GamepadSettings.init = function()
        GamepadSettings.listItems = {}

        --open mapping window
        gamepadLayoutButtonParams = 
        {
            text = "loc@UI_GP_CHANGE_LAYOUT",
        
            update = function(self)
                local hasController = GetBool("game.hascontroller")

                if not hasController then
                    self.text = "loc@UI_BUTTON_NO_GAMEPAD"
                elseif IsRunningOnSteam() then
                    self.text = "loc@UI_BUTTON_STEAM_CONFIGURATION"
                else
                    self.text = "loc@UI_GP_CHANGE_LAYOUT"
                end
            end,
        
            onPressed = function(self)
                local hasController = GetBool("game.hascontroller")

                if not hasController then
                    UiSound("common/click.ogg")
                    return
                end

                if IsRunningOnSteam() then
                    Command("game.steam.showbindingpanel")
                else
                    GamepadSettings.dialog:hide()

                    if IsRunningOnPC() or IsRunningOnApple() then
                        GamepadLayout.dialog.onNavigateBack = function(self)
                            GamepadSettings.dialog:show()
                        end
                    else
                        SetValue("gOptionTemporaryHideScale", 0, "linear", 0.1)
                        GamepadLayout.dialog.onNavigateBack = function(self)
                            SetValue("gOptionTemporaryHideScale", 1, "linear", 0.1)
                        end
                    end
                    GamepadLayout.dialog:show()
                end
                UiSound("common/click.ogg")
            end,

            forceUpdate = function(self)
            end
        }
        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = gamepadLayoutButtonParams,
            isButton = true,
        
            draw = function(self)
                local selectedItem = GamepadSettings.listItems[GamepadSettings.scrollBar.selectedIdx]
                if selectedItem ~= nil and selectedItem.isButton then
                    GamepadSettings.alternateIcons = {{ ico = "[[menu:menu_accept;iconsize=42,42]]", txt = "loc@UI_CHANGE" }}
                end   

                drawComponent_GamepadLayout_(IsRunningOnXbox() and "loc@UI_GP_LAYOUT_XBOX" or "loc@UI_GP_LAYOUT", self.params)
            end,
        })

        --Vibration toggle
        local stepperVibrationParams = 
        {
            currentIdx = 2,
            allValues = { "loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
            isCyclic = false,
        
            getCurrentValue = function(self)
                return self.allValues[self.currentIdx]
            end,
        
            onNext = function(self)
                self.currentIdx = self.currentIdx + 1
                if self.currentIdx > #self.allValues then
                    self.currentIdx = 1
                end
                if self.currentIdx == 2 then
                    SetString("options.input.gamepad.vibration", "strong")
                else
                    SetString("options.input.gamepad.vibration", "off")
                end
            end,
        
            onPrev = function(self)
                self.currentIdx = self.currentIdx - 1
                if self.currentIdx < 1 then
                    self.currentIdx = #self.allValues
                end
                if self.currentIdx == 2 then
                    SetString("options.input.gamepad.vibration", "strong")
                else
                    SetString("options.input.gamepad.vibration", "off")
                end
            end,

            forceUpdate = function(self)
                if GetString("options.input.gamepad.vibration") == "off" then
                    self.currentIdx = 1
                else
                    self.currentIdx = 2
                end
            end
        }

        stepperVibrationParams:forceUpdate()
        
        table.insert(GamepadSettings.listItems,{
            w = 1008.0,
            h = 50.0,
            params = stepperVibrationParams,
        
            draw = function(self)
                local txt = not IsRunningOnPlaystation() and "loc@UI_GP_VIBRATION" or "loc@UI_GP_VIBRATION_PS5"
                drawOptionsListItemWithStepper(txt, self.params)
            end,
        })

        --Trigger effect toggle
        local stepperTriggerEffectParams = 
        {
            currentIdx = 1,
            allValues = { "loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED" },
            isCyclic = false,
        
            getCurrentValue = function(self)
                return self.allValues[self.currentIdx]
            end,
        
            onNext = function(self)
                self.currentIdx = self.currentIdx + 1
                if self.currentIdx > #self.allValues then
                    self.currentIdx = 1
                end
                if self.currentIdx == 2 then
                    SetString("options.input.gamepad.triggerEffects", "strong")
                else
                    SetString("options.input.gamepad.triggerEffects", "off")
                end
            end,
        
            onPrev = function(self)
                self.currentIdx = self.currentIdx - 1
                if self.currentIdx < 1 then
                    self.currentIdx = #self.allValues
                end
                if self.currentIdx == 2 then
                    SetString("options.input.gamepad.triggerEffects", "strong")
                else
                    SetString("options.input.gamepad.triggerEffects", "off")
                end
            end,

            forceUpdate = function(self)
                if GetString("options.input.gamepad.triggerEffects") == "off" then
                    self.currentIdx = 1
                else
                    self.currentIdx = 2
                end
            end
        }

        stepperTriggerEffectParams:forceUpdate()
        
        if IsRunningOnPlaystation5() or IsRunningOnApple() then
            table.insert(GamepadSettings.listItems,{
                w = 1008.0,
                h = 50.0,
                params = stepperTriggerEffectParams,
            
                draw = function(self)
                    local txt = not IsRunningOnPlaystation() and "loc@UI_GP_TRIGGER_EFFECT" or "loc@UI_GP_TRIGGER_EFFECT_PS5"
                    drawOptionsListItemWithStepper(txt, self.params)
                end,
            })
        end

        -- sensitivity curve
        local stepperSensCurveParams = 
        {
            currentIdx = 1,
            allValues = { "loc@UI_GP_SENS_CURVE_STANDARD", "loc@UI_GP_SENS_CURVE_LINEAR" },
            isCyclic = false,
        
            getCurrentValue = function(self)
                return self.allValues[self.currentIdx]
            end,
        
            onNext = function(self)
                self.currentIdx = self.currentIdx + 1
                if self.currentIdx > #self.allValues then
                    self.currentIdx = 1
                end
                if self.currentIdx == 2 then
                    SetInt("options.input.gamepad.stick.right.preset", 0)
                else
                    SetInt("options.input.gamepad.stick.right.preset", 5)
                end
            end,
        
            onPrev = function(self)
                self.currentIdx = self.currentIdx - 1
                if self.currentIdx < 1 then
                    self.currentIdx = #self.allValues
                end
                if self.currentIdx == 2 then
                    SetInt("options.input.gamepad.stick.right.preset", 0)
                else
                    SetInt("options.input.gamepad.stick.right.preset", 5)
                end
            end,

            forceUpdate = function(self)
                if GetInt("options.input.gamepad.stick.right.preset") == 5 then
                    self.currentIdx = 1
                else
                    self.currentIdx = 2
                end
            end
        }

        stepperSensCurveParams:forceUpdate()
        
        local sensCurveTooltip = 
        {
            header = "loc@UI_GP_SENS_CURVE",
            description = "loc@UI_TOOLTIP_GP_SENS_CURVE"
        }

        table.insert(GamepadSettings.listItems,{
            w = 1008.0,
            h = 50.0,
            params = stepperSensCurveParams,
        
            draw = function(self)
                sensCurveTooltip.x = self.w + 100
                sensCurveTooltip.y = 0
                drawOptionsListItemWithStepper(sensCurveTooltip.header, self.params, sensCurveTooltip)
            end,
        })
        
        -- horisontal sensitivity
        local sliderHorSensitivityParams = 
        {
            currentVal = 1,
            minVal = 1,
            maxVal = 10,
            step = 1,
            rawVal = 0,
            span = 0,
        
            onValueChanged = function(self)
                SetInt("options.input.controller_sensitivity_x", self.currentVal * 10)
            end,
        
            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,

            forceUpdate = function(self)
                self.currentVal = math.floor(GetInt("options.input.controller_sensitivity_x") / 10)
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end
        }

        sliderHorSensitivityParams:forceUpdate()

        local horSensitivityTooltip = 
        {
            header = "loc@UI_GP_HOR_SENS",
            description = "loc@UI_TOOLTIP_GP_HOR_SENS"
        }

        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = sliderHorSensitivityParams,
        
            draw = function(self)
                horSensitivityTooltip.x = self.w + 100
                horSensitivityTooltip.y = 0
                drawOptionsListItemWithSlider(horSensitivityTooltip.header, self.params, horSensitivityTooltip)
            end,
        })
        
        -- vertical sensitivity
        local sliderVertSensitivityParams = 
        {
            currentVal = 1,
            minVal = 1,
            maxVal = 10,
            step = 1,
            rawVal = 0,
            span = 0,
        
            onValueChanged = function(self)
                SetInt("options.input.controller_sensitivity_y", self.currentVal * 10)
            end,
        
            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,

            forceUpdate = function(self)
                self.currentVal = math.floor(GetInt("options.input.controller_sensitivity_y") / 10)
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end
        }

        sliderVertSensitivityParams:forceUpdate()
        
        local vertSensitivityTooltip = 
        {
            header = "loc@UI_GP_VERT_SENS",
            description = "loc@UI_TOOLTIP_GP_VERT_SENS"
        }

        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = sliderVertSensitivityParams,
        
            draw = function(self)
                vertSensitivityTooltip.x = self.w + 100
                vertSensitivityTooltip.y = 0
                drawOptionsListItemWithSlider(vertSensitivityTooltip.header, self.params, vertSensitivityTooltip)
            end,
        })
        
        -- ADS sensitivity
        local sliderAimSensitivityParams = 
        {
            currentVal = 1,
            minVal = 1,
            maxVal = 10,
            step = 1,
            rawVal = 0,
            span = 0,
        
            onValueChanged = function(self)
                SetInt("options.input.zoom_sensitivity", self.currentVal * 10)
            end,
        
            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,

            forceUpdate = function(self)
                self.currentVal = math.floor(GetInt("options.input.zoom_sensitivity") / 10)
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end
        }

        sliderAimSensitivityParams:forceUpdate()
        
        local aimSensitivityTooltip = 
        {
            header = "loc@UI_GP_AIM_SENS",
            description = "loc@UI_TOOLTIP_GP_AIM_SENS"
        }

        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = sliderAimSensitivityParams,
        
            draw = function(self)
                aimSensitivityTooltip.x = self.w + 100
                aimSensitivityTooltip.y = 0
                drawOptionsListItemWithSlider(aimSensitivityTooltip.header, self.params, aimSensitivityTooltip)
            end,
        })

        -- Deadzone left
        local sliderLeftDeadzoneParams = 
        {
            currentVal = 0,
            minVal = 0,
            maxVal = 0.5,
            step = 0.02,
            rawVal = 0,
            span = 0,
        
            onValueChanged = function(self)
                SetInt("options.input.gamepad.stick.left.inner_deadzone", self.currentVal * 100)
            end,
        
            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,

            forceUpdate = function(self)
                self.currentVal = GetInt("options.input.gamepad.stick.left.inner_deadzone") / 100
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end
        }

        sliderLeftDeadzoneParams:forceUpdate()
        
        local leftDeadzoneTooltip = 
        {
            header = "loc@UI_GP_LEFT_STICK_DZ",
            description = "loc@UI_TOOLTIP_GP_LEFT_STICK_DZ"
        }

        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = sliderLeftDeadzoneParams,
        
            draw = function(self)
                local txt = not IsRunningOnPlaystation() and "loc@UI_GP_LEFT_STICK_DZ" or "loc@UI_GP_LEFT_STICK_DZ_PS5"
                leftDeadzoneTooltip.header = txt
                leftDeadzoneTooltip.x = self.w + 100
                leftDeadzoneTooltip.y = 0
                drawOptionsListItemWithSlider(txt, self.params, leftDeadzoneTooltip)
            end,
        })
        
        -- Deadzone right
        local sliderRightDeadzoneParams = 
        {
            currentVal = 0,
            minVal = 0,
            maxVal = 0.5,
            step = 0.02,
            rawVal = 0,
            span = 0,
        
            onValueChanged = function(self)
                SetInt("options.input.gamepad.stick.right.inner_deadzone", self.currentVal * 100)
            end,
        
            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,

            forceUpdate = function(self)
                self.currentVal = GetInt("options.input.gamepad.stick.right.inner_deadzone") / 100
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end
        }

        sliderRightDeadzoneParams:forceUpdate()
        
        local rightDeadzoneTooltip = 
        {
            header = "loc@UI_GP_RIGHT_STICK_DZ",
            description = "loc@UI_TOOLTIP_GP_RIGHT_STICK_DZ"
        }

        table.insert(GamepadSettings.listItems, {
            w = 1008.0,
            h = 50.0,
            params = sliderRightDeadzoneParams,
        
            draw = function(self)
                local txt = not IsRunningOnPlaystation() and "loc@UI_GP_RIGHT_STICK_DZ" or "loc@UI_GP_RIGHT_STICK_DZ_PS5"
                rightDeadzoneTooltip.header = txt
                rightDeadzoneTooltip.x = self.w + 100
                rightDeadzoneTooltip.y = 0
                drawOptionsListItemWithSlider(txt, self.params, rightDeadzoneTooltip)
            end,
        })

        -- Invert Y-Axis
        local stepperInvertYAxisParams =
        {
            currentIdx = 2,
            allValues = { "loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
            isCyclic = false,
    
            getCurrentValue = function(self)
                return self.allValues[self.currentIdx]
            end,
    
            onNext = function(self)
                self.currentIdx = self.currentIdx + 1
                if self.currentIdx > #self.allValues then
                    self.currentIdx = 1
                end
                if self.currentIdx == 2 then
                    SetInt("options.input.invert", 1)
                else
                    SetInt("options.input.invert", 0)
                end
            end,
    
            onPrev = function(self)
                self.currentIdx = self.currentIdx - 1
                if self.currentIdx < 1 then
                    self.currentIdx = #self.allValues
                end
                if self.currentIdx == 2 then
                    SetInt("options.input.invert", 1)
                else
                    SetInt("options.input.invert", 0)
                end
            end,

            forceUpdate = function(self)
                if GetInt("options.input.invert") == 0 then
                    self.currentIdx = 1
                else
                    self.currentIdx = 2
                end
            end
        }

        stepperInvertYAxisParams:forceUpdate()
	
        local invertYAxisTooltip = 
        {
            header = "loc@UI_INVERT_Y_AXIS",
            description = "loc@UI_TOOLTIP_GP_INVERT_Y_AXIS"
        }

        table.insert(GamepadSettings.listItems,{
            w = 1008.0,
            h = 50.0,
            params = stepperInvertYAxisParams,
    
            draw = function(self)
                invertYAxisTooltip.x = self.w + 100
                invertYAxisTooltip.y = 0
                drawOptionsListItemWithStepper(invertYAxisTooltip.header, self.params, invertYAxisTooltip)
            end,
        })
    
        local stepperToolSwayParams = 
        {
            currentIdx = GetInt("options.input.toolsway") + 1,
            allValues = {"loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
            isCyclic = false,

            getCurrentValue = function(self)
                return self.allValues[self.currentIdx]
            end,

            onNext = function(self)
                self.currentIdx = self.currentIdx + 1
                if self.currentIdx > #self.allValues then
                     self.currentIdx = 1
                end
                SetInt("options.input.toolsway", self.currentIdx - 1)
            end,

            onPrev = function(self)
                self.currentIdx = self.currentIdx - 1
                if self.currentIdx < 1 then
                    self.currentIdx = #self.allValues
                end
                SetInt("options.input.toolsway", self.currentIdx - 1)
            end,
            forceUpdate = function(self)
                self.currentIdx = GetInt("options.input.toolsway") + 1
            end,
        }

        stepperToolSwayParams:forceUpdate()

        local toolSwayTooltip = 
        {
            header = "loc@UI_TEXT_TOOL_SWAY",
            description = "loc@UI_TOOLTIP_CONTROL_THE"
        }

        table.insert(GamepadSettings.listItems,{
            w = 1008.0,
            h = 50.0,
            params = stepperToolSwayParams,
    
            draw = function(self)
                toolSwayTooltip.x = self.w + 100
                toolSwayTooltip.y = 0 
                drawOptionsListItemWithStepper(toolSwayTooltip.header, self.params, toolSwayTooltip)
            end,
        })

        local sliderHeadBobParams = 
        {
            currentVal = GetInt("options.input.headbob"),
            minVal = 0,
            maxVal = 100,
            step = 1,
            rawVal = 0,
            span = 0,

            onValueChanged = function(self)
                SetInt("options.input.headbob", self.currentVal)
            end,

            indicatorGetter = function(self)
                return tostring(self.currentVal)
            end,
            forceUpdate = function(self)
                self.currentVal = GetInt("options.input.headbob")
                self.span = self.maxVal - self.minVal
                self.rawVal = (self.currentVal - self.minVal) / self.span
            end,
        }
        sliderHeadBobParams:forceUpdate()

        local headBobTooltip = 
        {
            header = "loc@UI_TEXT_HEAD_BOB",
            description = "loc@UI_TOOLTIP_SCALE_THE_HEAD_BOBBING"
        }
        table.insert(GamepadSettings.listItems,{
            w = 1008.0,
            h = 50.0,
            params = sliderHeadBobParams,

            draw = function(self)
                headBobTooltip.x = self.w + 100
                headBobTooltip.y = 0 
                drawOptionsListItemWithSlider(headBobTooltip.header, self.params, headBobTooltip)
            end,
        })
    end

    GamepadSettings.init()

    GamepadSettings.onResetRequested = function()
        Command("options.input.gamepad.resetparams")

        for i=1,#GamepadSettings.listItems do
            GamepadSettings.listItems[i].params:forceUpdate()
        end
    end
end

gamepad_options_view_init()