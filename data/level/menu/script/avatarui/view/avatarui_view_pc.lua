#include "../avatarui_common.lua"
#include "ui/components/buttons.lua"

local bindCarouselItem = Ui.bind().viewModel.focusedCarouselItem
local bindChar = Ui.bind().viewModel.focusedChar
local isGamePad = Ui.bind():call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end)

Avatar.ViewPC = function(obj)
    local view = Ui.Frame
    {
        w = 1920,
        h = 1080,
        onPreDraw = function(self)
            local cw, ch = UiWidth(), UiHeight()
            if cw and cw > 0 then self.w = cw end
            if ch and ch > 0 then self.h = ch end
        end,

        Ui.Frame
        {
            hAlign = Ui.H.Center,

            w = 1920,
            h = 50,
            margin = { top = 65 },
            onPreDraw = function(self)
                local cw = UiWidth()
                if cw and cw > 0 then self.w = cw end
            end,

            Ui.Text
            {
                hAlign = Ui.H.Center,
                vAlign = Ui.V.Middle,

                font = { "bold.ttf", 36 },
                text = loc"UI_SELECT_CHARACTER":call(function(_, v) return UiTextToUpper(v) end)
            },

            Avatar.Button
            {
                id = "backBtn",

                hAlign = Ui.H.Left,
                vAlign = Ui.V.Middle,

                margin = { left = 60 },
                w = 230,
                h = 50,

                label = { text = "loc@UI_BUTTON_BACK" },
                filling = { visible = false },
                visible = isGamePad:bnot()
            },

            Avatar.Button
            {
                id = "confirmBtn",

                hAlign = Ui.H.Right,
                vAlign = Ui.V.Middle,

                margin = { right = 60 },
                w = 230,
                h = 50,

                muted = bindChar.isSelected,
                visible = bindChar.isLocked
                    :bnot()
                    :band(isGamePad:bnot())
                    :band(bindChar:call(function(_, it) return it.id ~= "stub" end)),
                    
                colorFilter = bindChar.isSelected:band({1,1,1,0.4}):bor(Ui.bind().defaultColorFilter),
                --label = { text = bindChar.isSelected:band("loc@UI_BUTTON_CONFIRMED"):bor("loc@UI_BUTTON_CONFIRM") },
                label = { text = "loc@UI_BUTTON_SELECT" },
                filling = { visible = true }
            },
        },

        Ui.VerticalLayout
        {
            vAlign = Ui.V.Top,
            hAlign = Ui.H.Left,

            margin = { left = 60, top = 330 },
            padding = 20,

            Ui.Frame
            {
                w = 450,
                h = 40,

                adaptSize = Ui.Adapt.Height,

                Ui.HorizontalLayout
                {
                    padding = 10,
                    alignment = Ui.V.Middle,
                    vAlign = Ui.V.Middle,

                    Ui.Text
                    {
                        id = "charName",
                        font = { "bold.ttf", 36 },
                        color = 0xFFFF7F,
                        text = bindChar.name,
                        wrapWidth = 500,
                        uniformHeight = true,
                    },

                    Ui.Frame
                    {
                        w = 50,
                        h = 50,

                        Ui.Image
                        {
                            id = "lockIndicator",
                            w = 50,
                            h = 50,
                            path = "avatarui/resources/lockicon.png",
                            visible = bindChar.isLocked
                        }
                    }
                }
            },

            Ui.RichText
            {
                id = "unlockInfo",
                font = { "regular.ttf", 20 },
                wrapWidth = 450,
                text = bindChar.unlockInfo,
                visible = bindChar.isLocked
            },

            Ui.Text
            {
                id = "charDesc",
                font = { "regular.ttf", 20 },
                color = 0xFFFFFF99,
                text = bindChar.desc,
                wrapWidth = 450,
                visible = bindChar.isLocked:bnot()
            },
        },

        Ui.VerticalLayout
        {
            padding = 5,
            margin = { right = 60, top = 330 },

            vAlign = Ui.V.Top,
            hAlign = Ui.H.Right,

            visible = bindCarouselItem:call(
                function(_, it) 
                    return it.charGroup == "family"
                end),

            Ui.Text
            {
                font = { "bold.ttf", 20 },
                text = loc"UI_FAMILY_MEMBER" .. ":",
                color = { 1, 1, 1, 0.8 }
            },

            Ui.VerticalList
            {
                hAlign = Ui.H.Right,

                w = 350,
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
            h = 637,

            margin = { right = 60, top = 190 },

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
                        w = 278,
                        h = 26,
                        margin = { left = 50 },
                    },
                },
    
                Ui.VerticalLayout
                {
                    visible = Ui.bind().root.modded:call(function(_, it) return #it.children == 0 end),
                    margin = { left = 10, top = 150 },
                    vAlign = Ui.V.Top,
                    hAlign = Ui.H.Center,
                    alignment = Ui.H.Center,
                    padding = 14,
    
                    Ui.Text
                    {
                        linesAlignment = Ui.TextAlignment.Center,
                        wrapWidth = 290,
                        font = { "medium.ttf", 22 },
                        text = "loc@UI_DISCOVER_MODS"
                    },
    
                    Avatar.Button
                    {
                        id = "discoverBtn",
                        w = 202,
                        h = 42,
                        label = { text = "loc@UI_DISCOVER_MODS_BUTTON", font = { "medium.ttf", 22 } },
                        filling = { visible = false },
    
                        onPressed = function(self)
                            local steam_active = GetBool("game.steam.active") and GetBool("game.workshop")
                            if steam_active then
                                Command("mods.browse")
                            end
                        end,
    
                        onPreDraw = function(self)
                            if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                self.text = "[[menu:menu_accept;iconsize=42,42;color=255,255,255]]" .. GetTranslatedStringByKey("UI_DISCOVER_MODS_BUTTON")
                            else
                                self.text = "loc@UI_DISCOVER_MODS_BUTTON"
                            end
    
                            if InputPressed("menu_accept") then
                                local steam_active = GetBool("game.steam.active") and GetBool("game.workshop")
                                if steam_active then
                                    Command("mods.browse")
                                end
                            end
                        end
                    }
                },
    
                Ui.VerticalList
                {
                    visible = bindCarouselItem:call(function(_, it) return #it.chars > 0 end),
                    margin = { left = 7 },
    
                    w = 375,
                    h = Ui.bind():call(function (self)
                        local ch = UiHeight()
                        local baseH = (ch and ch > 0) and ch or 1080
                        return math.max(120, baseH - 260 - self.y)
                    end),
    
                    id = "modded",
                    state = { itemsPadding = 0, scrollbarOffset = 1, scrollSpeed = 120, preserveState = true },
                    disableLegacyNav = true,
                }
            }, 
        },

        Ui.VerticalLayout
        {
            margin = 
            { 
                bottom = Ui.bind()
                    :call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end)
                    :band(60)
                    :bor(40)
            },

            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,

            alignment = Ui.H.Center,

            padding = 20,

            Ui.Frame
            {
                w = 1920,
                h = 190,
                margin = { bottom = 0 },
                onPreDraw = function(self)
                    local cw = UiWidth()
                    if cw and cw > 0 then self.w = cw end
                end,

                Ui.HorizontalLayout
                {
                    padding = 40,
                    alignment = Ui.bind()
                            :call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end)
                            :band(Ui.V.Bottom):bor(Ui.V.Middle),

                    hAlign = Ui.H.Center,
                    vAlign = Ui.bind()
                            :call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end)
                            :band(Ui.V.Bottom):bor(Ui.V.Middle),

                    Ui.Frame
                    {
                        w = 30,
                        h = 60,
                        
                        visible = Ui.bind():call(function() return LastInputDevice() ~= UI_DEVICE_GAMEPAD end),

                        Ui.Image
                        {
                            id = "previousAvatarBtn",
                            path = "data/ui/common/scroll_arrow_left.png",
                            color = Ui.bind().drawState.hovered:band({ 1.0, 1.0, 0.5 }):bor(0x878787),
                            margin = Ui.bind().drawState.pressed
                                :band({ top = 2, left = 2, right = 0, bottom = 0})
                                :bor({ top = 0, left = 0, right = 0, bottom = 0})
                        },
                    },

                    Ui.HorizontalCarousel
                    {
                        id = "carousel",
                        mouseScrollEnabled = Ui.bind():call(function (self)
                            local moddedList = self.parent.parent.parent.parent.modded
                            return not moddedList.drawState.hovered
                        end),

                        alignment = Ui.bind()
                            :call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end)
                            :band(Ui.V.Bottom):bor(Ui.V.Middle),

                        w = 1380,

                        onPreDraw = function(self)
                            local itemWidth = 96
                            local itemsCount = 9
                            local cw = UiWidth()
                            local maxW = (cw and cw > 0) and math.max(200, cw - 220) or 1380
                            self.w = math.min(maxW, (itemWidth + self.padding) * itemsCount + 40)
                        end,

                        padding = 26
                    },

                    Ui.Frame
                    {
                        w = 30,
                        h = 60,

                        visible = Ui.bind():call(function() return LastInputDevice() ~= UI_DEVICE_GAMEPAD end),

                        Ui.Image
                        {
                            id = "nextAvatarBtn",
                            path = "data/ui/common/scroll_arrow_right.png",
                            color = Ui.bind().drawState.hovered:band({ 1.0, 1.0, 0.5 }):bor(0x878787),
                            margin = Ui.bind().drawState.pressed
                                :band({ top = 2, left = 2, right = 0, bottom = 0})
                                :bor({ top = 0, left = 0, right = 0, bottom = 0})
                        },
                    }
                },
            },

            Ui.Frame
            {
                id = "gpHintFrame",

                w = 1800,
                h = 60,
                onPreDraw = function(self)
                    local cw = UiWidth()
                    if cw and cw > 0 then
                        self.w = math.min(1800, math.max(300, cw - 120))
                    end
                end,

                visible = Ui.bind()
                    :call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end),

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
                        icon = Ui.ActionIcons["menu:menu_left"] * Ui.ActionIcons["menu:menu_right"],
                        text = "loc@UI_HINT_CHANGE_CHAR"
                    },

                    Teardown.GamePadHint 
                    {
                        id = "changeSkin",
                        icon =  Ui.ActionIcons["menu:menu_up"] * Ui.ActionIcons["menu:menu_down"],
                        text = bindCarouselItem:call(function(_, it) return it.charGroup == "modded" end)
                            :band("Change modded character")
                            :bor("loc@UI_HINT_CHANGE_MEMBER"),
                        visible = bindCarouselItem:call(function(_, it) return #it.chars > 1 end),
                    },

                    Teardown.GamePadHint 
                    {
                        id = "selectChar",
                        icon = Ui.ActionIcons["menu:menu_accept"],
                        text = "loc@UI_BUTTON_SELECT",
                        action = "menu_accept",

                        visible = bindChar.isLocked:bnot():band(bindChar.isSelected:bnot())
                    },

                    Teardown.GamePadHint 
                    {
                        id = "rotateChar",
                        icon = Ui.ActionIcons["menu:menu_prev"] / Ui.ActionIcons["menu:menu_next"],
                        text = "loc@UI_HINT_ROTATE_CHAR"
                    }
                },

                Teardown.GamePadHint
                {
                    id = "backHint",
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Right,

                    margin = { right = 20 },

                    icon = Ui.ActionIcons["menu:menu_cancel"],
                    text = "loc@UI_BUTTON_BACK"
                }
            }
        }
    }

    return view
end
