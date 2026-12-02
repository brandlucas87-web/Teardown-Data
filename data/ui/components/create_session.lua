#include "buttons.lua"
#include "game_types.lua"
#include "common_components.lua"

CreateSession = {}

CreateSession = Ui.Window
{
	--w = 620,
	--h = 256+14,
	w = 744,
    h = 270,
    animator = { playTime = 0.25, curveType = Ui.AnimationCurves.Cosine },
	op = NetSessionOpType.NONE,
    navMgr = UiCreateNavigator(),

	Ui.Frame
	{
		resizeToParent = true,

		Ui.Rect
		{
			resizeToParent = true,
            cornerRadius = 9,
			color = {0, 0, 0, 0.75},
		},

		Ui.VerticalLayout
		{
			id = "windowContent",
			hAlign = Ui.ContentLayout.Horizontal.Center,
			alignment = Ui.ContentLayout.Horizontal.Center,
		    margin = {left = 20, top = 20},

			Ui.Text
			{
				margin = { top = 7 },
				font = { "bold.ttf", 30 },
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_CREATE_SESSION_LABEL") end),
			},

            Ui.Frame
            {
			    id = "sessionId",
				w = 580+124,
				h = 38,
				margin = {top = 18},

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
			        w = 24,
			        h = 24,
			        hAlign = Ui.ContentLayout.Horizontal.Right,
			        vAlign = Ui.ContentLayout.Vertical.Middle,
				    margin = { right = 6 },
			        path = "common/pen_ico.png",
                    color = 0xD9D9D9,
		        },

			    Ui.Text
			    {
				    w = 400,
				    h = 34,
			        hAlign = Ui.ContentLayout.Horizontal.Center,
			        vAlign = Ui.ContentLayout.Vertical.Middle,
		            uniformHeight = true,
                    font = { "bold.ttf", 22 },
                    color = {1, 1, 0.5, 1},
                    allowResize = false,

                    onPreDraw = function(self)
                        self.text = CreateSession.TagWindow:getCombinedTagString()
                    end,
			    },

                onPreDraw = function(self)
                    local isHover = self.drawState.hovered
                    self.outline.color = isHover and {1, 1, 0.5, 1} or 0x878787
                    self.image.color = isHover and {1, 1, 0.5, 1} or 0xD9D9D9
                end,

                onPressed = function(self)
                    CreateSession.TagWindow:show()
                end,
            },

            Ui.Frame
            {
				w = 580+124,
				h = 74,
				margin = {top = 16},

                Teardown.Stepper
                {
                    id = "typeOptionStepper",
				    w = 580+124,
                    h = 32,
                    label = "loc@UI_CREATE_SESSION_VISIBILITY",
                    fieldWidth = 262,
                    params =
                    {
                        values = {'loc@UI_CREATE_SESSION_TYPE_OPTION_PUBLIC', 'loc@UI_CREATE_SESSION_TYPE_OPTION_PRIVATE'},
                        cyclic = false,
                    },
                },

                Teardown.Stepper
                {
                    id = "playersNumberStepper",
				    w = 580+124,
                    h = 32,
                    margin = {  top = 42 },
                    label = "loc@UI_CREATE_SESSION_NUM_PLAYERS",
                    fieldWidth = 262,
                    params =
                    {
                        values = {},
                        cyclic = false,
                    },

				    onCreate = function (self)
					    local min, max = NetSessionGetPlayersCountRange()
					    self.params.values = {}
					    for i = min, max do
						    self.params.values[#self.params.values+1] = i
					    end
						self.params.index = 5
				    end
                },
		    },
		},

        Ui.Frame
        {
			w = 580+124,
			h = 40,
            margin = {bottom = 20},
            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,

			Teardown.GenericButton
			{
				id = "cancelBtn",
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_CANCEL") end),
				w = 230,
				h = 40,

				onPressed = function(self)
				    UiSound("common/click.ogg")
                    self.root:hide()
				end
			},

			Teardown.GenericButton
			{
				id = "createBtn",
                hAlign = Ui.H.Right,
                text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_CONFIRM") end),
				w = 230,
				h = 40,
                fillColor = rgbPack(143,223,168,102), --8FDFA8 40%
                textColor = {1, 1, 1, 1},

				onPressed = function(self)
				    UiSound("common/click.ogg")
					local visibility = self.parent.parent:findById("typeOptionStepper"):getValue()
					if visibility == 'loc@UI_CREATE_SESSION_TYPE_OPTION_PRIVATE' then
						visibility = NetSessionVisibility.CLOSED
					elseif visibility == 'loc@UI_CREATE_SESSION_TYPE_OPTION_PUBLIC' then
						visibility = NetSessionVisibility.OPEN
					end

					local playersNumber = self.parent.parent:findById("playersNumberStepper"):getValue()
					local modsEnabled = true
                    local i0, i1, i2 = CreateSession.TagWindow:getTagIndices()
                    --local name = CreateSession.TagWindow:getCombinedTagString()
				    local name = string.format("%d/%d/%d", i0, i1, i2)
					NetSessionCreate({
						name = name,
						modsEnabled = modsEnabled,
						visibility = visibility,
						maxMembers = playersNumber
					})
					SetBool("game.lobby.modsenabled", modsEnabled)
				end
			},
        },

		Ui.Image
		{
			id = "spinner",
            hAlign = Ui.H.Center,
            vAlign = Ui.V.Middle,
			w = 50,
			h = 50,
			path = "common/spinner.png",
			visible = false,
	
			onPreDraw = function(self)
                UiTranslate(25, 25)
				UiAlign("middle center")
				UiRotate(GetTime() * 100 % 360)
			end
		},
	},

    initNavigation = function(self)
        self.navMgr.window = self
        local sessionId = self:findById("sessionId")
        local typeStepper = self:findById("typeOptionStepper")
        local playersStepper = self:findById("playersNumberStepper")
        local cancelBtn = self:findById("cancelBtn")
        local createBtn = self:findById("createBtn")

        self.navMgr:addObject(sessionId, nil, nil, nil, typeStepper, nil, nil)
        local node = self.navMgr:addObject(typeStepper, nil, nil, sessionId, playersStepper, nil, nil)
        node.noDraw = true
        node.onNavRequest = function(self, dir)
                if dir == Ui.Navigation.Gamepad.Left then
                    self.object.params:onPrev()
                elseif dir == Ui.Navigation.Gamepad.Right then
                    self.object.params:onNext()
                end
            end

        node = self.navMgr:addObject(playersStepper, nil, nil, typeStepper, cancelBtn, nil, nil)
        node.noDraw = true
        node.onNavRequest = function(self, dir)
                if dir == Ui.Navigation.Gamepad.Left then
                    self.object.params:onPrev()
                elseif dir == Ui.Navigation.Gamepad.Right then
                    self.object.params:onNext()
                end
            end

        node = self.navMgr:addObject(cancelBtn, nil, createBtn, playersStepper, nil, nil, nil)
        node.noDraw = true
        node = self.navMgr:addObject(createBtn, cancelBtn, nil, playersStepper, nil, nil, nil)
        node.noDraw = true

        self.navMgr:setCur(self.navMgr:getNode(cancelBtn))
        self.navMgr.restoreNode = self.navMgr:getNode(cancelBtn)
    end,

	onCreate = function(self)
		self.windowContent = self:findById("windowContent")

		local _, max = NetSessionGetPlayersCountRange()
		self:findById("playersNumberStepper").params.currentIdx = max-1

        self:initNavigation()
	end,

	onPreDraw = function(self) 
        UiIgnoreNavigation()
        self.navMgr:setEnable(LastInputDevice() == UI_DEVICE_GAMEPAD)

		local spinner = self:findById("spinner")

		local opStatus, op = NetSessionOpStatus()
		if opStatus == NetSessionOpStatusType.PENDING then
			spinner.visible = true
			self:findById("createBtn").disabled = true
		else
			spinner.visible = false
			self:findById("createBtn").disabled = false
		end

        local name = CreateSession.TagWindow:getCombinedTagString()
        if not self.createBtn.disabled and name == "" then
            self.createBtn.disabled = true
        end

		local isInSession = #NetSessionGetCurrent().members > 0
		if isInSession then
			self:hide()
		elseif CreateSession.op == NetSessionOpType.CREATE and op ~= NetSessionOpType.CREATE then
			if opStatus == NetSessionOpStatusType.ERROR then
				local error = NetSessionGetLastError()
				showMatchMakingError(error)
				self.forceClose = true
			end
		end
		CreateSession.op = op

        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        self.x = (safeCanvas.w - self.w) / 2 + (canvas.w - safeCanvas.w) / 2
        self.y = (safeCanvas.h - self.h) / 2 + (canvas.h - safeCanvas.h) / 2
	end,

    onShow = function(self)
        local tagFrame = self.TagWindow:findById("tagFrame")
        tagFrame:clear()
        self.TagWindow.defaultItem = nil
        self.TagWindow:onCreate()
        self.TagWindow:setDefault()

        self.navMgr:setCur(self.navMgr.restoreNode)
    end,
}

CreateSession.TagWindow = Ui.Window
{
    w = 600,
    h = 445,
    interactable = true,
    blur = true,
    modal = true,
    allowHide = false,
    visible = false,
    animator = { playTime = 0.25, curveType = Ui.AnimationCurves.Cosine },
    fitToContent = true,
    selectedItems = {},
    defaultItem = nil,

    getTags = function(self)
        local a = #self.selectedItems > 0 and self.selectedItems[1].tag.text or ""
        local b = #self.selectedItems > 1 and self.selectedItems[2].tag.text or ""
        local c = #self.selectedItems > 2 and self.selectedItems[3].tag.text or ""
        return a, b, c
    end,

    getTagIndices = function(self)
        local a = #self.selectedItems > 0 and self.selectedItems[1].tagIndex or 0
        local b = #self.selectedItems > 1 and self.selectedItems[2].tagIndex or 0
        local c = #self.selectedItems > 2 and self.selectedItems[3].tagIndex or 0
        return a, b, c
    end,

    getCombinedTagString = function(self)
        local str = ""
        local a, b, c = self:getTags()
        if a ~= "" then
            str = GetTranslatedStringByKey(a)
        end

        if b ~= "" then
            if str ~= "" then
                str = str.." · "
            end
            str = str..GetTranslatedStringByKey(b)
        end

        if c ~= "" then
            if str ~= "" then
                str = str.." · "
            end
            str = str..GetTranslatedStringByKey(c)
        end
        return str
    end,

    clearSelected = function(self)
        self.selectedItems = {}
    end,

    setDefault = function(self)
        self:clearSelected()
        if self.defaultItem ~= nil then
            table.insert(self.selectedItems, self.defaultItem)
        end
    end,

    Ui.Frame
    {
        w = 600,
        adaptSize = Ui.Adapt.Height,

        Ui.Rect
        {
            resizeToParent = true,
            color = {0, 0, 0, 0.75},
            cornerRadius = 16,
        },

		Ui.VerticalLayout
		{
            id = "vlayout",
            w = 560,
		    margin = {left = 20},

		    Ui.Text
		    {
                id = "title",
			    margin = {top = 20, bottom = 5},
                font = { "bold.ttf", 22 },
                color = {1, 1, 1, 1},
                hAlign = Ui.H.Center,
                truncateWidth = 560,
                uniformHeight = true,
                text = "",
		    },

            Ui.Rect
            {
                w = 560,
                h = 2,
                color = 0x878787,
                margin = { top = 5, bottom = 8 },
            },

            Ui.Frame
            {
                id = "tagFrame",
                w = 560,
                adaptSize = Ui.Adapt.Height,
            },

            Ui.Frame
            {
                w = 560,
                h = 40,
                margin = { top = 20, bottom = 20 },

                Teardown.GenericButton
                {
                    w = 170,
                    h = 40,
                    fontSize = 27,
                    textColor = {1,1,1,1},
                    hAlign = Ui.H.Left,
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_RESET") end),

                    onPressed = function(self)
                        CreateSession.TagWindow:clearSelected()
                    end,
                },

                Teardown.GenericButton
                {
                    id = "okBtn",
                    w = 170,
                    h = 40,
                    fontSize = 27,
                    textColor = {1,1,1,1},
                    hAlign = Ui.H.Right,
                    text = Ui.bind():call(function(self) return GetTranslatedStringByKey("UI_BUTTON_OK") end),
                    fillColor = rgbPack(143,223,168,102),

                    onPressed = function(self)
                        self.root:hide()
                    end,
                },
            },
        },
    },

    onCreate = function(self)
        CreateSession.TagManager:init()

        local tagFrame = self:findById("tagFrame")
        local vLayout = Ui.VerticalLayout{}
        tagFrame:append(vLayout)
        local totw = 9999
        local hLayout = nil
        for i=1, #CreateSession.TagManager.tags do
            local item = CreateSession.TagWindow.TagFrame{tagIndex = CreateSession.TagManager.tags[i].index, name = CreateSession.TagManager.tags[i].locName, margin = {left = 10, top = 10}}
            local w = item:getWidth() + 10
            if totw + w > 560 then
                totw = 0
                hLayout = Ui.HorizontalLayout{hAlign = Ui.H.Center}
                vLayout:append(hLayout)
            end
            totw = totw + w
            hLayout:append(item)

            if self.defaultItem == nil then
                self.defaultItem = item
            end
        end
    end,

    onPreDraw = function(self)
        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        local w, h = self:getSize()
        self.x = (safeCanvas.w - w) / 2 + (canvas.w - safeCanvas.w) / 2
        self.y = (safeCanvas.h - h) / 2 + (canvas.h - safeCanvas.h) / 2

        if #self.selectedItems == 0 then
            self.title.text = "loc@UI_TEXT_SESSION_TAGS_TITLE"
            self.title.color = 0xE54C4C
            self.okBtn.disabled = true
        else
            self.title.text = self:getCombinedTagString()
            self.title.color = {1, 1, 0.5}
            self.okBtn.disabled = false
        end
    end,
}

function CreateSession.TagWindow.TagFrame(obj)
    local frame = Ui.Frame
    {
        tagIndex = 0,
        h = 30,

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            --color = rgbPack(190,156,40,153),
            color = 0xC8961699,
            --color = 0x92742799,
        },

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 0.5, 1},
            thickness = 2,
        },

        Ui.Text
        {
            id = "tag",
            text = obj.name,
            color = 0xFFFFFF,
            font = { "medium.ttf", 18 },
            margin = {left = 6, top = 3},
            uniformHeight = true,
        },

        onPreDraw = function(self)
            self.w = self:getWidth()

            local isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD

            local navId = UiNavComponent(self.w, 4)
            local isInFocus = UiIsComponentInFocus(navId)
            self.drawState.hoverOverride = isInFocus
            if isInFocus and InputPressed("menu_accept") then
                self:onPressed()
            end

            self.tag.color = (self.drawState.hovered or isInFocus) and {1, 1, 0.5, 1} or {1, 1, 1, 1}

            local _, index = tableFirst(CreateSession.TagWindow.selectedItems, function(v, i) return v == self end)
            local isFull = #CreateSession.TagWindow.selectedItems == 3

            if index == 0 and isFull then
                self.background.color = {0.6, 0.6, 0.6, 0.15}
                self.tag.color = {0.7, 0.7, 0.7, 1}
            else
                self.background.color = index > 0 and 0x92742799 or {1, 1, 1, 0.15}
                if self.drawState.hovered or isInFocus then
                    self.background.color = index > 0 and 0x755D1F99 or {1, 1, 1, 0.08}
                end
            end

            self.outline.visible = isGamepad and isInFocus
            self.outline.color = isFull and {0.7, 0.7, 0.7, 1} or {1, 1, 0.5, 1}
        end,

        onPressed = function(self)
            local _, index = tableFirst(CreateSession.TagWindow.selectedItems, function(it) return it == self end)
            if index ~= 0 then
                table.remove(CreateSession.TagWindow.selectedItems, index)
            elseif #CreateSession.TagWindow.selectedItems < 3 then
                table.insert(CreateSession.TagWindow.selectedItems, self)
                table.sort(CreateSession.TagWindow.selectedItems, function(a, b) return a.tagIndex < b.tagIndex end)
            end
        end,

        getWidth = function(self)
            return self.tag:getSize() + 12
        end,
    }
    return frame:new(obj)
end


CreateSession.TagManager = 
{
    tags = {},

    init = function(self)
        local names = {}
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_SANDBOX")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_PEACEFUL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_BEGINNER")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_DESTRUCTION")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_NO_COMBAT")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_ADVANCED")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_COMBAT")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_COOPERATIVE")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_EXPERT")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_PVP")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_LAWFUL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_FRIENDLY")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_DRIVING")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CHAOTIC")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_FUN")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_ROLE_PLAY")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_COMPETITIVE")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_PLAYFUL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CONSTRUCTION")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_LIMITED_RESOURCES")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_HANG_OUT")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_EXPLORATION")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_UNLIMITED_RESOURCES")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CHILL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_SURVIVAL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_GAME_MODE")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_SERIOUS")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CREATIVE")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_SHORT_SESSION")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_STORY")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_LONG_SESSION")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_TRAINING")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_DROP_IN")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_TESTING")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CAMPAIGN")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_NO_MODS")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_TEAM_BASED")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_MODDED")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_SOCIAL")
        table.insert(names, "loc@UI_TEXT_SESSION_TAGS_CASUAL")

        self.tags = {}
        for i=1, #names do
            -- i+1 because username will be inserted first at index=1
            table.insert(self.tags, {index = i+1, rawName = names[i], locName = GetTranslatedStringByKey(names[i])})
        end

        table.sort(self.tags, function(a, b) return string.lower(a.locName) < string.lower(b.locName) end)
        table.insert(self.tags, 1, {index = 1, rawName = GetUserName(), locName = GetTranslatedStringByKey("UI_TEXT_SESSION_TAGS_USERNAME,"..GetUserName())})
    end,

    combineStrings = function(self, idx0, idx1, idx2, username)
        local a = ""
        local b = ""
        local c = ""
        for i, v in ipairs(self.tags) do
            if v.index == idx0 then a = v.locName end
            if v.index == idx1 then b = v.locName end
            if v.index == idx2 then c = v.locName end
        end
        if idx0 == 1 then
            a = GetTranslatedStringByKey("UI_TEXT_SESSION_TAGS_USERNAME,"..username)
        end

        local str = ""
        if a ~= "" then
            str = a
        end

        if b ~= "" then
            if str ~= "" then
                str = str.." · "
            end
            str = str..b
        end

        if c ~= "" then
            if str ~= "" then
                str = str.." · "
            end
            str = str..c
        end
        return str
    end,

    getName = function(self, str, username)
        local a, b, c = string.match(str, "(%d+)/(%d+)/(%d+)")
        a, b, c = tonumber(a), tonumber(b), tonumber(c)
        return self:combineStrings(a, b, c, username)
    end,
}
