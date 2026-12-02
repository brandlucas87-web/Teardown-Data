local originalMenu = Menu
local originalRestart = Restart
local originalSetPaused = SetPaused
local originalIsMultiplayer = IsMultiplayer
local originalIsTestingMp = IsTestingMp
local originalIsPlayerHost = IsPlayerHost
local originalGetTextSize = GetTextSize

local function drawPauseFallback()
	UiPush()
		UiBlur(1.0)
		UiColor(0.7, 0.7, 0.7, 0.25)
		UiRect(UiWidth(), UiHeight())
	UiPop()

	UiModalBegin()
	UiPush()
		UiTranslate(UiCenter(), UiMiddle())
		UiAlign("center middle")
		UiColor(0, 0, 0, 0.75)
		UiRoundedRect(500, 370, 16)

		UiTranslate(0, -115)
		UiColor(0.96, 0.96, 0.96)
		UiFont("bold.ttf", 36)
		UiText("loc@PAUSE_UPPERCASE")

		UiTranslate(0, 85)
		UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
		UiFont("regular.ttf", 27)
		if UiTextButton("loc@UI_BUTTON_CONTINUE", 440, 58) then
			SetPaused(false)
		end
		UiTranslate(0, 74)
		if UiTextButton("loc@UI_BUTTON_MAIN_MENU", 440, 58) then
			Menu()
		end
	UiPop()
	UiModalEnd()
end

function levelPauseEnter()
	SetBool("game.paused", false)
	SetBool("game.pause.visible", false)
	SetString("game.pause.action", "")
	gPaused = false
	gActiveMods = false
	gPhotoMode = false
	gPhotoHideSettings = false
	gPhotoHideUi = false
	gMissionMode = false
	gPauseMenuSubtitle = ""
	gUiScaleUpFactor = GetBool("game.largeui") and 1.3 or 1.0
	intentConfirmAlpha = 0
	pauseMenuAlpha = 0
	optionsAlpha = 0
	gameModesAlpha = 0
	gameModesOnly = 0
	mapsAlpha = 0
	mapsOnly = 0
	gPauseBarWidth = 300
	gPauseBarScroll = 0
	gPauseBarScrollSmooth = 0
	gPauseBarPage = 1
	if PlayerKickMenu then
		PlayerKickMenu.visible = false
	end
	Menu = function()
		SetString("game.pause.action", "main_menu")
	end
	Restart = function()
		SetString("game.pause.action", "restart")
	end
	SetPaused = function(paused)
		SetBool("game.paused", paused)
	end
	IsMultiplayer = function()
		return false
	end
	IsTestingMp = function()
		return false
	end
	IsPlayerHost = function()
		return false
	end
	GetTextSize = function(...)
		return UiGetTextSize(...)
	end
end

function levelPauseDraw()
	if not GetBool("game.paused") and (pauseMenuAlpha or 0) <= 0 then
		SetBool("game.pause.visible", false)
		return
	end

	SetBool("game.pause.visible", true)
	if type(pauseMenu) == "function" then
		pauseMenu()
	else
		drawPauseFallback()
	end

	if gActiveMods and type(drawActiveMods) == "function" then
		UiMakeInteractive()
		SetBool("game.disablepause", true)
		drawActiveMods()
		UiPush()
			UiTranslate(UiCenter() - 484 / 2, UiMiddle() - 890 / 2)
			if InputPressed("menu_cancel") or
				(InputPressed("lmb") and not UiIsMouseInRect(484, 890)) then
				gActiveMods = false
				SetPaused(false)
			end
		UiPop()
	end

	if gPhotoMode then
		gPhotoMode = false
		SetPaused(false)
	end
	SetBool("game.pause.visible",
		GetBool("game.paused") or (pauseMenuAlpha or 0) > 0)
end

function levelPauseReturnToMenu()
	SetBool("game.paused", false)
	SetBool("game.pause.visible", false)
	Menu = originalMenu
	Restart = originalRestart
	SetPaused = originalSetPaused
	IsMultiplayer = originalIsMultiplayer
	IsTestingMp = originalIsTestingMp
	IsPlayerHost = originalIsPlayerHost
	GetTextSize = originalGetTextSize
end
