#include "../avatarui_common.lua"

Avatar.ModdedItemView = function(obj)
    local bindChar = Ui.bind().viewModel.model
    local ds = Ui.bind().drawState

    local item = Ui.Frame
    {
        w = 375,
        h = 42,

        mainView = {
            margin = 
            { 
                top = bindChar.isLocked:bnot():band(ds.pressed):band(2):bor(0), 
                left = bindChar.isLocked:bnot():band(ds.pressed):band(10):bor(8)
            }
        },

        Ui.Frame
        {
            id = "mainView",
            resizeToParent = true,

            Ui.RectOutline
            {
                id = "highlight",
                resizeToParent = true,
                thickness = 2,
                cornerRadius = 4,
                color = bindChar.isFocused:band({ 1, 1, 0.5 }):bor({ 0.7, 0.7, 0.3}),
                visible = bindChar.isFocused:bor(Ui.bind().parent.drawState.hovered)
            },

            Ui.Rect
            {
                id = "preview",

                vAlign = Ui.V.Middle,
                w = 36,
                h = 36,
                margin = { left = 3 },

                cornerRadius = 4,
                fillImagePath = bindChar.preview
            },

            Ui.Text
            {
                vAlign = Ui.V.Middle,
                margin = { left = 50 },
                id = "charName",
                font = { "medium.ttf", 22 },
                text = bindChar.name,
                color = { 1, 1, 1, 0.8 },
                uniformHeight = true,

                onPreDraw = function(self)
                    local w = self.viewModel.model.isSelected and 275 or 310
                    UiClipRect(w, 42, true)
                end
            },

            Ui.Image
            {
                id = "tickMark",

                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Right,
                margin = { right = 3 },

                w = 36,
                h = 36,

                path = "avatarui/resources/tickmark.png",
                visible = bindChar.isSelected
            }
        }
    }

    return item:new(obj)
end
