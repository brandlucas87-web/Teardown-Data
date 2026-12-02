#include "../avatarui_common.lua"

Avatar.FamilyItemViewPC = function(obj)
    local bindChar = Ui.bind().viewModel.model
    local ds = Ui.bind().drawState

    local item = Ui.Frame
    {
        w = 350,
        h = 50,

        mainView = {
            margin = 
            { 
                top = bindChar.isLocked:bnot():band(ds.pressed):band(2):bor(0), 
                left = bindChar.isLocked:bnot():band(ds.pressed):band(2):bor(0)
            }
        },

        Ui.Frame
        {
            id = "mainView",

            w = 350,
            h = 50,

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 7,
                color = 0x10000009B
            },

            Ui.RectOutline
            {
                id = "highlight",
                resizeToParent = true,
                cornerRadius = 7,
                thickness = 2,
                color = bindChar.isFocused:band({ 1, 1, 0.49 }):bor({ 0.7, 0.7, 0.3}),
                visible = bindChar.isLocked:bnot():band(bindChar.isFocused:bor(Ui.bind().parent.drawState.hovered))
            },

		    Ui.Rect
		    {
			    w = 42,
			    h = 42,
			    fillImagePath = bindChar.preview,
			    cornerRadius = 4,
			    margin = { left = 4, top = 4 },
		    },

            Ui.Text
            {
                vAlign = Ui.V.Middle,
                margin = { left = 60 },
                id = "skinName",
                font = { "bold.ttf", 20 },
                text = bindChar.name,
                color = { 1, 1, 1, 0.8 },
                uniformHeight = true
            },

            Ui.Image
            {
                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Right,
                margin = { right = 10 },

                w = 41,
                h = 41,
                color = { 0.8, 0.8, 0.8 },

                id = "lockIcon",
                path = "avatarui/resources/lockicon.png",
                visible = bindChar.isLocked
            },

            Ui.Image
            {
                id = "tickMark",

                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Right,
                margin = { right = 10 },

                w = 42,
                h = 42,

                path = "avatarui/resources/tickmark.png",
                visible = bindChar.isSelected
            }
        },

        onPreDraw = function(self)
            UiClipRect(self.w + 3, self.h + 3)
        end
    }

    return item:new(obj)
end
