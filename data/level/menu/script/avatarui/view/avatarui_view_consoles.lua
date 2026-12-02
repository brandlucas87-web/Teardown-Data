#include "../avatarui_common.lua"
#include "ui/components/buttons.lua"

local bindCarouselItem = Ui.bind().viewModel.focusedCarouselItem
local bindChar = Ui.bind().viewModel.focusedChar

Avatar.ViewConsole = function(obj)
    local view = Ui.Frame
    {
        w = 1920,
        h = 1080,

        Ui.Text
        {
            hAlign = Ui.H.Center,
            margin = { top = 65, left = 60 },
            font = { "bold.ttf", 40 },
            text = loc"UI_SELECT_CHARACTER":call(function(_, v) return UiTextToUpper(v) end)
        },

        Ui.VerticalLayout
        {
            margin = { top = 290, left = 60 },
            padding = 20,

            Ui.HorizontalLayout
            {
                padding = 10,
                alignment = Ui.ContentLayout.Vertical.Middle,


                Ui.Text
                {
                    id = "charName",
                    font = { "bold.ttf", 40 },
                    color = 0xFFFF7F,
                    text = bindChar.name,
                    wrapWidth = 500,
                    uniformHeight = true,
                },

                Ui.Frame
                {
                    w = 56,
                    h = 56,

                    Ui.Image
                    {
                        id = "lockIndicator",
                        w = 56,
                        h = 56,
                        path = "avatarui/resources/lockicon.png",
                        visible = bindChar.isLocked
                    }
                }
            },

            Ui.RichText
            {
                id = "unlockInfo",
                font = { "regular.ttf", 22 },
                wrapWidth = 500,
                text = bindChar.unlockInfo,
                visible = bindChar.isLocked,
                color = 0xFFFFFF99,
            },

            Ui.Text
            {
                id = "charDesc",
                font = { "regular.ttf", 22 },
                color = 0xFFFFFF99,
                text = bindChar.desc,
                wrapWidth = 500,
                visible = bindChar.isLocked:bnot()
            },
        },

        Ui.VerticalLayout
        {
            padding = 5,
            margin = { right = 60, top = 290 },

            visible = bindCarouselItem:call(
                function(_, it) 
                    return it.charGroup == "family"
                end),

            hAlign = Ui.H.Right,

            Ui.Text
            {
                font = { "bold.ttf", 22 },
                text = loc"UI_FAMILY_MEMBER" .. ":",
                color = { 1, 1, 1, 0.8 }
            },

            Ui.VerticalList
            {
                w = 500,
                h = 450,

                id = "family",
                state = { itemsPadding = 10, preserveState = true },
                disableLegacyNav = true
            }
        },

        Ui.Frame
        {
            id = "moddedView",

            w = 396,
            h = 630,

            margin = { right = 60, top = 160 },

            vAlign = Ui.V.Top,
            hAlign = Ui.H.Right,

            visible = bindCarouselItem:call(
                function(_, it) 
                    return it.charGroup == "modded"
                end),

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 9,
                color = { 0, 0, 0, 0.6 }
            },

            Ui.Text
            {
                id = "modCounter",
                hAlign = Ui.H.Right,
                margin = { right = 14, top = 12 },
                font = { "regular.ttf", 24 }
            },

            Ui.VerticalLayout
            {
                padding = 10,

                Ui.Text
                {
                    margin = { left = 14, top = 12 },
                    font = { "bold.ttf", 24 },
                    wrapWidth = 300,
                    text = "loc@UI_MODDED_CHARACTERS"
                },

                Ui.TextInput
                {
                    id = "searchInput",
    
                    w = 368,
                    h = 42,
                    margin = { left = 14 },
                    placeholder = { text = "" },

                    keyBoardShortcut = "extra0",
                    hideCursor = true,
                    focus = true,
    
                    background = Ui.Frame
                    {
                        resizeToParent = true,
    
                        Ui.Image
                        {
                            margin = { left = 10, top = 5 },
                            path = "data/ui/common/search_ico.png",
                            color = { 1, 1, 1, 0.5 }
                        },
    
                        Ui.RectOutline
                        {
                            id = "background",
                            thickness = 2,
                            cornerRadius = 6,
                            color = { 1, 1, 1, 0.5 },
    
                            resizeToParent = true
                        },
                    },
    
                    input = 
                    { 
                        w = 265,
                        h = 26,
                        margin = { left = 50 },
                        resizeToParent = false
                    },
                },
    
                Ui.VerticalList
                {
                    margin = { left = 7 },
    
                    w = 375,
                    h = Ui.bind():call(function (self) return 780 - self.y end),
    
                    id = "modded",
                    state = { itemsPadding = 0, scrollbarOffset = 1, scrollSpeed = 120, preserveState = true },
                    disableLegacyNav = true
                }
            }, 
        },

         Ui.VerticalLayout
        {
            margin = { bottom = 60 },

            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,

            alignment = Ui.H.Center,

            padding = 20,

            Ui.Frame
            {
                w = 1920,
                h = 190,
                margin = { bottom = 0 },

                Ui.HorizontalLayout
                {
                    padding = 40,
                    alignment = Ui.V.Bottom,

                    hAlign = Ui.H.Center,
                    vAlign = Ui.V.Bottom,

                    Ui.HorizontalCarousel
                    {
                        id = "carousel",

                        alignment = Ui.V.Bottom,

                        w = 1380,

                        onPreDraw = function(self)
                            local itemWidth = 96
                            local itemsCount = 7
                            if (#self.children >= 9) then
                                itemsCount = 9
                            end
                            self.w = math.min(1380, (itemWidth + self.padding) * itemsCount + 40)
                        end,

                        padding = 26
                    },
                },
            },

            Ui.Frame
            {
                id = "gpHintFrame",

                w = 1800,
                h = 60,

                Ui.Rect
                {
                    resizeToParent = true,

                    cornerRadius = 9,
                    color = { 0, 0, 0, 0.6 },
                },

                Ui.HorizontalLayout
                {   
                    vAlign = Ui.V.Middle,
                    margin = { left = 20 },
                    alignment = Ui.V.Middle,
                    padding = 20,
                    id = "gpHints",

                    Teardown.GamePadHint 
                    {
                        id = "changeChar",
                        icon = Ui.ActionIcons["menu:gamepad_dpad_leftright"],
                        text = "loc@UI_HINT_CHANGE_CHAR"
                    },

                    Teardown.GamePadHint 
                    {
                        id = "changeSkin",
                        icon =  Ui.ActionIcons["menu:gamepad_dpad_updown"],
                        text = "loc@UI_HINT_CHANGE_MEMBER",
                        visible = bindCarouselItem:call(
                            function(_, it) 
                                return it.charGroup == "family"
                            end),
                    },

                    Teardown.GamePadHint 
                    {
                        id = "selectСhar",
                        icon = Ui.ActionIcons["menu:menu_accept"],
                        text = "loc@UI_BUTTON_SELECT",
                        action = "menu_accept",

                        visible = bindChar.isLocked:bnot():band(bindChar.isSelected:bnot())
                    },

                    Teardown.GamePadHint 
                    {
                        id = "searchModChar",
                        icon = Ui.ActionIcons["menu:extra0"],
                        text = "loc@UI_TEXT_SEARCH",

                        visible = bindCarouselItem:call(
                            function(_, it) 
                                return it.charGroup == "modded"
                            end)
                    },

                    Teardown.GamePadHint
                    {
                        id = "clearSearch",
                        visible = Ui.bind():call(function(self) return not self.root.searchInput:empty() end),
                        icon = Ui.ActionIcons["menu:zoom"],
                        text = "loc@UI_CLEAR_SEARCH",
                        action = "zoom"
                    },

                    Teardown.GamePadHint 
                    {
                        id = "filterChar",
                        icon = Ui.ActionIcons["menu:map"],
                        text = "loc@UI_TEXT_FILTER",
                        action = "map",

                        visible = bindCarouselItem:call(
                            function(_, it) 
                                return it.charGroup == "modded"
                            end),
                    },

                    Teardown.GamePadHint 
                    {
                        id = "rotateChar",
                        icon = Ui.ActionIcons["menu:menu_prev"] / Ui.ActionIcons["menu:menu_next"],
                        text = "loc@UI_HINT_ROTATE_CHAR"
                    },
                },

                Teardown.GamePadHint
                {
                    id = "backHint",
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Right,

                    margin = { right = 20 },

                    icon = Ui.ActionIcons["menu:menu_cancel"],
                    text = "loc@UI_BUTTON_BACK",
                    action = "menu_cancel"
                }
            }
        }
    }

    return view
end
