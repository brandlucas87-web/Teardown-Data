#include "script/player_characters.lua"
#include "ui_extensions.lua"


PlayerKickMenu = Ui.Window
{
    x = 30,
    y = 30,
    w = 357,
    h = 618,
    interactable = true,
    blur = false,
    modal = true,
    allowHide = false,
    noForceModal = true,
    noNavReset = true,
    visible = false,
    animator =
    {
        onAnimationUpdate = function(self, factor)
            factor = pauseMenuAlpha
            self.factor = factor
            UiAlign("left top")
            UiColorFilter(1, 1, 1, factor)
            UiScale(1, factor)
            UiWindow(self.parent.w, self.parent.h, self.parent.clip)
            UiTranslateToWindowTopLeft()
        end,
    },

    getCharacterIcon = function(self, character)
        local charInfo = gPlayerCharacters[character] or {}
        local img = charInfo.preview
        if not img and charInfo.parentCharId then
            img = gPlayerCharacters[charInfo.parentCharId].preview
        end

        if img then
            img = "level/menu/script/" .. img
        end
        return UiHasImage(img) and img or "menu/user_icon.png"
    end,

    createPlayerFrame = function(_obj)
        local frame = Ui.Frame
        {
            w = 317+2, -- +2: So Kick button won't be clipped when pressed
            h = _obj.h,

		    userInfo = userInfo,
            prevUserInfo = {},
            userName = "",
            isEmpty = true,

            Ui.Rect
            {
                w = 251-48,
                h = _obj.h,
                cornerRadius = 4,
                color = {1, 1, 1, 0.15},

                onPreDraw = function(self)
                    self.w = self.parent.isEmpty and 317 or (251-48)
                    self.color = self.parent.isEmpty and {1, 1, 1, 0.1} or {1, 1, 1, 0.15}
                end,
            },

            Ui.Rect
            {
                id = "avatar",
                w = 32,
                h = 32,
                fillImagePath = "menu/user_icon.png",
                cornerRadius = 4,
                margin = { left = 4, top = 4 },
                visible = Ui.bind().parent.isEmpty:bnot(),
            },
            Ui.RectOutline
            {
                w = 32,
                h = 32,
                margin = { left = 4, top = 4 },
                thickness = 2,
                cornerRadius = 4,
                color = 0x878787,
                visible = Ui.bind().parent.isEmpty:bnot(),
            },

            Ui.Text
            {
                font = { "medium.ttf", 20 },
                color = 0xFFFFFF,
                margin = { left = 46, top = 8 },
		        uniformHeight = true,
			    text = Ui.bind().parent.userName,
                truncateWidth = 210-48,
                visible = Ui.bind().parent.isEmpty:bnot(),
            },

            Teardown.GenericButton
            {
                id = "kickbtn",
                w = 110,
                h = _obj.h,
                text = "loc@UI_BUTTON_KICK",
                fontSize = 27,
                textColor = {1, 1, 1, 1},
                color = {1, 1, 1, 0.7},
                margin = {left = 255-48, top = 0},
                fillColor = rgbPack(181, 51, 51, 102), --0xB53333 40%
                visible = Ui.bind().parent.isEmpty:bnot(),
		        overflowHandling = Teardown.Button.TextOverflow.Truncate,
                useHoverColor = true,

                onPressed = function(self)
		            UiSound("common/click.ogg")
                    NetSessionKickMember(self.parent.userInfo.id)
                end,
            },

            onPreDraw = function(self)
                if self.isEmpty then
                    return
                end

                if self.prevUserInfo.name ~= self.userInfo.name then
                    self.userName = self.userInfo.name
                end

			    if self.prevUserInfo.character ~= self.userInfo.character then
				    self.avatar.fillImagePath = PlayerKickMenu:getCharacterIcon(self.userInfo.character)
			    end

                self.prevUserInfo = self.userInfo
            end,
        }
        return frame:new()
    end,

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            color = {0, 0, 0, 0.75},
            cornerRadius = 16,
        },

        Ui.VerticalLayout
        {
            hAlign = Ui.ContentLayout.Horizontal.Left,
            alignment = Ui.ContentLayout.Horizontal.Left,
            margin = { left = 20, top = 20 },

            Ui.HorizontalLayout
            {
                hAlign = Ui.ContentLayout.Horizontal.Left,

                Ui.Frame
                {
                    id = "copyCodeBtn",
                    w = 317,
                    h = 32,

                    Ui.Rect
                    {
                        id = "background",
                        resizeToParent = true,
                        cornerRadius = 6,
                        color = { 1, 1, 1, 0.15 },
                    },

                    Ui.HorizontalLayout
                    {
                        hAlign = Ui.ContentLayout.Horizontal.Center,

                        Ui.Text
                        {
                            id = "inviteCode",
                            font = { "medium.ttf", 20 },
                            text = "loc@UI_MULTIPLAYER_BROWSER_INVITE_CODE_LABEL",
                            margin = { top = 8 },

                            onPreDraw = function(self)
                                self.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_INVITE_CODE_LABEL") .. string.upper(PlayerKickMenu.currentSession.inviteCode)
                            end
                        },

                        Ui.Image
                        {
                            id = "inviteImage",
                            w = 26,
                            h = 26,
                            margin = { left = 10, top = 3 },
                            path = "common/copy_ico.png",
                        },
                    },

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        SetClipboardText(PlayerKickMenu.currentSession.inviteCode)
                    end,

                    onPreDraw = function(self)
                        if LastInputDevice() == UI_DEVICE_GAMEPAD then
                            local id = UiNavComponent(self.w, self.h)
                            self.drawState.hoverOverride = UiIsComponentInFocus(id)
                            if self.drawState.hoverOverride and InputPressed("menu_accept") then
                                self:onPressed()
                            end
                        end

                        self.inviteCode.color = self.drawState.hovered and {1, 1, 0.5, 1} or {1, 1, 1, 1}
                        self.inviteImage.color = self.inviteCode.color
                        self.background.color = self.drawState.hovered and {1, 1, 1, 0.2} or {1, 1, 1, 0.15}
                        if InputDown("menu_accept") and self.drawState.hoverOverride then
                            self.background.color = {1, 1, 1, 0.3}
                        end
                    end
                },
            },

            Ui.Rect
            {
                w = 317,
                h = 2,
                margin = { top = 10, bottom = 10 },
                color = 0x878787
            },

            Ui.Frame
            {
                w = 317,
                h = 40,

                Ui.Rect
                {
                    resizeToParent = true,
                    cornerRadius = 4,
                    color = {1, 1, 1, 0.15}
                },

                Ui.Rect
                {
                    id = "avatar",
                    w = 32,
                    h = 32,
                    fillImagePath = "menu/user_icon.png",
                    cornerRadius = 4,
                    margin = { left = 4, top = 4 },
                },
                Ui.RectOutline
                {
                    w = 32,
                    h = 32,
                    margin = { left = 4, top = 4 },
                    thickness = 2,
                    cornerRadius = 4,
                    color = 0x878787,
                },

                Ui.Text
                {
                    id = "title",
                    font = { "medium.ttf", 20 },
                    color = 0xFFFFFF,
                    margin = { left = 46, top = 8 },
		            uniformHeight = true,
                    truncateWidth = 210,
                    text = Ui.bind():call(function(self)
                        local leader = tableFirst(PlayerKickMenu.currentSession.members, function(it) return it.isLeader end)
                        if leader ~= nil then
                            return leader.name
                        end
                        return ""
                    end)
                },

                Ui.HorizontalLayout
                {
                    hAlign = Ui.ContentLayout.Horizontal.Right,

                    Ui.Text
                    {
                        font = { "bold.ttf", 20 },
                        color = {1, 1, 0.5},
                        margin = { right = 10, top = 8 },
		                uniformHeight = true,
                        text = "Host",
                    },
                },

                onPreDraw = function(self)
                    local leader = tableFirst(PlayerKickMenu.currentSession.members, function(it) return it.isLeader end)
                    if leader ~= nil then
                        self.avatar.fillImagePath = PlayerKickMenu:getCharacterIcon(leader.character)
                    end
                end
            },

            Ui.Frame
            {
                w = 317+2,
                h = 480,
                margin = {top = 4},

                Ui.VerticalLayout
                {
                    id = "membersList",
		            padding = 4,

                    onPreDraw = function(self)
                        local members = PlayerKickMenu.currentSession.members
                        local maxSessionMembers = PlayerKickMenu.currentSession.maxMembers

                        if #self.children ~= (maxSessionMembers - 1) then
                            self:clear()
                            local count = maxSessionMembers - 1
                            for i=1,count do
                                self:append(PlayerKickMenu.createPlayerFrame{h = 40})
                            end
                            self.h = count * 44
                        end

                        for i=1,#self.children do
                            self.children[i].isEmpty = true
                        end

                        local index = 1
                        for i=1,maxSessionMembers do
                            local it = self.children[index]
                            if members[i] and not members[i].isLeader then
                                it.isEmpty = false
                                it.userInfo = members[i]
                                index = index + 1
                            end
                        end
                    end,
                },
            },
        },
    },

    onPreDraw = function(self)
        self.currentSession = NetSessionGetCurrent()
        self.h = (self.currentSession.maxMembers - 1) * 44 + 134
    end,
}
