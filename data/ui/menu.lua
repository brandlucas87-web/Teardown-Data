#include "menu_common.lua"
#include "game.lua"
#include "options.lua"
#include "score.lua"
#include "promo.lua"
#include "slideshow.lua"
#include "ui_helpers.lua"
#include "script/challenge.lua"
#include "components/challenges_view.lua"
#include "components/sandbox_view.lua"
#include "components/expansions_view.lua"
#include "components/mod_viewer.lua"
#include "components/eula.lua"
#include "components/mod_manager.lua"
#include "multiplayer_menu.lua"
#include "multiplayer_browser.lua"
#include "debug.lua"
#include "script/player_characters.lua"

MainMenu.activationsCount = 0

local gForcedFocus = nil
local gPlayFocus = nil
local disableFocusRestore = false

local notification = ""
gMenuNotificationAlpha = 0.0
local currentSession = nil

gDeploy = nil

function resetAllWindows()
	gOptionsScale = 0
	gSandboxScale = 0
	gMultiplayerScale = 0
	gChallengesScale = 0
	gExpansionsScale =0
	gPlayScale = 0

	gPlayDropdownShowRequest = false
	gPlayDropdownFullyOpened = false
	gPlayDropdownCouldBeFastClosed = false

	gMultiplayerDropdownShowRequest = false
	gMultiplayerDropdownFullyOpened = false
	gMultiplayerDropdownCouldBeFastClosed = false

	gCreateScale = 0

    Ui.runOnceOnDraw(function()
        ChallengesView:init()
        SandboxView:init()
        ExpansionsView:init()
        UiForceFocus(gForcedFocus)

        ModManager.Window:hide()
        ModManager.Window.animator:reset(0)
        ModViewer.MainWindow:hide()
        ModViewer.MainWindow.animator:reset(0)

        Options:Init()
        Slideshow:init()
    end)
end


function init()
	resetAllWindows()

	gDeploy = GetBool("game.deploy")

	handleIntent()

    Ui.runOnceOnInit(function()
        -- preload fonts with common sizes
        UiFont("arial.ttf", 27)
        UiFont("regular.ttf", 26)
        UiFont("regular.ttf", 52)
        UiFont("medium.ttf", 26)
        UiFont("medium.ttf", 52)
        UiFont("bold.ttf", 26)
        UiFont("bold.ttf", 52)
    end)
end


-- main menu is considered visible when none of windows is drawn above it
function isMainMenuVisible()
    return gOptionsScale == 0 and
           gSandboxScale == 0 and
           gChallengesScale == 0 and
           gExpansionsScale == 0 and
           gCreateScale == 0 and
           ModViewer.MainWindow.visible == false and
           Promo.Window.visible == false and
           ModManager.Window.visible == false
end


MainMenuButtons = {}
MainMenuButtons.width = 250
MainMenuButtons.height = 48
MainMenuButtons.totalWidth = 820
MainMenuButtons.PlayDropDown = {}
MainMenuButtons.PlayDropDown.contentHeight = 350
MainMenuButtons.MultiplayerDropDown = {}
MainMenuButtons.MultiplayerDropDown.contentHeight = 136

MainMenuButtons.drawGamepadHint = function()
	if not isMainMenuVisible() then
		return
	end

	UiPush()
		local safeCanvas = UiSafeCanvasSize()
		local realCanvas = UiCanvasSize()

		UiPush()
			UiTranslateToScreenBottomEdge(0, -160)
			UiColor(1,1,1)
			UiImage("menu/bottom-gradient.png")
		UiPop()

		UiTranslateToScreenBottomEdge(0, -(realCanvas.h - safeCanvas.h) / 2 - 70)
		UiTranslateToScreenLeftEdge(40, 0)
		UiColor(1, 1, 1, 1)
		--UiDrawGamepadHintsLeftAlign({
		--	{ ico="[[menu:menu_accept;iconsize=42,42]]", txt="loc@UI_CREATIVE_SELECT" }
		--})
	UiPop()
end

function mainMenu()
	UiPush()
		local topMenuBackgroundHeight = 152
		local logoOffsetX = 80
		local logoOffsetY = 50
		local isInSession = #currentSession.members > 0
		local isSessionOwner = currentSession.isOwner

		--if isInSession and gMultiplayerScale > 0  then
		--	gMultiplayerScale = 0
		--end

		if isInSession and not isSessionOwner and gPlayScale > 0  then
			gPlayScale = 0
		end

		UiAlign("top left")

		UiColor(0,0,0, 0.75)
		UiRect(UiWidth(), topMenuBackgroundHeight)
		UiColor(1,1,1)
		UiPush()
			UiTranslate(logoOffsetX, logoOffsetY)
			UiScale(0.4)
			UiImage("menu/logo.png")
		UiPop()
		UiFont("regular.ttf", 36)

		UiPush()
			UiAlign("middle left")
			UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96)
			UiColor(0.96, 0.96, 0.96)

			local buttons = {}
			table.insert(buttons,
				{
					name = "loc@UI_BUTTON_PLAY",
					color = (isInSession and not isSessionOwner) and {0.7, 0.7, 0.7, 0.5} or {1, 1, 1, 1},
					cmd = function()
						if not isInSession or isSessionOwner then
                            gPlayFocus = UiFocusedComponentId()
							SetValue("gMultiplayerScale", 0.0, "easein", 0.25)
							if gPlayScale == 0 then
								SetValue("gPlayScale", 1.0, "easeout", 0.25)
								gPlayDropdownShowRequest = true
								gPlayDropdownCouldBeFastClosed = true
							elseif gPlayDropdownCouldBeFastClosed then
								SetValue("gPlayScale", 0.0, "easein", 0.25)
								gPlayDropdownCouldBeFastClosed = false
							end
						end
					end
				})

			table.insert(buttons,
				{
					name = "loc@UI_BUTTON_MULTIPLAYER",
					color = not isInSession and {1, 1, 1, 1} or {0.7, 0.7, 0.7, 0.5},
					cmd = function()
						if not isInSession then
				            MultiplayerBrowser.MainWindow:show()
						end
						SetValue("gPlayScale", 0.0, "easein", 0.1)
					end
				})

            local chars = ListKeys("savegame.freshcharacters")
            local drawNote = tableAny(
                                chars,
                                function(c)
                                    return GetBool("savegame.freshcharacters." .. c)
                                end)
            table.insert(buttons,
                {
                    name = "loc@UI_BUTTON_CHARACTER",
                    color = { 1, 1, 1, 1 },
                    cmd = function()
                        MainMenu.transitToState(MainMenu.State.Avatar)
						SetValue("gPlayScale", 0.0, "easein", 0.1)
                    end,
                    drawNote = drawNote
                })

			table.insert(buttons,
				{
					name = "loc@UI_BUTTON_OPTIONS",
                    color = { 1, 1, 1, 1 },
					cmd = function()
						SetValue("gOptionsScale", 1.0, "easeout", 0.25)
						SetValue("gPlayScale", 0.0, "easein", 0.25)
						SetValue("gMultiplayerScale", 0.0, "easein", 0.25)
						reloadOptions()
						gForcedFocus = UiFocusedComponentId()
					end
				})

			if IsRunningOnPC() or IsRunningOnMac() or IsRunningOnMobile() then
				table.insert(buttons,
				{
					name = "loc@UI_BUTTON_QUIT",
                    color = { 1, 1, 1, 1 },
					cmd = function()
						Command("game.quit")
						SetValue("gPlayScale", 0.0, "easein", 0.25)
						SetValue("gMultiplayerScale", 0.0, "easein", 0.25)
					end

				})
			end

			local buttonsIndent = 36
			local menuBarOffset = (UiWidth() - #buttons*MainMenuButtons.width - (#buttons-1)*buttonsIndent)/2
			menuBarOffset = menuBarOffset + (#buttons-3)*36

			if IsRunningOnPC() or IsRunningOnMac() then
				menuBarOffset = menuBarOffset + 150
			else
				menuBarOffset =  menuBarOffset + 166
			end
			UiTranslate(menuBarOffset, topMenuBackgroundHeight/2)

			for index = 1,#buttons do
				UiPush()
				if buttons[index].color then
					UiColorFilter(unpack(buttons[index].color))
				end
				UiButtonHoverColor(1,1,0.5,1)
				local button = buttons[index]
				if UiTextButton(button.name, MainMenuButtons.width, MainMenuButtons.height) then
					UiSound("common/click.ogg")
					button.cmd()
				end

                if button.drawNote then
                    UiTranslate(MainMenuButtons.width - 10, -MainMenuButtons.height / 2)
                    Ui.Color(0xD72626)
                    UiCircle(10)
                    UiColor(1,1,1)
                    UiCircleOutline(10, 1)
                end
				UiPop()
				UiTranslate(MainMenuButtons.width + buttonsIndent, 0)
			end
		UiPop()
	UiPop()

    -- if we returning from window, which opened by any button, we must refocus to that button
    local canRestore = isMainMenuVisible() and (gPlayScale == 1.0 or gPlayScale == 0.0) and (not gPlayDropdownShowRequest) and not disableFocusRestore
    if canRestore then
        if gForcedFocus ~= nil and UiFocusedComponentId() ~= gForcedFocus then
            UiForceFocus(gForcedFocus)
        else
            gForcedFocus = nil
        end
    end

	if gPlayScale > 0 then
		local bw = 230
		local bh = 40
		local bo = 48
		local padding = 25
		local specialIndent = 22
		local bgWidth = 280
		local bgHeight = MainMenuButtons.PlayDropDown.contentHeight / gPlayScale + padding * 2
		UiPush()
			if gPlayScale < 1.0 then
				UiNavSkipUpdate()
				gPlayDropdownFullyOpened = false
			end

			UiButtonHoverColor(1,1,0.5,1)
		 	local playMenuOffset = menuBarOffset - (bgWidth - MainMenuButtons.width) / 2
			UiTranslate(playMenuOffset, topMenuBackgroundHeight + 10)
			UiScale(1, gPlayScale)
			UiColorFilter(1,1,1,gPlayScale)

			if gPlayScale < 0.5 then
				UiColorFilter(1, 1, 1, gPlayScale * 2)
			end

			UiColor(0,0,0,0.75)
			UiFont("regular.ttf", 26)
			UiImageBox("common/box-solid-10.png", bgWidth, bgHeight, 10, 10)
			UiColor(1,1,1)
			UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 1)

			UiColor(0.96, 0.96, 0.96)
			UiAlign("top left")
			UiTranslate(padding, padding)

			local gId = UiNavGroupBegin()

			local navReleased = wasAnyActionReleased(
				{
					"menu_up",
					"menu_down",
					"menu_left",
					"menu_right"
				})

			if gPlayDropdownFullyOpened then
                if (not UiIsComponentInFocus(gId)) and navReleased then
				    -- hide the dropdown
				    SetValue("gPlayScale", 0.0, "easein", 0.25)
                elseif InputPressed("menu_cancel") then
                    SetValue("gPlayScale", 0.0, "easein", 0.25)
                    gForcedFocus = gPlayFocus
                end
			end

			UiBeginFrame()

			if UiTextButton("loc@UI_BUTTON_CAMPAIGN", bw, bh) then
				gForcedFocus = UiFocusedComponentId()
				disableFocusRestore = true
                UiForceFocus("")
				UiSound("common/click.ogg")
				startHub()
			end
			UiTranslate(0, bo)

			if UiTextButton("loc@UI_BUTTON_SANDBOX", bw, bh) then
                gForcedFocus = UiFocusedComponentId()
                UiForceFocus("")
				UiSound("common/click.ogg")
				openSandboxMenu()
			end
			UiTranslate(0, bo)

			if isInSession then
				UiPush()
				UiColorFilter(0.7, 0.7, 0.7, 0.5)
				if UiTextButton("loc@UI_BUTTON_CHALLENGES", bw, bh) then
				end
				UiPop()
			else
				if UiTextButton("loc@UI_BUTTON_CHALLENGES", bw, bh) then
                    gForcedFocus = UiFocusedComponentId()
                    UiForceFocus("")
                    UiSound("common/click.ogg")
                    openChallengesMenu()
				end
			end
			UiTranslate(0, bo)

			if isInSession then
				UiPush()
				UiColorFilter(0.7, 0.7, 0.7, 0.5)
				if UiTextButton(GetTranslatedStringByKey("UI_BUTTON_EXPANSIONS"), bw, bh) then
				end
				UiPop()
			else
				if UiTextButton(GetTranslatedStringByKey("UI_BUTTON_EXPANSIONS"), bw, bh) then
                    gForcedFocus = UiFocusedComponentId()
                    UiForceFocus("")
                    UiSound("common/click.ogg")
                    openExpansionsMenu()
				end
			end

			UiTranslate(0, bo)
			UiTranslate(0, specialIndent)

			if IsRunningOnPC() or IsRunningOnMac() or GetBool("options.debug.mods") then
				UiPush()
					if not GetBool("promo.available") then
						UiDisableInput()
						UiIgnoreNavigation()
						UiColorFilter(1,1,1,0.5)
					end
					if UiTextButton("loc@UI_BUTTON_FEATURED_MODS", bw, bh) then
						gForcedFocus = UiFocusedComponentId()
                        UiForceFocus("")
						UiSound("common/click.ogg")
						Promo.Window:show()
					end
					if GetBool("savegame.promoupdated") then
						UiPush()
							UiTranslate(bw, 0)
							UiAlign("center middle")
							UiImage("menu/promo-notification.png")
						UiPop()
					end
				UiPop()
				UiTranslate(0, bo)

				if isInSession and not currentSession.modsEnabled then
					UiPush()
						UiColorFilter(0.7, 0.7, 0.7, 0.5)
						if UiTextButton("loc@UI_BUTTON_MOD_MANAGER", bw, bh) then
						end
					UiPop()
				else
					if UiTextButton("loc@UI_BUTTON_MOD_MANAGER", bw, bh) then
						gForcedFocus = UiFocusedComponentId()
						UiForceFocus("")
						UiSound("common/click.ogg")
						openModsMenu()
					end
				end

				UiTranslate(0, bo)

				if isInSession then
					UiPush()
					UiColorFilter(0.7, 0.7, 0.7, 0.5)
					if UiTextButton("loc@UI_BUTTON_MOD_EDITOR", bw, bh) then
					end
					UiPop()
				else
					if UiTextButton("loc@UI_BUTTON_MOD_EDITOR", bw, bh) then
						gForcedFocus = UiFocusedComponentId()
						UiForceFocus("")
						UiSound("common/click.ogg")
						Command("mods.openeditor")
					end
				end
				UiTranslate(0, bo)

				if not isInSession then
					UiPush()
			        UiTranslate(0, specialIndent)
					if UiTextButton("loc@UI_BUTTON_CREDITS", bw, bh) then
						gForcedFocus = UiFocusedComponentId()
						UiForceFocus("")
						UiSound("common/click.ogg")
                        saveAndStartLevel("about", "-", "", "about.xml")
					end
					UiPop()
			    end
			end

            local isRunningOnConsole = IsRunningOnPlaystation() or IsRunningOnXbox()
			if isRunningOnConsole then
				local modsShown = ListKeys("mods.available")
				for i = 1, #modsShown do
					if not GetBool("mods.available." .. modsShown[i] .. ".shown") then
						UiPush()
							UiTranslate(bw - 5, 7.5)
							UiAlign("center middle")
							UiImage("menu/mod-manager-notification.png")
						UiPop()
						break
					end
				end
			end

			_, MainMenuButtons.PlayDropDown.contentHeight = UiEndFrame()
			UiNavGroupEnd()

			if gPlayScale == 1.0 and gPlayDropdownShowRequest == true then
				gPlayDropdownShowRequest = false
				gPlayDropdownFullyOpened = true
				UiForceFocus(gId)
			end

		UiPop()
	end

	if gMultiplayerScale > 0 then
		local bw = 230
		local bh = 40
		local bo = 48
		local padding = 25
		local bgWidth = 280
		local bgHeight = MainMenuButtons.MultiplayerDropDown.contentHeight / gMultiplayerScale + padding * 2
		UiPush()
			if gMultiplayerScale < 1.0 then
				UiNavSkipUpdate()
				gMultiplayerDropdownFullyOpened = false
			end

			if gMultiplayerScale == 1.0 and InputPressed("menu_cancel") then
				SetValue("gMultiplayerScale", 0.0, "easein", 0.25)
			end

			UiButtonHoverColor(1,1,0.5,1)
		 	local multiplayerMenuOffset = menuBarOffset - (bgWidth - MainMenuButtons.width) / 2 + bgWidth
			UiTranslate(multiplayerMenuOffset, topMenuBackgroundHeight + 10)
			UiScale(1, gMultiplayerScale)
			UiColorFilter(1,1,1,gMultiplayerScale)

			if gMultiplayerScale < 0.5 then
				UiColorFilter(1, 1, 1, gMultiplayerScale * 2)
			end

			UiColor(0,0,0,0.75)
			UiFont("regular.ttf", 26)
			UiImageBox("common/box-solid-10.png", bgWidth, bgHeight, 10, 10)
			UiColor(1,1,1)
			UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 1)

			UiColor(0.96, 0.96, 0.96)
			UiAlign("top left")
			UiTranslate(padding, padding)

			local gId = UiNavGroupBegin()

			local navReleased = wasAnyActionReleased(
				{
					"menu_up",
					"menu_down",
					"menu_left",
					"menu_right"
				})

			if gMultiplayerDropdownFullyOpened and (not UiIsComponentInFocus(gId)) and navReleased then
				-- hide the dropdown
				SetValue("gMultiplayerScale", 0.0, "easein", 0.25)
			end

			UiBeginFrame()

			if UiTextButton("Create session", bw, bh) then
				gForcedFocus = UiFocusedComponentId()
				UiSound("common/click.ogg")
			end
			UiTranslate(0, bo)

			--if UiTextButton("Invite code", bw, bh) then
			--	UiSound("common/click.ogg")
			--	MultiplayerMenu.state = MultiplayerMenuState.JOIN_SCREEN
			--end
			UiTranslate(0, bo)

			_, MainMenuButtons.MultiplayerDropDown.contentHeight = UiEndFrame()
			UiNavGroupEnd()

			if gMultiplayerScale == 1.0 and gMultiplayerDropdownShowRequest == true then
				gMultiplayerDropdownShowRequest = false
				gMultiplayerDropdownFullyOpened = true
				UiForceFocus(gId)
			end

 		UiPop()
 	end

	-- if we returning from window, which opened by any button, we must refocus to that button
	if isMainMenuVisible() then
		if gForcedFocus ~= nil and UiFocusedComponentId() ~= gForcedFocus then
			UiForceFocus(gForcedFocus)
		else
			gForcedFocus = nil
		end
	end

	if gSandboxScale > 0 then
        UiDrawLater(function()
            UiPush()
                UiBlur(gSandboxScale)
                UiColor(0.7,0.7,0.7, 0.25*gSandboxScale)
                UiRect(UiWidth(), UiHeight())
                if not drawSandbox(gSandboxScale) then
                    SetValue("gSandboxScale", 0, "cosine", 0.25)
                end
            UiPop()
        end)
	end
	if gChallengesScale > 0 then
        UiDrawLater(function()
            UiPush()
                UiBlur(gChallengesScale)
                UiColor(0.7,0.7,0.7, 0.25*gChallengesScale)
                UiRect(UiWidth(), UiHeight())
                if not drawChallenges(gChallengesScale) then
                    SetValue("gChallengesScale", 0, "cosine", 0.25)
                end
            UiPop()
        end)
	end
	if gExpansionsScale > 0 then
        UiDrawLater(function()
    		UiPush()
    			UiBlur(gExpansionsScale)
    			UiColor(0.7,0.7,0.7, 0.25 * gExpansionsScale)
    			UiRect(UiWidth(), UiHeight())
    			UiModalBegin()
    			if not drawExpansions(gExpansionsScale) then
    				SetValue("gExpansionsScale", 0, "cosine", 0.25)
    			end
    			UiModalEnd()
    		UiPop()
        end)
	end
	if gOptionsScale > 0 then
        UiDrawLater(function()
    		UiPush()
    			UiBlur(gOptionsScale)
    			UiColor(0.7,0.7,0.7, 0.25 * gOptionsScale)
    			UiRect(UiWidth(), UiHeight())
    			UiModalBegin()
    			SetBool("game.menu.active", true)

                if not drawOptions(gOptionsScale) and gOptionsScale == 1.0 then
                    SetValue("gOptionsScale", 0, "cosine", 0.25)
                end
    			
    			UiModalEnd()
    		UiPop()
        end)
	end

    if MainMenu.getState() == MainMenu.State.Main then
        local scale = 0.0
        if MultiplayerBrowser.MainWindow.animator then
            scale = MultiplayerBrowser.MainWindow.animator.factor
        end
        if MultiplayerMenu.state == MultiplayerMenuState.PARTY_SCREEN then
            scale = 1.0
        end
        if scale > 0 then
            UiPush()
                UiBlur(scale)
                UiColor(0.7,0.7,0.7, 0.25 * scale)
                UiRect(UiWidth(), UiHeight())
            UiPop()
        end
    end
end


function tick(dt)
    -- make an interception of start level call
    if GetString("savegame.player.character") == "" then
       SetBool("netsession.joindisabled", true)
       MainMenu.interceptStartLevel()
	   if gMultiplayerScale > 0 then
			MainMenu.transitToState(MainMenu.State.Avatar)
	   end
    else
       SetBool("netsession.joindisabled", false)
	end

    MainMenu.updateStates()

	if GetTime() > 0.1 then
		if MainMenu.activationsCount >= 2 then
			PlayMusic("menu-long.ogg")
		else
			PlayMusic("menu.ogg")
		end
	end
end

function drawNotifications()
	local notificationStr = GetString("game.menu.notification")
	if notificationStr ~= "" then
		SetValue("gMenuNotificationAlpha", 1, "linear", 1.0)
		notification = notificationStr
		SetString("game.menu.notification", "")
	end

	if gMenuNotificationAlpha == 1 then
		gMenuNotificationAlpha = gMenuNotificationAlpha - 0.01
		SetValue("gMenuNotificationAlpha", 0, "linear", 1.0)
	end

	UiPush()
		UiTranslateToPositionOnScreen(UiWidth() / 2, UiHeight() / 5)
		UiFont("bold.ttf", 32)
		UiAlign("middle center")
		UiScale(1.0)
		UiColor(0.15, 0.15, 0.15, gMenuNotificationAlpha * 0.5)
		local w, h = UiGetTextSize(notification)
		UiImageBox("common/box-solid-10.png", w + 80, h + 30, 12, 12)
		UiColor(1, 1, 1, gMenuNotificationAlpha)
		UiText(notification)
	UiPop()
end

function checkForSessionEvents()
	-- if #currentSession.members > 0 then
    --     do
    -- 		local memberName, _ = GetEvent(NetSessionEventType.MEMBER_ADDED, 1)
    -- 		if memberName then
    -- 			SetString("game.menu.notification", "Player " .. memberName .. " has joined the session")
    -- 		end
    --     end

    --     do
    --         local memberName, reason = GetEvent(NetSessionEventType.MEMBER_REMOVED, 1)
    -- 		if memberName then
    -- 			if reason == NetSessionPlayerRemoveReason.LEFT then
    -- 				SetString("game.menu.notification", "Player " .. memberName .. " has left the session")
    -- 			elseif reason == NetSessionPlayerRemoveReason.KICKED then
    -- 				SetString("game.menu.notification", "Player " .. memberName .. " has been kicked from the session")
    -- 			elseif reason == NetSessionPlayerRemoveReason.BAD_CONNECTION then
    -- 				SetString("game.menu.notification", "Connection with player " .. memberName .. " has been lost")
    -- 			end
    -- 		end
    --     end
	-- end

	local sessionJoinBlocked = GetEvent(NetSessionEventType.JOIN_BLOCKED, 1)
	if sessionJoinBlocked then
		local character = GetString("savegame.player.character")
		if character == "" then
			SetString("game.ui.error.text", "Select a character first")
			MainMenu.transitToState(MainMenu.State.Avatar)
		end
	end

	local sessionEnded = GetEvent(NetSessionEventType.NET_SESSION_ENDED, 1)
	if sessionEnded then
		SetString("game.menu.notification", "Host has ended the session")
	end

	local connectionTimeout = GetEvent(NetSessionEventType.CONNECTION_TIMEOUT, 1)
	if connectionTimeout then
		SetString("game.menu.notification", "Connection timeout has expired")
	end
end


function draw()
    Ui.Init()

    if gOptionsScale > 0 or MainMenu.getState() ~= MainMenu.State.Main then
        UiEnableMenuSync(false)
    else
        UiEnableMenuSync(true)
    end

	currentSession = NetSessionGetCurrent()
	if not MainMenu.canDrawInState(MainMenu.State.Main) then
		return
	end

    local fade = MainMenu.getFadeFactor(MainMenu.State.Main)

	UiMute(fade)
    UiColorFilter(1, 1, 1, fade)

    local window = MainMenu.getVisibleWindow()
    if window then
        window.colorFilter = { 1, 1, 1, fade }
    end

    if fade ~= 1 then
        UiDisableInput()
    end

	local waseulashown = GetBool("savegame.waseulav2shown")
	if not waseulashown and EULA.Window.isClosed and not IsRunningOnPC() and not IsRunningOnApple() then
		EULA.Window:show()
	end

	if ModManager.Window.restoreOnFirstDraw and ModManager.Window.canRestore() then
		ModManager.Window:restore()
	end
	ModManager.Window.restoreOnFirstDraw = false

	UiButtonHoverColor(0.8,0.8,0.8,1)
	-- for main menu we don't want to draw a cursor
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
	end

	UiPush()
        UiPush()
            local canvas = UiCanvasSize()
            UiColor(0, 0, 0, 1)
            UiRect(canvas.w, canvas.h)
        UiPop()

		--Create a safe 1920x1080 window that will always be visible on screen
		local x0, y0, x1, y1 = UiSafeMargins()
		UiTranslate(x0, y0)
		UiWindow(x1 - x0, y1 - y0, true)

		Slideshow:draw()
		mainMenu()

		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			MainMenuButtons.drawGamepadHint()
		end

	UiPop()

	if not gDeploy and mainMenuDebug then
		mainMenuDebug()
	end

	UiPush()
		UiIgnoreNavigation()
		local version = GetString("game.version")
		local patch = GetString("game.version.patch")
		if patch ~= "" then
			version = version .. " (" .. patch .. ")"
		end
		UiTranslate(UiWidth()-10, UiHeight()-10)
		UiFont("regular.ttf", 18)
		UiAlign("right")
		UiColor(1,1,1,0.5)
		if UiTextButton(version) then
			Command("game.openurl", "http://teardowngame.com/changelog/?version="..GetString("game.version"))
		end
	UiPop()

	--TODO: move to a different place
	if gCreateScale > 0 and GetBool("game.saveerror") then
		UiDrawLater(
            function()
				UiPush()
    				UiColorFilter(1, 1, 1, gCreateScale)
    				UiFont("bold.ttf", 20)
    				UiTextOutline(0, 0, 0, 1, 0.1)
    				UiColor(1,1,.5)
    				UiAlign("center")
    				UiTranslate(UiCenter(), UiHeight() - 100)
    				UiWordWrap(600)
    				UiTextAlignment("center")
    				UiText("loc@UI_TEXT_TEARDOWN_WAS")
			    UiPop()
			end)
	end

    UiDrawLater(
        function()
            if ModViewer.MainWindow.visible and not ModViewer.MainWindow.requestHide then
                drawLocalUserTag { withBackground = true, offset = {x = 75, y = 1000} }
            else
				drawLocalUserTag { withBackground = true }

                drawLocalUserTag { withBackground = true }
            end
        end)

	drawNotifications()
	checkForSessionEvents()
end


function handleCommand(cmd)
	if cmd == "opendisplayoptions" then
		gOptionsScale = 1
		reloadOptions()
	end
	if cmd == "activate" then
		MainMenu.activationsCount = MainMenu.activationsCount + 1
		SetPresence("main_menu")
		disableFocusRestore = false
	end
	if cmd == "updatemods" then
		ModManager.Window:refresh()
		MultiplayerMenu:refreshSubscribed()
	end
	if cmd == "intent" then
		handleIntent()
	end
	if cmd == "start" then
		SetInt("savegame.startcount", GetInt("savegame.startcount")+1)
		resetActivities()
	end
end


function handleIntent()
    local intent = GetString("options.intent")
    local state = GetString("game.state")
    if intent ~= "" then
        if intent == "campaign" then
            resumeCampaign()
        elseif intent == "challenge_mansion_race" then
            tryStartMission("mansion_race")
        elseif intent == "sandbox" then
            if state ~= "MENU" then
                Menu()
                return
            else
                resetAllWindows()
                openSandboxMenu()
            end
        elseif intent == "challenges" or string.sub(intent, 1, 10) == "challenge_" then
            if state ~= "MENU" then
                Menu()
                return
            else
                resetAllWindows()
                openChallengesMenu()
            end
        elseif string.sub(intent, 1, 8) == "usedmods" or string.sub(intent, 1, 15) == "usedcustomtools" then
            if state ~= "MENU" then
                Menu()
                return
            else
                resetAllWindows()
                openModsMenu()
            end
        elseif string.sub(intent, 1, 3) == "ch_" then
            tryStartChallenge(intent)
        elseif string.sub(intent, -8, -1) == "_sandbox" then
            tryStartSandbox(intent)
        else
            tryStartMission(intent)
        end
        SetString("options.intent", "")
    end
end


function resumeCampaign()
	-- find next mission: opened but without required score
	-- otherwise start hub
	for id,mission in pairs(gMissions) do
		if GetInt("savegame.mission."..id) > 0 and GetInt("savegame.mission."..id..".score") < mission.required then
			ResumeLevel(id, mission.file, mission.layers, "quicksavecampaign")
			return
		end
	end
	startHub()
end


function tryStartMission(id)
	local suf = string.sub(id, -4, -1)
	if suf == "_opt" then
		id = string.sub(id, 1, -4)
	end
	if gMissions[id] and GetInt("savegame.mission."..id) > 0 then
		saveAndStartLevel(id, gMissions[id].name, "", gMissions[id].file, gMissions[id].layers)
	end
end


function tryStartChallenge(id)
	local stars = string.sub(id, -2, -1)
	if stars == "_1" or stars == "_2" or stars == "_3" or stars == "_4" or stars == "_5" then
		id = string.sub(id, 1, -2)
	end
	if gChallenges[id] and isChallengeUnlocked(id) then
		saveAndStartLevel(id, gChallenges[id].name, "", gChallenges[id].file, gChallenges[id].layers)
	end
end


function tryStartSandbox(id)
	for i=1, #gSandbox do
		if id == gSandbox[i].id then
			saveAndStartLevel(id, gSandbox[i].name, "", gSandbox[i].file, gSandbox[i].layers)
		end
	end
end


function openChallengesMenu()
	ChallengesView:reset()
	SetValue("gChallengesScale", 1, "cosine", 0.25)
end


function openSandboxMenu()
	SandboxView:reset()
	SetValue("gSandboxScale", 1, "cosine", 0.25)
end


function openModsMenu()
	SetValue("gCreateScale", 1, "cosine", 0.25)
	ModManager.Window:show()
end


function openExpansionsMenu()
	ExpansionsView:init()
	SetValue("gExpansionsScale", 1, "cosine", 0.25)
end


function MainMenu.interceptStartLevel()
    if MainMenu.startLevelIntercepted == true then
        return
    end

    local startTransitHandler = nil
    local wrappedRefs =
    {
        ["Command"] = Command,
        ["StartLevel"] = StartLevel
    }

    local logicMixin = function(funcRef, funcArgs)
        -- if char has been selected before any load level request
        if GetString("savegame.player.character") ~= "" then
            --restore inital state of all functions
            for k, v in pairs(wrappedRefs) do
                _G[k] = v
            end

            MainMenu.startLevelIntercepted = false

            -- proceed to call source function
            funcRef(unpack(funcArgs))
            return
        end

        MainMenu.transitToState(MainMenu.State.Avatar)

        startTransitHandler = function()
            if MainMenu.getState() ~= MainMenu.State.Main then
                return
            end

            -- if character has been selected then we can proceed to started lvl
            if GetString("savegame.player.character") ~= "" then
                MainMenu.setState(MainMenu.State.Undefined)

                --restore inital state of all functions
                for k, v in pairs(wrappedRefs) do
                    _G[k] = v
                end

                MainMenu.startLevelIntercepted = false
                Ui.EventMonitor:unsubscribe("OnMainMenuStateTransitStarted", startTransitHandler)

                -- proceed to call source function
                funcRef(unpack(funcArgs))
            else
                Ui.EventMonitor:unsubscribe("OnMainMenuStateTransitStarted", startTransitHandler)
            end
        end

        Ui.EventMonitor:subscribe("OnMainMenuStateTransitStarted", startTransitHandler)
    end

    StartLevel = function(...)
        local fArgs = tablePack(...)
        -- ignore credits scene from main menu
        if fArgs[1] == "about" then
            wrappedRefs["StartLevel"](unpack(fArgs))
        else
            logicMixin(wrappedRefs["StartLevel"], fArgs)
        end
        SetBool("game.menu.start_level_intercepted", true)
    end

    Command = function(...)
        local fArgs = tablePack(...)
        -- add mixing to play request
        if fArgs[1] == "mods.play"
                or fArgs[1] == "mods.openeditor"
		        or fArgs[1] == "mods.edit" then
            logicMixin(wrappedRefs["Command"], fArgs)
        else
            wrappedRefs["Command"](unpack(fArgs))
        end
    end

    MainMenu.startLevelIntercepted = true
end


MainMenu.lastVisibleWindow = nil

Ui.EventMonitor:subscribe(
    "OnMainMenuStateTransitStarted",
    function()
        if MainMenu.getState() ~= MainMenu.State.Main then
            return
        end

        if MainMenu.lastVisibleWindow then
            MainMenu.lastVisibleWindow.visible = true
        end
    end)


Ui.EventMonitor:subscribe(
    "OnMainMenuStateTransitFinished",
    function()
        if MainMenu.getState() == MainMenu.State.Main then
            return
        end

        MainMenu.lastVisibleWindow = MainMenu.getVisibleWindow()
        if MainMenu.lastVisibleWindow then
            MainMenu.lastVisibleWindow.visible = false
        end
    end)


function MainMenu.getVisibleWindow()
    local windows =
    {
        ModViewer.MainWindow,
        Promo.Window,
        ModManager.Window
    }

    local w = tableFirst(windows, function(w) return w.visible end)
    return w
end
