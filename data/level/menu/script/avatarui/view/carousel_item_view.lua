#include "../avatarui_common.lua"
#include "script/player_characters.lua"

local bindItem = Ui.bind().viewModel.model

Avatar.CarouselItemView = function(obj)
    local isOutlineVisible = GetScreenSize().h > 768 or IsRunningOnPlaystation() or IsRunningOnXbox()
    local item = Ui.Frame
    {
        w = 96 * Ui.bind().viewModel.getScale,
        h = 97 * Ui.bind().viewModel.getScale,

        Ui.Rect
        {
            resizeToParent = true,

            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Center,

            id = "preview",

            cornerRadius = 9,
            fillImagePath = bindItem.isLocked:band(bindItem.getLockedPreview):bor(bindItem.getPreview)
        },

        Ui.Image
        {
            id = "tickMark",

            w = 28 * Ui.bind().viewModel.getScale,
            h = 26 * Ui.bind().viewModel.getScale,

            vAlign = Ui.V.Top,
            hAlign = Ui.H.Right,

            path = "avatarui/resources/tickmark.png",
            visible = bindItem
                :call(
                    function(_, it)
                        return tableAny(it.chars, function(c) return c.isSelected end)
                    end)
        },

        Ui.RectOutline
        {
            id = "highlight",
            resizeToParent = true,
            cornerRadius = 9,
            thickness = 2,
            visible = isOutlineVisible,
            color = bindItem.isFocused:band(0xFFFF7F):bor(0x8E7F48)
        },

        Ui.Image
        {
            w = 30,
            h = 30,
            margin = { bottom = 3, right = 3 },
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Right,
            path = "avatarui/resources/modded_char_icon.png",
            visible = bindItem:call(function(_, it) return it.charGroup == "modded" and it:getPreview() ~= Avatar.defaultModdedPreviewPath end)
        },

        Ui.Frame
        {
            w = 20,
            h = 20,
            margin = { top = -10, right = -10 },

            vAlign = Ui.V.Top,
            hAlign = Ui.H.Right,

            visible = bindItem.hasFresh,

            Ui.Circle
            {
                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Center,
                radius = 10,
                color = 0xD72626
            },

            Ui.CircleOutline
            {
                vAlign = Ui.V.Middle,
                hAlign = Ui.H.Center,
                radius = 10,
                color = { 1, 1, 1 },
                thickness = 1
            }
        }
    }

    return item:new(obj)
end
