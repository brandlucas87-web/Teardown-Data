#include "ui/ui_extensions.lua"
#include "ui/helpers/containers.lua"

Avatar = {}
Avatar.nonserializable = true

Avatar.defaultModdedPreviewPath = "avatarui/resources/preview_mod.png"

Avatar.Button = function(obj)
    local ds = Ui.bind().drawState
    local cf = Ui.bind():call(function(it, _)
        if it.disabled then
            return { 0.3, 0.3, 0.3}
        else
            if it.drawState.pressed then
                return { 0.5, 0.5, 0.5 }
            else
                if it.drawState.hovered then
                    return { 1, 1, 0.5 }
                else
                    return { 1, 1, 1 }
                end
            end
        end
    end)

    local b = Ui.Frame
    {
        w = 180,
        h = 40,

        defaultColorFilter = cf,
        colorFilter = cf,

        mainView = {
            margin = 
            { 
                top = ds.pressed:band(2):bor(0), 
                left = ds.pressed:band(2):bor(0)
            }
        },

        Ui.Frame
        {
            w = Ui.bind().parent.w,
            h = Ui.bind().parent.h,

            id = "mainView",

            Ui.Rect
            {
                id = "filling",

                resizeToParent = true,
                color = 0x8FDFA861,
                cornerRadius = 6,
            },

            Ui.RectOutline
            {
                resizeToParent = true,
                color = { 1, 1, 1},
                cornerRadius = 6,
                thickness = 2
            },

            Ui.Text
            {
                id = "label",
                font = { "regular.ttf", 30 },
                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Center,
                color = { 1, 1, 1 },
                uniformHeight = true
            }
        }
    }

    return b:new(obj)
end