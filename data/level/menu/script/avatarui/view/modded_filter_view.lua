#include "../avatarui_common.lua"
#include "ui/components/buttons.lua"

Avatar.ModdedFilterItem = function(obj)
    local fi = Ui.Frame
    {
        modId = "",

        w = 405,
        h = 50,

        focused = false,

        Ui.Rect
        {
            cornerRadius = 4,
            resizeToParent = true,
            color = 0xD9D9D91E,
            visible = Ui.bind().parent.focused
        },

        Ui.Text
        {
            id = "modNameLabel",

            vAlign = Ui.V.Middle,
            margin = { left = 14 },

            font = { "regular.ttf", 22 },

            onPreDraw = function(self)
                -- clip excess text
                local w = self.parent.w  
                    - self.margin.left 
                    - self.parent.checkBox.w 
                    - self.parent.checkBox.margin.right
                    - 10

                UiClipRect(w, self.parent.h, true)
            end
        },

        Teardown.CheckBox
        {
            id = "checkBox",

            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,

            margin = { right = 14 },

            highlighted = Ui.bind().parent.focused
        },

        onPreDraw = function(self)
            if self.focused and InputPressed("menu_accept") then
                self.checkBox.checked = not self.checkBox.checked
            end
        end
    }

    return fi:new(obj)
end

Avatar.ModdedFilterSection = function(obj)
    local it = Ui.Frame
    {
        canSelect = function(self)
            return false
        end,

        w = 405,
        h = Ui.bind():call(function(self) return (self.content.h > 50) and self.content.h or 50 end),

        Ui.VerticalLayout
        {
            id = "content",

            hAlign = Ui.H.Center,
            vAlign = Ui.V.Middle,
            alignment = Ui.H.Center,

            Ui.Text
            {
                id = "modPackLabel",
                font = { "bold.ttf", 20 },
            },

            Ui.Rect
            {
                w = 405,
                h = 2,
                color = { 0.85, 0.85, 0.85, 0.2 }
            }
        }
    }

    return it:new(obj)
end

Avatar.ModdedFilterView = Ui.Window
{
    w = 515,
    h = 736,

    ignoreNavigation = true,
    animator = { playTime = 0.25 },

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 8,
            color = { 0, 0, 0, 0.6 }
        },

        Ui.Text
        {
            hAlign = Ui.H.Center,
            margin = { top = 30 },
            font = { "bold.ttf", 30 },
            color = { 1, 1, 1 },
            text = "loc@UI_TEXT_FILTER"
        },

        Ui.VerticalList
        {
            id = "filtersList",

            w = 405,
            h = 540,
            margin = { top = 100 },
            hAlign = Ui.H.Center,

            disableLegacyNav = true
        },

        Ui.HorizontalLayout
        {
            id = "gpHints",

            vAlign = Ui.V.Bottom,
            hAlign = Ui.H.Center,
            margin = { bottom = 30 },

            alignment = Ui.V.Middle,
            padding = 20,

            Teardown.GamePadHint
            { 
                id = "gpCheck",
                icon = Ui.ActionIcons["menu:menu_accept"],
                text = "loc@UI_BUTTON_SELECT"
            },

            Teardown.GamePadHint
            {
                id = "gpReset",
                icon = Ui.ActionIcons["menu:interact"],
                text = "loc@UI_BUTTON_RESET"
            },

            Teardown.GamePadHint
            {
                id = "gpClose",
                icon = Ui.ActionIcons["menu:menu_cancel"],
                text = "loc@UI_BUTTON_CLOSE"
            }
        }
    }
}