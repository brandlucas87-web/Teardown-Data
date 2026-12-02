#include "components/buttons.lua"
#include "components/common_components.lua"
#include "game_types.lua"
#include "ui/debug.lua"
#include "components/create_session.lua"
#include "game.lua"

MultiplayerBrowser = {}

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

function resolveGameModeTitle(gameModeTitleOriginal, gameModeId)
	local knownName = GetString("gamemodes."..gameModeId..".name")
	
	if knownName ~= "" then
		return knownName
	end

	return gameModeTitleOriginal
end

local function isExportedMapId(mapId)
	return string.find(mapId, ".", 1, true) ~= nil
end

function resolveLevelName(levelModName, levelId, levelPath)
	local isHub = string.sub(levelId, 1, 3) == "hub"

	if isHub and string.find(levelPath, "hub_carib") then
		return "loc@TITLE_MURATORI_BEACH"
	elseif isHub and string.find(levelPath, "hub") then
		return "loc@TITLE_LCKELLE_TEARDOWN_SERVICES"
	elseif gMissions[levelId] then
		local level = gMissions[levelId].level

		if gLevels[level] and gLevels[level].title ~= "" then
			return gLevels[level].title
		end
	end

	local knownName = ""
	if isExportedMapId(levelId) then
		knownName = GetString("maps."..levelId..".name")
	else
		knownName = GetString("mods.available."..levelId..".listname")
	end

	if knownName ~= "" then
		return knownName
	end

	return levelModName
end

function resolveLevelOriginName(levelId)
	local dlcName = ""
	if string.sub(levelId, 1, 4) == "dlc-" then
		local dotIndex = string.find(levelId, ".", 1, true)
		if dotIndex ~= nil then
			dlcName = string.sub(levelId, 1, dotIndex - 1)
		else 
			return ""
		end
	else
		return ""
	end

	for i=1,#gExpansions do
		if gExpansions[i].level == dlcName then
			return gExpansions[i].name
		end
	end

	return ""
end

MultiplayerBrowser.MainWindow = Ui.Window
{
	w = 1632,
	h = 844,
    visible = Ui.bind():call(function(self) return MainMenu.getState() == MainMenu.State.Main end),
	blur = false,

	listRefreshState = NetSessionOpState.IDLE,
	joinByIdState = NetSessionOpState.IDLE,

    animator =
    {
        playTime = 0.25,
        curveType = Ui.AnimationCurves.Cosine,
    
        onAnimationUpdate = function(self, factor)
            UiTranslate(self.parent.w / 2, self.parent.h / 2)
            UiAlign("middle center")
            UiColorFilter(1, 1, 1, factor)
            UiScale(1, factor)
            UiWindow(self.parent.w, self.parent.h, self.parent.clip)
            UiAlign("top left")
            UiTranslateToWindowTopLeft()
        end,
    },

	selectedSession = { num = nil, data = { id = nil } },
	showSessionDetails = false,
	generateMockSessions = false,
	mockSessions = {},

	toggleSessionDetails = function (self)
		self.showSessionDetails = not self.showSessionDetails
		self:updateLayout()
	end,

	updateLayout = function (self)
		self.showSessionDetails = self.showSessionDetails and self.selectedSession.data.id ~= nil
	end,

	refreshSessions = function(self)
		self.selectedSession = { num = nil, data = { id = nil } }
		self.showSessionDetails = false

		local opStatus = NetSessionOpStatus()
		if opStatus ~= NetSessionOpStatusType.PENDING then
            local tbl = {}
            if MultiplayerBrowser.SteamFilterWindow.useSessionName then
                tbl = {sessionName = MultiplayerBrowser.SteamFilterWindow.searchText}
            elseif MultiplayerBrowser.SteamFilterWindow.useMapName then
                tbl = {mapName = MultiplayerBrowser.SteamFilterWindow.searchText}
            elseif MultiplayerBrowser.SteamFilterWindow.useGameModeName then
                tbl = {gameModeName = MultiplayerBrowser.SteamFilterWindow.searchText}
            end

            tbl.distanceFilter = MultiplayerBrowser.SteamFilterWindow.distanceFilter

			NetSessionListRefresh(tbl)
			MultiplayerBrowser.MainWindow.listRefreshState = NetSessionOpState.PENDING
		end

		MultiplayerBrowser.MainWindow.mockSessions = {}
		if MultiplayerBrowser.MainWindow.generateMockSessions and generateMockSessionData then
			for i = 1, 30, 1 do
				MultiplayerBrowser.MainWindow.mockSessions[#MultiplayerBrowser.MainWindow.mockSessions+1] = generateMockSessionData(i)
			end
		end
	end,

	Ui.Frame
	{
		resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 16,
            color = {0, 0, 0, 0.75}
        },

        Ui.Frame
        {
	        id = "debugFrame",
	        margin = { left = 10, top = 10 },

	        onCreate = function(self)
		        self.visible = not GetBool("game.deploy")
	        end,

	        Teardown.GenericButton
	        {
		        h = 30,
		        color = { 1, 1, 1, 1 },
		        fontSize = 20,
		        text = "Mock sessions",
	
		        onPressed = function ()
				    UiSound("common/click.ogg")
			        MultiplayerBrowser.MainWindow.generateMockSessions = not MultiplayerBrowser.MainWindow.generateMockSessions
		        end,
	
		        onPreDraw = function (self)
			        if MultiplayerBrowser.MainWindow.generateMockSessions then
				        UiColorFilter(1, 1, 0.5)
			        else
				        UiColorFilter(1, 1, 1, 0.5)
			        end
		        end
	        },
        },

        Ui.HorizontalLayout
        {
	        hAlign = Ui.ContentLayout.Horizontal.Left,
	        vAlign = Ui.ContentLayout.Vertical.Top,
            margin = { left = 20, top = 20 },

		    Ui.VerticalLayout
		    {
			    id = "windowContent",
			    hAlign = Ui.ContentLayout.Horizontal.Left,
			    alignment = Ui.ContentLayout.Horizontal.Left,
	            vAlign = Ui.ContentLayout.Vertical.Top,
			    padding = 0,

			    Ui.Text
			    {
			        hAlign = Ui.ContentLayout.Horizontal.Center,
				    margin = { left = 0, top = 4 },
				    font = { "bold.ttf", 30 },
				    text = "loc@UI_SESSION_BROWSER_TITLE",
			    },

			    Ui.Frame
			    {
				    w = 1202,
				    h = 40,
				    margin = { left = 0, top = 24 },

					Ui.TextInput
					{
						id = "searchInput",
						w = 400,
						h = 40,
			
				        vAlign = Ui.ContentLayout.Vertical.Top,
				        hAlign = Ui.ContentLayout.Horizontal.Left,
			
						font = { "regular.ttf", 20 },
						placeholder = { text = "loc@UI_SESSION_BROWSER_SEARCH_PLACEHOLDER", margin = { left = 48 } },
						keyBoardShortcut = "extra0",
			
						background = Ui.Frame
						{
							resizeToParent = true,
			
                            --Ui.Rect
                            --{
                            --    resizeToParent = true,
                            --    cornerRadius = 6,
                            --    color = {1, 1, 1, 0.15},
                            --},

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
								margin = { left = 9, top = 6 },
								path = "data/ui/common/search_ico.png",
								color = { 1, 1, 1, 0.5 },
						        w = 28,
						        h = 28,
							},
						},
			
						input = 
						{ 
							w = 320,
							h = 26,
							margin = { left = 48 }
						},
			
						onTextUpdated = function(self)
							MultiplayerBrowser.MainWindow.windowContent:reload()
						end,

                        onPreDraw = function(self)
                            local color = self.drawState.hovered and 0xFFFF7FFF or (self:empty() and 0x878787FF or 0xE7E7E7FF)
                            self.background.outline.color = color
                            self.background.image.color = color
                            self.placeholder.color = color
                        end,
					},

				    Ui.HorizontalLayout
				    {
					    hAlign = Ui.ContentLayout.Horizontal.Right,

                        Ui.Frame
                        {
                            id = "filterframe",
                            w = 170,
                            h = 40,

                            Ui.Rect
                            {
                                id = "background",
                                resizeToParent = true,
                                color = {0, 0, 0, 0.2},
                                cornerRadius = 6,
                            },

                            Ui.RectOutline
                            {
                                id = "outline",
                                resizeToParent = true,
                                color = 0x878787,
                                cornerRadius = 6,
                                thickness = 1.5,
                            },

                            Ui.HorizontalLayout
                            {
                                hAlign = Ui.H.Center,
                                vAlign = Ui.V.Middle,

                                Ui.Image
                                {
                                    id = "symbol",
                                    w = 22,
                                    h = 22,
                                    margin = {right = 6},
                                    color = 0x878787,
                                    path = "common/filter_ico.png",
                                },

                                Ui.Text
                                {
                                    id = "textfield",
                                    hAlign = Ui.H.Center,
                                    vAlign = Ui.V.Middle,
                                    font = { "medium.ttf", 22 },
                                    color = 0x878787,
                                    text = "loc@UI_TEXT_FILTER"
                                },
                            },

                            onPreDraw = function(self)
                                local inUse = MultiplayerBrowser.SteamFilterWindow.searchText ~= "" or MultiplayerBrowser.SteamFilterWindow.distanceFilter > 0
                                self.textfield.color = self.drawState.hovered and 0xFFFF7F or 0xE7E7E7
                                self.symbol.color = self.drawState.hovered and 0xFFFF7F or (inUse and 0xE7E7E7 or 0x878787)
                                self.outline.color = self.textfield.color
                                self.background.color = self.drawState.hovered and {0, 0, 0, 0.1} or {0, 0, 0, 0.20}
                            end,

                            onPressed = function()
		                        UiSound("common/click.ogg")
                                MultiplayerBrowser.SteamFilterWindow:show()
                            end,
                        },

			            Teardown.GenericButton
			            {
				            id = "refreshFrame",
				            margin = { left = 10 },
                            w = 170,
				            h = 40,
				            color = 0xE7E7E7,
				            fontSize = 27,
                            textColor = 0xE7E7E7,
                            text = "[[common/refresh_ico.png;iconsize=24,24]]".." "..GetTranslatedStringByKey("UI_SESSION_BROWSER_REFRESH_BUTTON"),

				            onPressed = function()
				                UiSound("common/click.ogg")
				                MultiplayerBrowser.MainWindow:refreshSessions()
				            end,

                            onPreDraw = function(self)
                                self.text = "[[common/refresh_ico.png;iconsize=24,24]]".." "..GetTranslatedStringByKey("UI_SESSION_BROWSER_REFRESH_BUTTON")
                            end,
			            },
			        },
			    },

			    Ui.HorizontalLayout
			    {
				    hAlign = Ui.ContentLayout.Horizontal.Left,

			        Ui.Frame
			        {
				        w = 1202,
				        h = 40,
				        margin = { left = 0, top = 6 },

		                Ui.ImageBox
		                {
			                resizeToParent = true,

			                path = "common/box-top-9.png",
			                border = { width = 9, height = 9 },
			                color = {1, 1, 1, 0.2},
		                },

			            Ui.HorizontalLayout
			            {
                            id = "columnHeader",
				            hAlign = Ui.ContentLayout.Horizontal.Left,
				            vAlign = Ui.ContentLayout.Vertical.Top,
				            padding = 0,
				            margin = {left = 3, top = 0},

				            onCreate = function(self)
					            local createColumnHeader = function (width, height, sortingColumn, id)
						            local frame = Ui.Frame
						            {
							            id = id,
							            w = width,
							            h = height,

							            onPressed = function(self)
                                            UiSound("terminal/message-select.ogg")
								            if MultiplayerBrowser.FilterSettings.sortingField == sortingColumn then
									            MultiplayerBrowser.FilterSettings.isDescendingSort = not MultiplayerBrowser.FilterSettings.isDescendingSort
								            else
									            MultiplayerBrowser.FilterSettings.isDescendingSort = true
								            end
								            MultiplayerBrowser.FilterSettings.sortingField = sortingColumn
								            MultiplayerBrowser.MainWindow.windowContent:reload()
							            end,

							            onPreDraw = function (self)
								            if self.drawState.hovered then
									            UiColorFilter(1, 1, 0.5, 1)
								            elseif MultiplayerBrowser.FilterSettings.sortingField == sortingColumn then
									            UiColorFilter(1, 1, 1, 1)
								            else
									            UiColorFilter(1, 1, 1, 0.7)
								            end
		
								            --if InputPressed("menu_accept") and self.drawState.hovered then
									        --    self:onPressed()
								            --end
                                            local bg = self:findById("background")
                                            bg.visible = self.drawState.hovered

								            if MultiplayerBrowser.FilterSettings.sortingField == sortingColumn then
									            if MultiplayerBrowser.FilterSettings.isDescendingSort then
										            self.sortingIcon.path = "menu/multiplayer/sorting_desc.png"
									            else
										            self.sortingIcon.path = "menu/multiplayer/sorting_asc.png"
									            end
								            else
									            self.sortingIcon.path = "menu/multiplayer/sorting_off.png"
								            end
							            end,
		
								        Ui.Rect
                                        {
									        id = "background",
                                            w = width,
                                            h = height+2,
                                            margin = {top = 3},
                                            color = {0, 0, 0, 0.3},
                                            cornerRadius = 6,
                                        },

							            Ui.HorizontalLayout
							            {
								            hAlign = Ui.ContentLayout.Horizontal.Left,
		
								            Ui.Image
								            {
									            id = "sortingIcon",
									            w = 28,
									            h = 38,
                                                color = {1,1,1},
			
									            path = "menu/multiplayer/sorting_off.png",
								            },
			
								            Ui.Text
								            {
                                                vAlign = Ui.V.Middle,
									            font = { "medium.ttf", 18 },
									            text = sortingColumn.label,
									            color = 0xFFFFFFFF,
                                                uniformHeight = true,
                                                truncateWidth = width-25,
								            },
							            },
						            }

						            return frame
					            end

					            self:append(createColumnHeader(300, 32, MultiplayerBrowser.SortingType.Name, "sessionNameHeader"))
					            self:append(createColumnHeader(98, 32, MultiplayerBrowser.SortingType.Players, "playersHeader"))
					            self:append(createColumnHeader(220, 32, MultiplayerBrowser.SortingType.Level, "levelHeader"))
					            self:append(createColumnHeader(270, 32, MultiplayerBrowser.SortingType.GameMode, "gameModeHeader"))
					            self:append(createColumnHeader(160, 32, MultiplayerBrowser.SortingType.Download, "downloadHeader"))
					            self:append(createColumnHeader(148, 32, MultiplayerBrowser.SortingType.Connection, "connectionHeader"))
				            end,
				        },
				    },
			    },

			    Ui.HorizontalLayout
			    {
				    hAlign = Ui.ContentLayout.Horizontal.Left,

			        Ui.Frame
			        {
				        w = 1202,
				        h = 598,
				        margin = {left = 0, top = 4},

				        Ui.Rect
				        {
				            w = 1180,
				            h = 598,
					        color = {1, 1, 1, 0.10},
					        cornerRadius = 0,
				        },

				        Ui.VerticalList
				        {
					        id = "sessionsList",
					        margin = { top = 0, left = 0 },
					        w = 1180,
					        h = 598,

					        selectedIdx = 1,
		                    state = 
		                    {
			                    itemsPadding = 0,
			                    scrollbarOffset = 4,
                                forceShowScrollbar = true,

			                    background = 
			                    {
				                    w = 18,
				                    h = 598,
				                    color = {1, 1, 1, 0.15},
				                    cornerRadius = 4,

			                        draw = function(self)
			                            UiPush()
		        	                        UiColor(unpack(self.color))
			                                UiRoundedRect(self.w, self.h, self.cornerRadius)
			                            UiPop()

			                            UiPush()
			                                UiTranslate(4, 4)
		        	                        UiColor(0, 0, 0, 0.4)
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
				        },
			        },
			    },

			    reload = function(self)
				    local sessionsList = self:findById("sessionsList")
				    self.sessionsList = sessionsList
				    self.sessionsList:clear()
				    self.sessionsList.state:reset()

				    local sessionCount = NetSessionListGetCount()
				    local sessions = {}

				    local containsSelectedSession = false
				    for i = 1, sessionCount do
					    local session = NetSessionListGetAt(i)
                        session.name = CreateSession.TagManager:getName(session.name, session.ownerName)
                        session.resolvedLevelName = GetTranslatedStringByKey(resolveLevelName(session.levelModName, session.levelId, session.levelPath))
                        session.resolvedLevelOrigin = GetTranslatedStringByKey(resolveLevelOriginName(session.levelId))
						session.resolvedGameMode = resolveGameModeTitle(session.gameModeTitleOriginal, session.gameModeId)
					    session.level = session.level ~= "" and session.level or "-"
					    sessions[#sessions+1] = session
					    containsSelectedSession = containsSelectedSession or MultiplayerBrowser.MainWindow.selectedSession.data.id == session.id
				    end

				    if MultiplayerBrowser.MainWindow.generateMockSessions then
					    for i = 1, #MultiplayerBrowser.MainWindow.mockSessions do
					        local session = MultiplayerBrowser.MainWindow.mockSessions[i]
                            session.name = CreateSession.TagManager:getName(session.name, session.ownerName)
                            session.resolvedLevelName = session.levelModName
                            session.resolvedLevelOrigin = ""
                            session.resolvedGameMode = session.gameModeTitleOriginal
						    sessions[#sessions+1] = session
						    containsSelectedSession = containsSelectedSession or MultiplayerBrowser.MainWindow.selectedSession.data.id == session.id
					    end
				    end

				    if not containsSelectedSession and #sessions > 0 then
					    MultiplayerBrowser.MainWindow.selectedSession.data = { id = nil }
					    MultiplayerBrowser.MainWindow.selectedSession.num = 0
				    end

				    -- Sorting
				    local sortingFunc = nil
				    sortingFunc = function(m1, m2)
					    local sessionA = m1[MultiplayerBrowser.FilterSettings.sortingField.field]
					    local sessionB = m2[MultiplayerBrowser.FilterSettings.sortingField.field]
					    if MultiplayerBrowser.FilterSettings.isDescendingSort then
						    return string.lower(sessionA) < string.lower(sessionB)
					    else
						    return string.lower(sessionA) > string.lower(sessionB)
					    end
				    end

				    if MultiplayerBrowser.FilterSettings.sortingField == MultiplayerBrowser.SortingType.Connection then
					    sortingFunc = function(m1, m2)
					        if MultiplayerBrowser.FilterSettings.isDescendingSort then
						        return m1.ping < m2.ping
					        else
						        return m1.ping > m2.ping
					        end
					    end
				    end

				    if MultiplayerBrowser.FilterSettings.sortingField == MultiplayerBrowser.SortingType.Download then
					    sortingFunc = function(m1, m2)
					        if MultiplayerBrowser.FilterSettings.isDescendingSort then
						        return m1.download < m2.download
					        else
						        return m1.download > m2.download
					        end
					    end
				    end

				    if MultiplayerBrowser.FilterSettings.sortingField == MultiplayerBrowser.SortingType.Players then
					    sortingFunc = function(m1, m2)
					        if MultiplayerBrowser.FilterSettings.isDescendingSort then
						        return m1.players < m2.players
					        else
						        return m1.players > m2.players
					        end
					    end
				    end

				    if sortingFunc then
					    table.sort(sessions, sortingFunc)
				    end

				    -- Filtering
				    if MultiplayerBrowser.MainWindow.searchInput:getText() ~= "" then
					    sessions = tableFilter(
						    sessions,
						    function(it)
							    return string.find(it.name, MultiplayerBrowser.MainWindow.searchInput:getText()) ~= nil
						    end
					    )
				    end

				    --local inviteStr = MultiplayerBrowser.MainWindow:findById("inviteSearch"):getText()
				    --if #inviteStr == 5 then
				    --	sessions = tableFilter(sessions, function(it) return string.upper(it.inviteCode) == inviteStr end)
				    --end
				
				    for i = 1, #sessions do
					    local session = sessions[i]

					    --if #inviteStr == 5 then
					    --	MultiplayerBrowser.MainWindow.selectedSession.num = i
					    --	MultiplayerBrowser.MainWindow.selectedSession.data = session 
					    --end

					    local connectionColor = 0xF25630
					    if session.ping < 60 then
					        connectionColor = 0x94FF51
					    elseif session.ping < 100 then
					        connectionColor = 0xFFC422
					    end

					    local frame = Ui.Frame
					    {
						    w = 1202,
						    h = 32,
						    lastTimePressed = 0,

						    onPreDraw = function (self)
							    if MultiplayerBrowser.MainWindow.selectedSession.data.id == session.id then
								    UiPush()
									    UiColor(1, 1, 1, 0.25)
									    UiRect(self.w, self.h)
								    UiPop()
								    UiColorFilter(1, 1, 0.5, 1)
							    elseif self.drawState.hovered then
								    UiPush()
									    UiColor(0, 0, 0, 0.15)
									    UiRect(self.w, self.h)
								    UiPop()
								    UiColorFilter(1, 1, 0.5, 1)
							    else
								    UiColorFilter(1, 1, 1, 1)
							    end
						    end,

						    onPressed = function (self)
		                        UiSound("common/click.ogg")
							    MultiplayerBrowser.MainWindow.selectedSession.num = i
							    MultiplayerBrowser.MainWindow.selectedSession.data = session

							    local dt = GetTime() - self.lastTimePressed
							    local doubleClickMaxDelay = 0.5
							    if self.lastTimePressed > 0 and dt < doubleClickMaxDelay then
			                        MultiplayerBrowser.MainWindow.joinSessionBtn:onPressed()
								    self.lastTimePressed = 0
							    else
								    self.lastTimePressed = GetTime()
							    end
						    end,

						    Ui.HorizontalLayout
						    {
							    hAlign = Ui.ContentLayout.Horizontal.Left,

                                Ui.ScrollText
                                {
                                    w = 280,
                                    h = 32,
								    margin = {top = 6, left = 31},

                                    onCreate = function(self)
                                        local t = self:findById("txt")
                                        t.font = { "regular.ttf", 18 }
							            t.uniformHeight = true
                                    end,

                                    onPreDraw = function(self)
                                        self.txt.text = session.name
                                        self:update()
                                    end
                                },

							    Ui.Frame
							    {
								    w = 98,
								    h = 32,
                            
						            Ui.HorizontalLayout
						            {
							        hAlign = Ui.ContentLayout.Horizontal.Right,
								    Ui.Text
								    {
									    font = { "regular.ttf", 18 },
									    text = tostring(session.players).."/"..tostring(session.maxPlayers),
									    margin = {top = 6, right = 8},
							            uniformHeight = true,
								    },
								    },
							    },

							    Ui.Frame
							    {
								    id = "level",
								    w = 220,
								    h = 32,

								    Ui.Text
								    {
									    font = { "regular.ttf", 18 },
									    text = session.resolvedLevelName,
									    margin = {top = 6, left = 31},
							            uniformHeight = true,
                                        truncateWidth = 220-20,
								    },
							    },

							    Ui.Frame
							    {
								    id = "gameMode",
								    w = 270,
								    h = 32,

								    Ui.Text
								    {
									    font = { "regular.ttf", 18 },
									    text = session.resolvedGameMode,
									    margin = {top = 6, left = 31},
							            uniformHeight = true,
                                        truncateWidth = 270-20,
								    },
							    },

							    Ui.Frame
							    {
								    id = "download",
								    w = 160,
								    h = 32,

						            Ui.HorizontalLayout
						            {
							        hAlign = Ui.ContentLayout.Horizontal.Right,
								    Ui.Text
								    {
									    font = { "regular.ttf", 18 },
									    text = string.format("%.1f MB", session.download / (1024 * 1024)),
									    margin = {top = 6, right = 8},
							            uniformHeight = true,
								    },
								    },
							    },

							    Ui.Frame
							    {
								    w = 110,
								    h = 32,
								    margin = {left = 20},

						            Ui.HorizontalLayout
						            {
							            hAlign = Ui.ContentLayout.Horizontal.Right,
								        Ui.Text
								        {
									        font = { "regular.ttf", 18 },
									        text = tostring(session.ping),
									        --margin = {top = 8, left = 53},
									        margin = {top = 8, right = 10},
								        },

								        Ui.Image
								        {
									        w = 16,
									        h = 16,
									        --margin = {top = 7, left = 27+10},
									        margin = {top = 7, right = 16},
									        path = "common/dot.png",
                                            color = connectionColor,
								        },
								    },
							    },
						    }
					    }
					    self.sessionsList:append(frame)
				    end

                    MultiplayerBrowser.MainWindow.navMgr:initList(self.sessionsList, nil, nil, false, true)
				    MultiplayerBrowser.MainWindow:updateLayout()
			    end,

	            Ui.Frame
                {
                    w = 1202,
                    h = 38,
				    margin = { top = 20 },

			        Teardown.GenericButton
			        {
				        id = "createButton",
                        w = 250,
				        h = 38,
				        color = { 1, 1, 1, 1 },
				        fontSize = 27,
                        fillColor = rgbPack(143,223,168,102), --8FDFA8 40%
                        textColor = {1, 1, 1, 1},
				        text = "[[menu/multiplayer/plus_ico.png;iconsize=24,24]]  "..GetTranslatedStringByKey("UI_SESSION_BROWSER_CREATE_SESSION_BUTTON"),

				        onPressed = function ()
				            UiSound("common/click.ogg")
				            CreateSession:show()
				        end,

                        onPreDraw = function(self)
				            self.text = "[[menu/multiplayer/plus_ico.png;iconsize=24,24]]  "..GetTranslatedStringByKey("UI_SESSION_BROWSER_CREATE_SESSION_BUTTON")
                        end,
			        },

	                Ui.Frame
                    {
                        adaptSize = Ui.Adapt.Width,
				        hAlign = Ui.ContentLayout.Horizontal.Right,

					    Ui.HorizontalLayout
                        {
			                Ui.TextInput
			                {
				                id = "inviteSearch",
				                w = 270,
				                h = 38,

				                vAlign = Ui.ContentLayout.Vertical.Top,
				                margin = { right = 10 },
			
			                    font = { "regular.ttf", 20 },
				                color = 0x878787,
				                placeholder = { text = GetTranslatedStringByKey("UI_SESSION_BROWSER_INVITE_CODE_PLACEHOLDER"), truncateWidth = 250 },
				                keyBoardShortcut = "extra0",

				                background = Ui.Frame
				                {
					                resizeToParent = true,

                                    Ui.RectOutline
                                    {
                                        id = "outline",
                                        resizeToParent = true,
                                        thickness = 2,
                                        cornerRadius = 6,
                                        color = 0x878787,
                                    },
				                },

				                input = 
				                { 
					                w = 250,
					                h = 26,
					                margin = { left = 8 },
                                    maxLength = 5,
				                },

				                onTextUpdated = function(self)
						            local str = self:getText()
						            if #str == 5 then
                                        str = string.upper(str)
							            self:setText(str)
						            end
				                end,

                                onPreDraw = function(self)
                                    local color = self.drawState.hovered and {1, 1, 0.5, 1} or (self:empty() and 0x878787FF or 0xE7E7E7FF)
                                    self.color = color
                                    self.background.outline.color = color
                                    self.placeholder.color = color
				                    self.placeholder.text = GetTranslatedStringByKey("UI_SESSION_BROWSER_INVITE_CODE_PLACEHOLDER")
                                end,
			                },

			                Teardown.GenericButton
			                {
				                id = "inviteSearchFind",
                                w = 83,
				                h = 38,
				                color = 0xFFFFFF,
				                text = "loc@UI_SESSION_BROWSER_FIND_TEXT",

				                disabled = Ui.bind():call(function(self)
	                                local search = self.parent:findById("inviteSearch")
                                    local str = search ~= nil and search:getText() or ""
					                return #str ~= 5
				                end),

				                onPressed = function(self)
				                    UiSound("common/click.ogg")
	                                local search = self.parent:findById("inviteSearch")
                                    if search ~= nil then
					                    NetSessionJoinByCode(search:getText())
                                        self.parent.inviteSearch:setText("")
                                    end
				                end,
			                },
			            },
                    },
                },
		    },

		    Ui.VerticalLayout
		    {
	            Ui.Frame
	            {
                    id = "detailsView",
		            w = 370,
		            h = 802,
		            margin = { left = 20, top = 0 },
                    visible = false,
    
		            Ui.Rect
		            {
			            resizeToParent = true,
			            color = {1, 1, 1, 0.10},
			            cornerRadius = 9,
		            },
    
                    Ui.VerticalLayout
		            {
					    id = "mainContent",
			            hAlign = Ui.ContentLayout.Horizontal.Left,
			            margin = { left = 10, top = 10 },

					    Ui.Object:new
					    {
						    id = "itemImage",
						    w = 350,
						    h = 200,
						    image = "",

						    draw = function(self)
							    UiPush()
                                    if self.image ~= "" then
									    UiColor(1, 1, 1, 1)
                                        UiFillImage(self.image)
                                        UiRoundedRect(350, 200, 6)
                                    end
							    UiPop()
						    end,
					    },

					    Ui.VerticalLayout
					    {
						    margin = { top = 15 },

						    Ui.Text
						    {
							    id = "title",
							    text = "",
							    font = { "bold.ttf", 22 },
							    color = 0xFFFF7F,
							    uniformHeight = true,
                                --truncateWidth = 350,
                                wrapWidth = 350
						    },

						    Ui.HorizontalLayout
						    {
							    hAlign = Ui.ContentLayout.Horizontal.Left,
						        margin = { top = 9 },

						        Ui.Text
						        {
							        text = "Host: ",
						            font = { "medium.ttf", 20 },
						            color = 0xACACAC,
							        uniformHeight = true,
						        },

						        Ui.Text
						        {
							        id = "host",
							        text = "",
						            font = { "medium.ttf", 20 },
						            color = 0xFFFFFF,
							        truncateWidth = 300,
							        uniformHeight = true,
						        },
                            },

						    Ui.Text
						    {
							    id = "members",
						        margin = { top = 4 },
						        font = { "medium.ttf", 20 },
						        color = 0xFFFFFF,
							    truncateWidth = 300,
							    uniformHeight = true,
						    },

						    Ui.Rect
                            {
						        margin = { top = 12, bottom = 14 },
							    color = 0x878787,
                                w = 350,
                                h = 2,
                            },

						    Ui.ScrollableArea
						    {
							    id = "descriptionArea",
							    w = 333,
							    h = 412,

						        Ui.VerticalLayout
                                {
							        Ui.Frame
							        {
                                        w = 322,
                                        h = 24,
							            Ui.Text
							            {
								            id = "modsTitle",
						                    margin = { top = 0 },
								            text = "",
								            color = 0xACACAC,
								            font = { "medium.ttf", 20 },
							            },
							        },

							        Ui.Text
							        {
								        id = "mods",
						                margin = { top = 8 },
								        text = "",
								        color = {1, 1, 1, 1},
								        font = { "medium.ttf", 18 },
							            wrapWidth = 340,
							        },
                                },
						    },

						    Ui.Rect
                            {
						        margin = { top = 14, bottom = 10 },
							    color = 0x878787,
                                w = 350,
                                h = 2,
                            },

			                Teardown.GenericButton
			                {
				                id = "joinSessionBtn",
				                w = 170,
				                h = 38,
				                margin = {top = 0, left = 100},
				                text = "loc@UI_BUTTON_JOIN",
				                fontSize = 24,
						        color = {1, 1, 1, 1},
                                fillColor = rgbPack(143,223,168,102),
                                textColor = {1, 1, 1, 1},


                                onPreDraw = function(self)
                                    local text = GetTranslatedStringByKey("loc@UI_BUTTON_JOIN")
                                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                                        self.text = text.."  [[menu:menu_accept;iconsize=32,32]]"
                                    else
                                        self.text = text
                                    end
                                end,

				                onPressed = function(self)
				                    UiSound("common/click.ogg")
                                    if MainMenu.getState() ~= MainMenu.State.Avatar and not isCharacterValid() then
                                        clearSelectedCharacter()
                                        local dialog = MultiplayerBrowser.InformationDialog
                                        dialog.warningNote.text = "loc@UI_DIALOG_SWITCH_CHARACTER_TITLE"
                                        dialog.warningDetails.text = "loc@UI_DIALOG_SWITCH_CHARACTER_TEXT"
                                        dialog.warningDetails.linesAlignment = Ui.TextAlignment.Left
                                        dialog.warningIcon.visible = false
                                        dialog.cancelButton.visible = false
                                        dialog.acceptButton.text = "loc@UI_BUTTON_OK"
                                        dialog.acceptButton.color = {1,1,1,1}
                                        dialog.acceptButton.textColor = {1,1,1,1}
                                        dialog.onAccept = function(self)
                                            self:hide()
                                            MainMenu.transitToState(MainMenu.State.Avatar)
                                        end
                                        dialog:show()
					                elseif MultiplayerBrowser.MainWindow.selectedSession.data.id ~= nil then
						                local opStatus = NetSessionOpStatus()
						                if opStatus ~= NetSessionOpStatusType.PENDING then
							                NetSessionJoinById(MultiplayerBrowser.MainWindow.selectedSession.data.id)
							                MultiplayerBrowser.MainWindow.joinByIdState = NetSessionOpState.PENDING
						                end
					                end
				                end,
			                },

                            onPreDraw = function(self)
                                local area = self:findById("descriptionArea")
                                area.h = 0
                                self._lastSizeUpdate = -1
                                local _, hh = self:getSize()
                                self._lastSizeUpdate = -1
                                area.h = 567 - hh
                                self:getSize()
                            end,
				        },
				    },

                    onCreate = function(self)
	                    self.itemImage = self:findById("itemImage")
	                    self.title = self:findById("title")
	                    self.host = self:findById("host")
	                    self.modsTitle = self:findById("modsTitle")
	                    self.mods = self:findById("mods")
	                    self.members = self:findById("members")

	                    self.mainContent = self:findById("mainContent")
	                    self.descriptionArea = self:findById("descriptionArea")

	                    self.animator = Ui.CreateAnimator()
                        self.animator.playTime = 0.25
                        self.animator.curveType = Ui.AnimationCurves.Cosine
                    end,

                    onPreDraw = function(self)
			            UiScale(self.animator.factor, 1)

                        local session = MultiplayerBrowser.MainWindow.selectedSession.data
	                    if session == nil or session.id == nil then
		                    return
	                    end

                        local membersCount = session.members and #session.members or 0
                        self.members.text = ""
                        for i = 1, membersCount do
                            if not session.members[i].isLeader then
                                self.members.text = self.members.text..session.members[i].name
                                if i < membersCount then
                                    self.members.text = self.members.text.."\n"
                                end
                            end
                        end
                        self.members.visible = self.members.text ~= ""

					    self.title.text = session.name
                        self.host.text = session.ownerName
                        self.mods.text = ""
				        local modsCount = session.mods and #session.mods or 0
					    for i = 0, modsCount do

							local mod = nil
							if i > 0 then
								mod = session.mods[i].name
							else
								if session.resolvedLevelOrigin ~= "" then
									mod = session.resolvedLevelOrigin
								else
									mod = session.resolvedLevelName
								end
							end

                            self.mods.text = self.mods.text..mod
                            if i < modsCount then
                                self.mods.text = self.mods.text.."\n"
                            end
                        end
                        modsCount = session.resolvedLevelName ~= "" and modsCount + 1 or modsCount
                        self.modsTitle.text = string.format("Mod list(%i)", modsCount)

                        local levelId = session.levelId
                        local previewPath = isExportedMapId(levelId) and GetString("maps."..levelId..".preview") or GetString("mods.available."..levelId..".previewimage")
                        self.itemImage.image = previewPath ~= "" and previewPath or "common/default_preview.jpg"
                    end,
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
    },

    Ui.Frame
    {
        id = "hintFrame",
        w = 100,
        h = 54,
        margin = {left = 0, top = 0},

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 9,
            color = {0, 0, 0, 0.75},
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
                    self.text = object ~= nil and "Exit List" or "loc@UI_BUTTON_BACK"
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
            id = "gpHints",
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,
            margin = { right = 20 },
            alignment = Ui.V.Middle,
            padding = 20,

            Teardown.GamePadHint
            {
                id = "selectItem",
                icon = Ui.ActionIcons["menu:menu_accept"],
                text = "loc@UI_BUTTON_JOIN",
            },
        },
    },

    navMgr = UiCreateNavigator{},

    setupNavigation = function(self)
		self.navMgr.window = self
        local windowContent = self:findById("windowContent")

        local search        = windowContent:findById("searchInput")
        local refresh       = windowContent:findById("refreshFrame")
        local columns       = windowContent:findById("columnHeader")
        local create        = windowContent:findById("createButton")
        local invite        = windowContent:findById("inviteSearch")
        local inviteFind    = windowContent:findById("inviteSearchFind")
        local filterframe   = windowContent:findById("filterframe")
        local sessionsList  = windowContent:findById("sessionsList")
		local joinBtn       = self:findById("joinSessionBtn")

        self.navMgr:addObject(search, nil, filterframe, nil, columns.children[1], nil, nil)
        self.navMgr:addObject(filterframe, search, refresh, nil, columns.children[4], nil, nil)
        self.navMgr:addObject(refresh, filterframe, joinBtn, nil, columns.children[5], nil, nil)

        self.navMgr:addObject(columns.children[1], nil                , columns.children[2], search, sessionsList, nil, nil)
        self.navMgr:addObject(columns.children[2], columns.children[1], columns.children[3], search, sessionsList, nil, nil)
        self.navMgr:addObject(columns.children[3], columns.children[2], columns.children[4], search, sessionsList, nil, nil)
        self.navMgr:addObject(columns.children[4], columns.children[3], columns.children[5], search, sessionsList, nil, nil)
        self.navMgr:addObject(columns.children[5], columns.children[4], columns.children[6], search, sessionsList, nil, nil)
        self.navMgr:addObject(columns.children[6], columns.children[5], nil                , search, sessionsList, nil, nil)

        local sessionsNode = self.navMgr:addObject(sessionsList, nil, joinBtn, columns.children[1], create, nil, nil)
        sessionsNode.drawFrame = true

        self.navMgr:addObject(create, nil, invite, sessionsList, nil, nil, nil)
        self.navMgr:addObject(invite, create, inviteFind, sessionsList, nil, nil, nil)
        self.navMgr:addObject(inviteFind, invite, joinBtn, sessionsList, nil, nil, nil)
        self.navMgr:addObject(joinBtn, inviteFind, nil, sessionsList, nil, nil, nil)

        self.navMgr:setCur(self.navMgr:getNode(search))
        self.navMgr.restoreNode = self.navMgr:getNode(search)
    end,

	onLogicUpdate = function (self)
		if InputPressed("menu_accept") then
			MultiplayerBrowser.MainWindow.joinSessionBtn:onPressed()
		end

        self.allowHide = self.navMgr.disabled or self.navMgr.curNode.parent == nil
	end,

	onShow = function(self)
        CreateSession.TagManager:init()

		self.windowContent = self:findById("windowContent")
		self.windowContent:reload()

        self:setupNavigation()
		self:refreshSessions()
		self:updateLayout()
	end,

	onPreDraw = function(self)
        UiIgnoreNavigation()
        self.navMgr:setEnable(LastInputDevice() == UI_DEVICE_GAMEPAD)

        if not self.navMgr.disabled and not self.navMgr:getRootObject() then
            MultiplayerBrowser.MainWindow.selectedSession = { num = nil, data = { id = nil } }
        end

		local opStatus = NetSessionOpStatus()
		local spinner = self:findById("spinner")
		local joinSessionBtn = self:findById("joinSessionBtn")

		if self.listRefreshState == NetSessionOpState.PENDING then
			if opStatus == NetSessionOpStatusType.OK then
				self.listRefreshState = NetSessionOpState.IDLE
				self.windowContent:reload()
			elseif opStatus == NetSessionOpStatusType.ERROR then
				self.listRefreshState = NetSessionOpState.IDLE
				local error = NetSessionGetLastError()
				showMatchMakingError(error)
			end
		elseif self.joinByIdState == NetSessionOpState.PENDING then
			if opStatus == NetSessionOpStatusType.OK then
				self.joinByIdState = NetSessionOpState.IDLE
				self:hide()
			elseif opStatus == NetSessionOpStatusType.ERROR then
				self.joinByIdState = NetSessionOpState.IDLE
				local error = NetSessionGetLastError()
				showMatchMakingError(error)
			end
		end

		local isInSession = #NetSessionGetCurrent().members > 0
		if isInSession then
			self:hide()
		end

		local possibleToJoin = true
		possibleToJoin = possibleToJoin and not (self.listRefreshState == NetSessionOpState.PENDING)
		possibleToJoin = possibleToJoin and not (self.joinByIdState == NetSessionOpState.PENDING)
		possibleToJoin = possibleToJoin and not isInSession
		spinner.visible = not possibleToJoin
		joinSessionBtn.visible = possibleToJoin

		local detailsView = self:findById("detailsView")
        local showDetails = MultiplayerBrowser.MainWindow.selectedSession.data.id ~= nil
        if detailsView.visible ~= showDetails and detailsView.animator.isFinished then
            if showDetails then
                detailsView.animator:playForward()
            else
                detailsView.animator:playBackwards()
            end
        end
        detailsView.animator:__logicUpdate()
        detailsView.visible = detailsView.animator.factor > 0
        MultiplayerBrowser.MainWindow.w = 1242 + 390 * detailsView.animator.factor
		local canvas = UiCanvasSize()
		MultiplayerBrowser.MainWindow.x = canvas.w / 2 - MultiplayerBrowser.MainWindow.w / 2
		MultiplayerBrowser.MainWindow.y = canvas.h / 2 - MultiplayerBrowser.MainWindow.h / 2

        local hintFrame = MultiplayerBrowser.MainWindow:findById("hintFrame")
        hintFrame.visible = LastInputDevice() == UI_DEVICE_GAMEPAD
        if hintFrame.visible then
            hintFrame.y = MultiplayerBrowser.MainWindow.h + 20
            hintFrame.w = MultiplayerBrowser.MainWindow.w
        end
	end,
}

MultiplayerBrowser.InformationDialog = Teardown.WarningDialog{ allowHide = false}

MultiplayerBrowser.CheckBox = function(obj)
	local cb = Ui.Frame
	{
		w = 22,
		h = 22,
		highlighted = false,
		checked = false,

		Ui.RectOutline
		{
			cornerRadius = 4,
			resizeToParent = true,
			thickness = 1,
			color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8})
		},

		Ui.Image
		{
			vAlign = Ui.V.Middle,
			hAlign = Ui.H.Center,
			path = "ui/common/tick_mark.png",
			color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8}),
			visible = Ui.bind().parent.checked
		},

		onPressed = function(self)
		    UiSound("common/click.ogg")
			self.checked = not self.checked
		end
	}

	return cb:new(obj)
end

MultiplayerBrowser.Option = function(obj)
	local option = Ui.Frame
	{
		w = 22,
		h = 22,
		highlighted = false,
		selected = false,
		group = "",

		Ui.CircleOutline
		{
			radius = 11,
			resizeToParent = true,
			thickness = 1,
			color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8})
		},

		Ui.Circle
		{
			radius = 8,
			resizeToParent = true,
			vAlign = Ui.V.Middle,
			hAlign = Ui.H.Center,
			color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8}),
			visible = Ui.bind().parent.selected
		}
	}

	return option:new(obj)
end

MultiplayerBrowser.SortingType =
{
	Name =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_NAME",
		field = "name",
	},
	Level =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_ACTIVE_MAP",
	    field = "resolvedLevelName",
	},
	GameMode =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_GAME_MODE",
	    field = "resolvedGameMode",
	},
	Download =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_SIZE",
		field = "download",
	},
	Connection =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_PING",
		field = "ping",
	},
	Players =
    {
		label = "loc@UI_SESSION_BROWSER_SORT_BY_PLAYERS",
		field = "players",
	},
}


MultiplayerBrowser.FilterSettings =
{
	sortingField = MultiplayerBrowser.SortingType.Name,
	isDescendingSort = true,
}

MultiplayerBrowser.FilterItem = function(obj)
    local item = Ui.Frame
    {
        tag = nil,
        misc = nil,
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
            margin = { left = 10 },
            font = { "medium.ttf", 20 },
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5, 1}):bor({1, 1, 1, 1}),
            text = "loc@UI_SESSION_BROWSER_EXPANDED_REGION_SEARCH_TEXT"
        },

        MultiplayerMenu.CheckBox
        {
            id = "checkBox",
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Right,
            margin = { right = 10 },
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

MultiplayerBrowser.DistanceInfoWindow = Ui.Window
{
    w = 286,
    h = 175,

    ignoreNavigation = true,
    blur = false,
    modal = false,
    interactable = false,
    onTop = true,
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

    Ui.Rect
    {
        resizeToParent = true,
        color = {0, 0, 0, 0.75},
        cornerRadius = 8,
    },

    Ui.Frame
    {
        resizeToParent = true,
		padding = { top = 14, left = 20 },

        Ui.Text
        {
            hAlign = Ui.H.Left,
            font = { "medium.ttf", 22 },
            color = 0xFF6060,
            text = "loc@UI_SESSION_BROWSER_EXPANDED_REGION_SEARCH_TEXT"
        },

        Ui.Text
        {
            hAlign = Ui.H.Left,
            font = { "medium.ttf", 20 },
	        margin = { top = 30 },
            color = 0xD9D9D9,
            wrapWidth = 296-40,
            text = "loc@UI_SESSION_BROWSER_EXPANDED_REGION_SEARCH_DESCRIPTION"
        },
    },
}

MultiplayerBrowser.SteamFilterWindow = Ui.Window
{
    w = 582,
    h = 299,
    ignoreNavigation = true,
    animator = { playTime = 0.25 },
    onTop = true,
    navMgr = UiCreateNavigator(),
    searchText = "",
    distanceFilter = 0,
    useSessionName = false,
    useMapName = false,
    useGamModeName = false,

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
		    hAlign = Ui.ContentLayout.Horizontal.Center,
            margin = { top = 27 },

            Ui.Text
            {
                hAlign = Ui.H.Center,
                font = { "bold.ttf", 30 },
                color = { 1, 1, 1 },
                text = "loc@UI_SESSION_BROWSER_SEARCH_FILTER_TEXT"
            },

			Ui.TextInput
			{
				id = "textInput",
				w = 542,
				h = 40,
				margin = {top = 25},
				placeholder = {text = "loc@UI_SESSION_BROWSER_SEARCH_PLACEHOLDER", margin = { left = 14 }},
				input = {w = 500, margin = { left = 10 }},

                onPreDraw = function(self)
                    local color = self.drawState.hovered and {1, 1, 0.5, 1} or (self:empty() and 0x878787FF or 0xE7E7E7FF)
                    self.color = color
                    self.background.color = color
                    self.placeholder.color = color
                end,
			},

            Teardown.Stepper
            {
                id = "stepper",
                w = 542,
                h = 40,
                label = "loc@UI_SESSION_FILTER_BY_COLUMN",
                fieldWidth = 270,
				margin = {left = 0, top = 15},
                params =
                {
                    --values = {MultiplayerBrowser.SortingType.Name.label, MultiplayerBrowser.SortingType.Level.label, MultiplayerBrowser.SortingType.GameMode.label},
                    values = {MultiplayerBrowser.SortingType.Level.label, MultiplayerBrowser.SortingType.GameMode.label},
                    cyclic = false,
                },
            },

			Ui.Rect
            {
				margin = { top = 5, bottom = 2 },
				color = 0x878787,
                w = 542,
                h = 2,
            },

            MultiplayerBrowser.FilterItem
            {
                id = "expandedSearch",
                w = 542,
                h = 30,
		        margin = {top = 10},
            },

            Ui.HorizontalLayout
            {
			    margin = {top = 20},
                hAlign = Ui.H.Center,

                Teardown.GenericButton
                {
                    id = "closeButton",
                    w = 230,
                    h = 40,
			        margin = {right = 42},
                    text = "loc@UI_BUTTON_CLOSE",
                    fontSize = 27,
                    textColor = {1, 1, 1, 1},

                    onPressed = function(self)
				        UiSound("common/click.ogg")
                        MultiplayerBrowser.SteamFilterWindow:hide()
                    end,
                },

                Teardown.GenericButton
                {
                    id = "applyButton",
                    w = 230,
                    h = 40,
			        margin = {left = 42},
                    text = "loc@UI_BUTTON_APPLY",
                    fontSize = 27,
                    textColor = {1, 1, 1, 1},
                    fillColor = rgbPack(143,223,168,102),

                    onPressed = function(self)
				        UiSound("common/click.ogg")
                        self.root.searchText = self.root:findById("textInput"):getText()
                        local index = self.root:findById("stepper").params.index
                        --self.root.useSessionName = index == 1
                        --self.root.useMapName = index == 2
                        --self.root.useGamModeName = index == 3
                        self.root.useMapName = index == 1
                        self.root.useGamModeName = index == 2
                        self.root.distanceFilter = self.root:findById("expandedSearch").checkBox.checked and 1 or 0

			            MultiplayerBrowser.MainWindow:refreshSessions()
                        self.root:hide()
                    end,
                },
            },
        },
    },

    initNavigation = function(self)
        self.navMgr.window = self
        local closeButton = self:findById("closeButton")
        local applyButton = self:findById("applyButton")
        local stepper = self:findById("stepper")
        local textInput = self:findById("textInput")
        local expandedSearch = self:findById("expandedSearch")

        self.navMgr:addObject(textInput, nil, nil, nil, stepper, nil, nil)
        local stepNode = self.navMgr:addObject(stepper, nil, nil, textInput, expandedSearch, nil, nil)
        stepNode.onNavRequest = function(self, dir)
                if dir == Ui.Navigation.Gamepad.Left then
                    self.object.params:onPrev()
                elseif dir == Ui.Navigation.Gamepad.Right then
                    self.object.params:onNext()
                end
            end
        self.navMgr:addObject(expandedSearch, nil, nil, stepper, closeButton, nil, nil)
        self.navMgr:addObject(applyButton, closeButton, nil, expandedSearch, nil, nil, nil)
        local closeNode = self.navMgr:addObject(closeButton, nil, applyButton, expandedSearch, nil, nil, nil)

        self.navMgr:setCur(closeNode)
        self.navMgr.restoreNode = closeNode
    end,

    onCreate = function(self)
        self:initNavigation()
    end,

    onShow = function(self)
        self:findById("textInput"):setText(self.searchText)
        local index = 1
        --if self.useMapName then
        --    index = 2
        --elseif self.useGamModeName then
        --    index = 3
        --end
        if self.useGamModeName then
            index = 2
        end
        self:findById("stepper").params.index = index
        self:findById("expandedSearch").checkBox.checked = self.distanceFilter == 1

        self.navMgr:setCur(self.navMgr.restoreNode)
    end,

    onPreDraw = function(self)
        local canvas = UiCanvasSize()
        self.x = canvas.w / 2 - self.w / 2
        self.y = canvas.h / 2 - self.h / 2

        UiIgnoreNavigation()
        self.navMgr:setEnable(LastInputDevice() == UI_DEVICE_GAMEPAD)

        UiColor(0.7, 0.7, 0.7, 0.1 * self.animator.factor)
        UiRect(UiWidth(), UiHeight())

        if self:findById("expandedSearch").drawState.hovered then
            MultiplayerBrowser.DistanceInfoWindow.x = self.x + 592
            MultiplayerBrowser.DistanceInfoWindow.y = self.y + 190
            MultiplayerBrowser.DistanceInfoWindow:show()
        else
            MultiplayerBrowser.DistanceInfoWindow:hide()
        end
    end,
}
