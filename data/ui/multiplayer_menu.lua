#include "ui/components/buttons.lua"
#include "ui/components/common_components.lua"
#include "ui_common.lua"
#include "components/create_session.lua"
#include "multiplayer_items.lua"

local isRunningOnConsole = IsRunningOnPlaystation() or IsRunningOnXbox()

local function isCharacterValid()
    local currentCharacter = GetString("savegame.player.character")
    
    local availableCharacters = ListKeys("savegame.characters")
    local isAvailable = false
    for i = 1, #availableCharacters do
        if currentCharacter == availableCharacters[i] then
            isAvailable = true
            break
        end
    end
    if not isAvailable then
        availableCharacters = ListKeys("savegame.freshcharacters")
        for i = 1, #availableCharacters do
            if currentCharacter == availableCharacters[i] then
                isAvailable = true
                break
            end
        end
    end

    return isAvailable
end

local function clearSelectedCharacter()
    SetString("savegame.player.character", "")
end

local function hasArrayValue(values, value)
    if values == nil then
        return false
    end

    for i = 1, #values do
        if values[i] == value then
            return true
        end
    end

    return false
end

local function getDlcDisplayName(dlcName)
    if gExpansions ~= nil then
        for i = 1, #gExpansions do
            local expansion = gExpansions[i]
            if expansion.dlcName == dlcName and expansion.name ~= nil and expansion.name ~= "" then
                return GetTranslatedStringByKey(expansion.name)
            end
        end
    end

    return dlcName
end

local function hasPlayerMissingRequiredDlc(session)
    if session == nil or session.members == nil or session.requiredDlcs == nil then
        return false
    end
    
    for i = 1, #session.requiredDlcs do
        local requiredDlc = session.requiredDlcs[i]
        if requiredDlc ~= nil and requiredDlc ~= "" then
            for j = 1, #session.members do
                if not hasArrayValue(session.members[j].availableDlcs, requiredDlc) then
                    return true
                end
            end
        end
    end
    
    return false
end

local function getLocalSessionMember(session)
    if session == nil or session.members == nil then
        return nil
    end

    for i = 1, #session.members do
        if session.members[i].isLocalUser then
            return session.members[i]
        end
    end

    return nil
end

local function getLocalMissingRequiredDlcIds(session)
    if session == nil or session.requiredDlcs == nil then
        return {}
    end

    local localMember = getLocalSessionMember(session)
    if localMember == nil then
        return {}
    end

    local missingDlcs = {}
    local addedDlcs = {}
    for i = 1, #session.requiredDlcs do
        local requiredDlc = session.requiredDlcs[i]
        if requiredDlc ~= nil and requiredDlc ~= ""
            and not hasArrayValue(localMember.availableDlcs, requiredDlc)
            and not addedDlcs[requiredDlc] then
            missingDlcs[#missingDlcs + 1] = requiredDlc
            addedDlcs[requiredDlc] = true
        end
    end

    return missingDlcs
end

local function getLocalMissingRequiredDlcs(session)
    local missingDlcIds = getLocalMissingRequiredDlcIds(session)
    local missingDlcs = {}

    for i = 1, #missingDlcIds do
        missingDlcs[#missingDlcs + 1] = getDlcDisplayName(missingDlcIds[i])
    end

    return missingDlcs
end

local function getModDlcName(modId)
    if modId == nil or modId == "" then
        return ""
    end

    if gExpansions ~= nil then
        for i = 1, #gExpansions do
            local expansion = gExpansions[i]
            if expansion.level ~= nil and expansion.level ~= "" then
                local prefix = expansion.level .. "-"
                if modId == expansion.level or string.sub(modId, 1, string.len(prefix)) == prefix then
                    return expansion.dlcName or ""
                end
            end
        end
    end

    return ""
end

local function isSessionModMissingRequiredDlc(session, modId)
    local dlcName = getModDlcName(modId)
    if dlcName == "" then
        return false
    end

    return hasArrayValue(getLocalMissingRequiredDlcIds(session), dlcName)
end

local function getLocalMissingRequiredDlcText(session)
    local missingDlcs = getLocalMissingRequiredDlcs(session)
    if #missingDlcs == 0 then
        return ""
    end
    
    local prefix = (#missingDlcs == 1) and "Missing required DLC: " or "Missing required DLCs: "
    return prefix .. table.concat(missingDlcs, ", ")
end

local function openCreateSession()
    CreateSession:show()
end

local function isExportedMapId(mapId)
    return string.find(mapId, ".", 1, true) ~= nil
end

local function getMapNameFromSession(session)
    local levelId = session.levelId
    if isExportedMapId(levelId) then
        local mapKey = "maps.".. levelId ..".name"
        if HasKey(mapKey) then
            return GetString(mapKey)
        end
    else
        local modKey = "mods.available.".. levelId ..".listname"
        if HasKey(modKey) then
            return GetString(modKey)
        end
    end

    return session.levelName
end


function MP.PlayerFrame(obj, userInfo)
	local frame = Ui.Frame
	{
		w = 298,
		h = 40,
		userInfo = userInfo,

        userName = "",
        _prevUserInfo = {},

        isEmpty = false,
        isDummy = false,

        onSelected = function(self)
            MultiplayerMenu.partyScreen.selectedUser = self.userInfo
        end,

        onPressed = function (self)
            if self.isDummy then
                MultiplayerMenu.partyScreen.selectedUser = nil
                return
            end

            UiSound("terminal/message-select.ogg")
            if self.isEmpty then
                MultiplayerMenu.partyScreen.selectedUser = nil
                PresenceOpenInviteOverlay()
                return
            end
            if self.userInfo.isLocalUser then
                return
            end
            
            self:onSelected()
        end,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 0,
            color = Ui.bind():call(function(self)
                if self.parent.isDummy then
                    return { 0.55, 0.55, 0.55, 0.10 }
                elseif self.parent.drawState.hovered or (MultiplayerMenu.partyScreen.selectedUser ~= nil and MultiplayerMenu.partyScreen.selectedUser == self.userInfo) then
                    return { 1, 1, 1, 0.08 }
                else
                    return { 1, 1, 1, 0.15 }
                end
            end)
        },

		Ui.Rect
		{
			id = "avatar",
			w = 32,
			h = 32,
			fillImagePath = "menu/user_icon.png",
            cornerRadius = 6,
			margin = { left = 4, top = 4 },
            visible = Ui.bind().parent.isEmpty:bnot(),
		},
        Ui.RectOutline
        {
			margin = { left = 4, top = 4 },
			w = 32,
			h = 32,
            thickness = 2,
            cornerRadius = 6,
            color = 0x737373,
            visible = Ui.bind().parent.isEmpty:bnot(),
        },

		Ui.Text
		{
			id = "title",
			font = { "bold.ttf", 20 },
			text = Ui.bind().parent.userName,
            uniformHeight = true,
            truncateWidth = 225,
            vAlign = Ui.V.Middle,
			margin = { left = 46 },
            visible = Ui.bind().parent.isEmpty:bnot(),
            color = Ui.bind():call(function (self)
            	if not self.parent.isEmpty and self.parent.userInfo.isLocalUser then
                    return getLocalMissingRequiredDlcText(MultiplayerMenu.currentSession) ~= "" and 0xFF6060 or 0xFFFF7F
                end
                return 0xFFFFFF
            end)
		},

		Ui.Text
		{
			id = "status",
			font = { "bold.ttf", 18 },
			text = "",
			color = 0xFFFF7F,
			margin = { left = 75, top = 20 },
            visible = Ui.bind().parent.isEmpty:bnot()
		},

        Ui.Image
        {
            w = 24,
            h = 24,
            hAlign = Ui.H.Right,
            margin = { right = 5, top = 8 },
            path = "common/indication_162x162.png",
            color = 0xFF6060,
	        visible = Ui.bind():call(function (self) return not self.parent.isEmpty and not self.parent.isDummy and not self.parent.userInfo.isLeader and self.parent.userInfo.isLocalUser and getLocalMissingRequiredDlcText(MultiplayerMenu.currentSession) ~= "" end),
        },

        Ui.Image
		{
			id = "invitePlus",
			path = "common/add-player_ico.png",
            color = rgbPack(115, 115, 115),
			margin = { left = 4, top = 3 },
			w = 34,
			h = 34,
	        visible = Ui.bind():call(function (self) return self.parent.isEmpty and not self.parent.isDummy end),
		},

        onPreDraw = function(self)
            if self.isEmpty then
                return
            end

            if self._prevUserInfo.name ~= self.userInfo.name then
                local name = self.userInfo.name
                self.userName = (#name > 16) and (string.sub(name, 1, 16) .. "...") or name
            end

			if self._prevUserInfo.character ~= self.userInfo.character then
				self.avatar.fillImagePath = getCharacterIcon(self.userInfo.character)
			end

            self._prevUserInfo = self.userInfo

            if self.userInfo.isLeader then
                self.status.text = self.userInfo.isLeader and GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_HOST_SHARING") or ""
                --self.status.color = self.userInfo.isLeader and 0xE5D273 or 0xFFFFFF
                self.status.color = self.userInfo.isLeader and rgbPack(97, 170, 104) or 0xFFFFFF
            end
        end
	}
	return frame:new(obj)
end



MultiplayerMenuTab =
{
    PLAYERS = 0,
    MODS = 1,
}

MultiplayerPageTab =
{
    GAMETYPE = 0,
    MAPS = 1,
    MODS = 2,
    MODES = 3,
}

MultiplayerGameType =
{
    NONE = 0,
    CAMPAIGN = 1,
    CUSTOM = 2,
    SPACE = 3,
    RALLY = 4,
}

local function isRallyAvailable()
    return false
end


function MP.StreamCursor(obj)
    local c = Ui.Frame
    {
        clientId = "",
        label = "label",
        isServer = false,
        scale = 1,
        absoluteX = 0,
        absoluteY = 0,
        adaptSize = Ui.Adapt.Width + Ui.Adapt.Height,
        cursorTimer = 0,
        color = {1, 1, 1, 1},
        scroll = 0,

        Ui.Image
        {
            id = "cursorImage",
            hAlign = Ui.H.Center,
            w = 30,
            h = 30,
            color = Ui.bind().parent.color,
            path = "ui/common/host_cursor.png",

            onPreDraw = function(self)
                if not self.parent.isServer then
                    local index = self.parent.scroll % 3
                    if index == 0 then
                        self.path = "ui/common/Point.png"
                    elseif index == 1 then
                        self.path = "ui/common/ThumbsUp.png"
                    elseif index == 2 then
                        self.path = "ui/common/ThumbsDown.png"
                    end
                end
            end,
        },

        Ui.Frame
        {
            id = "cursorText",
            adaptSize = Ui.Adapt.Width + Ui.Adapt.Height,
            margin = { left = 20, top = 20 },

            Ui.Rect
            {
                id = "textBg",
                resizeToParent = true,
                color = { 0, 0, 0, 0.75 },
                cornerRadius = 4,
            },

            Ui.Text
            {
                hAlign = Ui.H.Center,
                vAlign = Ui.V.Middle,
                margin = { top = 4, bottom = 4, left = 8, right = 8 },
                font = { "bold.ttf", 16 },
                text = Ui.bind().parent.parent.label,
                --uniformHeight = true,
                --color = Ui.bind().parent.parent.isServer:band({1, 1, 0.5}):bor({1, 1, 1}),
                color = Ui.bind().parent.parent.color,
            }
        },

        baseOnPreDraw = function(self)
            if self.isServer then
                self.cursorImage.hAlign = Ui.H.Left
                self.cursorText.margin.left = 20
                self.cursorText.margin.top = 20
                UiTranslateToPositionOnScreen(self.absoluteX, self.absoluteY)
            else
                self.cursorImage.hAlign = Ui.H.Center
                self.cursorText.margin.left = 0
                self.cursorText.margin.top = 30

                local fade = clamp(self.cursorTimer * 3, 0, 1)
                self.color[4] = fade
                self.textBg.color[4] = 0.75 * fade
                UiTranslateToPositionOnScreen(self.absoluteX - self.w / 2, self.absoluteY - 10 * fade)
            end
            UiScale(self.scale)
        end,

        onPreDraw = function(self)
            self:baseOnPreDraw()
        end
    }
    return c:new(obj)
end

function MP.StreamView(obj)
    local view = Ui.Frame
    {
        Ui.Frame
        {
            resizeToParent = true,

            MP.StreamCursor
            {
                isServer = true,
                clientId = "server",

                onPreDraw = function(self)
					local session = NetSessionGetCurrent()

                    self.label = "loc@UI_MULTIPLAYER_BROWSER_HOST_UPPER"
                    self.cursorImage.path = "ui/common/host_cursor.png"
                    self.color = 0x57BC6B
                    self.visible = not session.isOwner

                    UiClipRect(self.parent.w, self.parent.h)
                    local _, _, dx, dy = self.parent.parent:getFramePos()
                    self.absoluteX = dx + GetInt("game.server.cursorX")
                    self.absoluteY = dy + GetInt("game.server.cursorY")

                    self:baseOnPreDraw()
                end
            },

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 16,
                color = {0, 0, 0, 0.75},
                visible = Ui.bind():call(function(self) return not UiIsMenuSyncEnabled() end),
            },

            Ui.Text
            {
                hAlign = Ui.ContentLayout.Horizontal.Center,
                vAlign = Ui.ContentLayout.Vertical.Middle,
		        linesAlignment = Ui.TextAlignment.Center,
                resizeToParent = true,
                allowResize = false,
                color = 0xACACAC,
                text = "loc@UI_MULTIPLAYER_BROWSER_HOST_BROWSING_TEXT",
                font = { "medium.ttf", 20 },
                visible = Ui.bind():call(function(self) return not UiIsMenuSyncEnabled() end),
            },

            Ui.RectOutline
            {
                resizeToParent = true,
                thickness = 4,
                cornerRadius = 16,
                color = 0x57BC6B,
                visible = Ui.bind():call(function(self) return IsPlayerHost() == false end),

                onPreDraw = function(self)
                    self.thickness = IsPlayerHost() and 2 or 4
                end,
            },

            Ui.Frame
            {
                w = 245,
                h = 40,
                hAlign = Ui.H.Center,
                vAlign = Ui.V.Top,
                visible = Ui.bind():call(function(self) return IsPlayerHost() == false end),

		        Ui.ImageBox
		        {
			        resizeToParent = true,
			        path = "common/box-bottom-16.png",
                    color = 0x57BC6B,
                    border = {width = 16, height = 16},
		        },

                Ui.Text
                {
                    hAlign = Ui.H.Center,
                    vAlign = Ui.V.Middle,
                    uniformHeight = true,

                    color = { 0, 0, 0, 1 },
                    font = { "bold.ttf", 18 },
                    text = "[[ui/common/viewhost_sharing_client_ico.png;iconsize=30,22;color=0,0,0]]"..GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_HOST_SHARING_LABEL,"),
                },
            },

            onPreDraw = function(self)
                local session = NetSessionGetCurrent()
                if session.isOwner then
                    return
                end

                local posx, posy, dx, dy = self.parent:getFramePos()
                if UiIsMenuSyncEnabled() then
                    UiPush()
                        UiClipRect(self.w, self.h)
                        UiTranslate(-posx, -posy)
                        UiDisableInput()
                        UiRecieveStream()
                    UiPop()
                end
            end
        },

        Ui.Frame
        {
            w = 64,
            h = 148,
            visible = Ui.bind():call(function(self) return IsPlayerHost() == false end),

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 16,
                color = {0, 0, 0, 1},
            },
            Ui.RectOutline
            {
                resizeToParent = true,
                thickness = 4,
                cornerRadius = 16,
                color = 0x57BC6B,
            },

            Ui.VerticalLayout
            {
                hAlign = Ui.H.Left,
                margin = {left = 25, top = 8},

                Ui.Rect
                {
                    w = 26,
                    h = 26,
                    margin = {top = 4, bottom = 4},
                    color = 0x57BC6B,
                    cornerRadius = 3,
                    fillImagePath = "ui/common/info_ico.png",

                    onPreDraw = function(self)
                        self.color = self.drawState.hovered and 0x3d844b or 0x57BC6B
                    end,
                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        MultiplayerMenu.CursorReactionWindow:show()
                    end,
                },

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {top = 4, bottom = 4},
                    path = "ui/common/Point.png",

                    onPreDraw = function(self)
		                local index = GetInt("game.client.cursor.scroll") % 3;
                        self.color = self.drawState.hovered and {0.7, 0.7, 0.7} or {1, 1, 1}
                        if index == 0 then
                            self.color = {1, 1, 0.5}
                        end
                    end,

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        SetInt("game.client.cursor.scroll", 0)
                    end,
                },

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {top = 4, bottom = 4},
                    path = "ui/common/ThumbsUp.png",

                    onPreDraw = function(self)
		                local index = GetInt("game.client.cursor.scroll") % 3;
                        self.color = self.drawState.hovered and {0.7, 0.7, 0.7} or {1, 1, 1}
                        if index == 1 then
                            self.color = {1, 1, 0.5}
                        end
                    end,

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        SetInt("game.client.cursor.scroll", 1)
                    end,
                },

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {top = 4, bottom = 4},
                    path = "ui/common/ThumbsDown.png",

                    onPreDraw = function(self)
		                local index = GetInt("game.client.cursor.scroll") % 3;
                        self.color = self.drawState.hovered and {0.7, 0.7, 0.7} or {1, 1, 1}
                        if index == 2 then
                            self.color = {1, 1, 0.5}
                        end
                    end,

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        SetInt("game.client.cursor.scroll", 2)
                    end,
                },
            },

            onPreDraw = function(self)
                local posx, posy, dx, dy = self.parent:getFramePos()
                UiTranslateToPositionOnScreen(posx + dx + 1238, posy + dy + 60)

                UiTranslate(16, 0)
                UiClipRect(self.w - 16, self.h)
                UiTranslate(-16, 0)
            end,
        },

        Ui.Object:new
        {
            draw = function(self)
                local clients = toCollection(ListKeys("game.clients"))

                local validMembers = 
                    toCollection(NetSessionGetCurrent().members)
                    :transform(function(m) m.id = tostring(m.id) return m end)
                    :filter(function(m) return clients:contains(m.id) end)

                local clientCursors = toCollection(self.children)

                self:clear()

                -- update cursors of existing members and return them back to the canvas
                clientCursors
                    :filter(function(c) return validMembers:contains(function(m) return m.id == c.clientId end) end)
                    :forEach(function(c)
                        self:updateCursor(c)
                        self:append(c)
                    end)

                -- add more cursors if there are new members
                validMembers
                    :filter(function(m) 
                        return not clientCursors:contains(function(c) return c.clientId == m.id end)
                    end)
                    :forEach(function(m)
                        local cursor = MP.StreamCursor{ label = m.name, clientId = m.id }
                        self:updateCursor(cursor)
                        self:append(cursor)
                    end)

                UiClipRect(self.parent.w, self.parent.h)
                for c in iter(self.children) do
                    if c.cursorTimer > 0 then
                        c:draw()
                    end
                end
            end,

            updateCursor = function(self, cursor, params)
                local fx, fy, dx, dy = self.parent:getFramePos()

                local key = "game.clients."  .. cursor.clientId
                if GetBool(key .. ".clicked") then
                    local x = GetInt(key .. ".cursorX") + dx
                    local y = GetInt(key .. ".cursorY") + dy
                    if x >= fx and x < fx + self.parent.w and y >= fy and y < fy + self.parent.h then
                        cursor.absoluteX = x
                        cursor.absoluteY = y
                        cursor.scroll = GetInt(key .. ".scroll")
                        cursor.cursorTimer = 2
                    end
                end
                cursor.cursorTimer = cursor.cursorTimer - GetTimeStep()

                params = params or {}
                for k,v in pairs(params) do
                    cursor[k] = v
                end
            end
        },

        MP.StreamCursor
        {
            id = "localCursor",
            visible = false,

            onPreDraw = function(self)
                self.cursorText.visible = false
		        self.scroll = GetInt("game.client.cursor.scroll")

                self.cursorImage.hAlign = Ui.H.Center
                self.cursorText.margin.left = 0
                self.cursorText.margin.top = 30

                local x, y = UiGetMousePos()
                UiTranslate(x - self.w / 2, y - 10)
            end
        },

        onAppear = function(self)
            UiReplicate(false)
        end,

        onPreDraw = function(self)
            local session = NetSessionGetCurrent()
			self.localCursor.visible = false
            if not session.isOwner then
                local x, y = UiGetMousePos()
                if x >= 0 and x < self.w and y >= 0 and y < self.h and not MultiplayerMenu.CursorReactionWindow.visible then
	                --UiSetCursorState(UI_CURSOR_HIDE)
                    --self.localCursor.visible = true
                    self.localCursor.visible = false
                else
	                UiSetCursorState(UI_CURSOR_SHOW)
                    --self.localCursor.visible = false
                end
            end
        end,

        getFramePos = function(self)
            local posx = 523
            local posy = 104
            local canvas = UiCanvasSize()
            local safeCanvas = UiSafeCanvasSize()
            local dx = (canvas.w - safeCanvas.w) / 2
            local dy = (canvas.h - safeCanvas.h) / 2
            return posx, posy, dx, dy
        end,
    }
    return view:new(obj)
end


MultiplayerMenuHelper =
{
ModesDetails = function(_obj)
    local frame = Ui.Frame
    {
        Ui.ScrollableArea
        {
            id = "scrollArea",
            w = _obj.w,
            h = _obj.h,
            scrollbarOffset = -12,

            Ui.VerticalLayout
            {
                Ui.Text
                {
                    id = "mapTitle",
                    text = "",
                    font = { "bold.ttf", 25 },
                    color = 0xFFFF7F,
                    uniformHeight = true,
                    truncateWidth = _obj.w - 20,
                },

                Ui.Frame
                {
                    w = _obj.w,
                    h = 24,

                    Ui.HorizontalLayout
                    {
                        margin = { top = 10 },
                        Ui.Text
                        {
                            id = "mapAuthorLabel",
                            color = 0xACACAC,
                            text = "",
                            font = { "medium.ttf", 20 },
                        },

                        Ui.Text
                        {
                            id = "mapAuthor",
                            text = "",
                            color = 0xFFFFFF,
                            font = { "medium.ttf", 20 },
                            truncateWidth = _obj.w - 75,
                        },
                    },
                },

                Ui.Text
                {
                    id = "mapDescription",
                    margin = { top = 20 },
                    text = "",
                    color = 0xACACAC,
                    font = { "medium.ttf", 20 },
                    uniformHeight = true,
                    wrapWidth = _obj.w - 15,
                },

                Ui.Rect
                {
                    id = "line",
                    margin = { top = 14, bottom = 9 },
                    color = 0x878787,
                    w = _obj.w,
                    h = 2,
                },

                Ui.Text
                {
                    id = "modeTitle",
                    text = "",
                    font = { "bold.ttf", 25 },
                    uniformHeight = true,
                    truncateWidth = _obj.w - 20,
                },

                Ui.Frame
                {
                    w = _obj.w,
                    h = 24,

                    Ui.HorizontalLayout
                    {
                        margin = { top = 10 },
                        Ui.Text
                        {
                            id = "modeAuthorLabel",
                            color = 0xACACAC,
                            text = "",
                            font = { "medium.ttf", 20 },
                        },

                        Ui.Text
                        {
                            id = "modeAuthor",
                            text = "",
                            color = 0xFFFFFF,
                            font = { "medium.ttf", 20 },
                            truncateWidth = _obj.w - 75,
                        },
                    },
                },

                Ui.Text
                {
                    id = "modeDescription",
                    margin = { top = 20 },
                    text = "",
                    color = 0xACACAC,
                    font = { "medium.ttf", 20 },
                    uniformHeight = true,
                    wrapWidth = _obj.w - 15,
                },
            },
        },

        Ui.Frame
        {
            id = "nonMultplayerInfo",
            w = _obj.w,
            adaptSize = Ui.Adapt.Height,
            vAlign = Ui.V.Bottom,
            visible = Ui.bind():call(function(self) return not ModMgr.selectedGameMode.empty and ModMgr.selectedGameMode.multiplayer == false end),

            Ui.Rect
            {
                resizeToParent = true,
                color = {0, 0, 0, 0.2},
                cornerRadius = 4,
            },
            Ui.RectOutline
            {
                resizeToParent = true,
                color = 0xFF6060,
                thickness = 2,
                cornerRadius = 4,
            },

            Ui.Image
            {
                margin = { left = 18, top = 16 },
                path = "common/indication_162x162.png",
                color = 0xFF6060,
                w = 32,
                h = 32,
            },

            Ui.Text
            {
                margin = { left = 66, top = 14, bottom = 10 },
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MOD_NOT_MP_TEXT") end),
                color = 0xD9D9D9,
                font = { "bold.ttf", 18 },
                wrapWidth = _obj.w - 70,
            },
        },

        onCreate = function(self)
            self.mapTitle = self:findById("mapTitle")
            self.mapAuthor = self:findById("mapAuthor")
            self.mapAuthorLabel = self:findById("mapAuthorLabel")
            self.mapAuthorLabel.text = GetTranslatedStringByKey("loc@UI_TEXT_AUTHOR") .. ": "
            self.mapDesc = self:findById("mapDescription")
            self.scrollArea = self:findById("scrollArea")
            self.nonMultplayerInfo = self:findById("nonMultplayerInfo")

            self.modeTitle = self:findById("modeTitle")
            self.modeAuthorLabel = self:findById("modeAuthorLabel")
            self.modeAuthorLabel.text = GetTranslatedStringByKey("loc@UI_TEXT_AUTHOR") .. ": "
            self.modeAuthor = self:findById("modeAuthor")
            self.modeDescription = self:findById("modeDescription")
            self.line = self:findById("line")
        end,

        onPreDraw = function(self)
            local mapInfo = ModMgr.selectedMap
            if mapInfo then
                self.mapTitle.text = mapInfo.name
                self.mapAuthor.text = mapInfo.author
                self.mapDesc.text = mapInfo.description
            end

            if self.mode ~= ModMgr.selectedGameMode then
                self.scrollArea.scrollBar:reset()
            end
            self.mode = ModMgr.selectedGameMode

            local visible = not ModMgr.selectedGameMode.empty
            self.modeTitle.visible = visible
            self.modeAuthorLabel.visible = visible
            self.modeAuthor.visible = visible
            self.modeDescription.visible = visible

            if visible then
                self.modeTitle.text = ModMgr.selectedGameMode.name
                self.modeAuthor.text = ModMgr.selectedGameMode.author
                self.modeDescription.text = ModMgr.selectedGameMode.description
            end

            self.line.w = self.scrollArea.scrollBar.isShown and _obj.w - 16 or _obj.w

            if self.nonMultplayerInfo.visible then
                self.modeTitle.color = 0xFF6060
                self.scrollArea.h = _obj.h - self.nonMultplayerInfo.h - 10
            else
                self.modeTitle.color = 0xFFFF7F
                self.scrollArea.h = _obj.h
            end
        end,
    }
    return frame:new(_obj)
end,

MapModDetails = function(_obj)
    local frame = Ui.Frame
    {
        Ui.VerticalLayout
        {
            Ui.ScrollText
            {
                id = "title",
                w = _obj.w,
                h = 30,
                text = "",
            
                onCreate = function(self)
                    local t = self:findById("txt")
                    t.font = { "bold.ttf", 25 }
					t.uniformHeight = true
                    t.color = 0xFFFF7F
                end,
            
                onPreDraw = function(self)
                    self.txt.text = self.text
                    self:update()
                end
            },

            Ui.Frame
            {
                w = _obj.w,
                adaptSize = Ui.Adapt.Height,

                Ui.HorizontalLayout
                {
                    margin = { top = 10 },
                    Ui.Text
                    {
                        id = "authorLabel",
                        color = 0xACACAC,
                        text = "",
                        font = { "medium.ttf", 20 },
                        uniformHeight = true,
                    },

                    Ui.Text
                    {
                        id = "author",
                        text = "",
                        color = 0xFFFFFF,
                        font = { "medium.ttf", 20 },
                        wrapWidth = 275,
                        uniformHeight = true,
                    },
                },
            },

            Ui.Rect
            {
                margin = { top = 14, bottom = 9 },
                color = 0x878787,
                w = _obj.w,
                h = 2,
            },

            Ui.ScrollableArea
            {
                margin = { top = 0, bottom = 5 },
                id = "descriptionArea",
                w = _obj.w - 17,
                h = 448,

                Ui.VerticalLayout
                {
                    Ui.Frame
                    {
                        w = _obj.w - 17,
                        h = 0,
                        margin = { top = 6 },

                        Ui.Text
                        {
                            id = "tags",
                            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_TEXT_TAGS") end),
                            color = 0xACACAC,
                            font = { "medium.ttf", 20 },
                        },

                        Ui.Frame
                        {
                            onPreDraw = function(self)
                                self:clear()

                                local info = MultiplayerMenu:getInfoItem()
                                if info == nil or info.tags == nil then
                                    return
                                end

                                local y = -5
                                local x = 5 + self.parent.tags:getSize()
                                for i=1, #info.tags do
                                    local item = Ui.TagFrame{text = info.tags[i]}

                                    local ww = item:getWidth()
                                    if x + ww > _obj.w - 20 then
                                        x = 0
                                        y = y + 6 + item.h
                                    end

                                    item.margin.left = x
                                    item.margin.top = y
                                    x = x + 6 + ww
                                    self:append(item)
                                end
                                self.h = y + 30 + 5
                                self.parent.h = self.h
                            end,
                        },
                    },

                    Ui.Text
                    {
                        margin = { top = 4 },
                        id = "description",
                        text = "",
                        color = 0xACACAC,
                        font = { "medium.ttf", 20 },
                        uniformHeight = true,
                        wrapWidth = _obj.w - 15,
                    },
                },
            },

            Ui.Rect
            {
                margin = { top = 5, bottom = 5 },
                color = 0x878787,
                w = _obj.w,
                h = 2,
            },

            Ui.Frame
            {
                id = "compatible",
                w = _obj.w,
                adaptSize = Ui.Adapt.Height,
                margin = { top = 5, bottom = 5 },
                visible = false,

                Ui.Rect
                {
                    resizeToParent = true,
                    color = {0, 0, 0, 0.2},
                    cornerRadius = 4,
                },
                Ui.RectOutline
                {
                    resizeToParent = true,
                    color = 0xFF6060,
                    thickness = 2,
                    cornerRadius = 4,
                },

                Ui.Image
                {
                    margin = { left = 18, top = 16 },
                    path = "common/indication_162x162.png",
                    color = 0xFF6060,
                    w = 32,
                    h = 32,
                },

                Ui.Text
                {
                    margin = { left = 66, top = 14, bottom = 10 },
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MOD_NOT_MP_TEXT") end),
                    color = 0xD9D9D9,
                    font = { "bold.ttf", 18 },
                    wrapWidth = _obj.w - 75,
                },
            },

            Ui.Frame
            {
                id = "gameModeInfo",
                w = _obj.w,
                h = 34,
                margin = { top = 5, bottom = 5 },
                visible = false,

                Ui.Rect
                {
                    resizeToParent = true,
                    color = {0, 0, 0, 0.2},
                    cornerRadius = 6,
                },
                Ui.RectOutline
                {
                    resizeToParent = true,
                    color = {1, 1, 1, 1},
                    thickness = 1,
                    cornerRadius = 6,
                },

                Ui.Text
                {
                    margin = { left = 10, top = 8 },
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_INCLUDES_GAMEMODES_TEXT") end),
                    color = 0xD9D9D9,
                    font = { "bold.ttf", 20 },
                    truncateWidth = _obj.w - 18,
                },

                Ui.Frame
                {
                    id = "itemlist",
                    margin = { top = 9 },

                    onPreDraw = function(self)
                        self:clear()

                        local modes = nil
                        if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                            if MultiplayerMenu.mapsPage.modsSource == ModMgr.ModSource.Featured and ModMgr.selectedFeaturedMap ~= nil then
                                modes = ModMgr.selectedFeaturedMap.gamemodes
                            elseif MultiplayerMenu.mapsPage.modsSource ~= ModMgr.ModSource.Featured and ModMgr.selectedMap ~= nil then
                                modes = ModMgr.selectedMap.mapId == nil and tableTransform(ModMgr.GetGameModesForMap(ModMgr.selectedMap.id), function(i) return GetString("gamemodes."..i..".name") end) or nil
                            end
                        elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                            if MultiplayerMenu.modsPage.modsSource ~= ModMgr.ModSource.Featured and ModMgr.selectedMod ~= nil then
                                modes = tableTransform(ModMgr.GetGameModesForMap(ModMgr.selectedMod.id), function(i) return GetString("gamemodes."..i..".name") end)
                            end
                        end

                        if modes ~= nil and #modes > 0 then
                            local rowHeight = 24
                            local rowCount = #modes > 4 and 3 or #modes
                            for i = 1, rowCount do
                                self:append(
                                    Ui.Text
                                    {
                                        margin = { left = 10, top = i * rowHeight },
                                        text = modes[i],
                                        color = {1, 1, 0.5, 1},
                                        font = { "medium.ttf", 20 },
                                        truncateWidth = _obj.w - 20,
                                    }
                                )
                            end
                            if #modes > 4 then
                                self:append(
                                    Ui.Text
                                    {
                                        margin = { left = 10, top = 4 * rowHeight },
                                        text = GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MORE_MODES_COUNT_TEXT,"..(#modes - 3)),
                                        color = {1, 1, 0.5, 1},
                                        font = { "bold.ttf", 20 },
                                    }
                                )
                            end
                        end
                    end,
                },
            },

            Ui.Frame
            {
                id = "featuredBtnFrame",
                w = _obj.w,
                h = 38,
                margin = { top = 5, bottom = 5 },
                visible = false,

                Teardown.GenericButton
                {
                    id = "featuredBtn",
                    w = 170,
                    h = 38,
                    fontSize = 27,
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_SUBSCRIBE") end),
                    textColor = {1,1,1,1},
                    hAlign = Ui.H.Center,

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        if self.hasMod then
                            if self.canEnable and self.modEnabled then
                                Command("mods.deactivate", self.modId)
                            elseif self.canEnable and not self.modEnabled then
                                Command("mods.activate", self.modId)
                            end
                        elseif not self.isLoading and self.steamActive then
                            Command("mods.subscribe", self.modId)
                        end
                    end,

                    onPreDraw = function(self)
                        self.parent:updateItemDetails()

                        local ico = ""
                        if self.hasMod then
                            if self.canEnable and self.modEnabled then
                                ico = "[[menu/promo-active-btn.png;iconsize=42,42;color=255,255,127]]"
                            elseif self.canEnable and not self.modEnabled then
                                ico = "[[menu/promo-active-btn.png;iconsize=42,42;color=217,217,217]]"
                            end
                        end
                        self.text = ico..GetTranslatedStringByKey(self.rawText)
                    end
                },

                updateItemDetails = function(self)
                    self.featuredBtn.hasMod = false
                    self.featuredBtn.canEnable = false
                    self.featuredBtn.modEnabled = false
                    self.featuredBtn.isLoading = false
                    self.featuredBtn.steamActive = false

                    local info = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and ModMgr.selectedFeaturedMap or ModMgr.selectedFeaturedMod
                    if info == nil then
                        return
                    end

                    local hasMod = info:isSubscribed()
                    local canEnable = info:canEnable()
                    local isLoading = (hasMod==false and info:isDownloading())

                    local steam_active = GetBool("game.steam.active") and GetBool("game.workshop")
                    self.featuredBtn.modId = info.id

                    if hasMod then
                        self.featuredBtn.hasMod = true
                        if canEnable then
                            self.featuredBtn.canEnable = true
                            self.featuredBtn.modEnabled = info:isActive()
                            self.featuredBtn.rawText = self.featuredBtn.modEnabled and GetTranslatedStringByKey("loc@UI_BUTTON_ENABLED") or GetTranslatedStringByKey("loc@UI_BUTTON_DISABLED")
                        else
                            self.featuredBtn.rawText = GetTranslatedStringByKey("loc@UI_TEXT_INSTALLED")
                        end
                    elseif isLoading then
                        self.featuredBtn.isLoading = true
                        local l = GetTranslatedStringByKey("L_DOWNLOADING")
                        local t = math.fmod(GetTime(), 4.0)
                        if t > 1 then l = l.."." end
                        if t > 2 then l = l.."." end
                        if t > 3 then l = l.."." end
                        self.featuredBtn.rawText = l
                    else
                        if steam_active then
                            self.featuredBtn.steamActive = true
                            self.featuredBtn.rawText = GetTranslatedStringByKey("loc@UI_BUTTON_SUBSCRIBE")
                        end
                    end
                end,
            },

            Teardown.GenericButton
            {
                id = "enableBtn",
                w = 170,
                h = 38,
                margin = { top = 5, bottom = 5 },
                fontSize = 27,
                textColor = {1,1,1,1},
                hAlign = Ui.H.Center,
                visible = false,

                onPressed = function(self)
		            UiSound("common/click.ogg")
                    if ModMgr.selectedMod ~= nil and ModMgr.selectedMod.override then
                        ModMgr.selectedMod:toggleActive()
                    end
                end,
            },

            onPreDraw = function(self)
                local compatible = self:findById("compatible")
                compatible.visible = false
                if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and ModMgr.selectedMap and not ModMgr.selectedMap.multiplayer then
                    compatible.visible = true
                elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and ModMgr.selectedMod and not ModMgr.selectedMod.multiplayer then
                    compatible.visible = true
                end

                local gameModeInfo = self:findById("gameModeInfo")
                local modes = nil
                if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                    if MultiplayerMenu.mapsPage.modsSource == ModMgr.ModSource.Featured and ModMgr.selectedFeaturedMap ~= nil then
                        modes = ModMgr.selectedFeaturedMap.gamemodes
                    elseif MultiplayerMenu.mapsPage.modsSource ~= ModMgr.ModSource.Featured and ModMgr.selectedMap ~= nil then
                        modes = ModMgr.selectedMap.mapId == nil and ModMgr.GetGameModesForMap(ModMgr.selectedMap.id) or nil
                    end
                elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                    if MultiplayerMenu.modsPage.modsSource ~= ModMgr.ModSource.Featured and ModMgr.selectedMod ~= nil then
                        modes = ModMgr.GetGameModesForMap(ModMgr.selectedMod.id)
                    end
                end

                gameModeInfo.visible = modes ~= nil and #modes > 0
                if gameModeInfo.visible then
                    gameModeInfo.h = 24 + 24 * #modes + gameModeInfo.margin.top + gameModeInfo.margin.bottom
                end

                local featuredFrame = self:findById("featuredBtnFrame")
                local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                featuredFrame.visible = page ~= nil and page.modsSource == ModMgr.ModSource.Featured

                local btn = self:findById("enableBtn")
                btn.visible = MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage.modsSource ~= ModMgr.ModSource.Featured and ModMgr.selectedMod ~= nil and ModMgr.selectedMod.override
                if btn.visible then
					local enabledTxt = "[[menu/promo-active-btn.png;iconsize=42,42;color=255,255,127]]" .. GetTranslatedStringByKey("UI_BUTTON_ENABLED")
					local disabledTxt = "[[common/circle_hollow_icon.png;iconsize=42,42;color=217,217,217]]" .. GetTranslatedStringByKey("UI_BUTTON_DISABLED")
					btn.text = ModMgr.selectedMod:isActive() and enabledTxt or disabledTxt
                end

                local area = self:findById("descriptionArea")
                self._lastSizeUpdate = -1
                local _, hh = self:getSize()
                self._lastSizeUpdate = -1
                area.h = 5 + area.h + (self.parent.h - hh)
            end,
        },
    }
    return frame:new(_obj)
end,
}


-- silences luau analyzer
MultiplayerMenu = {}


function Ui.TagFrame(obj)
    local frame = Ui.Frame
    {
        text = "",
        h = 30,

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 1},
            thickness = 2,
        },

        Ui.Text
        {
            id = "tag",
            text = "",
            color = 0xFFFFFF,
            font = { "medium.ttf", 18 },
            margin = {left = 6, top = 3},
            uniformHeight = true,
        },

        onPreDraw = function(self)
            self.w = self:getWidth()
        end,

        onCreate = function(self)
            self.tag.text = self.text
        end,

        getWidth = function(self)
            return self.tag:getSize() + 12
        end,
    }
    return frame:new(obj)
end


MultiplayerMenu = Ui.Frame
{
    MATCHMAKING_MEMBERS_MAX_COUNT = 12,
    state = MultiplayerMenuState.MAIN_SCREEN,
    currentSession = {},
    errorProcessed = false,
    selectedGameType = MultiplayerGameType.NONE,
    selectedPage = MultiplayerPageTab.GAMETYPE,
    prevSelectedPage = selectedPage,
    isFirst = true,
    isModal = false,

    getInfoItem = function(self)
        if self.selectedPage == MultiplayerPageTab.MAPS then
            if self.mapsPage.modsSource == ModMgr.ModSource.Featured then
                return ModMgr.selectedFeaturedMap
            end
            return ModMgr.selectedMap
        elseif self.selectedPage == MultiplayerPageTab.MODS then
            if self.modsPage.modsSource == ModMgr.ModSource.Featured then
                return ModMgr.selectedFeaturedMod
            end
            return ModMgr.selectedMod
        end
        return nil
    end,

    inspectionVisible = function(self)
        if self.selectedPage == MultiplayerPageTab.MODES and not ModMgr.selectedGameMode.empty then
            return true
        end
        return self:getInfoItem() ~= nil
    end,

    Ui.Frame
    {
        id = "partyScreen",
        visible = Ui.bind():call(function(self) return MultiplayerMenu.state == MultiplayerMenuState.PARTY_SCREEN and (MainMenu.getState() == MainMenu.State.Main) end),
        w = 360,
        h = 872,

        margin = 
        {
            left = Ui.bind():call(function() return (UiCanvasSize().w - UiSafeCanvasSize().w) / 2 + 143 end),
            top  = Ui.bind():call(function() return (UiCanvasSize().h - UiSafeCanvasSize().h) / 2 + 104 end),
        },

        selectedUser = nil,
        kickx = 0,
        kicky = 0,

        onAppear = function(self)
            MultiplayerMenu.streamView.isEnabled = true
        end,

        onPreDraw = function(self)
            if self.selectedUser then
                local members = MultiplayerMenu.currentSession.members
                local found = false
                for i = 1, #members do
                    if members[i].id == self.selectedUser.id then
                        found = true
                        break
                    end
                end
            
                if not found then
                    self.selectedUser = nil
                end
            end

            if IsPlayerHost() then
                if self.selectedUser then
                    MultiplayerMenu.PlayerContextMenu:show()
                else
                    MultiplayerMenu.PlayerContextMenu:hide()
                end
            end
        end,

        Ui.Frame
        {
            id = "selection",
            w = 1254,
            h = 872,
            margin = { left = 380 },

            onPreDraw = function(self)
                if MultiplayerMenu.prevSelectedPage ~= MultiplayerMenu.selectedPage then
                    if MultiplayerMenu.prevSelectedPage == MultiplayerPageTab.GAMETYPE then
                        if MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS then
                            MultiplayerMenu.partyElements:switchTab(MultiplayerMenuTab.MODS)
                            MultiplayerMenu.partyElements.membersList.visible = false
                            MultiplayerMenu.partyElements.membersHeader.visible = false
                        end
                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE then
                        if MultiplayerMenu.partyElements.selectedTab ~= MultiplayerMenuTab.PLAYERS then
                            MultiplayerMenu.partyElements:switchTab(MultiplayerMenuTab.PLAYERS)
                            MultiplayerMenu.partyElements.modsListFrame.visible = false
                        end
                    end

                    MultiplayerMenu.prevSelectedPage = MultiplayerMenu.selectedPage
                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES then
                        ModMgr.selectedGameMode = ModMgr.EmptyMode
                        MultiplayerMenu.modesPage:refresh()
                    end

                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                        if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                            ModMgr.syncSelected = true
                        end
                    end
                end

                if MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE then
                    ModMgr.selectMap(nil)
                    ModMgr.selectMod(nil)
                    ModMgr.selectedFeaturedMap = nil
                    ModMgr.selectedFeaturedMod = nil
                end
            end,

			onAppear = function(self)
				self:refreshSubscribed()
			end,

			refreshSubscribed = function(self)
				if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage.modsSource == ModMgr.ModSource.Subscribed then
					MultiplayerMenu.mapsPage:refresh()
				elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage.modsSource == ModMgr.ModSource.Subscribed then
					MultiplayerMenu.modsPage:refresh()
				end
			end,

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 16,
                lastPage = MultiplayerPageTab.GAMETYPE,

		        onCreate = function(self)
	                self.animator = Ui.CreateAnimator()
                    --self.animator.playTime = 0.3
                    self.animator.playTime = 0.2
                    self.animator.curveType = Ui.AnimationCurves.Cosine
                    self.animator:reset(0.0)
                end,
                onPreDraw = function(self)
                    self.animator:__logicUpdate()
                    if self.lastPage ~= MultiplayerMenu.selectedPage and (self.lastPage == MultiplayerPageTab.GAMETYPE or MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE) then
                        self.lastPage = MultiplayerMenu.selectedPage
                
                        if MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE then
                            self.animator:playBackwards()
                        else
                            self.animator:playForward()
                        end
                    end
                    --self.color = {0, 0, 0, 0.4 + 0.35 * self.animator.factor}
                    self.color = {0, 0, 0, 0.5 + 0.25 * self.animator.factor}
                end,
            },
            Ui.RectOutline
            {
                resizeToParent = true,
                thickness = 2,
                cornerRadius = 16,
                color = 0x57BC6B,
            },

            Ui.Frame
            {
                id = "gameTypeDialog",
                w = 760,
                adaptSize = Ui.Adapt.Height,
                hAlign = Ui.ContentLayout.Horizontal.Center,
                vAlign = Ui.ContentLayout.Vertical.Middle,
                visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE end),

                Ui.Rect
                {
                    resizeToParent = true,
                    cornerRadius = 16,
                    color = {0,0,0,0.75},
                },

                Ui.VerticalLayout
                {
                    margin = { left = 20, top = 20, right = 20, bottom = 20 },
                    padding = 20,

                    Ui.Frame
                    {
                        w = 760,
                        h = 22,

                        Ui.Text
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Center,
                            font = { "bold.ttf", 30 },
                            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_GAME_TYPE_TEXT") end),
                        },
                    },

                    Teardown.RoundedButton
                    {
                        id = "rallyGame",
                        w = 720,
                        h = 125,
                        visible = Ui.bind():call(function(self) return isRallyAvailable() end),
                        rect = {fillImagePath = "", cornerRadius = 8},
                        gradient = {fillImagePath = "common/select_game_type_gradient.png", cornerRadius = 8, visible = true, color = {0, 0, 0, 0.35}},
                        outline = {cornerRadius = 8, thickness=2},

                        Ui.VerticalLayout
                        {
                            margin = { left = 20 },
                            vAlign = Ui.ContentLayout.Vertical.Middle,

                            Ui.HorizontalLayout
                            {
                                vAlign = Ui.ContentLayout.Vertical.Middle,
                                Ui.Frame
                                {
                                    adaptSize = Ui.Adapt.Width + Ui.Adapt.Height,
                                    Ui.Rect
                                    {
                                        resizeToParent = true,
                                        color = 0xFFFF7F,
                                        cornerRadius = 4,
                                    },

                                    Ui.Text
                                    {
                                        margin = { left = 5, top = 5, right = 5, bottom = 5 },
                                        font = { "bold.ttf", 17 },
                                        text = "loc@UI_TEXT_NEW",
                                        color = {0, 0, 0},
                                    },
                                },

                                Ui.Text
                                {
                                    id = "rallyText0",
                                    font = { "bold.ttf", 22 },
                                    vAlign = Ui.ContentLayout.Vertical.Middle,
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_RALLY_TEXT") end),
                                    margin = { left = 5 },
                                },
                            },

                            Ui.Text
                            {
                                id = "rallyText1",
                                font = { "medium.ttf", 16 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_RALLY_SUB_TEXT") end),
                                wrapWidth = 310,
                                margin = { top = 10 },
                            },
                        },

	                    onReleased = function(self)
                            if not isRallyAvailable() then
                                return
                            end
                            MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                            MultiplayerMenu.selectedGameType = MultiplayerGameType.RALLY
	                    end,

                        onPreDraw = function(self)
                            self:basePreDraw()
                            self.rallyText0.color = self.drawState.hovered and 0xFFFF7F or 0xFFFFFF
                            self.rallyText1.color = self.drawState.hovered and 0xFFFF7F or 0xD9D9D9
                        end,
                    },

                    Ui.HorizontalLayout
                    {
                        padding = 20,
                        Teardown.RoundedButton
                        {
                            id = "campaign",
                            w = 350,
                            h = 200,
                            rect = {fillImagePath = "ui/menu/coopcampaign_thumb.jpg", cornerRadius = 8},
                            gradient = {fillImagePath = "common/select_game_type_gradient.png", cornerRadius = 8, visible = true, color = {0, 0, 0, 0.4}},
                            outline = {cornerRadius = 8, thickness=2},

                            Ui.VerticalLayout
                            {
                                margin = { left = 10, bottom = 10, right = 10 },
                                vAlign = Ui.ContentLayout.Vertical.Bottom,
                                Ui.Text
                                {
                                    id = "campaignText0",
                                    font = { "bold.ttf", 22 },
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_CAMPAIGN_TEXT") end),
                                    margin = { bottom = 10 },
                                    uniformHeight = true,
                                    truncateWidth = 330,
                                },

                                Ui.Text
                                {
                                    id = "campaignText1",
                                    hAlign = Ui.ContentLayout.Horizontal.Left,
                
                                    font = { "medium.ttf", 16 },
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_CAMPAIGN_SUB_TEXT") end),
                                    wrapWidth = 330,
                                    uniformHeight = true,
                                },
                            },

	                        onReleased = function(self)
                                MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                MultiplayerMenu.selectedGameType = MultiplayerGameType.CAMPAIGN
	                        end,

                            onPreDraw = function(self)
                                self:basePreDraw()
                                self.campaignText0.color = self.drawState.hovered and 0xFFFF7F or 0xFFFFFF
                                self.campaignText1.color = self.drawState.hovered and 0xFFFF7F or 0xD9D9D9
                            end,
                        },

                        Teardown.RoundedButton
                        {
                            id = "customGame",
                            w = 350,
                            h = 200,
                            rect = {fillImagePath = "ui/menu/customgame_thumb.jpg", cornerRadius = 8},
                            gradient = {fillImagePath = "common/select_game_type_gradient.png", cornerRadius = 8, visible = true, color = {0, 0, 0, 0.4}},
                            outline = {cornerRadius = 8, thickness=2},

                            Ui.VerticalLayout
                            {
                                margin = { left = 10, bottom = 10, right = 10 },
                                vAlign = Ui.ContentLayout.Vertical.Bottom,
                                Ui.Text
                                {
                                    id = "customText0",
                                    font = { "bold.ttf", 22 },
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_CUSTOM_TEXT") end),
                                    margin = { bottom = 10 },
                                    uniformHeight = true,
                                    truncateWidth = 330,
                                },

                                Ui.Text
                                {
                                    id = "customText1",
                                    font = { "medium.ttf", 16 },
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_CUSTOM_SUB_TEXT") end),
                                    wrapWidth = 330,
                                    uniformHeight = true,
                                },
                            },

	                        onReleased = function(self)
                                MultiplayerMenu.selectedPage = MultiplayerPageTab.MAPS
                                MultiplayerMenu.selectedGameType = MultiplayerGameType.CUSTOM
	                        end,

                            onPreDraw = function(self)
                                self:basePreDraw()
                                self.customText0.color = self.drawState.hovered and 0xFFFF7F or 0xFFFFFF
                                self.customText1.color = self.drawState.hovered and 0xFFFF7F or 0xD9D9D9
                            end,
                        },
                    },

                    Teardown.RoundedButton
                    {
                        id = "spaceGame",
                        w = 720,
                        h = 125,
                        rect = {fillImagePath = "ui/menu/greenwash-gambit_thumb.png", cornerRadius = 8},
                        gradient = {fillImagePath = "common/select_game_type_gradient.png", cornerRadius = 8, visible = true, color = {0, 0, 0, 0.4}},
                        outline = {cornerRadius = 8, thickness=2},

                        Ui.VerticalLayout
                        {
                            margin = { left = 20 },
                            vAlign = Ui.ContentLayout.Vertical.Middle,

                            Ui.HorizontalLayout
                            {
                                vAlign = Ui.ContentLayout.Vertical.Middle,
                                Ui.Frame
                                {
                                    adaptSize = Ui.Adapt.Width + Ui.Adapt.Height,
                                    Ui.Rect
                                    {
                                        resizeToParent = true,
                                        color = 0x57BC6B,
                                        cornerRadius = 4,
                                    },

                                    Ui.Text
                                    {
                                        margin = { left = 5, top = 5, right = 5, bottom = 5 },
                                        font = { "bold.ttf", 17 },
                                        text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_TEXT_EXPANSION") end),
                                        color = {0, 0, 0},
                                    },
                                },

                                Ui.Text
                                {
                                    id = "campaignText0",
                                    font = { "bold.ttf", 22 },
                                    vAlign = Ui.ContentLayout.Vertical.Middle,
                                    text = "loc@TITLE_SPACE",
                                    margin = { left = 5 },
                                },
                            },

                            Ui.Text
                            {
                                id = "campaignText1",
                                font = { "medium.ttf", 16 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_PLAY_SPACE_SUB_TEXT") end),
                                wrapWidth = 250,
                                margin = { top = 10 },
                            },
                        },

                        Ui.Rect
                        {
                            resizeToParent = true,
                            color = { 0, 0, 0, 0.8 },
                            visible = Ui.bind():call(function(self) return self.parent.disabled end)
                        },

	                    onReleased = function(self)
                            if not self.disabled then
                                MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                MultiplayerMenu.selectedGameType = MultiplayerGameType.SPACE
                                local info = ModMgr.GetModInfo("dlc-space")
                                ModMgr.selectMap(info)
                            end
	                    end,

                        onPreDraw = function(self)
                            self.disabled = GetInt("dlc.available.space") ~= ExpansionsStatus.DLC_INSTALLED
                            self:basePreDraw()
                            self.campaignText0.color = self.drawState.hovered and 0xFFFF7F or 0xFFFFFF
                            self.campaignText1.color = self.drawState.hovered and 0xFFFF7F or 0xD9D9D9
                        end,
                    },
                },

                onCreate = function(self)
                    self.rally = self:findById("rallyGame")
                    self.campaign = self:findById("campaign")
                    self.custom = self:findById("customGame")
                    self.space = self:findById("spaceGame")
                end,
            },

            Ui.HorizontalLayout
            {
                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage ~= MultiplayerPageTab.GAMETYPE end),
                hAlign = Ui.ContentLayout.Horizontal.Left,
                vAlign = Ui.ContentLayout.Vertical.Top,
                margin = { left = 20, top = 14, right = 20, bottom = 20 },

                Ui.VerticalLayout
                {
                    hAlign = Ui.ContentLayout.Horizontal.Left,

                    Ui.Frame
                    {
                        w = 824,
                        h = 38,
                        margin = { left = 0, top = 0 },

                        Ui.HorizontalLayout
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Left,
                            margin = { left = 0, top = 5 },

                            Ui.Text
                            {
                                font = { "bold.ttf", 30 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_MAP") end),
                                color = {1, 1, 1, 1},
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS end),
                            },

                            Ui.Text
                            {
                                font = { "bold.ttf", 30 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_MODS") end),
                                color = {1, 1, 1, 1},
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS end),
                            },

                            Ui.Text
                            {
                                font = { "bold.ttf", 30 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_STARTING_GAME_MODE") end),
                                color = {1, 1, 1, 1},
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES end),
                            },
                        },
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 24,
                        margin = { left = 0, top = 0 },

                        Ui.HorizontalLayout
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Left,
                            margin = { left = 0, top = 5 },

                            Ui.Text
                            {
                                font = { "medium.ttf", 20 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_RALLY_GAME_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self) return isRallyAvailable() and MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                    MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                end,

                                onPreDraw = function(self)
                                    self.color = self.drawState.hovered and 0xFFFFFF or 0x878787
                                end,
                            },

                            Ui.Text
                            {
                                font = { "medium.ttf", 20 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_CUSTOM_GAME_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                    MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                end,

                                onPreDraw = function(self)
                                    self.color = self.drawState.hovered and 0xFFFFFF or 0x878787
                                end,
                            },

                            Ui.Text
                            {
                                font = { "medium.ttf", 20 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_CAMPAIGN_GAME_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                    MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                end,

                                onPreDraw = function(self)
                                    self.color = self.drawState.hovered and 0xFFFFFF or 0x878787
                                end,
                            },

                            Ui.Text
                            {
                                font = { "medium.ttf", 20 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SPACE_GAME_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                    MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                end,

                                onPreDraw = function(self)
                                    self.color = self.drawState.hovered and 0xFFFFFF or 0x878787
                                end,
                            },

                            Ui.Text
                            {
                                font = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and { "bold.ttf", 20 } or { "medium.ttf", 20 } end),
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_MAP_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.MAPS
                                end,

                                onPreDraw = function(self)
                                    if self.drawState.hovered then
                                        self.color = 0xFFFFFF
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        self.color = 0xD9D9D9
                                    else
                                        self.color = 0x878787
                                    end
                                end,
                            },

                            Ui.Text
                            {
                                font = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and { "bold.ttf", 20 } or { "medium.ttf", 20 } end),
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_SELECT_MODS_BREADCRUMB") end),
                                visible = Ui.bind():call(function(self)
                                    return MultiplayerMenu.selectedPage >= MultiplayerPageTab.MODS and
                                        (MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM or
                                        MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN or
                                        MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE or
                                        (isRallyAvailable() and MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY))
                                end),

                                onPressed = function(self)
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                end,

                                onPreDraw = function(self)
                                    if self.drawState.hovered then
                                        self.color = 0xFFFFFF
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        self.color = 0xD9D9D9
                                    else
                                        self.color = 0x878787
                                    end
                                end,
                            },

                            Ui.Text
                            {
                                font = { "bold.ttf", 20 },
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_STARTING_GAME_MODE") end),
                                color = 0xFFFFFF,
                                visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES end),
                            },
                        },
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 40,
                        margin = { left = 0, top = 10 },
                        visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS end),

                        Ui.HorizontalLayout
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Center,
                            alignment = Ui.V.Middle,
                            padding = 10,

                            Ui.Text
                            {
                                id = "l1Icon",
                                text = "[[menu:menu_prev;iconsize=44,44]] ",
                                font = {"regular.ttf", 27},
                                margin = {right = -11},
                                visible = Ui.bind():call(function(self) return LastInputDevice() == UI_DEVICE_GAMEPAD end),
                            },

                            Teardown.GenericButton
                            {
                                id = "builtin",
                                w = 198,
                                h = 40,
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MODS_BUILT_IN") end),
                                fontSize = 27,
                                textColor = {1,1,1,1},
		                        overflowHandling = Teardown.Button.TextOverflow.Truncate,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.BuiltIn
                                        MultiplayerMenu.mapsPage:refresh()
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.BuiltIn
                                        MultiplayerMenu.modsPage:refresh()
                                    end
                                end,

                                onPreDraw = function(self)
                                    if isRunningOnConsole then
                                        self.w = 374
                                        self.originalW = 374
                                    else
                                        self.w = 198
                                        self.originalW = 198
                                    end
                                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                        self.w = self.w - 33
                                        self.originalW = self.w
                                    end
                                    local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                                    self.fillColor = (page ~= nil and page.modsSource == ModMgr.ModSource.BuiltIn) and {hexrgb(0xBE9c2899)} or nil
                                end,
                            },

                            Teardown.GenericButton
                            {
                                id = "expansion",
                                w = 198,
                                h = 40,
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_EXPANSION") end),
                                fontSize = 27,
                                textColor = {1,1,1,1},
		                        overflowHandling = Teardown.Button.TextOverflow.Truncate,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.Expansion;
                                        MultiplayerMenu.mapsPage:refresh()
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.Expansion
                                        MultiplayerMenu.modsPage:refresh()
                                    end
                                end,

                                onPreDraw = function(self)
                                    if isRunningOnConsole then
                                        self.w = 374
                                        self.originalW = 374
                                    else
                                        self.w = 198
                                        self.originalW = 198
                                    end
                                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                        self.w = self.w - 33
                                        self.originalW = self.w
                                    end
                                    local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                                    self.fillColor = (page ~= nil and page.modsSource == ModMgr.ModSource.Expansion) and rgbPack(143,223,168,102) or nil
                                end,
                            },

                            Teardown.GenericButton
                            {
                                id = "featured",
                                w = 198,
                                h = 40,
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MODS_FEATURED") end),
                                fontSize = 27,
                                textColor = {1,1,1,1},
                                visible = not isRunningOnConsole,
		                      overflowHandling = Teardown.Button.TextOverflow.Truncate,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.Featured
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.Featured
                                    end
                                end,

                                onPreDraw = function(self)
                                    self.w = 198
                                    self.originalW = 198
                                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                        self.w = self.w - 33
                                        self.originalW = self.w 
                                    end
                                    local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                                    self.fillColor = (page ~= nil and page.modsSource == ModMgr.ModSource.Featured) and {hexrgb(0x8167A199)} or nil
                                end,
                            },

                            Teardown.GenericButton
                            {
                                id = "subscribed",
                                w = 198,
                                h = 40,
                                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MODS_SUBSCRIBED") end),
                                fontSize = 27,
                                textColor = {1,1,1,1},
                                visible = not isRunningOnConsole,
		                      overflowHandling = Teardown.Button.TextOverflow.Truncate,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.Subscribed
                                        MultiplayerMenu.mapsPage:refresh()
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.Subscribed
                                        MultiplayerMenu.modsPage:refresh()
                                    end
                                end,

                                onPreDraw = function(self)
                                    self.w = 198
                                    self.originalW = 198
                                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                        self.w = self.w - 33
                                        self.originalW = self.w
                                    end
                                    local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                                    self.fillColor = (page ~= nil and page.modsSource == ModMgr.ModSource.Subscribed) and {hexrgb(0x538DA799)} or nil
                                end,
                            },

                            Teardown.GenericButton
                            {
                                id = "modpacks",
                                w = 374,
                                h = 40,
                                text = "Modpacks",
                                fontSize = 27,
                                textColor = {1,1,1,1},
                                visible = isRunningOnConsole, 

                                onPressed = function()
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                                        MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.Modpacks
                                        MultiplayerMenu.mapsPage:refresh()
                                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                                        MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.Modpacks
                                        MultiplayerMenu.modsPage:refresh()
                                    end
                                end,

                                onPreDraw = function(self)
                                    local page = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage or nil)
                                    self.fillColor = (page ~= nil and page.modsSource == ModMgr.ModSource.Modpacks) and {hexrgb(0x8167A199)} or nil
                                end,
                            },

                            Ui.Text
                            {
                                id = "r1Icon",
                                text = " [[menu:menu_next;iconsize=44,44]]",
                                font = {"regular.ttf", 27},
                                margin = {left = -11},
                                visible = Ui.bind():call(function(self) return LastInputDevice() == UI_DEVICE_GAMEPAD end),
                            },
                        },
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 38,
                        margin = { left = 0, top = 6 },
                        visible = Ui.bind():call(function(self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS end),

                        Ui.HorizontalLayout
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Left,
                            padding = 6,

                            Ui.Frame
                            {
                                id = "filterframe",
                                w = 134,
                                h = 38,

                                Ui.Rect
                                {
                                    id = "background",
                                    resizeToParent = true,
                                    color = {1, 1, 1, 0.15},
                                    cornerRadius = 6,
                                },

                                Ui.Image
                                {
                                    id = "symbol",
                                    w = 22,
                                    h = 22,
                                    margin = {left = 12, top = 8},
                                    color = 0x737373,
                                    path = "common/filter_ico.png",
                                },

                                Ui.Text
                                {
                                    id = "textfield",
                                    margin = {left = 40, top = 8},
                                    font = { "bold.ttf", 20 },
                                    color = 0x878787,
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_TEXT_FILTER") end),
                                    truncateWidth = 96,
                                    uniformHeight = true,
                                },

                                onPreDraw = function(self)
                                    self.textfield.color = self.drawState.hovered and 0xFFFF7F or 0xE7E7E7
                                    self.symbol.color = self.drawState.hovered and 0xFFFF7F or (ModMgr.currentFilter.empty and 0x878787 or 0xE7E7E7)
                                    self.background.color = self.drawState.hovered and {1, 1, 1, 0.2} or {1, 1, 1, 0.15}
                                end,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    MultiplayerMenu.FilterWindow:show()
                                end,
                            },

                            Ui.Frame
                            {
                                id = "sortframe",
                                w = 268,
                                h = 38,

                                Ui.Rect
                                {
                                    id = "background",
                                    resizeToParent = true,
                                    color = {1, 1, 1, 0.15},
                                    cornerRadius = 6,
                                },

                                Ui.Image
                                {
                                    id = "image",
                                    w = 22,
                                    h = 22,
                                    margin = {left = 10, top = 8},

                                    path = "common/sorting_1_ico.png",
                                },

                                Ui.Text
                                {
                                    id = "sortfield",
                                    margin = {left = 50, top = 8},
                                    font = { "bold.ttf", 20 },
                                    color = 0xE7E7E7,
                                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_ALPHABETICAL") end),
                                    truncateWidth = 210,
                                    uniformHeight = true,
                                },


                                onPreDraw = function(self)
                                    self.sortfield.text = GetTranslatedStringByKey(ModMgr.Sort.toString(ModMgr.currentSort))

                                    local color = self.drawState.hovered and 0xFFFF7F or 0xE7E7E7
                                    self.sortfield.color = color
                                    self.image.color = color
                                    self.background.color = self.drawState.hovered and {1, 1, 1, 0.2} or {1, 1, 1, 0.15}

                                    if ModMgr.currentSort == ModMgr.Sort.Alphabetical then
                                        self.image.path = "common/sorting_1_ico.png"
                                    elseif ModMgr.currentSort == ModMgr.Sort.RecentUpdate then
                                        self.image.path = "common/sorting_2_ico.png"
                                    elseif ModMgr.currentSort == ModMgr.Sort.RecentSubscribe then
                                        self.image.path = "common/sorting_3_ico.png"
                                    end
                                end,

                                onPressed = function()
		                            UiSound("common/click.ogg")
                                    ModMgr.currentSort = 1 + (ModMgr.currentSort % ModMgr.Sort.Count)

                                    if MultiplayerMenu.mapsPage.visible then
                                        MultiplayerMenu.mapsPage:refreshLists()
                                    elseif MultiplayerMenu.modsPage.visible then
                                        MultiplayerMenu.modsPage:refreshLists()
                                    end
                                end,
                            },

                            Ui.TextInput
                            {
                                id = "searchframe",
                                w = 384+26,
                                h = 38,

                                vAlign = Ui.ContentLayout.Vertical.Top,
                                hAlign = Ui.ContentLayout.Horizontal.Left,

                                font = { "regular.ttf", 20 },
                                color = {1, 1, 1, 1},
                                placeholder = { text = GetTranslatedStringByKey("loc@UI_TEXT_SEARCH"), margin = { left = 48 } },
                                keyBoardShortcut = "extra0",
                                hideCursor = true,
                                focus = Ui.bind():call(function(self)
                                    return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS
                                end),

                                background = Ui.Frame
                                {
                                    resizeToParent = true,

                                    Ui.Rect
                                    {
                                        resizeToParent = true,
                                        cornerRadius = 6,
                                        color = {0, 0, 0, 0.2},
                                    },

                                    Ui.RectOutline
                                    {
                                        id = "outline",
                                        resizeToParent = true,
                                        thickness = 2,
                                        cornerRadius = 6,
                                        color = 0x878787,
                                    },

                                    Ui.Image
                                    {
                                        id = "image",
                                        margin = { left = 6, top = 4 },
                                        path = "common/search_ico.png",
                                        color = 0x878787,
                                        w = 28,
                                        h = 28,
                                    },
                                },

                                input = 
                                { 
                                    w = 300,
                                    h = 26,
                                    margin = { left = 48 },
                                },

                                onPreDraw = function(self)
                                    local color = self.drawState.hovered and {1, 1, 0.5, 1} or (self:empty() and 0x878787FF or 0xE7E7E7FF)
                                    self.background.outline.color = color
                                    self.background.image.color = color
                                    self.placeholder.color = color
                                end,

                                onTextUpdated = function(self)
                                    ModMgr.currentSearch = self:getText()

                                    if MultiplayerMenu.mapsPage.visible then
                                        MultiplayerMenu.mapsPage:refreshLists()
                                    elseif MultiplayerMenu.modsPage.visible then
                                        MultiplayerMenu.modsPage:refreshLists()
                                    end
                                end,
                            },
                        },
                    },

                    ModMgr.MapsPage
                    {
                        id = "mapsPage",
                        margin = { top = 6, left = 0 },
                        w = 824,
                        h = Ui.bind():call( function(self) self.h = hasPlayerMissingRequiredDlc(MultiplayerMenu.currentSession) and 618-62 or 618 end),
                        visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS end),
                        ignoreNavigation = true,
                    },

                    ModMgr.ModsPage
                    {
                        id = "modsPage",
                        margin = { top = 6, left = 0 },
                        w = 824,
                        h = Ui.bind():call( function(self) self.h = hasPlayerMissingRequiredDlc(MultiplayerMenu.currentSession) and 618-62 or 618 end),
                        visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS end),
                    },

                    ModMgr.ModesPage
                    {
                        id = "modesPage",
                        margin = { top = 12, left = 0 },
                        w = 824,
                        h = Ui.bind():call( function(self) self.h = hasPlayerMissingRequiredDlc(MultiplayerMenu.currentSession) and 644-62 or 644 end),
                        visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES end),
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 52,
                        margin = { top = 10 },
                        visible = Ui.bind():call(function(self) return hasPlayerMissingRequiredDlc(MultiplayerMenu.currentSession) end),
                    
                        Ui.Rect
                        {
                            resizeToParent = true,
                            color = {0, 0, 0, 0.2},
                            cornerRadius = 4,
                        },
                        Ui.RectOutline
                        {
                            resizeToParent = true,
                            color = 0xFF6060,
                            thickness = 2,
                            cornerRadius = 4,
                        },
                    
                        Ui.Image
                        {
                            margin = { left = 18, top = 10 },
                            path = "common/indication_162x162.png",
                            color = 0xFF6060,
                            w = 32,
                            h = 32,
                        },
                    
                        Ui.Text
                        {
                            margin = { left = 66, top = 18 },
                            text = "loc@UI_MULTIPLAYER_BROWSER_MISSING_EXPANSION_HINT",
                            color = 0xD9D9D9,
                            font = { "bold.ttf", 18 },
                            truncateWidth = 750,
                        },
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 52,
                        margin = { top = 10 },
                        visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES end),
                    
                        Ui.Rect
                        {
                            resizeToParent = true,
                            color = {0, 0, 0, 0.2},
                            cornerRadius = 4,
                        },
                        Ui.RectOutline
                        {
                            resizeToParent = true,
                            color = {1, 1, 0.5, 1},
                            thickness = 2,
                            cornerRadius = 4,
                        },
                    
                        Ui.Image
                        {
                            margin = { left = 18, top = 10 },
                            path = "common/indication_162x162.png",
                            color = {1, 1, 0.5, 1},
                            w = 32,
                            h = 32,
                        },
                    
                        Ui.Text
                        {
                            margin = { left = 66, top = 18 },
                            text = "loc@UI_MULTIPLAYER_BROWSER_MODE_SWITCH_HINT",
                            color = 0xD9D9D9,
                            font = { "bold.ttf", 18 },
                            truncateWidth = 750,
                        },
                    },

                    Ui.Frame
                    {
                        w = 824,
                        h = 38,
                        margin = { left = 0, top = 19 },

                        Teardown.GenericButton
                        {
                            id = "backButton",
                            w = 175,
                            h = 38,
                            text = "",
                            fontSize = 27,
                            textColor = {1,1,1,1},

                            onPressed = function(self)
		                        UiSound("common/click.ogg")
                                if MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM then
                                    if MultiplayerMenu.selectedPage > MultiplayerPageTab.GAMETYPE then
                                        MultiplayerMenu.selectedPage = MultiplayerMenu.selectedPage - 1
                                    end
                                else
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                    MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                end

                                if MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE then
                                    SetString("game.menu.mapid", "")
                                    SetString("game.menu.mapname", "")
                                end
                            end,

                            onPreDraw = function(self)
                                if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                    self.text = "[[menu:rmb;iconsize=32,32]]  "..GetTranslatedStringByKey("loc@UI_BUTTON_BACK")
                                else
                                    self.text = GetTranslatedStringByKey("loc@UI_BUTTON_BACK")
                                end
                            end,
                        },

                        Teardown.GenericButton
                        {
                            id = "steamButton",
                            w = 202,
                            h = 38,
			                hAlign = Ui.H.Right,
                            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_STEAM_WORKSHOP") end),
                            fontSize = 27,
                            textColor = {1,1,1,1},
                            visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage ~= MultiplayerPageTab.MODES end),

                            onPressed = function(self)
		                        UiSound("common/click.ogg")
                                Command("mods.browse")
                            end,
                        },
                    },
                },

                Ui.VerticalLayout
                {
			        hAlign = Ui.H.Left,
                    margin = { left = 20, top = 6 },

                    Ui.Frame
                    {
                        w = 370,
                        h = 774,

                        Ui.Rect
                        {
                            resizeToParent = true,
                            cornerRadius = 8,
                            color = {1, 1, 1, 0.15},
                        },

                        Ui.Text
                        {
                            hAlign = Ui.ContentLayout.Horizontal.Center,
                            vAlign = Ui.ContentLayout.Vertical.Middle,
                            resizeToParent = true,
                            allowResize = false,
                            color = 0xACACAC,
                            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_NOTHING_SELECTED") end),
                            font = { "medium.ttf", 20 },
                            visible = Ui.bind():call(function(self) return MultiplayerMenu:inspectionVisible() == false end),
                        },

                        Ui.VerticalLayout
                        {
                            id = "mainContent",
                            margin = { left = 10, top = 10 },
                            visible = Ui.bind():call(function (self) return MultiplayerMenu:inspectionVisible() end),

                            Ui.Object:new
                            {
                                id = "itemImage",
                                image = "",
                                modId = "",

                                w = 350,
                                h = 200,

                                draw = function(self)
                                    UiPush()
                                        UiColor(1, 1, 1, 1)
                                        UiModFillImage(self.modId, self.image, "ui/common/default_mp_preview.png")
                                        UiRoundedRect(350, 200, 6)
                                    UiPop()
                                end,

                                onPreDraw = function(self)
                                    local path = ""
                                    local modId = ""
                                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES then
                                        path = ModMgr.selectedMap.previewimage
                                        modId = ModMgr.selectedMap.modId or ModMgr.selectedMap.id
                                        if not ModMgr.selectedGameMode.empty then
                                            modId = ModMgr.selectedGameMode.modId
                                        end
                                        if not ModMgr.selectedGameMode.empty and ModMgr.selectedGameMode.previewimage ~= "" then
                                            path = ModMgr.selectedGameMode.previewimage
                                        end
                                    else
                                        local info = MultiplayerMenu:getInfoItem()
                                        path = info ~= nil and info.previewimage or ""
                                        modId = info ~= nil and (info.modId or info.id) or modId
                                    end

                                    if path == "" then
                                        path = "ui/common/default_preview.jpg"
                                    end
                                    self.image = path
                                    self.modId = modId
                                end,
                            },

                            MultiplayerMenuHelper.ModesDetails
                            {
                                w = 350,
                                h = 544,
                                margin = { left = 0, top = 10 },
                                visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES end),
                            },

                            MultiplayerMenuHelper.MapModDetails
                            {
                                w = 350,
                                h = 544,
                                margin = { left = 0, top = 10 },
                                visible = Ui.bind():call(function (self) return MultiplayerMenu.selectedPage ~= MultiplayerPageTab.MODES and MultiplayerMenu:inspectionVisible() end),

                                onCreate = function(self)
                                    self.title = self:findById("title")
                                    self.author = self:findById("author")
                                    self.tags = self:findById("tags")
                                    self.desc = self:findById("description")
                                    self.descriptionArea = self:findById("descriptionArea")

                                    self.authorLabel.text = GetTranslatedStringByKey("loc@UI_TEXT_AUTHOR") .. ": "
                                end,

                                onPreDraw = function(self)
                                    local info = MultiplayerMenu:getInfoItem()
                                    if info then
                                        if self.itemKey ~= info.id then
                                            self.descriptionArea.scrollBar:reset()
                                        end
                                        self.itemKey = info.id

                                        self.title.text = info.name
                                        self.author.text = info.author
                                        self.desc.text = info.description
                                    end
                                end,
                            },
                        },
                    },

                    Ui.Frame
                    {
                        w = 370,
                        h = 38,
                        margin = { left = 0, top = 19 },

                        Teardown.GenericButton
                        {
                            id = "playButton",
                            w = 175,
                            h = 38,
                            hAlign = Ui.H.Right,
                            fontSize = 27,
                            textColor = {1,1,1,1},
                            fillColor = rgbPack(143,223,168,102),
                            text = "",

                            onPressed = function(self)
		                        UiSound("common/click.ogg")
                                if MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM then
                                    if self:showNextButton() then
                                        MultiplayerMenu.selectedPage = MultiplayerMenu.selectedPage + 1
                                    else
                                        local modeId = not ModMgr.selectedGameMode.empty and ModMgr.selectedGameMode.id or ""
                                        SetString("game.gamemode", modeId)
                                        local mapid = ModMgr.selectedMap.modId or ModMgr.selectedMap.id
                                        local mapPath = ModMgr.selectedMap.path or ""
                                        local mapLayers = ModMgr.selectedMap.layers or ""
                                        local mapMission = ModMgr.selectedMap.mission or ""
                                        if modeId ~= "" and IsMultiplayer() then
                                            local layers = ModMgr.selectedGameMode.layers ~= "" and ModMgr.selectedGameMode.layers or mapLayers
                                            if ModMgr.selectedGameMode.layers ~= "" then
                                                local modeMission = GetString("gamemodes."..modeId..".mission")
                                                if modeMission ~= "" then
                                                    mapMission = modeMission
                                                end
                                            end
                                            saveAndStartModLevelWithGameMode(mapid, layers, modeId, mapPath, mapMission ~= "" and mapMission or nil)
                                        else
                                            saveAndStartModLevel(mapid, mapLayers, mapPath, mapMission)
                                        end
                                        MultiplayerMenu.selectedPage = MultiplayerPageTab.MAPS
                                    end
                                elseif MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN then
                                    startHub()
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                elseif MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE then
                                    SetString("game.gamemode", "")
                                    saveAndStartModLevel("dlc-space", "", "", "")
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                elseif MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY then
                                    if not isRallyAvailable() then
                                        return
                                    end
                                    local gameModeId = "dlc-rally.Rally"
                                    local layers = GetString("gamemodes."..gameModeId..".layers")
                                    local mission = GetString("gamemodes."..gameModeId..".mission")
                                    SetString("game.gamemode", gameModeId)
                                    saveAndStartModLevelWithGameMode("dlc-rally", layers, gameModeId, "", mission ~= "" and mission or nil)
                                    MultiplayerMenu.selectedPage = MultiplayerPageTab.MODS
                                end
                            end,

                            onPreDraw = function(self)
                                self.disabled = ModMgr.selectedMap == nil and MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM
                                self.fillColor = ((MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN) or (MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE) or (isRallyAvailable() and MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY) or ModMgr.selectedMap ~= nil) and rgbPack(143,223,168,102) or nil

                                local text = self:showNextButton() and GetTranslatedStringByKey("loc@UI_BUTTON_NEXT") or GetTranslatedStringByKey("loc@UI_BUTTON_PLAY")
                                if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                    self.text = text.."  [[menu:lmb;iconsize=32,32]]"
                                else
                                    self.text = text
                                end
                            end,

                            showNextButton = function(self)
                                if (MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN) or (MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE) or (MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY) or (MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES) then
                                    return false
                                end
                                if (MultiplayerMenu.selectedPage ~= MultiplayerPageTab.MODS) then
                                    return true
                                end

                                local modes = ModMgr.selectedFeaturedMap ~= nil and ModMgr.selectedFeaturedMap.gamemodes or nil
                                if modes ~= nil and #modes > 0 then
                                    return true
                                end

                                modes = ModMgr.selectedMap ~= nil and ModMgr.selectedMap.mapId == nil and ModMgr.GetGameModesForMap(ModMgr.selectedMap.id) or nil
                                if modes ~= nil and #modes > 0 then
                                    return true
                                end

                                local ids = tableFilter(ListKeys("mods.available"), function(id) return HasKey("gamemodes."..id) and GetBool("mods.available."..id..".active") end)
                                return #ids > 0
                            end,
                        },
                    },
                },
            },
        },

        MP.StreamView
        {
            id = "streamView",

            w = 1254,
            h = 872,
            margin = { left = 380 },

            isEnabled = false,
            visible = Ui.bind():call(function(self) return MultiplayerMenu.state == MultiplayerMenuState.PARTY_SCREEN and self.isEnabled and GetString("game.menu.state") ~= "avatar" end),
        },

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 16,
            color = {0, 0, 0, 0.75},
        },

        Ui.VerticalLayout
        {
            id = "partyElements",
            hAlign = Ui.ContentLayout.Horizontal.Left,
            alignment = Ui.ContentLayout.Horizontal.Left,
            margin = { left = 20, top = 20 },
            selectedTab = MultiplayerMenuTab.PLAYERS,

            switchTab = function(self, newTab)
                self.selectedTab = newTab
            end,

            Ui.Frame
            {
                w = 320,
                h = 64,

                Ui.ScrollText
                {
                    w = 320,
                    h = 36,
                    margin = { left = 0, top = 2 },

                    onCreate = function(self)
                        local t = self:findById("txt")
                        t.font = { "bold.ttf", 24 }
                        t.color = {1, 1, 0.5}
                    end,

                    onPreDraw = function(self)
                        local leader = tableFirst(MultiplayerMenu.currentSession.members, function(it) return it.isLeader end)
                        self.txt.text = CreateSession.TagManager:getName(MultiplayerMenu.currentSession.name, leader ~= nil and leader.name or GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_SESSION_NAME_UNNAMED"))
                        self:update()
                    end
                },

                Ui.Text
                {
                    hAlign = Ui.ContentLayout.Horizontal.Left,
                    margin = { left = 0, top = 44 },
                    font = { "bold.ttf", 20 },
                    color = 0xACACAC,
                    allowResize = false,
                    w = 320,
                    h = 20,

                    text = Ui.bind():call(function (self)
                        if MultiplayerMenu.currentSession ~= nil then
                            if MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS then
                                return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_PLAYERS_COUNT,"..#MultiplayerMenu.currentSession.members..","..MultiplayerMenu.currentSession.maxMembers)
                            else
                                return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_ENABLED_MODS_COUNT,"..#MultiplayerMenu.currentSession.mods)
                            end
                        end
                        return ""
                    end)
                },
            },

            Ui.HorizontalLayout
            {
                hAlign = Ui.ContentLayout.Horizontal.Left,
                margin = { top = 10, left = 0 },

                Teardown.GenericButton
                {
                    id = "copyCodeBtn",
                    margin = { left = -1, top = 3 },
                    imageBox = { "ui/common/box-solid-6.png", 6, 6 },
                    w = 321,
                    h = 32,
                    fontSize = 24,
                    fontName = "medium.ttf",
                    textColor = {1, 1, 1, 1},
                    color = {1, 1, 1, 0.15},
                    hoverColor = {1, 1, 1, 0.1},
		            textHoverColor = {1, 1, 0.5, 1},
		            overflowHandling = Teardown.Button.TextOverflow.Truncate,
                    text = Ui.bind():call(function (self) return GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_INVITE_CODE_LABEL") .. string.upper(MultiplayerMenu.currentSession.inviteCode) .. "  [[common/copy_ico.png;iconsize=24,24]]" end),

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        SetClipboardText(MultiplayerMenu.currentSession.inviteCode)
                    end,
                },
            },

            Ui.Rect
            {
                w = 320,
                h = 2,
                margin = { left = 0, top = 10, bottom = 10 },
                color = 0x878787
            },

            Ui.Frame
            {
                id = "membersHeader",
                margin = { left = 0, top = 0 },
                w = 320,
                h = 72,
                visible = Ui.bind():call(function(self) return MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS end),

                Ui.Rect
                {
                    resizeToParent = true,
                    cornerRadius = 4,
                    color = {1, 1, 1, 0.15}
                },

                Ui.Rect
                {
                    id = "avatar",
                    w = 64,
                    h = 64,
                    fillImagePath = "menu/user_icon.png",
                    cornerRadius = 6,
                    margin = { left = 4, top = 4 },
                    visible = Ui.bind().root.currentSession.isEmpty:bnot(),
                },

                Ui.Image
                {
                    id = "viewHostButton",
                    w = 45,
                    h = 33,
                    margin = { left = 255, top = 19 },
                    path = "common/viewhost_sharing_host_2x_ico.png",
                    color = 0x57BC6B,
                },

                Ui.VerticalLayout
                {
                    hAlign = Ui.ContentLayout.Horizontal.Left,
                    vAlign = Ui.ContentLayout.Vertical.Top,
                    margin = { left = 0, top = 0 },

                    Ui.Text
                    {
                        id = "title",
                        font = { "bold.ttf", 20 },
                        color = 0xFFFFFF,
                        margin = { left = 86, top = 16 },
                        visible = Ui.bind().root.currentSession.isEmpty:bnot(),
                        truncateWidth = 164,
                        text = Ui.bind():call(function (self)
                            local leader = tableFirst(MultiplayerMenu.currentSession.members, function(it) return it.isLeader end)
                            if leader ~= nil then
                                return leader.name
                            end
                            return ""
                        end)
                    },

                    Ui.Text
                    {
                        font = { "bold.ttf", 18 },
                        color = 0x57BC6B,
                        margin = { left = 86, top = 8 },
                        visible = Ui.bind().root.currentSession.isEmpty:bnot(),
                        text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_HOST_SHARING") end),
                        truncateWidth = 170,
                    },
                },

                onPreDraw = function(self)
                    local leader = tableFirst(MultiplayerMenu.currentSession.members, function(it) return it.isLeader end)
                    if leader ~= nil then
                        self.avatar.fillImagePath = getCharacterIcon(leader.character)
                    end
                    self.viewHostButton.visible = true--leader ~= nil and not leader.isLocalUser
                    --self.outline.visible = true--not self.viewHostButton.visible
                end
            },

            Ui.VerticalList
            {
                id = "membersList",
                w = 298,
                h = 403,
                margin = { left = 0, top = 4 },
                visible = Ui.bind():call(function(self) return MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS end),

                state = 
                {
                    lerpSpeed = 30,
                    itemsPadding = 2,
                    scrollbarOffset = 4,
                    holdFocusOnListEnd = true,
                    forceShowScrollbar = true,

                    background = 
                    { 
                        w = 18,
                        h = 403, 
                        color = {1, 1, 1, 0.3},
                        cornerRadius = 4,

                        draw = function(self)
                            UiPush()
                                UiColor(unpack(self.color))
                                UiRoundedRect(self.w, self.h, self.cornerRadius)
                            UiPop()

                            UiPush()
                                UiTranslate(4, 4)
                                UiColor(0, 0, 0, 0.8)
                                UiRoundedRect(self.w - 8, self.h - 8, self.cornerRadius - 1)
                            UiPop()
                        end,
                    },

                    thumb = 
                    { 
                        w = 6, 
                        color = {1, 1, 1, 0.6},
                        cornerRadius = 3,
                        offset = { 6, 6 },

                        draw = function(self)
                            UiPush()
                                UiColor(1, 1, 1)
                                UiRoundedRect(self.w, self.h - 2 * self.offset[2], 2)
                            UiPop()
                        end,
                    },
                },

                onPreDraw = function(self)
                    local members = MultiplayerMenu.currentSession.members
                    local maxSessionMembers = MultiplayerMenu.currentSession.maxMembers

                    for i=1,MultiplayerMenu.MATCHMAKING_MEMBERS_MAX_COUNT do
                        local it = self.children[i]

                        if members[i] and members[i].isLeader then
                            it.visible = false
                        elseif members[i] and not members[i].isLeader then
                            it.userInfo = members[i]
                            it.visible = true
                            it.isEmpty = false
                            it.isDummy = false
                        elseif i > #members and i <= maxSessionMembers then
                            it.visible = true
                            it.isEmpty = true
                            it.isDummy = false
                        elseif i < 12 then
                            it.visible = true
                            it.isDummy = true
                            it.isEmpty = true
                        else
                            it.visible = false
                        end
                    end

                    MultiplayerMenu.navMgr:initList(self, function(self) self.object:onPressed() end, nil, false)
                end,

                onCreate = function(self)
                    for i=1,MultiplayerMenu.MATCHMAKING_MEMBERS_MAX_COUNT do
                        self:append(MP.PlayerFrame{})
                    end
                end
            },

            Ui.Frame
            {
                id = "modsListFrame",
                w = 320,
                h = 479 + (isRunningOnConsole and 58 or 0),
                visible = Ui.bind():call(function(self) return MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.MODS end),

                Ui.VerticalLayout
                {
                    hAlign = Ui.ContentLayout.Horizontal.Left,
                    vAlign = Ui.ContentLayout.Vertical.Top,

                    onPreDraw = function(self)
                        --if IsPlayerHost() then
                        --    if ModMgr.selectedMap then
                        --        local mapName = GetString("mods.available.".. ModMgr.selectedMap.id ..".listname")
                        --        self.levelHeaderFrame.levelHeader.text = mapName ~= "" and GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MAP_PREFIX,"..mapName) or ""
                        --    else
                        --        self.levelHeaderFrame.levelHeader.text = ""
                        --    end
                        --else
                        --    local mapId = MultiplayerMenu.currentSession.levelId
                        --    local mapName = GetString("mods.available.".. mapId ..".listname")
                        --    self.levelHeaderFrame.levelHeader.text = mapName ~= "" and GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MAP_PREFIX,"..mapName) or ""
                        --end
                        
                        self.levelHeaderFrame.visible = self.levelHeaderFrame.levelHeader.text ~= ""
                    end,

                    Ui.Frame
                    {
                        id = "levelHeaderFrame",
                        w = 320,
                        h = 32,

                        Ui.Rect
                        {
                            w = 320,
                            h = 32,
                            cornerRadius = 4,
                            fillImagePath = "common/mod-selection-row_builtin.png"
                        },

                        Ui.Text
                        {
                            id = "levelHeader",
                            font = { "medium.ttf", 22 },
                            margin = { top = 7, left = 10 },
                            truncateWidth = 300,
                            text = "loc@MAP",
                        },

                        Ui.Rect
                        {
                            id = "background",
                            w = 320,
                            color = {1, 1, 1, 0.1},
                            cornerRadius = 4,
                            margin = { left = 0, top = 36 },
                        },

                        Ui.VerticalList
                        {
                            w = 320,
                            margin = { left = 0, top = 40 },
                            showScrollbar = false,

                            onPreDraw = function(self)
                                self:clear()

                                local mapName = ""
                                if IsPlayerHost() then
                                    if ModMgr.selectedMap then
                                        mapName = ModMgr.selectedMap.listname ~= nil and ModMgr.selectedMap.listname ~= "" and ModMgr.selectedMap.listname or GetString("mods.available.".. ModMgr.selectedMap.id ..".listname")
                                    end
                                else
                                    mapName = getMapNameFromSession(MultiplayerMenu.currentSession)
                                end

                                if mapName ~= "" then
                                    self:append(
                                        Ui.Frame
                                        {
                                            w = 320,
                                            h = 32,
                                            Ui.Text
                                            {
                                                color = {1, 1, 1},
                                                font = { "medium.ttf", 20 },
                                                margin = { top = 4, left = 10 },
                                                text = mapName,
                                            }
                                        }
                                    )
                                end

                                --if IsPlayerHost() then
                                --    local modes = ModMgr.GetGameModesForMap(ModMgr.selectedMap.id)
                                --    for i = 1, #modes do
                                --        self:append(
                                --            Ui.Frame
                                --            {
                                --                w = 320,
                                --                h = 32,
                                --                Ui.Text
                                --                {
                                --                    color = {1, 1, 0.5},
                                --                    font = { "medium.ttf", 20 },
                                --                    margin = { top = 4, left = 10 },
                                --                    text = GetString("gamemodes."..modes[i]..".name"),
                                --                }
                                --            }
                                --        )
                                --    end
                                --else
                                --    local modes = MultiplayerMenu.currentSession.modes
                                --    for i = 1, #modes do
                                --        self:append(
                                --            Ui.Frame
                                --            {
                                --                w = 320,
                                --                h = 32,
                                --                Ui.Text
                                --                {
                                --                    color = {1, 1, 0.5},
                                --                    font = { "medium.ttf", 20 },
                                --                    margin = { top = 4, left = 10 },
                                --                    text = modes[i].name,
                                --                }
                                --            }
                                --        )
                                --    end
                                --end


                                self.h = 32 * #self.children
                                self.parent.background.h = self.h
                                self.parent.h = 32 + 4 + self.h
                            end,
                        },
                    },

                    Ui.Frame
                    {
                        w = 320,
                        h = 32,
                        margin = { top = 4 },
                        Ui.Rect
                        {
                            resizeToParent = true,
                            cornerRadius = 4,
                            fillImagePath = "common/mod-selection-row_session.png"
                        },

                        Ui.Text
                        {
                            font = { "medium.ttf", 22 },
                            text = "loc@UI_MULTIPLAYER_BROWSER_GLOBAL_MODS",
                            margin = { top = 7, left = 10 },
                        },
                    },

                    Ui.Frame
                    {
                        w = 320,

                        onPreDraw = function(self)
                            local hh = (isRunningOnConsole and 721 or 732) - self.y
                            self.h = hh
                            self.background.h = hh
                            self.modsList.h = hh
                            self.modsList.state.background.h = hh
                            self.modsList.visible = #MultiplayerMenu.currentSession.mods > 0
                            self.noModSelected.visible = not self.modsList.visible
                            self.background.w = self.noModSelected.visible and 320 or 298
                        end,

                        Ui.Rect
                        {
                            id = "background",
                            w = 298,
                            color = {1, 1, 1, 0.1},
                            cornerRadius = 4,
                            margin = { left = 0, top = 4 },
                        },

                        Ui.Text
                        {
                            id = "noModSelected",
                            hAlign = Ui.ContentLayout.Horizontal.Center,
                            vAlign = Ui.ContentLayout.Vertical.Middle,
                            resizeToParent = true,
                            allowResize = false,
                            color = 0xACACAC,
                            text = "loc@UI_MULTIPLAYER_BROWSER_NO_MODS_SELECTED",
                            font = { "medium.ttf", 20 },
                            visible = false,
                        },

                        Ui.VerticalList
                        {
                            id = "modsList",
                            w = 298,
                            margin = { left = 0, top = 4 },

                            state = 
                            {
                                lerpSpeed = 30,
                                itemsPadding = 2,
                                scrollbarOffset = 4,
                                forceShowScrollbar = true,

                                background = 
                                { 
                                    w = 18,
                                    color = {1, 1, 1, 0.3},
                                    cornerRadius = 4,

                                    draw = function(self)
                                        UiPush()
                                            UiColor(unpack(self.color))
                                            UiRoundedRect(self.w, self.h, self.cornerRadius)
                                        UiPop()

                                        UiPush()
                                            UiTranslate(4, 5)
                                            UiColor(0, 0, 0, 0.8)
                                            UiRoundedRect(self.w - 8, self.h - 10, self.cornerRadius - 1)
                                        UiPop()
                                    end,
                                },

                                thumb = 
                                { 
                                    w = 6, 
                                    color = {1, 1, 1, 0.6},
                                    cornerRadius = 3,
                                    offset = { 6, 6 },

                                    draw = function(self)
                                        UiPush()
                                            UiColor(1, 1, 1)
                                            UiRoundedRect(self.w, self.h - 2 * self.offset[2], 2)
                                        UiPop()
                                    end,
                                },
                            },

                            onPreDraw = function(self)
                                -- The reason we can't recreate Ui.Frame every frame is because hovered state doesn't work then
                                -- The solution is to cache them and update when cache~=mods

                                -- Save current children
                                local children = toCollection(self.children)

                                -- Get current mods
                                local mods = toCollection(MultiplayerMenu.currentSession.mods)

                                -- Empty children
                                self:clear()

                                -- Keep all children(Ui.Frame) that exists in mods, no need to recreate them
                                children:filter(function(c) return mods:contains(function(m) return m.id == c.modId end) end)
                                        :forEach(function(c) self:append(c) end)

                                -- Add new Ui.Frame for new mods not existing in children
                                local newMods = {}
                                mods:filter(function(m) return not children:contains(function(c) return c.modId == m.id end) end)
                                    :forEach(function(m) table.insert(newMods, m) end)

                                for i = 1, #newMods do
                                    local frame = Ui.Frame
                                    {
                                        w = 304,
                                        h = 32,
                                        modId = newMods[i].id,

                                        Ui.Rect
                                        {
                                            id = "hoverBg",
                                            resizeToParent = true,
                                            color = {0, 0, 0, 0.2},
                                        },

                                        Ui.Frame
                                        {
                                            id = "interact",
                                            w = 26,
                                            h = 26,
                                            margin = { left = 4, top = 2 },

                                            Ui.Image
                                            {
                                                vAlign = Ui.ContentLayout.Vertical.Middle,
                                                hAlign = Ui.ContentLayout.Horizontal.Center,

                                                id = "circle",
                                                path = "common/circle_filled_12x12.png",
                                                color = {1, 1, 0.5},
                                            },

                                            onPressed = function(self)
                                                if IsPlayerHost() then
		                                            UiSound("common/click.ogg")
                                                    local modKey = "mods.available." .. self.parent.modId
                                                    Command("mods.deactivate", self.parent.modId)
                                                    MultiplayerMenu.modsPage:refreshAll()
                                                end
                                            end,
                                        },

                                        Ui.Text
                                        {
                                            id = "label",
                                            margin = { left = 34, top = 7 },
                                            font = { "medium.ttf", 20 },
                                            text = newMods[i].name,
                                            color = {1, 1, 1, 1},
                                            truncateWidth = 260,
                                        },

                                        Ui.Image
                                        {
                                            id = "warning",
                                            w = 24,
                                            h = 24,
                                            hAlign = Ui.H.Right,
                                            margin = { right = 12, top = 4 },
                                            path = "common/indication_162x162.png",
                                            color = 0xFF6060,
                                            visible = false,
                                        },

                                        onPreDraw = function(self)
                                            self.missingRequiredDlc = isSessionModMissingRequiredDlc(MultiplayerMenu.currentSession, self.modId)
                                            self.hoverBg.visible = self.drawState.hovered
                                            self.warning.visible = self.missingRequiredDlc
                                            self.label.color = self.missingRequiredDlc and 0xFF6060 or 0xFFFFFF
                                            self.label.truncateWidth = self.missingRequiredDlc and 232 or 260
                                            self.label.text = HasKey("mods.available.".. newMods[i].id) and GetString("mods.available.".. newMods[i].id ..".name") or newMods[i].name

                                            if MultiplayerMenu.currentSession ~= nil and MultiplayerMenu.currentSession.isOwner then
                                                self.circle.visible = true
                                                self.label.margin.left = 34
                                            else
                                                self.circle.visible = false
                                                self.label.margin.left = 10
                                            end
                                        end,
                                    }
                                    self:append(frame)
                                end

                                local navInteract = function(self)
                                    if self.object.circle.visible then
                                        self.object.interact:onPressed()
                                    end
                                end
                                MultiplayerMenu.navMgr:initList(self, nil, navInteract, false)
                            end,
                        },
                    },
                },
            },

            Teardown.GenericButton
            {
                id = "viewToggleButton",
                margin = { left = -1, top = 3 },
                imageBox = { "ui/common/box-solid-6.png", 6, 6 },
                w = 321,
                h = 40,
                fontSize = 24,
                fontName = "medium.ttf",
                textColor = {1, 1, 1, 1},
                color = {1, 1, 1, 0.15},
                hoverColor = {1, 1, 1, 0.1},
		        textHoverColor = {1, 1, 0.5, 1},
		        overflowHandling = Teardown.Button.TextOverflow.Truncate,
                text = Ui.bind():call(function (self)
                    if MultiplayerMenu.currentSession ~= nil then
                        local icon = LastInputDevice() == UI_DEVICE_GAMEPAD and "[[menu:mmb;iconsize=34,34]] " or ""
                        if MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS then
                            return icon .. GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_VIEW_SELECTED_MODS,"..#MultiplayerMenu.currentSession.mods)
                        else
                            return icon .. GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_VIEW_PLAYERS,"..#MultiplayerMenu.currentSession.members..","..MultiplayerMenu.currentSession.maxMembers)
                        end
                    end
                    return ""
                end),

                onPressed = function(self)
                    local navMgr = MultiplayerMenu.navMgr
                    local membersList = MultiplayerMenu:findById("membersList")
                    local modsList = MultiplayerMenu:findById("modsList")
                    
                    -- Check if we're currently inside one of the lists
                    local wasInContainer = false
                    local n = navMgr.curNode
                    while n ~= nil do
                        local obj = navMgr:getObjectForNode(n)
                        if obj == membersList or obj == modsList then
                            wasInContainer = true
                            break
                        end
                        n = n.parent
                    end
                    
                    -- Switch the tab
		          UiSound("common/click.ogg")
                    if MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.PLAYERS then
                        MultiplayerMenu.partyElements:switchTab(MultiplayerMenuTab.MODS)
                        
                        -- If we were in a list, move focus into the mods list
                        if wasInContainer then
                            local modsListNode = navMgr:getNode(modsList)
                            if modsListNode and modsListNode.child then
                                navMgr:setCur(modsListNode.child)
                            end
                        end
                    else
                        MultiplayerMenu.partyElements:switchTab(MultiplayerMenuTab.PLAYERS)
                        
                        -- If we were in a list, move focus into the members list
                        if wasInContainer then
                            local membersListNode = navMgr:getNode(membersList)
                            if membersListNode and membersListNode.child then
                                navMgr:setCur(membersListNode.child)
                            end
                        end
                    end
                end,
            },

            Ui.Frame
            {
                w = 328,
                h = 136,
                margin = { top = 43 },

                Ui.VerticalLayout
                {
                    Teardown.GenericButton
                    {
                        id = "characters",
                        w = 320,
                        h = 40,
                        text = "loc@UI_MULTIPLAYER_BROWSER_CHARACTERS",
                        fontSize = 27,
                        textColor = {1,1,1,1},
                        margin = {left = 0, top = 0},
		                overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
		                    UiSound("common/click.ogg")
                            MainMenu.transitToState(MainMenu.State.Avatar)
                        end
                    },

                    Teardown.GenericButton
                    {
                        id = "options",
                        w = 320,
                        h = 40,
                        text = "loc@UI_MULTIPLAYER_BROWSER_OPTIONS",
                        fontSize = 27,
                        textColor = {1,1,1,1},
                        margin = {left = 0, top = 8},
		                overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
		                    UiSound("common/click.ogg")
                            handleCommand("opendisplayoptions")
                        end
                    },

                    Teardown.GenericButton
                    {
                        id = "endPartyBtn",
                        w = 320,
                        h = 40,
                        text = Ui.bind().root.currentSession.isOwner:band("loc@UI_MULTIPLAYER_BROWSER_END_SESSION"):bor("loc@UI_MULTIPLAYER_BROWSER_LEAVE_SESSION"),
                        fontSize = 27,
                        margin = {left = 0, top = 8},
                        textColor = {1,1,1,1},
                        fillColor = rgbPack(238,81,81,102),
		                overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
		                    UiSound("common/click.ogg")
                            local dialog = MultiplayerMenu.WarningDialog

                            if MultiplayerMenu.currentSession.isOwner then
                                dialog.warningNote.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_END_SESSION_CONFIRM")
                                dialog.warningDetails.text = ""
                                dialog.warningIcon.visible = false
                                dialog.cancelButton.text = GetTranslatedStringByKey("loc@UI_BUTTON_CANCEL")
                                dialog.acceptButton.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_END_SESSION_YES")
                            else
                                dialog.warningNote.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_LEAVE_SESSION_CONFIRM")
                                dialog.warningDetails.text = ""
                                dialog.warningIcon.visible = false
                                dialog.cancelButton.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_LEAVE_SESSION_NO")
                                dialog.acceptButton.text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_LEAVE_SESSION_YES")
                            end

                            dialog.onAccept = function(self)
                                self:hide()
                                NetSessionLeave()

                                -- Restore
                                MultiplayerMenu.selectedGameType = MultiplayerGameType.NONE
                                MultiplayerMenu.selectedPage = MultiplayerPageTab.GAMETYPE
                                MultiplayerMenu.prevSelectedPage = MultiplayerMenu.selectedPage
                                MultiplayerMenu.mapsPage.modsSource = ModMgr.ModSource.BuiltIn
                                MultiplayerMenu.modsPage.modsSource = ModMgr.ModSource.BuiltIn
                                MultiplayerMenu.searchframe:clear()
                            end

                            dialog:show()
                        end
                    },
                },
            },

            Ui.Image
            {
                vAlign = Ui.ContentLayout.Vertical.Middle,
                hAlign = Ui.ContentLayout.Horizontal.Center,
                w = 50,
                h = 50,
                margin = {left = 25, top = 25},
                id = "spinner",
                path = "common/spinner.png",
                visible = false,
    
                onPreDraw = function(self)
                    UiAlign("middle center")
                    UiRotate(GetTime() * 100 % 360)
                end
            },

            onCreate = function(self)
                self.spinner = self:findById("spinner")
                self.endPartyBtn = self:findById("endPartyBtn")
                self.regenerateCodeBtn = self:findById("regenerateCodeBtn")
            end,

            onPreDraw = function(self)
                UiDisableReplication(true)
                local opStatus = NetSessionOpStatus()
                local isAnyOperationPending = opStatus == NetSessionOpStatusType.PENDING
                self.spinner.visible = isAnyOperationPending
                self.endPartyBtn.visible = not isAnyOperationPending
            end
        },
    },

    Ui.Frame
    {
        id = "hintFrame",
        w = 1634,
        h = 54,

        onPreDraw = function(self)
            self.margin.left = MultiplayerMenu.partyScreen._x
            self.margin.top = MultiplayerMenu.partyScreen._y + MultiplayerMenu.partyScreen.h + 20
        end,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 9,
            color = { 0, 0, 0, 0.75 },
        },

        Ui.HorizontalLayout
        {   
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Left,
            margin = { left = 20 },
            alignment = Ui.V.Middle,
            padding = 20,

            Teardown.GamePadHint
            {
                id = "backHint",
                icon = Ui.ActionIcons["menu:menu_cancel"],
                text = "loc@UI_BUTTON_BACK",

                onPreDraw = function(self)
                    local object = MultiplayerMenu.navMgr:getRootObject()
                    self.text = object ~= nil and "loc@UI_MULTIPLAYER_BROWSER_EXIT_CONTAINER" or "loc@UI_BUTTON_BACK"
                end,
            },

            Teardown.GamePadHint
            {
                id = "navigateUD",
                icon = Ui.ActionIcons["menu:gamepad_dpad_left"],
                text = "loc@UI_NAVIGATE",
            },
        },

        Ui.HorizontalLayout
        {   
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,
            alignment = Ui.V.Middle,
            padding = 20,

            Teardown.GamePadHint
            {
                id = "filterHint",
                icon = Ui.ActionIcons["menu:map"],
                text = "Filter",
                visible = Ui.bind():call(function(self)
                    return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS
                end),
            },

            Teardown.GamePadHint
            {
                id = "sortHint",
                icon = Ui.ActionIcons["menu:pause"],
                text = "Sort",
                visible = Ui.bind():call(function(self)
                    return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS
                end),
            },

            --Teardown.GamePadHint
            --{
            --    id = "searchHint",
            --    icon = Ui.ActionIcons["menu:extra0"],
            --    text = "Search",
            --    visible = Ui.bind():call(function(self)
            --        return MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS
            --    end),
            --},
        },

        Ui.HorizontalLayout
        {   
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,
            margin = { right = 20 },
            alignment = Ui.V.Middle,
            padding = 20,

            Teardown.GamePadHint
            {
                id = "selectItem",
                icon = Ui.ActionIcons["menu:menu_accept"],
                text = "loc@UI_BUTTON_SELECT",
                visible = Ui.bind():call(function(self)
                    local navMgr = MultiplayerMenu.navMgr
                    local curNode = navMgr.curNode
                    if curNode == nil then return false end

                    local list = (MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.MODS) and MultiplayerMenu:findById("modsList") or MultiplayerMenu:findById("membersList")
                    local n = curNode.parent
                    while n ~= nil do
                        local obj = navMgr:getObjectForNode(n)
                        if obj == list then
                            return true
                        end
                        n = n.parent
                    end
                    return false
                end),

                onPreDraw = function(self)
                    self.text = MultiplayerMenu.navMgr.curNode.isGroup and "loc@UI_MULTIPLAYER_BROWSER_ENTER_CONTAINER" or "loc@UI_BUTTON_SELECT"
                end,
            },

            Teardown.GamePadHint
            {
                id = "toggleOption",
                icon = Ui.ActionIcons["interact"],
                text = "loc@UI_TEXT_DELETE_MOD",
                visible = Ui.bind():call(function(self)
                    if not IsPlayerHost() or MultiplayerMenu.partyElements.selectedTab ~= MultiplayerMenuTab.MODS then
                        return false
                    end

                    local navMgr = MultiplayerMenu.navMgr
                    local curNode = navMgr.curNode
                    if curNode == nil then return false end

                    local list = MultiplayerMenu:findById("modsList")

                    -- Walk the parent chain to check we are truly INSIDE a container
                    local n = curNode.parent
                    while n ~= nil do
                        local obj = navMgr:getObjectForNode(n)

                        -- Case 2: Inside the list in the side panel viewing mods
                        if obj == list and MultiplayerMenu.partyElements.selectedTab == MultiplayerMenuTab.MODS then
                            return true
                        end

                        n = n.parent
                    end

                    return false
                end),
            },
        },
    },

    navMgr = UiCreateNavigator{},

    setupNavigation = function(self)
        local builtin           = MultiplayerMenu:findById("builtin")
        local featured          = MultiplayerMenu:findById("featured")
        local expansion         = MultiplayerMenu:findById("expansion")
        local subscribed        = MultiplayerMenu:findById("subscribed")
        local modpacks          = MultiplayerMenu:findById("modpacks")
        local filterframe       = MultiplayerMenu:findById("filterframe")
        local sortframe         = MultiplayerMenu:findById("sortframe")
        local searchframe       = MultiplayerMenu:findById("searchframe")
        local backButton        = MultiplayerMenu:findById("backButton")
        local steamButton       = MultiplayerMenu:findById("steamButton")
        local playButton        = MultiplayerMenu:findById("playButton")
        local endButton         = MultiplayerMenu:findById("endPartyBtn")
        local optionsButton     = MultiplayerMenu:findById("options")
        local charactersButton  = MultiplayerMenu:findById("characters")
        local viewToggleButton  = MultiplayerMenu:findById("viewToggleButton")
        local modsList          = MultiplayerMenu:findById("modsList")
        local membersList       = MultiplayerMenu:findById("membersList")
        local copyCodeBtn       = MultiplayerMenu:findById("copyCodeBtn")
        local featuredBtn       = MultiplayerMenu:findById("featuredBtn")
        local grpPlayers        = {membersList, modsList}
        local rallyButton       = MultiplayerMenu:findById("rallyGame")
        local campaignButton    = MultiplayerMenu:findById("campaign")
        local customButton      = MultiplayerMenu:findById("customGame")
        local spaceButton       = MultiplayerMenu:findById("spaceGame")
        local grpMapsMods       = {self.mapsPage, self.modsPage, self.modesPage}

        if isRunningOnConsole then
            -- Console navigation: only builtin and modpacks tabs exist
            -- addObject(obj, left, right, up, down, child, parent)
            self.navMgr:addObject(builtin, nil, modpacks, copyCodeBtn, filterframe, nil, nil)
            self.navMgr:addObject(modpacks, builtin, nil, builtin, searchframe, nil, nil)
            
            self.navMgr:addObject(filterframe, nil, sortframe, builtin, grpMapsMods, nil, nil)
            self.navMgr:addObject(sortframe, filterframe, searchframe, builtin, grpMapsMods, nil, nil)
            self.navMgr:addObject(searchframe, sortframe, nil, modpacks, grpMapsMods, nil, nil)
        else
            -- PC navigation: builtin, expansion, featured, and subscribed tabs
            -- addObject(obj, left, right, up, down, child, parent)
            self.navMgr:addObject(builtin, nil, expansion, copyCodeBtn, filterframe, nil, nil)
            self.navMgr:addObject(expansion, builtin, featured, builtin, sortframe, nil, nil)
            self.navMgr:addObject(featured, expansion, subscribed, builtin, sortframe, nil, nil)
            self.navMgr:addObject(subscribed, featured, nil, featured, searchframe, nil, nil)
            
            self.navMgr:addObject(filterframe, nil, sortframe, builtin, grpMapsMods, nil, nil)
            self.navMgr:addObject(sortframe, filterframe, searchframe, featured, grpMapsMods, nil, nil)
            self.navMgr:addObject(searchframe, sortframe, nil, subscribed, grpMapsMods, nil, nil)
        end

        local campaignUp = nil
        local customUp = nil
        if isRallyAvailable() then
            local rallyNode = self.navMgr:addObject(rallyButton, grpPlayers, nil, nil, campaignButton, grpMapsMods, nil)
            rallyNode.onNavPressed = function(self) self.object:onReleased() end
            campaignUp = rallyButton
            customUp = rallyButton
        end

        local campaignNode = self.navMgr:addObject(campaignButton, grpPlayers, customButton, campaignUp, spaceButton, grpMapsMods, nil)
        campaignNode.onNavPressed = function(self) self.object:onReleased() end
        local customNode = self.navMgr:addObject(customButton, campaignButton, nil, customUp, spaceButton, grpMapsMods, nil)
        customNode.onNavPressed = function(self) self.object:onReleased() end
        local spaceNode = self.navMgr:addObject(spaceButton, nil, nil, campaignButton, nil, grpMapsMods, nil)
        spaceNode.onNavPressed = function(self) self.object:onReleased() end

        self.navMgr:addContainer(self.mapsPage.builtinList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.mapsPage.featuredList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.mapsPage.subscribedList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.mapsPage.modpacksList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.modsPage.builtinList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.modsPage.featuredList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.modsPage.subscribedList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.modsPage.modpacksList, nil, nil, nil, nil, nil, grpMapsMods)
        self.navMgr:addContainer(self.modesPage.modesList, nil, nil, nil, nil, nil, grpMapsMods)

        local grpNode = self.navMgr:addVisGroup(grpMapsMods, grpPlayers, playButton, filterframe, backButton, self.mapsPage.builtinList, nil)
        grpNode.drawFrame = true
        grpNode.isClipRect = true
        grpNode.onNavPressed = function(self)
                local obj = self:getObject()
                self.child = MultiplayerMenu.navMgr:getNode(obj:getList())
            end
        grpNode.onNavRequest = function(self, dir)
                if dir == Ui.Navigation.Gamepad.Right then
                    local btn = playButton
                    if MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage.modsSource == ModMgr.ModSource.Featured then
                        btn = featuredBtn
                    elseif MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage.modsSource == ModMgr.ModSource.Featured then
                        btn = featuredBtn
                    end
                    self.right = MultiplayerMenu.navMgr:getNode(btn)
                end
            end

        local backNode = self.navMgr:addObject(backButton, endButton, steamButton, grpMapsMods, nil, nil, nil)
        backNode.onNavPressed = function(self)
                self.child = nil
                if MultiplayerMenu.selectedGameType == MultiplayerGameType.CUSTOM and MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS then
                    self.child = MultiplayerMenu.navMgr:getNode(customButton)
                end
                if isRallyAvailable() and MultiplayerMenu.selectedGameType == MultiplayerGameType.RALLY and MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                    self.child = MultiplayerMenu.navMgr:getNode(rallyButton)
                end
                if MultiplayerMenu.selectedGameType == MultiplayerGameType.CAMPAIGN and MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                    self.child = MultiplayerMenu.navMgr:getNode(campaignButton)
                end
                if MultiplayerMenu.selectedGameType == MultiplayerGameType.SPACE and MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS then
                    self.child = MultiplayerMenu.navMgr:getNode(spaceButton)
                end
            end

        local playNode = self.navMgr:addObject(playButton, steamButton, nil, grpMapsMods, nil, nil, nil)

        -- Set up global L2/R2 callbacks for back/forward navigation
        self.navMgr.onPrev = function(navMgr)  -- L2
            if not backButton.disabled then
                local wasInContainer = navMgr:getRootObject() ~= nil
                navMgr:click(backButton)
                
                -- If we were in a container, enter the container on the new page (only if it has items)
                if wasInContainer then
                    local currentPage = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage
                                     or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage
                                     or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES and MultiplayerMenu.modesPage
                    if currentPage then
                        local list = currentPage:getList()
                        if list and list.children and #list.children > 0 then
                            local listNode = navMgr:getNode(list)
                            if listNode then
                                navMgr:setCur(listNode)
                            end
                        end
                    end
                end
            end
        end

        self.navMgr.onNext = function(navMgr)  -- R2
            if not playButton.disabled then
                local wasInContainer = navMgr:getRootObject() ~= nil
                navMgr:click(playButton)
                
                -- If we were in a container, enter the container on the new page (only if it has items)
                if wasInContainer then
                    local currentPage = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage
                                     or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS and MultiplayerMenu.modsPage
                                     or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODES and MultiplayerMenu.modesPage
                    if currentPage then
                        local list = currentPage:getList()

                        -- Modes list will be refreshed every time we enter MultiplayerPageTab.MODES so to prevent that we do it here
                        if currentPage == MultiplayerMenu.modesPage then
                            MultiplayerMenu.prevSelectedPage = MultiplayerMenu.selectedPage
                            currentPage:refresh()
                        end

                        if list and list.children and #list.children > 0 then
                            local listNode = navMgr:getNode(list)
                            if listNode then
                                navMgr:setCur(listNode)
                            end
                        end
                    end
                end
            end
        end

        -- Set up globally button callback for view toggle
        self.navMgr.onToggleView = function(navMgr)
            local viewToggleButton = MultiplayerMenu:findById("viewToggleButton")
            if viewToggleButton and viewToggleButton.visible then
                navMgr:click(viewToggleButton)
            end
        end

        -- Set up global button callback for filter
        self.navMgr.onMap = function(navMgr)
            if (MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS) then
                local filterframe = MultiplayerMenu:findById("filterframe")
                if filterframe then
                    navMgr:click(filterframe)
                end
            end
        end

        -- Set up global button callback for sorting
        self.navMgr.onSort = function(navMgr)
            if (MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS) then
                local sortframe = MultiplayerMenu:findById("sortframe")
                if sortframe then
                    navMgr:click(sortframe)
                end
            end
        end

        -- Set up global L1/R1 callbacks for tab switching
        self.navMgr.onTabPrev = function(navMgr)  -- L1
            if (MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS) then
                local wasInContainer = navMgr:getRootObject() ~= nil
                local currentPage = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or MultiplayerMenu.modsPage
                local tabButtons = {}

                -- Determine available tabs based on platform
                if isRunningOnConsole then
                    tabButtons = {
                        {name = "builtin", source = ModMgr.ModSource.BuiltIn},
                        {name = "expansion", source = ModMgr.ModSource.Expansion},
                        {name = "modpacks", source = ModMgr.ModSource.Modpacks}
                    }
                else
                    tabButtons = {
                        {name = "builtin", source = ModMgr.ModSource.BuiltIn},
                        {name = "expansion", source = ModMgr.ModSource.Expansion},
                        {name = "featured", source = ModMgr.ModSource.Featured},
                        {name = "subscribed", source = ModMgr.ModSource.Subscribed}
                    }
                end

                -- Find current tab index
                local currentTabIndex = 1
                for i, tab in ipairs(tabButtons) do
                    if currentPage.modsSource == tab.source then
                        currentTabIndex = i
                        break
                    end
                end

                -- Previous tab
                local newIndex = currentTabIndex - 1
                if newIndex < 1 then
                    return
                end

                local targetButton = MultiplayerMenu:findById(tabButtons[newIndex].name)
                if targetButton and (targetButton.disabled == nil or targetButton.disabled == false) then
                    navMgr:click(targetButton)
                    
                    -- If we were in a container, enter the container on the new tab (only if it has items)
                    if wasInContainer then
                        local list = currentPage:getList()
                        if list and list.children and #list.children > 0 then
                            local listNode = navMgr:getNode(list)
                            if listNode then
                                navMgr:setCur(listNode)
                            end
                        end
                    end
                end
            end
        end
        
        self.navMgr.onTabNext = function(navMgr)  -- R1
            if (MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS or MultiplayerMenu.selectedPage == MultiplayerPageTab.MODS) then
                local wasInContainer = navMgr:getRootObject() ~= nil
                local currentPage = MultiplayerMenu.selectedPage == MultiplayerPageTab.MAPS and MultiplayerMenu.mapsPage or MultiplayerMenu.modsPage
                local tabButtons = {}
                
                -- Determine available tabs based on platform
                if isRunningOnConsole then
                    tabButtons = {
                        {name = "builtin", source = ModMgr.ModSource.BuiltIn},
                        {name = "expansion", source = ModMgr.ModSource.Expansion},
                        {name = "modpacks", source = ModMgr.ModSource.Modpacks}
                    }
                else
                    tabButtons = {
                        {name = "builtin", source = ModMgr.ModSource.BuiltIn},
                        {name = "expansion", source = ModMgr.ModSource.Expansion},
                        {name = "featured", source = ModMgr.ModSource.Featured},
                        {name = "subscribed", source = ModMgr.ModSource.Subscribed}
                    }
                end
                
                -- Find current tab index
                local currentTabIndex = 1
                for i, tab in ipairs(tabButtons) do
                    if currentPage.modsSource == tab.source then
                        currentTabIndex = i
                        break
                    end
                end
                
                -- Next tab
                local newIndex = currentTabIndex + 1
                if newIndex > #tabButtons then
                    return
                end
                
                local targetButton = MultiplayerMenu:findById(tabButtons[newIndex].name)
                if targetButton and (targetButton.disabled == nil or targetButton.disabled == false) then
                    navMgr:click(targetButton)
                    
                    -- If we were in a container, enter the container on the new tab (only if it has items)
                    if wasInContainer then
                        local list = currentPage:getList()
                        if list and list.children and #list.children > 0 then
                            local listNode = navMgr:getNode(list)
                            if listNode then
                                navMgr:setCur(listNode)
                            end
                        end
                    end
                end
            end
        end

        self.navMgr:addObject(steamButton, backButton, playButton, grpMapsMods, nil, nil, nil)

        self.navMgr:addObject(copyCodeBtn, nil, grpMapsMods, nil, grpPlayers, nil, nil)

        local n0 = self.navMgr:addContainer(membersList, nil, nil, nil, nil, nil, grpPlayers)
        local n1 = self.navMgr:addContainer(modsList, nil, nil, nil, nil, nil, grpPlayers)
        local n2 = self.navMgr:addVisGroup(grpPlayers, nil, grpMapsMods, copyCodeBtn, viewToggleButton, membersList, nil)
        n2.drawFrame = true
        n2.onNavPressed = function(self) self.child = MultiplayerMenu.navMgr:getNode(self:getObject()) end
        n0.isClipRect = true
        n1.isClipRect = true

        self.navMgr:addObject(viewToggleButton, nil, grpMapsMods, grpPlayers, charactersButton, nil, nil)

        self.navMgr:addObject(charactersButton, nil, grpMapsMods, viewToggleButton, optionsButton, nil, nil)
        self.navMgr:addObject(optionsButton, nil, grpMapsMods, charactersButton, endButton, nil, nil)
        self.navMgr:addObject(endButton, nil, backButton, optionsButton, nil, nil, nil)

        local nodes =
        {
            {self.navMgr:getNode(endButton)       , self.navMgr:getNode(backButton)},
            {self.navMgr:getNode(optionsButton)   , self.navMgr:getNode(grpMapsMods)},
            {self.navMgr:getNode(charactersButton), self.navMgr:getNode(grpMapsMods)},
            {self.navMgr:getNode(viewToggleButton), self.navMgr:getNode(grpMapsMods)},
            {self.navMgr:getNode(grpPlayers)      , self.navMgr:getNode(grpMapsMods)},
            {self.navMgr:getNode(copyCodeBtn)     , self.navMgr:getNode(grpMapsMods)},
        }
        for i=1, #nodes do
            nodes[i][1].onNavRequest = function(self, dir)
                    if dir == Ui.Navigation.Gamepad.Right then
                        self.right = (MultiplayerMenu.selectedPage == MultiplayerPageTab.GAMETYPE) and MultiplayerMenu.navMgr:getNode(campaignButton) or nodes[i][2]
                    end
                end
        end

		--self.navMgr.onCancel = function(self)
        --        if MultiplayerMenu.selectedPage ~= MultiplayerPageTab.GAMETYPE and backButton.disabled == false and InputPressed("menu_cancel") then
        --            self:click(backButton)
        --        end
		--    end

        self.navMgr:setCur(customNode)
        self.navMgr.restoreNode = self.navMgr:getNode(grpPlayers)
    end,

    onCreate = function(self)
        self.selection = MultiplayerMenu:findById("selection")
        self.gameTypeDialog = MultiplayerMenu:findById("gameTypeDialog")
        self.mapsPage = MultiplayerMenu:findById("mapsPage")
        self.modsPage = MultiplayerMenu:findById("modsPage")
        self.modesPage = MultiplayerMenu:findById("modesPage")

        self:setupNavigation()

        self.mapsPage:refreshAll()
        self.modsPage:refreshAll()

        UiAddDrawObject(self, true, true)
        self.w = UiCanvasSize().w
        self.h = UiCanvasSize().h
        UiReplicate(false)
    end,

    onPreDraw = function(self)
        local lastDevice = LastInputDevice()
        
        self.currentSession = NetSessionGetCurrent()
        self.selection.visible = IsPlayerHost()
        if #self.currentSession.members > 0 then
            if self.state ~= MultiplayerMenuState.PARTY_SCREEN and MainMenu.getState() ~= MainMenu.State.Avatar and not isCharacterValid() then
                clearSelectedCharacter()
                local dialog = MultiplayerMenu.InformationDialog
                dialog.warningNote.text = GetTranslatedStringByKey("loc@UI_DIALOG_SWITCH_CHARACTER_TITLE")
                dialog.warningDetails.text = GetTranslatedStringByKey("loc@UI_DIALOG_SWITCH_CHARACTER_TEXT")
                dialog.warningDetails.linesAlignment = Ui.TextAlignment.Left
                dialog.warningIcon.visible = false
                dialog.cancelButton.visible = false
                dialog.acceptButton.text = GetTranslatedStringByKey("loc@UI_BUTTON_OK")
                dialog.acceptButton.color = {1,1,1,1}
                dialog.acceptButton.textColor = {1,1,1,1}
                dialog.onAccept = function(self)
                    self:hide()
                    MainMenu.transitToState(MainMenu.State.Avatar)
                end
                dialog:show()
            end

            self.state = MultiplayerMenuState.PARTY_SCREEN
            if self.isFirst then
                self.isFirst = false
                self.navMgr:setEnable(lastDevice == UI_DEVICE_GAMEPAD)
                self.navMgr:setCur(self.navMgr:getNode(self:findById("customGame")))
            end
        elseif self.state ~= MultiplayerMenuState.MAIN_SCREEN then
            self.state = MultiplayerMenuState.MAIN_SCREEN

            self.selectedGameType = MultiplayerGameType.NONE
            self.selectedPage = MultiplayerPageTab.GAMETYPE
            self.prevSelectedPage = MultiplayerPageTab.GAMETYPE
            self.isFirst = true
        end

        if MainMenu.getState() ~= MainMenu.State.Main or gOptionsScale > 0 then
            self.state = MultiplayerMenuState.MAIN_SCREEN
        end

        if NetSessionOpStatus() == NetSessionOpStatusType.ERROR then
            if not self.errorProcessed then
                local error = NetSessionGetLastError()
                showMatchMakingError(error)
                self.errorProcessed = true
            end
        else
            self.errorProcessed = false
        end

        MultiplayerMenu.hintFrame.visible = MultiplayerMenu.state == MultiplayerMenuState.PARTY_SCREEN and lastDevice == UI_DEVICE_GAMEPAD

        if self.state == MultiplayerMenuState.PARTY_SCREEN and not GetBool("savegame.reactionsshown") and not self.currentSession.isOwner then
            local window = MultiplayerMenu.CursorReactionWindow
            if not window.launchTimer then
                window.launchTimer = 2
            else
                window.launchTimer = window.launchTimer - GetTimeStep()
            end

            if window.launchTimer < 0 then
                window:show()
                SetBool("savegame.reactionsshown", true)
                window.launchTimer = nil
            end
        end

        UiIgnoreNavigation()
        self.navMgr:setEnable(MultiplayerMenu.state == MultiplayerMenuState.PARTY_SCREEN and lastDevice == UI_DEVICE_GAMEPAD)

        self.isModal = false
        if self.state == MultiplayerMenuState.PARTY_SCREEN then
            self.isModal = true
            UiModalBegin()
        end
    end,

    onPostDraw = function(self)
        if self.isModal then
            UiModalEnd()
        end

        -- manualy call draw for this dialog because draw
        -- should be executed at the same time when draw of MultiplayerMenu is executing
        MultiplayerMenu.WarningDialog:draw()
        if #self.currentSession.members == 0 and MultiplayerMenu.WarningDialog.visible then
            MultiplayerMenu.WarningDialog:hide()
        end
    end,

    onShow = function(self)
        CreateSession.TagManager:init()
		self:refreshSubscribed()
	end,

	refreshSubscribed = function(self)
		self.selection:refreshSubscribed()
	end,

    onLanguageChanged = function(self, lang)
        CreateSession.TagManager:init()
        self.mapsPage:refreshAll()
        self.modsPage:refreshAll()
    end,
}

MultiplayerMenu.WarningDialog = Teardown.WarningDialog{ autoDraw = false }
MultiplayerMenu.InformationDialog = Teardown.WarningDialog{ allowHide = false}


MultiplayerMenu.CheckBox = function(obj)
    local frame = Ui.Frame
    {
        w = 20,
        h = 20,
        highlighted = false,
        checked = false,

        Ui.Image
        {
            id = "empty",
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,
            path = "ui/common/checkbox_empty_ico.png",
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 1}),
            visible = Ui.bind():call(function(self) return not self.parent.checked end),
        },

        Ui.Image
        {
            id = "filled",
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,
            path = "ui/common/checkbox_filled_ico.png",
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 1}),
            visible = Ui.bind():call(function(self) return self.parent.checked end),
        },
    }
    return frame:new(obj)
end


MultiplayerMenu.FilterItem = function(obj)
    local item = Ui.Frame
    {
        tag = nil,
        misc = nil,
        margin = { top = 3, bottom = 3 },
        w = 370,
        h = 36,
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
            vAlign = Ui.V.Middle,
            margin = { left = 5 },
            font = { "medium.ttf", 20 },
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5, 1}):bor({1, 1, 1, 1}),
            truncateWidth = 320,
            text = Ui.bind():call(
                function(self)
                    if self.parent.tag then
                        return ModMgr.FilteringType.Tags.toString(self.parent.tag, true)
                    elseif self.parent.misc then
                        return ModMgr.FilteringType.Misc.toString(self.parent.misc)
                    end
                    return ""
                end),
        },

        MultiplayerMenu.CheckBox
        {
            id = "checkBox",
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,
            margin = { right = 6 },
        },

        onPreDraw = function(self)
            self.highlighted = self.drawState.hovered
            self.focused = self.drawState.hovered
            self.checkBox.highlighted = self.drawState.hovered
        end,

        onPressed = function(self)
            UiSound("common/click.ogg")
            self.checkBox.checked = not self.checkBox.checked
        end
    }
    return item:new(obj)
end

MultiplayerMenu.NonMultiplayerInfoWindow = Ui.Window
{
    ignoreNavigation = true,
    blur = false,
    modal = false,
    interactable = false,
    onTop = true,
    fitToContent = true,
    animator = 
    {
        playTime = 0.1,

        onAnimationUpdate = function(self, factor)
            UiAlign("left top")
            UiColorFilter(1, 1, 1, factor)
            UiScale(factor)
            UiWindow(self.parent.w, self.parent.h, self.parent.clip)
            UiTranslateToWindowTopLeft()
        end,
    },

    Ui.Frame
    {
        adaptSize = Ui.Adapt.Width + Ui.Adapt.Height,

        Ui.Rect
        {
            resizeToParent = true,
            color = {0, 0, 0, 0.75},
            cornerRadius = 8,
        },

        Ui.Text
        {
            id = "txt1",
            margin = { left = 20, right = 20, top = 20 },
            hAlign = Ui.H.Left,
            font = { "medium.ttf", 22 },
            color = 0xFF6060,
            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_NON_MP_MODS_TITLE") end),
        },

        Ui.Text
        {
            id = "txt2",
            hAlign = Ui.H.Left,
            font = { "medium.ttf", 20 },
            margin = { left = 20, right = 20, top = 50, bottom = 20 },
            color = 0xD9D9D9,
            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_NON_MP_MODS_DESC") end),
        },

        onPreDraw = function(self)
            local w,_ = self.txt1:getSize()
            self.txt2.wrapWidth = w
        end,
    },
}

MultiplayerMenu.FilterWindow = Ui.Window
{
    w = 410,
    h = 582,

    ignoreNavigation = true,
    animator = { playTime = 0.25 },
    onTop = true,
    navMgr = UiCreateNavigator(),

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 16,
            color = { 0, 0, 0, 0.75 }
        },

        Ui.VerticalLayout
        {
            margin = { top = 27 },

            Ui.Text
            {
                hAlign = Ui.H.Center,
                font = { "bold.ttf", 30 },
                color = { 1, 1, 1 },
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_TEXT_FILTER") end),
            },

            Teardown.Stepper
            {
                id = "stepper",
                w = 380,
                h = 40,
                margin = { left = 15, top = 19, bottom = 9 },
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_MOD_STATUS") end),
                fieldWidth = 160,
                params =
                {
                    values = {ModMgr.FilteringType.Mods.toString(ModMgr.FilteringType.Mods.All), ModMgr.FilteringType.Mods.toString(ModMgr.FilteringType.Mods.Enabled), ModMgr.FilteringType.Mods.toString(ModMgr.FilteringType.Mods.Disabled)},
                    cyclic = false,
                },
            },

            Ui.Rect
            {
                w = 370,
                h = 2,
                color = 0x878787,
                hAlign = Ui.H.Center,
                margin = { top = 3, bottom = 10 },
            },

            Ui.Text
            {
                hAlign = Ui.H.Center,
                margin = { top = 5 },
                font = { "medium.ttf", 22 },
                color = { 1, 1, 1 },
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_TEXT_TAGS_HEADER") end),
            },

            Ui.VerticalList
            {
                id = "tagsList",
                w = 370,
                h = 288,
                margin = { left = 20, top = 6 },
                showScrollbar = false,

                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Map, visible = not isRunningOnConsole },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.GameMode },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Gameplay, visible = not isRunningOnConsole },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Character, visible = not isRunningOnConsole },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Vehicle },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Asset },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Spawn },
                MultiplayerMenu.FilterItem{ tag = ModMgr.FilteringType.Tags.Tool },
            },

            Ui.Rect
            {
                w = 370,
                h = 2,
                color = 0x878787,
                hAlign = Ui.H.Center,
                margin = { top = 7, bottom = 4 },
                visible = not isRunningOnConsole,
            },

            MultiplayerMenu.FilterItem
            {
                id = "misc",
                misc = ModMgr.FilteringType.Misc.Incompatible,
                margin = { left = 20 },
                visible = not isRunningOnConsole,
            },

            Ui.Frame
            {
                margin = { left = 20, top = 13 },

                Teardown.GenericButton
                {
                    id = "resetButton",
                    w = 175,
                    h = 38,
                    margin = {left = 0},
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_RESET") end),
                    fontSize = 27,
                    textColor = {1,1,1,1},

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        MultiplayerMenu.FilterWindow:reset()
                    end,
                },

                Teardown.GenericButton
                {
                    id = "backButton",
                    w = 175,
                    h = 38,
                    margin = {left = 195},
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_OK") end),
                    fontSize = 27,
                    textColor = {1, 1, 1, 1},

                    onPressed = function(self)
		                UiSound("common/click.ogg")
                        MultiplayerMenu.FilterWindow:hide()
                    end,
                },
            },
        },
    },

    initNavigation = function(self)
        self.navMgr.window = self
        local backButton = self:findById("backButton")
        local resetButton = self:findById("resetButton")

        local stepNode = self.navMgr:addObject(self.stepper, nil, nil, nil, self.tagsList.children[1], nil, nil) 
        stepNode.onNavRequest = function(self, dir)
                if dir == Ui.Navigation.Gamepad.Left then
                    self.object.params:onPrev()
                elseif dir == Ui.Navigation.Gamepad.Right then
                    self.object.params:onNext()
                end
            end

        for i=1, #self.tagsList.children do
            self.navMgr:addObject(self.tagsList.children[i], nil, nil, i > 1 and self.tagsList.children[i-1] or self.stepper, i < #self.tagsList.children and self.tagsList.children[i+1] or self.misc, nil, nil)
        end

        self.navMgr:addObject(self.misc, nil, nil, self.tagsList.children[#self.tagsList.children], backButton, nil, nil)
        self.navMgr:addObject(resetButton, nil, backButton, self.misc, nil, nil, nil)
        local backNode = self.navMgr:addObject(backButton, resetButton, nil, self.misc, nil, nil, nil)

        self.navMgr:setCur(backNode)
        self.navMgr.restoreNode = backNode
    end,

    onCreate = function(self)
        self:initNavigation()
    end,

    onShow = function(self)
        self.stepper.params.index = ModMgr.currentFilter.mods and ModMgr.currentFilter.mods or 1
        self.misc.checkBox.checked = ModMgr.currentFilter.misc == ModMgr.FilteringType.Misc.Incompatible
        tableForEach(self.tagsList.children,
            function(it)
                it.checkBox.checked = ModMgr.currentFilter.tags and tableContains(ModMgr.currentFilter.tags, function(c) return c == it.tag end) or false
            end)
        self.navMgr:setCur(self.navMgr.restoreNode)
    end,

    onClose = function(self)
        local tags = tableTransform(tableFilter(self.tagsList.children, function(it) return it.tag ~= nil and it.checkBox.checked end), function(it) return { tag = it.tag } end)
        local misc = self.misc.checkBox.checked and ModMgr.FilteringType.Misc.Incompatible or nil

        if #tags > 0 or self.misc.checkBox.checked or self.stepper.params.index > 1 then
            ModMgr.setFilter(self.stepper.params.index, tableTransform(tags, function(it) return it.tag end), misc)
        else
            ModMgr.resetFilter()
        end

        MultiplayerMenu.mapsPage:refreshLists()
        MultiplayerMenu.modsPage:refreshLists()
    end,

    onPreDraw = function(self)
        local canvas = UiCanvasSize()
        self.x = canvas.w / 2 - self.w / 2
        self.y = canvas.h / 2 - self.h / 2

        if self.misc.drawState.hovered then
            MultiplayerMenu.NonMultiplayerInfoWindow.x = self.x + 420
            MultiplayerMenu.NonMultiplayerInfoWindow.y = self.y + 465
            MultiplayerMenu.NonMultiplayerInfoWindow:show()
        else
            MultiplayerMenu.NonMultiplayerInfoWindow:hide()
        end

        UiIgnoreNavigation()
        self.navMgr:setEnable(LastInputDevice() == UI_DEVICE_GAMEPAD)

        UiColor(0.7, 0.7, 0.7, 0.1 * self.animator.factor)
        UiRect(UiWidth(), UiHeight())
    end,

    reset = function(self)
        ModMgr.resetFilter()

        self.stepper.params.index = 1
        self.misc.checkBox.checked = false
        tableForEach(self.tagsList.children,
            function(it)
                it.checkBox.checked = false
            end)
    end
}


MultiplayerMenu.PlayerContextMenuItem = function(obj) 
    local item = Ui.Frame
    {
        w = 100,
        h = 42,

        Ui.Rect
        {
            id = "highlight",
            resizeToParent = true,
            color = {1, 1, 1, 0.15},
            cornerRadius = 8,
        },

        Ui.Text
        {
            id = "label",
            
            vAlign = Ui.ContentLayout.Vertical.Middle,
            margin = { left = 10, right = 10 },
            
            font = { "medium.ttf", 22 },
            text = obj.text,
        },

        onPreDraw = function(self)
            self.highlight.visible = self.drawState.hovered and not self.disabled
            self.label.color = (self.drawState.hovered and not self.disabled) and 0xFFFF7F or 0xFFFFFF
            self.drawState.hoverOverride = LastInputDevice() == UI_DEVICE_GAMEPAD

            if self.drawState.hoverOverride and InputPressed("menu_accept") then
                self:onPressed()
            end
        end
    }
    
    item.highlight = item:findById("highlight")
    item.label = item:findById("label")
    item.disabled = false
    
    local it = item:new(obj)
    
    if it.onPressed then
        local originOnPressed = it.onPressed
        it.onPressed = function(self)
            if self.disabled then
                return
            end
            originOnPressed(self)
        end
    end
    
    return it
end


MultiplayerMenu.PlayerContextMenu = Ui.Window
{
    fitToContent = true,
    blur = false,
    onTop = true,
    _maxWidth = 0,

    Ui.Rect
    {
        resizeToParent = true,
        color = 0x585858,
        cornerRadius = 8,
    },

    Ui.VerticalLayout
    {
        id = "menuItems",
        margin = {left = 10, top = 10, right = 10, bottom = 10},

        MultiplayerMenu.PlayerContextMenuItem
        {	
            id = "kick",
            text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_KICK_PLAYER") end),

            onPressed = function(self)
		        UiSound("common/click.ogg")
                local dialog = MultiplayerMenu.WarningDialog
                dialog.warningNote.text = GetTranslatedStringByKey("UI_MULTIPLAYER_BROWSER_KICK_PLAYER_CONFIRM," .. MultiplayerMenu.partyScreen.selectedUser.name)
                dialog.warningDetails.text = ""
                dialog.warningIcon.visible = false
                dialog.cancelButton.text = GetTranslatedStringByKey("loc@UI_BUTTON_NO")
                dialog.acceptButton.text = GetTranslatedStringByKey("loc@UI_BUTTON_YES")
                dialog.selectedUserid = MultiplayerMenu.partyScreen.selectedUser.id
                dialog.onAccept = function(self)
                    self:hide()
                    NetSessionKickMember(self.selectedUserid)
                end
                dialog:show()

                MultiplayerMenu.partyScreen.selectedUser = nil
                self.root:hide()
            end
        },
    },

    animator =
    {
        curveType = Ui.AnimationCurves.Bounce,
        playTime = 0.35,
        
        onAnimationUpdate = function(self, factor)
            UiAlign("top left")
            UiScale(1, factor)
            UiWindow(self.parent.w, self.parent.h, self.parent.clip)
        end
    },

    onCreate = function(self)
        self.menuLayout = self:findById("menuItems")
        self.kickPlayer = self:findById("kick")

        local w1 = self.kickPlayer.label:getSize() + self.kickPlayer.label.margin.left + self.kickPlayer.label.margin.right
        self._maxWidth = w1
        self.kickPlayer.w = self._maxWidth
        self._maxWidth = self._maxWidth + self.menuLayout.margin.left + self.menuLayout.margin.right
        self.menuLayout.w = self._maxWidth
    end,

    onShow = function(self)
        self.animator.playTime = 0.0

        local x, y = UiGetCanvasMousePos()
        if LastInputDevice() == UI_DEVICE_GAMEPAD then
            x = MultiplayerMenu.partyScreen.kickx + 50
            y = MultiplayerMenu.partyScreen.kicky + 12
        end

        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        local dx = (canvas.w - safeCanvas.w) / 2
        local dy = (canvas.h - safeCanvas.h) / 2

        self.x = math.min(x, dx + 515 - self._maxWidth)

        self.y = y + dy + 2
    end,
    
    onClose = function(self)
        self.animator.playTime = 0.35
    end,
    
    onLogicUpdate = function(self)
        if InputPressed("rmb") then
            MultiplayerMenu.partyScreen.selectedUser = nil
        end

        if InputPressed("menu_cancel") then
            MultiplayerMenu.partyScreen.selectedUser = nil
        end

        if InputPressed("lmb") then
            if not UiIsMouseInRect(self.w, self.h) then
                MultiplayerMenu.partyScreen.selectedUser = nil
            end
        end
    end,
}


MultiplayerMenu.CursorReactionWindow = Ui.Window
{
    w = 520,
    h = 296,

    ignoreNavigation = true,
    animator = { playTime = 0.25 },
    onTop = true,
    navMgr = UiCreateNavigator(),

    Ui.Frame
    {
        w = 520,
        adaptSize = Ui.Adapt.Height,

        Ui.Rect
        {
            resizeToParent = true,
            color = {0, 0, 0, 0.75},
            cornerRadius = 16,
        },
        Ui.RectOutline
        {
            resizeToParent = true,
            color = 0x57BC6B,
            thickness = 4,
            cornerRadius = 16,
        },

        Ui.VerticalLayout
        {
            hAlign = Ui.H.Center,

            Ui.Text
            {
                hAlign = Ui.H.Center,
                margin = {top = 20},
                font = { "bold.ttf", 30 },
                color = { 1, 1, 1 },
                text = "loc@UI_MULTIPLAYER_BROWSER_REACTIONS",
            },

            Ui.Rect
            {
                w = 480,
                h = 2,
                hAlign = Ui.H.Center,
                margin = {top = 9, bottom = 9},
                color = 0x878787,
            },

            Ui.Text
            {
                hAlign = Ui.H.Center,
		        linesAlignment = Ui.TextAlignment.Center,
                font = { "medium.ttf", 22 },
                color = { 1, 1, 1 },
                text = "loc@UI_MULTIPLAYER_BROWSER_REACTIONS_SCROLL_HINT",
                wrapWidth = 480,
            },

            Ui.HorizontalLayout
            {
                hAlign = Ui.H.Center,
                margin = {top = 14},

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {left = 8, right = 8},
                    path = "ui/common/ThumbsUp.png",
                },

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {left = 8, right = 8},
                    path = "ui/common/Point.png",
                },

                Ui.Image
                {
                    w = 26,
                    h = 26,
                    margin = {left = 8, right = 8},
                    path = "ui/common/ThumbsDown.png",
                },
            },

            Ui.Text
            {
                margin = {top = 15},
                hAlign = Ui.H.Center,
		        linesAlignment = Ui.TextAlignment.Center,
                font = { "medium.ttf", 22 },
                color = { 1, 1, 1 },
                text = "loc@UI_MULTIPLAYER_BROWSER_REACTIONS_PLACE_HINT",
                wrapWidth = 480,
            },

            Teardown.GenericButton
            {
                id = "okButton",
                w = 230,
                h = 38,
                margin = {top = 16, bottom = 20},
                fontSize = 27,
                text = "loc@UI_BUTTON_OK",
                textColor = {1,1,1,1},
                hAlign = Ui.H.Center,

                onPressed = function(self)
		            UiSound("common/click.ogg")
                    self.parent.parent.parent:hide()
                end,
            },
        },
    },

    initNavigation = function(self)
        self.navMgr.window = self
        local okButton = self:findById("okButton")
        local node = self.navMgr:addObject(okButton, nil, nil, nil, nil, nil, nil)
        self.navMgr:setCur(node)
        self.navMgr.restoreNode = node
    end,

    onCreate = function(self)
        self:initNavigation()
    end,

    onShow = function(self)
    end,

    onClose = function(self)
    end,

    onPreDraw = function(self)
        local canvas = UiCanvasSize()
        self.x = canvas.w / 2 - self.w / 2
        self.y = canvas.h / 2 - self.h / 2

        UiIgnoreNavigation()
        self.navMgr:setEnable(LastInputDevice() == UI_DEVICE_GAMEPAD)

        UiColor(0.7, 0.7, 0.7, 0.1 * self.animator.factor)
        UiRect(UiWidth(), UiHeight())
    end,
}



