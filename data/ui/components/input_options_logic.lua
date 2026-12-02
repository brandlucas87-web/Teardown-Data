#include "new_key_dialog.lua"
#include "gamepad_options_view.lua"

GameInput = {}


smoothingText = "loc@UI_TEXT_SMOOTHING"
sensitivityText = "loc@UI_TEXT_SENSITIVITY"
invertLookText = "loc@UI_TEXT_INVERT_LOOK"
toolSwayText = "loc@UI_TEXT_TOOL_SWAY"
headBobText = "loc@UI_TEXT_HEAD_BOB"
kbLayoutLabelText = "loc@UI_KB_LAYOUT"
moveForwardText = "loc@MOVE_FORWARD"
moveBackText = "loc@MOVE_BACKWARD"
moveLeftText = "loc@MOVE_LEFT"
moveRightText = "loc@MOVE_RIGHT"
jumpText = "loc@JUMP"
crouchText = "loc@CROUCH"
interactText = "loc@INTERACT"
flashlightText = "loc@FLASHLIGHT"
cameraViewText = "loc@CAMERA_VIEW"
gamepadText = ""

mapActionText = "loc@MAP"
mapActionButtonParams = "loc@TAB_UPPERCASE"

pauseActionText = "loc@PAUSE"
pauseActionButtonParams = "loc@ESC_UPPERCASE"

changeToolActionText = "loc@CHANGE_TOOL"
changeToolActionButtonParams = "loc@MOUSE_WHEEL_UPPERCASE"

useToolActionText = "loc@USE_TOOL"
useToolActionButtonParams = "loc@LMB_UPPERCASE"

grabActionText = "loc@GRAB"
grabActionButtonParams = "loc@HOLD_RMB_UPPERCASE"


grabDistanceActionText = "loc@GRAB_DISTANCE"
grabDistanceActionButtonParams = "loc@HOLD_RMB_MOUSE_WHEEL_UPPERCASE"

throwActionText = "loc@THROW"
throwActionButtonParams = "loc@HOLD_RMB_LMB_UPPERCASE"

sliderSensitivityParams = {}
sliderSmoothingParams = {}
sliderHeadBobParams = {}
stepperInvertLookParams = {}
stepperToolSwayParams = {}
toolSwayTooltip = {}
headBobTooltip = {}
gamepadButtonParams = {}
moveForwardButtonParams = {}
moveBackButtonParams = {}
moveLeftButtonParams = {}
moveRightButtonParams = {}
jumpButtonParams = {}
crouchButtonParams = {}
interactButtonParams = {}
flashlightButtonParams = {}
resetInputButtonParams = {}
cameraViewButtonParams = {}

function input_options_logic_init()
    sliderSensitivityParams = 
    {
        currentVal = GetInt("options.input.sensitivity"),
        minVal = 25,
        maxVal = 200,
        step = 1,
        rawVal = 0,
        span = 0,

        onValueChanged = function(self)
            SetInt("options.input.sensitivity", self.currentVal)
        end,

        indicatorGetter = function(self)
            return tostring(sliderSensitivityParams.currentVal)
        end,
    }
    sliderSensitivityParams.span = sliderSensitivityParams.maxVal - sliderSensitivityParams.minVal
    sliderSensitivityParams.rawVal = (sliderSensitivityParams.currentVal - sliderSensitivityParams.minVal) / sliderSensitivityParams.span



    sliderSmoothingParams = 
    {
        currentVal = GetInt("options.input.smoothing"),
        minVal = 0,
        maxVal = 100,
        step = 1,
        rawVal = 0,
        span = 0,

        onValueChanged = function(self)
            SetInt("options.input.smoothing", self.currentVal)
        end,

        indicatorGetter = function(self)
            return tostring(sliderSmoothingParams.currentVal)
        end,
    }
    sliderSmoothingParams.span = sliderSmoothingParams.maxVal - sliderSmoothingParams.minVal
    sliderSmoothingParams.rawVal = (sliderSmoothingParams.currentVal - sliderSmoothingParams.minVal) / sliderSmoothingParams.span


    stepperInvertLookParams = 
    {
        currentIdx = GetInt("options.input.invert") + 1,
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
            SetInt("options.input.invert", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.input.invert", self.currentIdx - 1)
        end,
    }

    stepperToolSwayParams = 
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
    }

    toolSwayTooltip = 
    {
        header = "loc@UI_TEXT_TOOL_SWAY",
        description = "loc@UI_TOOLTIP_CONTROL_THE"
    }

    sliderHeadBobParams = 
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
            return tostring(sliderHeadBobParams.currentVal)
        end,
    }
    sliderHeadBobParams.span = sliderHeadBobParams.maxVal - sliderHeadBobParams.minVal
    sliderHeadBobParams.rawVal = (sliderHeadBobParams.currentVal - sliderHeadBobParams.minVal) / sliderHeadBobParams.span

    headBobTooltip = 
    {
        header = "loc@UI_TEXT_HEAD_BOB",
        description = "loc@UI_TOOLTIP_SCALE_THE_HEAD_BOBBING"
    }


    gamepadText = "loc@UI_TEXT_GAMEPAD"
    gamepadText = IsRunningOnXbox() and "loc@UI_TEXT_GAMEPAD_XBOX" or "loc@UI_TEXT_GAMEPAD"
    gamepadButtonParams = 
    {
        text = "loc@UI_BUTTON_NO_GAMEPAD",

        onPressed = function(self)
            local hasController = GetBool("game.hascontroller")
            local showGamepadSettings = hasController and not IsRunningOnSteam()
            if showGamepadSettings then
                SetValue("gOptionTemporaryHideScale", 0, "linear", 0.1)
                GamepadSettings.dialog.onNavigateBack = function(self)
                    SetValue("gOptionTemporaryHideScale", 1, "linear", 0.1)
                end
                GamepadSettings.dialog:show()
            elseif hasController and IsRunningOnSteam() then
                Command("game.steam.showbindingpanel")
            end
            UiSound("common/click.ogg")
        end,

        update = function(self)
            local hasController = GetBool("game.hascontroller")
            local showGamepadSettings = hasController and not IsRunningOnSteam()
            if showGamepadSettings then
                self.text = "loc@UI_GP_CONFIGURE"
            elseif hasController and IsRunningOnSteam() then
                self.text = "loc@UI_BUTTON_STEAM_CONFIGURATION"
            else
                self.text = "loc@UI_BUTTON_NO_GAMEPAD"
            end
        end
    }

    GameInput.buttonComponents = {}

    GameInput.validateKey = function(key, action)
        for i=1,#GameInput.buttonComponents do
            local actionName = GameInput.buttonComponents[i].actionName
            local actionKey = string.lower(GetString(actionName))
            if actionName ~= action and actionKey == key then
                local conflictingInfo =
                {
                    locKey = GameInput.buttonComponents[i].readableNameLocKey,
                    actionName = GameInput.buttonComponents[i].actionName
                }

                Teardown.ExistingKeyWarningDialog.currentActionName = action
                Teardown.ExistingKeyWarningDialog.conflictingInfo = conflictingInfo

                Teardown.ExistingKeyWarningDialog.onAccept = function(self)
                    self:hide()
                    Teardown.NewKeyDialog:hide()
                    SetString(self.currentActionName, GetString(self.conflictingInfo.actionName))
                    SetString(self.conflictingInfo.actionName, "")
                end

                Teardown.ExistingKeyWarningDialog:show()

                return false
            end
        end

        return true
    end


    GameInput.newKeyLogic = function(newKeyDialog)
        local key = string.lower(InputLastPressedKey())
        if InputPressed("menu_cancel") then
            newKeyDialog:hide()
        elseif key ~= "" and key ~= "tab" and key~= "esc" and tonumber(key) == nil then
            if GameInput.validateKey(key, newKeyDialog.currentCallerInfo.actionName) then
                SetString(newKeyDialog.currentCallerInfo.actionName, key)
                Ui.ActionIcons.iconsCache = {}
                newKeyDialog:hide()
            end
        end
    end


    GameInput.showNewKeyDialog = function(buttonComponent)
        local callerInfo = 
        {
            focusId = UiFocusedComponentId(),
            actionName = buttonComponent.actionName,
        }

        Teardown.NewKeyDialog.currentCallerInfo = callerInfo
        Teardown.NewKeyDialog.onLogicUpdate = GameInput.newKeyLogic
        Teardown.NewKeyDialog.title.text = "loc@UI_DIALOG_NEW_KEY_UPPERCASE"
        Teardown.NewKeyDialog.note.text = "loc@UI_DIALOG_PRESS_ANY_OR"
        Teardown.NewKeyDialog:show()
    end


    moveForwardButtonParams = 
    {
        readableNameLocKey = "MOVE_FORWARD",
        actionName = "options.input.keymap.up",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, moveForwardButtonParams)



    moveBackButtonParams = 
    {
        readableNameLocKey = "MOVE_BACKWARD",
        actionName = "options.input.keymap.down",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, moveBackButtonParams)


    moveLeftButtonParams = 
    {
        readableNameLocKey = "MOVE_LEFT",
        actionName = "options.input.keymap.left",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, moveLeftButtonParams)


    moveRightButtonParams = 
    {
        readableNameLocKey = "MOVE_RIGHT",
        actionName = "options.input.keymap.right",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, moveRightButtonParams)


    jumpButtonParams = 
    {
        readableNameLocKey = "JUMP",
        actionName = "options.input.keymap.jump",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, jumpButtonParams)


    crouchButtonParams = 
    {
        readableNameLocKey = "CROUCH",
        actionName = "options.input.keymap.crouch",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, crouchButtonParams)


    interactButtonParams = 
    {
        readableNameLocKey = "INTERACT",
        actionName = "options.input.keymap.interact",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, interactButtonParams)


    flashlightButtonParams = 
    {
        readableNameLocKey = "FLASHLIGHT",
        actionName = "options.input.keymap.flashlight",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, flashlightButtonParams)

    cameraViewButtonParams = 
    {
        readableNameLocKey = "CAMERA_VIEW",
        actionName = "options.input.keymap.camera_view",

        text = function(self)
            return string.upper(GetString(self.actionName))
        end,

        onPressed = function(self)
            GameInput.showNewKeyDialog(self)
        end,
    }
    table.insert(GameInput.buttonComponents, cameraViewButtonParams)

    resetInputButtonParams = 
    {
        text = "loc@UI_RESET_TO_DEFAULT_LAYOUT",

        onPressed = function(self)
            Command("options.input.keymap.resettodefault")
            Ui.ActionIcons.iconsCache = {}
        end,
    }
end

input_options_logic_init()
