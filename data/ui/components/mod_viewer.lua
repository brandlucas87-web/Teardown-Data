#include "ui/ui_extensions.lua"
#include "ui/ui_helpers.lua"
#include "buttons.lua"
#include "game.lua"
#include "game_types.lua"

local disableMenuWidth = 548
local disableMenuHeight = 185
local disableMenuButtonWidth = 190
local disableMenuButtonHeight = 42

local mainWindowWIdth = 1920
local mainWindowHeight = 1080

local gridWidth = 1310
local gridHeight = 750
local gridColumns = 5
local gridIndent = 14

local detailsWidth = 460
local detailsHeight = 822
local detailsTextWrapWidth = 420
local detailsButtonWidth = 150
local detailsButtonHeight = 36
local detailsButtonFontSize = 30

local itemWidth = 250
local itemHeight = 143
local itemTextWrapWidth = 230

ModViewer = {}

function ModViewerOnDlcsAdded()
    ModViewer.MainWindow:refreshGrid()
end

ModViewer.DisableAllModsWindow = Ui.Window
{
	w = disableMenuWidth,
	h = disableMenuHeight,
	animator = { playTime = 0.25 },

	onShow = function (self)
		local canvas = UiCanvasSize()

		self.x = canvas.w / 2 - self.w / 2
		self.y = canvas.h / 2 - self.h / 2
	end,

	onLogicUpdate = function (self)
		if not self.animator.isFinished then
			return
		end

		if InputPressed("menu_accept") then
			tableForEach(
				ModViewer.MainWindow._cachedAvailableMods, 
				function(m) 
					if m.enabled then 
						m:toggleActive() 
					end
				end)
			self:hide()
		end

		if InputPressed("menu_cancel") then
			self:hide()
		end
	end,

	Ui.Frame
	{
		resizeToParent = true,
		Ui.Rect
		{
			resizeToParent = true,
			color = {0, 0, 0, 0.55},
			cornerRadius = 8,
		},

		Ui.VerticalLayout
		{
			hAlign = Ui.H.Center,
			vAlign = Ui.V.Middle,
			alignment = Ui.H.Center,
			padding = 45,
			
			Ui.Text
			{
				margin = { top = 10 },
				font = { "regular.ttf", 22 },
				text = "loc@UI_DISABLE_ALL_MODS",
			},

			Ui.HorizontalLayout
			{
				hAlign = Ui.H.Center,
				vAlign = Ui.V.Middle,
				alignment = Ui.H.Center,

				padding = 20,

				Ui.Frame
				{
					w = disableMenuButtonWidth,
					h = disableMenuButtonHeight,

					Ui.RectOutline
					{
						resizeToParent = true,
						cornerRadius = 4,
						color = {1, 1, 1},
					},

					Ui.HorizontalLayout
					{
						hAlign = Ui.H.Center,
						vAlign = Ui.V.Middle,
						padding = 10,

						Ui.ActionIcons["menu:menu_accept"],

						Ui.Text
						{
							margin = { top = 7 },
							font = { "regular.ttf", 22 },
							text = "loc@UI_BUTTON_CONFIRM",
						},
					},
				},

				Ui.Frame
				{
					w = disableMenuButtonWidth,
					h = disableMenuButtonHeight,

					Ui.RectOutline
					{
						resizeToParent = true,
						cornerRadius = 4,
						color = {1, 1, 1},
					},

					Ui.HorizontalLayout
					{
						hAlign = Ui.H.Center,
						vAlign = Ui.V.Middle,
						padding = 10,

						Ui.ActionIcons["menu:menu_cancel"],

						Ui.Text
						{
							margin = { top = 7 },
							font = { "regular.ttf", 22 },
							text = "loc@UI_BUTTON_CANCEL",
						},
					},
				},
			},

		},

	},
}


ModViewer.MainWindow = Ui.Window
{
	w = mainWindowWIdth,
	h = mainWindowHeight,

	animator = { playTime = 0.25 },
    modsType = ModsType.LOCAL,

	

    Ui.Frame
    {
        id = "filterInfo",

        x = 60,
        y = 120,
        w = Ui.bind().parent.gridView.w,
        h = 58,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 9,
            color = { 0, 0, 0, 0.6 }
        },

        Ui.HorizontalLayout
        {
            vAlign = Ui.V.Middle,
            margin = { left = 20 },
            padding = 5,
            alignment = Ui.V.Middle,

            Ui.Image
            {
                path = "ui/common/filter_ico.png",
                color = { 1, 1, 1, 0.6 },
            },

            Ui.Text
            {
                id = "filterTags",

                w = 700,
                h = 30,

                allowResize = false,
                cropToSize = true,

                font = { "regular.ttf", 22 },
                color = { 1, 1, 1, 0.6 },
                text = "loc@UI_EMPTY_FILTER"
            },

            onReleased = function(self)
                ModViewer.FilterWindow:show()
            end
        },

        Ui.TextInput
        {
            id = "searchInput",

            w = 334,
            h = 42,

            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,
            margin = { right = 15 },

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
                w = 235,
                h = 26,
                margin = { left = 50 }
            },

            onTextUpdated = function(self)
                ModViewer.MainWindow:refreshGrid()
            end
        }
    },

	Ui.Grid
	{
		id = "gridView",
		x = 60,
		y = 192,
		w = gridWidth,
		h = gridHeight,
		columnCount = gridColumns,
		rowsIndent = gridIndent,
		columsIndent = gridIndent,
		state = { 
			background = { w = 14, h = 750, color = {0, 0, 0, 0.9} },
			thumb = { w = 10, color = {1, 1, 1, 0.9} }
		},
		isFocused = true,
	},

	Ui.Frame
	{
		x = 1400,
		y = 120,
		w = detailsWidth,
		h = detailsHeight,

		ignoreNavigation = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 10,
            color = {0, 0, 0, 0.6}
        },

        Ui.Frame
        {
            id = "modDetails",
            resizeToParent = true,

            Ui.VerticalLayout
            {
                margin = { top = 15, bottom = 30, left = 15, right = 20 },
                padding = 15,

                Ui.Text
                {
                    id = "modTitle",
                    color = 0xFFFF7F,
                    font = { "bold.ttf", 33 },
                    wrapWidth = detailsTextWrapWidth
                },

                Ui.Text
                {
                    id = "modAuthor",
                    color = 0xFFFFFFCC,
                    font = { "bold.ttf", 27 },
                    wrapWidth = detailsTextWrapWidth
                },

                Ui.Text
                {
                    id = "modTags",
                    color = 0xFFFFFFCC,
                    font = { "bold.ttf", 27 },
                    wrapWidth = detailsTextWrapWidth
                },

                Ui.VerticalLayout
                {
                    id = "performanceLoad",

                    Ui.RichText
                    {
                        id = "performanceLoadAmount",
                        color = 0xFFFFFFCC,
                        font = { "bold.ttf", 27 },
                        text = "Performance load: <fmt color=245,189,80,255>Medium</fmt>",
                        wrapWidth = detailsTextWrapWidth
                    },

                    Ui.RichText
                    {
                        id = "performanceLoadDesc",
                        color = 0xFFFFFFCC,
                        font = { "regular.ttf", 20 },
                        text = "loc@UI_MOD_MEDIUM_PERFORMANCE_LOAD",
                        wrapWidth = detailsTextWrapWidth
                    },
                },

                Ui.ScrollableArea
                {
                    id = "modDescArea",
                    margin = { top = 20 },
                    w = 440,
                    h = Ui.bind():call(
                        function(self)
                            local DEFAULT_H = 450 -- current height, kept whenever it fits
                            local MIN_H = 100 -- floor so the area never collapses
                            local DISCLAIMER_GAP = 15 -- space between description and disclaimer

                            -- Top of the description: everything the layout stacks above it
                            local descTop = self.parent.margin.top
                            for _, el in ipairs(self.parent.children) do
                                if el == self then
                                    break
                                end
                                if el.visible then
                                    descTop = descTop + el.h + self.parent.padding
                                end
                            end
                            descTop = descTop + self.margin.top

                            -- Top of the disclaimer: anchored to the panel bottom
                            local disclaimerTop = self.root.modDetails.h - self.root.perfDisclaimer.margin.bottom - self.root.perfDisclaimer.h

                            local available = disclaimerTop - DISCLAIMER_GAP - descTop
                            self.h = math.max(MIN_H, math.min(DEFAULT_H, available))
                            return self.h
                        end),

                    scrollbarOffset = -20,

                    Ui.Text
                    {
                        id = "modDesc",
                        color = 0xFFFFFF99,
                        font = { "medium.ttf", 25 },
                        wrapWidth = Ui.bind().parent.scrollBar.isShown:band(390):bor(410)
                    },

                    onPreDraw = function(self)
                        if not self.scrollBar.isShown then
                            return
                        end

                        local offset = (InputValue("up") - InputValue("down")) * 8
                        self.scrollBar:addOffset(offset, true)
                    end
                }
            },

            Ui.Frame
            {
                id = "perfDisclaimer",

                w = 408,
                margin = { bottom = 110, left = 14 },
                vAlign = Ui.V.Bottom,
                hAlign = Ui.H.Center,

                adaptSize = Ui.Adapt.Height,

                Ui.Rect
                {
                    resizeToParent = true,
                    cornerRadius = 6,
                    color = { 1, 1, 1, 0.1 }
                },

                Ui.Text
                {
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Center,
                    margin = { top = 5, bottom = 5 },
                    font = { "medium.ttf", 21 },
                    wrapWidth = 380,
                    color = { 1, 1, 0.5, 0.6 },
                    text = "loc@UI_MODS_PERFORMANCE_AFFECTION"
                },
            },

            Ui.Text
            {
                id = "statusNote",

                margin = { bottom = 30 },

                vAlign = Ui.ContentLayout.Vertical.Bottom,
                hAlign = Ui.ContentLayout.Horizontal.Center,

                font = { "regular.ttf", 36 },
                visible = false
            },

            Ui.HorizontalLayout
            {
                id = "buttonsBar",

                padding = 20,
                margin = { bottom = 30 },

                vAlign = Ui.ContentLayout.Vertical.Bottom,
                hAlign = Ui.ContentLayout.Horizontal.Center,

                alignment = Ui.ContentLayout.Vertical.Middle,

                Teardown.GenericButton
                {
                    id = "playBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,
                    text = "[[menu_accept;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_BUTTON_PLAY"),

                    onLanguageChanged = function(self, lang)
                        self.text = "[[menu_accept;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_BUTTON_PLAY")
                    end,

                    onPressed = function(self)
                        self.root.activeMod:play()
                    end
                },

                Teardown.GenericButton
                {
                    id = "enableBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,

                    gpHint = "[[menu_accept;iconsize=30,30;color=255,255,255]]",
                    mainTextKey = "UI_BUTTON_DISABLED",

                    text = "[[menu_accept;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_BUTTON_DISABLED"),

                    onPreDraw = function(self)
                        if not self.root.activeMod then
                            return
                        end

                        if self.root.activeMod.enabled then
                            self.mainTextKey = "UI_BUTTON_ENABLED"
                        else
                            self.mainTextKey = "UI_BUTTON_DISABLED"
                        end

                        self.text = self.gpHint .. GetTranslatedStringByKey(self.mainTextKey)
                    end,

                    onPressed = function(self)
                        self.root.activeMod:toggleActive()
                    end
                },

                Teardown.GenericButton
                {
                    id = "optionsBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,
                    text = "[[mmb;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_BUTTON_OPTIONS"),

                    onLanguageChanged = function(self, lang)
                        self.text = "[[mmb;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_BUTTON_OPTIONS")
                    end,

                    onPressed = function(self)
                        self.root.activeMod:showOptions()
                    end
                },

                Teardown.GenericButton
                {
                    id = "downloadBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,
                    text = "[[menu_accept;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_DOWNLOAD"),

                    onLanguageChanged = function(self, lang)
                        self.text = "[[menu_accept;iconsize=30,30;color=255,255,255]]" .. GetTranslatedStringByKey("UI_DOWNLOAD")
                    end,

                    onPressed = function(self)
                        Command("dlc.openstore", self.root.activeMod.id)
                    end
                },

                Teardown.GenericButton
                {
                    id = "subscribeBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,
                    text = "Subscribe",

                    onPressed = function(self)
                        self.root.activeMod:subscribe()
                    end
                },

                Teardown.GenericButton
                {
                    id = "unsubscribeBtn",
                    w = detailsButtonWidth,
                    h = detailsButtonHeight,
                    fontSize = detailsButtonFontSize,
                    text = "Unsubscribe",

                    onPressed = function(self)
                        self.root.activeMod:unsubscribe()
                    end
                }
            }
        }
	},

	Ui.Frame
	{
		x = 60,
		y = 962,
		w = 1800,
		h = 60,

        Ui.Rect
		{
            resizeToParent = true,
            color = { 0, 0, 0, 0.6 },
            cornerRadius = 9
		},

		Ui.Text
		{
			id = "switchType",

			hAlign = Ui.ContentLayout.Horizontal.Right,
			vAlign = Ui.ContentLayout.Vertical.Middle,

			margin = { right = 150 },
	
			colorFilter = {1,1,1,0.7},
			font = {"medium.ttf", 27},
			text = "[[mmb;iconsize=42,42;color=255,255,255,255]]" .. "Switch mods type",
	
			onLanguageChanged = function(self, lang)
				self.text = "[[mmb;iconsize=42,42;color=255,255,255,255]]" .. "Switch mods type"
			end,
	
			onPreDraw = function(self)
				if not GetBool("mods.pros_enabled") or IsRunningOnPC() then
					self:hide()
				end
				if ModViewer.MainWindow.modsType == ModsType.LOCAL then
					self.text = "[[mmb;iconsize=42,42;color=255,255,255,255]]" .. "Show pros mods"
				else
					self.text = "[[mmb;iconsize=42,42;color=255,255,255,255]]" .. "Show local mods"
				end
			end,
		},

        Ui.HorizontalLayout
        {
            hAlign = Ui.H.Right,
            vAlign = Ui.V.Middle,
            margin = { right = 20 },
            padding = 20,

            Teardown.GamePadHint
            {
                id = "scroll",
                icon = Ui.ActionIcons["menu:gamepad_right_stick_y"],
                text = "loc@UI_TEXT_SCROLL",
                visible = Ui.bind().root.modDescArea.scrollBar.isShown
            },

            Teardown.GamePadHint
            {
                icon = Ui.ActionIcons["menu:interact"],
                text = "loc@UI_DISABLE_ALL_MODS",
                action = "interact",

                onAction = function()
                    ModViewer.DisableAllModsWindow:show()
                end
            },

            Teardown.GamePadHint
            {
                visible = Ui.bind():call(function() return not ModViewer.MainWindow.searchInput:empty() end),
                icon = Ui.ActionIcons["menu:zoom"],
                text = "loc@UI_CLEAR_SEARCH",
                action = "zoom",

                onAction = function()
                    ModViewer.MainWindow.searchInput:clear()
                end
            },

            Teardown.GamePadHint
            {
                icon = Ui.ActionIcons["extra0"],
                text = "loc@UI_TEXT_SEARCH"
            },

            Teardown.GamePadHint
            {
                icon = Ui.ActionIcons["menu:map"],
                text = "loc@UI_TEXT_FILTER",
                action = "map",

                onAction = function(self)
                    ModViewer.FilterWindow:show()
                end
            },

            Teardown.GamePadHint
            {
                icon = Ui.ActionIcons["menu:menu_cancel"],
                text = "loc@UI_BUTTON_EXIT",
                action = "menu_cancel",

                onAction = function(self)
                    ModViewer.MainWindow:hide()
                end
            }
		}
	},

	onInit = function(self)
		local canvas = UiCanvasSize()
		self.x = (canvas.w - self.w) / 2
		self.y = (canvas.h - self.h) / 2

        Ui.EventMonitor:subscribe("DlcAdded", ModViewerOnDlcsAdded)
	end,

	onShow = function(self)
        ModViewer.FilterWindow:updateFilters()
        ModViewer.FilterWindow:reset()
        self.searchInput:clear()

        self:refreshGrid()

        Command("mods.shown")
	end,

    refreshGrid = function(self)
        self.gridView:clear()
        self._cachedAvailableMods = {}

        local availableMods = ModViewer.fetchMods()

        local gridItems = {}
        gridItems = tableFilter(
            availableMods, 
            function(it)
                local hasTag = true
                if #ModViewer.FilterWindow.filterTags > 0 then
                    hasTag = tableAny(
                        ModViewer.FilterWindow.filterTags, 
                        function(t)
                            return string.find(it.tags, GetTranslatedStringByKey(t)) ~= nil
                        end)
                end

                local hasId = true
                if #ModViewer.FilterWindow.filterPacks > 0 then
                    hasId = tableAny(
                        ModViewer.FilterWindow.filterPacks, 
                        function(p)
                            local dlc = GetString("mods.info." .. it.id .. ".dlcname")
                            -- consider empty dlc field indicates builtin mod
                            dlc = (dlc == "") and "builtin" or dlc
                            return dlc == p
                        end)
                end

                local hasSearchStr = true
                local searchStr = UiTextToLower(self.searchInput:getText())
                if searchStr ~= "" then
                    hasSearchStr = string.find(UiTextToLower(it.title.text), searchStr) ~= nil
                end

                return hasTag and hasId and hasSearchStr
            end)

        self.gridView:appendMany(gridItems)
        self.gridView:reset()

        if self.activeMod ~= nil then
            local aMod = tableFirst(gridItems, function(it) return it.id == self.activeMod.id end)
            if aMod then
                aMod.selected = true
                self.gridView:selectItem(aMod)
            end
        end

        self.activeMod = nil
        self._cachedAvailableMods = availableMods
    end,

	onClose = function(self)
		for _, mod in ipairs(self.gridView.children) do
			UiUnloadImage(mod.previewImage.path)
		end

        self.activeMod = nil
	end,

	onLogicUpdate = function(self)
		if GetBool("mods.pros_enabled") and InputPressed("mmb") and not IsRunningOnPC() then
			if ModViewer.MainWindow.modsType == ModsType.LOCAL then
				ModViewer.MainWindow.modsType = ModsType.PROS
			else
				ModViewer.MainWindow.modsType = ModsType.LOCAL
			end
			ModViewer:refreshGrid()
		end

        local selectedItem = self.gridView.selectedItem
        self.modDetails.visible = selectedItem ~= nil

		if selectedItem == nil then
			return
		else
            -- mark new selected item as selected
            -- and previous selected item as unselected
            if self.activeMod == nil then
                selectedItem.selected = true
                self.activeMod = selectedItem
            elseif self.activeMod ~= nil and self.activeMod.id ~= selectedItem.id then
                self.activeMod.selected = false
                selectedItem.selected = true
                self.activeMod = selectedItem
            end
		end

		local details = ModViewer.getModDetails(self.activeMod)
        self:apply(ModViewer.getModDetailsViewState(details))

        -- process input actions
		if InputPressed("menu_accept") then
	 		if self.activeMod.playable then
				self.activeMod:play()
			elseif self.activeMod.override then
                self.activeMod:toggleActive()
			elseif self.activeMod.downloadable then
				Command("dlc.openstore", self.activeMod.id)
			end
	 	end

	 	if InputPressed("mmb") then	
	 		self.activeMod:showOptions()
	 	end
	end
}


function ModViewer.ModPreview(obj)
    local item = Ui.Frame
    {
        w = itemWidth,
        h = itemHeight,

        id = "",

        playable = false,
        enabled = false,
        override = false,
        hasOptions = false,
        tags = "",

        Ui.Image
        {
            w = itemWidth,
            h = itemHeight,

            id = "image",
            path = "common/mb_item_preview.png"
        },

        Ui.ImageBox
        {
            w = itemWidth,
            h = itemHeight,
            border = { width = 9, height = 0 },
            path = "common/gradient_with_rc_9.png",
            color = {1, 1, 1, 0.7}
        },

        Ui.Image
        {
            id = "highlight",
            path = "common/mb_item_selection.png",
        },

        Ui.Frame
        {
            w = 56,
            h = 56,

            id = "modStatus",

            Ui.Image
            {
                vAlign = Ui.ContentLayout.Vertical.Middle,
                hAlign = Ui.ContentLayout.Horizontal.Center,

                color = 0x100000099,
                path = "common/mb_action_btn_bg.png"
            },

            Ui.Image
            {
                id = "actionImg",

                vAlign = Ui.ContentLayout.Vertical.Middle,
                hAlign = Ui.ContentLayout.Horizontal.Center
            }
        },

        Ui.Text
        {
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Left,

            margin = { bottom = 10, left = 10},
            id = "title",
            font = { "bold.ttf", 20 },
            wrapWidth = itemTextWrapWidth
        },

        onCreate = function(self)
            self.previewImage = self:findById("image")
            self.enabled = GetBool("mods.available.".. self.id ..".active")
        end,

        onPreDraw = function(self)
            self.highlight.visible = self.selected
            self.title.color = self.selected and 0xFFFF7F or 0xFFFFFF

            self.actionImg.visible = true
            if self.playable then
                self.actionImg.path = "common/mb_action_btn_play.png"
            elseif self.override then
                if self.enabled then
                    self.actionImg.path = "common/mb_action_btn_active.png"
                else
                    self.actionImg.path = "common/mb_action_btn_subscribe.png"
                end
            else
                self.actionImg.visible = false
            end
        end,

        toggleActive = function(self)
            if not self.override then
                return
            end

            if self.enabled then
                self.enabled = false
                Command("mods.deactivate", self.id)
            else
                self.enabled = true
                Command("mods.activate", self.id)
            end
        end,

        play = function(self)
            if not self.playable then
                return
            end

            saveAndStartModLevel(self.id)
        end,

        showOptions = function(self)
            if not self.hasOptions then
                return
            end

            Command("mods.options", self.id)
        end
    }

    return item:new(obj)
end


function ModViewer.ProsModPreview(obj)
 	local item = ModViewer.ModPreview
 	{
        prosId = "",

        pros = true,
        subscribed = false,
        state = 0,

        Ui.Image
        {
            vAlign = Ui.ContentLayout.Vertical.Middle,
            hAlign = Ui.ContentLayout.Horizontal.Center,

            w = 100,
            h = 100,

            id = "spinner",
            path = "common/spinner.png",

            visible = false,

            onPreDraw = function(self)
                UiAlign("middle center")
                UiTranslate(50, 50)
                UiRotate(GetTime() * 100 % 360)
            end
        },

	 	onPreDraw = function(self)
	 		self.highlight.visible = self.selected
	 		self.title.color = self.selected and 0xFFFF7F or 0xFFFFFF

            -- update mod state
            local modInfo = UiGetModById(self.prosId)
            self.playable = modInfo.playable
            self.override = modInfo.override
            self.enabled = modInfo.enabled
            self.subscribed = modInfo.subscribed 
            self.hasOptions = modInfo.options
            self.state = modInfo.state
            self.performanceload = modInfo.performanceload

            self.actionImg.visible = true
	 		if self.playable then
	 			self.actionImg.path = "common/mb_action_btn_play.png"
 			elseif self.override then
 				if self.enabled then
 					self.actionImg.path = "common/mb_action_btn_active.png"
 				else
 					self.actionImg.path = "common/mb_action_btn_subscribe.png"
 				end
 			else
 				self.actionImg.visible = false
 			end

            self.modStatus.visible = self.subscribed

            local previewReady = UiProsIsPreviewReady(self.previewImage.path)
            self.previewImage.visible = previewReady
            self.spinner.visible = not previewReady
	 	end,

        subscribe = function(self)
            if self.subscribed then
                return
            end

            UiSubscribeToProsMod(self.prosId)
        end,

        unsubscribe = function(self)
            if not self.subscribed then
                return
            end

            UiUnsubscribeFromProsMod(self.prosId)
        end
	}

    item.spinner = item:findById("spinner")

	return item:new(obj)
end


function ModViewer.fetchMods()
    local mods = {}

    tableCombine(mods, ModViewer.fetchBuiltInMods())

    return mods
end


function ModViewer.fetchBuiltInMods()
    local builtInMods = {}

    -- show mods packs if they aren't installed
    tableAppendMany(builtInMods, ModViewer.fetchModPacks())

    local mods = tableFilter(
        UiGetModsList(),
        function(m)
            local isValid = (not m.character) or (m.character and (m.playable or m.override))
            return isValid
        end)

    table.sort(
        mods, 
        function(m1, m2)
            local title1 = m1.listname
            local title2 = m2.listname
            return title1 < title2
        end
        )

    local isBuiltIn = function(m)
        local isExpansion = tableContains(gExpansions, function(v) return v.level == m end)
        local isPros = startsWith(m, "pros-")
        -- hack for situation when usermods appears in 'mods.available.'
        local isUserMod = startsWith(m, "usermods")
        return not isExpansion and not isPros and not isUserMod
    end

    for modInfo in filter(mods, function(m) return isBuiltIn(m.id) end) do
        local mod = ModViewer.ModPreview
        {
            id = modInfo.id,
            title = { text = modInfo.listname },
            override = modInfo.override and not modInfo.playable,
            enabled = modInfo.active,
            playable = modInfo.playable,
            hasOptions = modInfo.options,
            tags = modInfo.tags
        }

        local previewImage = modInfo.previewimage
        if previewImage ~= "" then
            mod.previewImage.path = previewImage
        end

        table.insert(builtInMods, mod)
    end

    return builtInMods
end

ModViewer.ModPacks =
{
    { id = "builtin", name = "TITLE_BUILT-IN", preview = "" },
    { id = "UserMods1", name = "Mod Pack #1", preview = "common/modpack1.png" },
    { id = "UserMods2", name = "Mod Pack #2", preview = "common/modpack2.png" },
    { id = "UserMods3", name = "Mod Pack #3", preview = "common/modpack3.png" },
    { id = "UserMods4", name = "Mod Pack #4", preview = "common/modpack4.png" },
    { id = "UserMods5", name = "Mod Pack #5", preview = "common/modpack5.png" },
    { id = "UserMods6", name = "Mod Pack #6", preview = "common/modpack6.png" }
}


function ModViewer.fetchModPacks()
    return toCollection(ModViewer.ModPacks)
        :filter(function(p)
            local INSTALLED = 3
            return (GetInt("dlc.available." .. p.id) ~= INSTALLED) and (p.id ~= "builtin") 
        end)
        :transform(function(p)
            SetString("mods.available." .. p.id .. ".description", GetTranslatedStringByKey("UI_MOD_PACK_PROMO"))
            return ModViewer.ModPreview
            {
                id = p.id,
                title = { text = p.name },
                override = false,
                enabled = false,
                playable = false,
                downloadable = true,
                previewImage = { path = p.preview }
            }
        end)
        :toArray()
end


function ModViewer.getModDetails(mod)
    if mod.pros then
        local info = UiSelectedProsModInfo()
        if info.id ~= mod.prosId then
            UiSelectProsMod(mod.prosId)
            info = UiSelectedProsModInfo()
        end

        -- overwrite some fields cause UiSelectedProsModInfo updates with delay
        info.pros = true
        info.title = info.name
        info.options = mod.hasOptions
        info.playable = mod.playable
        info.override = mod.override
        info.enabled = mod.enabled
        info.subscribed = mod.subscribed
        info.state = mod.state
        info.performanceload = mod.performanceload

        return info
    elseif mod.downloadable then
        local info = {}
        info.downloadable = true
        info.title = mod.title.text
        info.longDesc = GetString("mods.available." .. mod.id .. ".description")
        info.author = ""
        info.tags = ""
        info.options = false
        info.playable = false
        info.override = false
        info.enabled = false
        info.performanceload = mod.performanceload

        return info
    else
        local info = {}
        local modInfo =	UiGetModById(mod.id)

        info.title = mod.title.text
        info.author = modInfo.author
        info.tags = modInfo.tags
        info.longDesc = modInfo.description
        info.options = mod.hasOptions
        info.playable = mod.playable
        info.override = mod.override
        info.enabled = mod.enabled
        info.performanceload = modInfo.performanceload

        return info
    end
end


function ModViewer.getModDetailsViewState(modDetails)
    local state = {}

    local modReady = modDetails.state == ModSubscribeState.INSTALLED and modDetails.subscribed and modDetails.pros
    if modReady then
        state = 
        {
            buttonsBar = { visible = true },
            statusNote = { visible = false },
            unsubscribeBtn = { visible = true },
            subscribeBtn = { visible = false },
            playBtn = { visible = modDetails.playable },
            enableBtn = { visible = modDetails.override },
            optionsBtn = { visible = modDetails.options }
        }
    elseif not modDetails.subscribed and modDetails.pros then
        state = 
        {
            buttonsBar = { visible = true },
            statusNote = { visible = false },
            unsubscribeBtn = { visible = false },
            subscribeBtn = { visible = true },
            playBtn = { visible = modDetails.playable },
            enableBtn = { visible = modDetails.override },
            optionsBtn = { visible = modDetails.options }
        }
    elseif not modReady and modDetails.pros then
        state = 
        {
            buttonsBar = { visible = false },
            statusNote = { text = "Unknown state", visible = true }
        }

		if state.statusNote then
			if modDetails.state == ModSubscribeState.DOWNLOADING or modDetails.state == ModSubscribeState.NONE then
				state.statusNote.text = "Downloading..."
			elseif modDetails.state == ModSubscribeState.INSUFFICIENT_SPACE then
				state.statusNote.text = "No space"
			end
		end
    elseif not modDetails.pros then
        state = 
        {
            buttonsBar = { visible = true },
            statusNote = { visible = false },
            unsubscribeBtn = { visible = false },
            subscribeBtn = { visible = false },
            playBtn = { visible = modDetails.playable },
            enableBtn = { visible = modDetails.override },
            optionsBtn = { visible = modDetails.options }
        }
    end

    state.modTitle = { text = modDetails.title }

    local author = modDetails.author
    if author ~= "" then
        state.modAuthor = { visible = true, text = author }
    else
        state.modAuthor = { visible = false }
    end

    local tags = modDetails.tags or ""
    if tags ~= "" then
        state.modTags = { visible = true, text = GetTranslatedStringByKey("UI_TEXT_TAGS") .. " " .. tags }
    else
        state.modTags = { visible = false }
    end

    state.modDesc = { text = modDetails.longDesc }
    state.downloadBtn = { visible = modDetails.downloadable == true }

    if state.enableBtn then
        state.enableBtn.gpHint = "[[menu_accept;iconsize=42,42;color=255,255,255]]"
    end

    if modDetails.performanceload == "medium" then
        state.performanceLoad = { visible = true }
        state.performanceLoadAmount = { text =  GetTranslatedStringByKey("UI_MOD_PERFORMANCE_LOAD") .. " <fmt color=245,189,80,255>" ..
            GetTranslatedStringByKey("UI_BUTTON_MEDIUM") .. "</fmt>" }
        state.performanceLoadDesc = { text = "loc@UI_MOD_MEDIUM_PERFORMANCE_LOAD" }
    elseif modDetails.performanceload == "high" then
        state.performanceLoad = { visible = true }
        state.performanceLoadAmount = { text = GetTranslatedStringByKey("UI_MOD_PERFORMANCE_LOAD") .. " <fmt color=249,97,97,255>" ..
            GetTranslatedStringByKey("UI_BUTTON_HIGH") .. "</fmt>" }
        state.performanceLoadDesc = { text = "loc@UI_MOD_HIGH_PERFORMANCE_LOAD" }
    else
        state.performanceLoad = { visible = false }
    end

    return state
end


ModViewer.ModTag =
{
    Content = "loc@UI_BUTTON_CONTENT",
    Global = "loc@UI_BUTTON_GLOBAL",
    Spawn = "loc@SPAWN",
    Map = "loc@MAP",
    Gameplay = "loc@UI_GAMEPLAY",
    Asset = "loc@UI_ASSET",
    Vehicle = "loc@UI_VEHICLE",
    Tool = "loc@UI_TEXT_TOOL"
}


ModViewer.FilterItem = function(obj)
    local fi = Ui.Frame
    {
        tagFilter = false,
        packFilter = false,

        tag = nil,
        packId = nil,

        w = 405,
        h = 50,

        focused = false,
        focusable = true,

        Ui.Rect
        {
            cornerRadius = 4,
            resizeToParent = true,
            color = 0xD9D9D91E,
            visible = Ui.bind().parent.focused
        },

        Ui.Text
        {
            id = "filterLabel",
            vAlign = Ui.V.Middle,
            margin = { left = 14 },

            font = { "regular.ttf", 22 }
        },

        Teardown.CheckBox
        {
            id = "checkBox",

            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,

            margin = { right = 14 },

            highlighted = Ui.bind().parent.focused
        },

        onCreate = function(self)
            if self.tag then
                self.tagFilter = true
                self.filterLabel.text = self.tag
            elseif self.packId then
                self.packFilter = true
                local locKey = tableFirst(
                    ModViewer.ModPacks, 
                    function(p) return p.id == self.packId end).name

                if HasTranslationByKey(locKey) then
                    self.filterLabel.text = GetTranslatedStringByKey(locKey)
                else
                    self.filterLabel.text = locKey
                end
            end
        end,

        onPreDraw = function(self)
            if self.focused and InputPressed("menu_accept") then
                self.checkBox.checked = not self.checkBox.checked
            end
        end
    }

    return fi:new(obj)
end


ModViewer.FilterLabel = function(obj)
    local fl = Ui.Frame
    {
        label = "label",

        w = 405,
        h = 50,

        canSelect = function(self)
            return false
        end,

        Ui.Rect
        {
            vAlign = Ui.V.Bottom,
            margin = { bottom = 10 },
            w = Ui.bind().parent.w,
            h = 2,
            color = 0xD9D9D933
        },

        Ui.Text
        {
            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,

            margin = { bottom = 15 },

            id = "labelText",
            font = { "bold.ttf", 20 },
            text = Ui.bind().parent.label
        }
    }

    return fl:new(obj)
end


ModViewer.FilterWindow = Ui.Window
{
    w = 515,
    h = 680,

    ignoreNavigation = true,
    animator = { playTime = 0.25 },

    filterTags = {},
    filterPacks = {},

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
            h = 500,
            margin = { top = 100 },
            hAlign = Ui.H.Center,

            disableLegacyNav = true,

            focusedIdx = 0,
            focusedItem = {},

            onSelectionChanged = function(self, item)
                self.focusedItem.focused = false
                item.focused = true
                self.focusedItem = item
            end
        },

        Ui.HorizontalLayout
        {
            id = "gpHints",

            vAlign = Ui.V.Bottom,
            hAlign = Ui.H.Center,
            margin = { bottom = 15 },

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
                text = "loc@UI_BUTTON_RESET",
                action = "interact",

                onAction = function(self)
                    ModViewer.FilterWindow:reset()
                end
            },

            Teardown.GamePadHint
            {
                id = "gpClose",
                icon = Ui.ActionIcons["menu:menu_cancel"],
                text = "loc@UI_BUTTON_CLOSE"
            }
        }
    },

    onShow = function(self)      
        self.filtersList:reset()
    end,

    onClose = function(self)
        local tags = 
            toCollection(self.filtersList.children)
            :filter(function(it) return it.tagFilter and it.checkBox.checked end)
            :transform(function(it) return it.tag end)

        self.filterTags = tags:toArray()

        local packItems = 
            toCollection(self.filtersList.children)
            :filter(function(it) return it.packFilter and it.checkBox.checked end)

        self.filterPacks = packItems
            :transform(function(it) return it.packId end)
            :toArray()

        ModViewer.MainWindow:refreshGrid()

        local tagString = "loc@UI_EMPTY_FILTER"

        if tags:count() ~= 0 or packItems:count() ~= 0 then
            local tagStrs = tags
                :transform(function(t) return GetTranslatedStringByKey(t) end)
                :toArray()

            local packStrs = packItems
                :transform(function(it) return it.filterLabel.text end)
                :toArray()

            local strs = tableCombinedCopy(tagStrs, packStrs)
            tagString = 
                tableAccumulate(
                    strs,
                    function(acc, it) return acc .. ", " .. it end)
        end
        
        ModViewer.MainWindow.filterTags.text = tagString
    end,

    onPreDraw = function(self)
        local canvas = UiCanvasSize()

        self.x = canvas.w / 2 - self.w / 2
        self.y = canvas.h / 2 - self.h / 2
    end,

    reset = function(self)
        self.filterTags = {}
            tableForEach(
                self.filtersList.children, 
                function(it) 
                    if it.checkBox then
                        it.checkBox.checked = false 
                    end
                end)

        ModViewer.MainWindow.filterTags.text = "loc@UI_EMPTY_FILTER"
    end,

    updateFilters = function(self)
        self.filtersList:clear()
        self.filtersList:appendMany(
        {
            ModViewer.FilterLabel{ label = "loc@HOVER_CATEGORY" },
            ModViewer.FilterItem{ tag = ModViewer.ModTag.Map },
            ModViewer.FilterItem{ tag = ModViewer.ModTag.Gameplay },
            ModViewer.FilterItem{ tag = ModViewer.ModTag.Asset },
            ModViewer.FilterItem{ tag = ModViewer.ModTag.Vehicle },
            ModViewer.FilterItem{ tag = ModViewer.ModTag.Tool }
        })

        self.filtersList:append(ModViewer.FilterLabel{ label = "loc@UI_MOD_PACK" })
        self.filtersList:append(ModViewer.FilterItem{ packId = "builtin" })

        local DLC_INSTALLED = 3
        for p in iter(ModViewer.ModPacks) do
            if GetInt("dlc.available." .. p.id) == DLC_INSTALLED then
                self.filtersList:append(ModViewer.FilterItem{ packId = p.id })
            end
        end
    end
}
