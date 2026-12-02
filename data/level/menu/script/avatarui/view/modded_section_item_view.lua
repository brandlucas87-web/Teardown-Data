#include "../avatarui_common.lua"

Avatar.ModdedSectionItemView = function(obj)
    local item = Ui.Frame
    {
        w = 375,
        h = 42,
        adaptSize = Ui.Adapt.Height,


        Ui.Text
        {
            vAlign = Ui.V.Middle,
            margin = { top = 10, bottom = 10 },
            id = "modName",
            font = { "medium.ttf", 22 },
            wrapWidth = 375
        }
    }

    return item:new(obj)
end
