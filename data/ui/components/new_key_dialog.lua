#include "ui/ui_extensions.lua"
#include "ui/components/common_components.lua"

Teardown.NewKeyDialog = Ui.Window
{
    w = 440,
    h = 230,

    onTop = true,

    currentCallerInfo = nil,

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 9,
            color = { 0, 0, 0, 0.55 }
        },

        Ui.Text
        {
            id = "title",

            hAlign = Ui.H.Center,
            vAlign = Ui.V.Top,
            margin = { top = 35 },

            font = { "bold.ttf", 30 },
            wrapWidth = Ui.bind().root.w - 40,
            linesAlignment = Ui.TextAlignment.Center,
            text = "loc@UI_DIALOG_NEW_KEY_UPPERCASE"
        },

        Ui.Frame
        {
            w = Ui.bind().root.w,
            h = Ui.bind():call(
                function(it, _) 
                    return it.root.h 
                        - (it.root.title.h + it.root.title.margin.top) 
                        - (it.root.cancelBtnLayout.h + it.root.cancelBtnLayout.margin.bottom)
                    end),

            margin = { top = Ui.bind().root.title.h + Ui.bind().root.title.margin.top },

            Ui.Text
            {
                id = "note",

                hAlign = Ui.H.Center,
                vAlign = Ui.V.Middle,

                font = { "regular.ttf", 22 },
                wrapWidth = Ui.bind().root.w - 40,
                linesAlignment = Ui.TextAlignment.Center,
                text = "loc@UI_DIALOG_PRESS_ANY_OR"
            },
        },

        Ui.VerticalLayout
        {
            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,

            margin = { bottom = 30 },

            id = "cancelBtnLayout",

            Teardown.GenericButton
            {
                id = "cancelButton",

                hAlign = Ui.H.Center,
                vAlign = Ui.V.Middle,

                visible = Ui.bind():call(function() return LastInputDevice() ~= UI_DEVICE_GAMEPAD end),

                w = 180,
                h = 40,
                fontSize = 25,
                text = "loc@UI_BUTTON_CANCEL",

                onPressed = function(self)
                    self.root:hide()
                    Ui._ObjectHelpers.call(self.root, "onCancel")
                end
            },

            Teardown.GamePadHint
            {
                id = "cancelHint",

                hAlign = Ui.H.Center,
                vAlign = Ui.V.Middle,

                visible = Ui.bind():call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end),

                action = "menu_cancel",
                icon = Ui.ActionIcons["menu:menu_cancel"],
                text = "loc@UI_BUTTON_CANCEL",

                onAction = function(self)
                    self.root:hide()
                    Ui._ObjectHelpers.call(self.root, "onCancel")
                end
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
    }
}


Teardown.ExistingKeyWarningDialog = Teardown.WarningDialog
{
    currentActionName = nil,
    conflictingInfo = nil,
    parentDialog = nil,

    warningNote = { text = "loc@UI_THE_KEY_IN_USE_WARNING" },
    warningDetails = { text = "loc@UI_THE_KEY_IN_USE_DETAILS" },

    onCancel = function(self)
        Teardown.NewKeyDialog:hide()
    end,

    onShow = function(self)
        local readableName = GetTranslatedStringByKey(self.conflictingInfo.locKey.."_UPPERCASE")
        self.warningDetails.text = "loc@UI_THE_KEY_IN_USE_DETAILS," .. "\"" .. readableName .. "\""
    end
}