#include "game.lua"
#include "options.lua"
#include "score.lua"
#include "map.lua"

#include "script/common.lua"
#include "script/include/player.lua"

#include "components/photomode_view.lua"
#include "components/active_mods_view.lua"
#include "components/end_screen.lua"
#include "components/common_components.lua"
#include "components/tutorial_window.lua"
#include "ui/playerkickmenu.lua"

#include "ui/ui_helpers.lua"



gSelectedToolFlash = nil
gSelectedToolGroup = nil

local flyoverPlayerId = ""

local SPACE = 10
local SPACE_PC = 6
local BUTTON_HEIGHT = 42
local HINT_OFFSET = 22
local BUTTON_WIDTH = 300
local SIDE_PADDING = 35
local BOTTOM_PADDING = 50
local TOP_TEXT_PADDING = 25
local BOTTOM_TEXT_PADDING = 25
local TITLE_HEIGHT = 36
local SUBTITLE_HEIGHT = 27
local PAUSE_WIDTH = BUTTON_WIDTH + SIDE_PADDING * 2
local GAME_MODES_LIST_WIDTH = 382
local selectedGameMode = "-"
local selectedMap = "-"
local focusSelectedGameModeOnOpen = false
local focusSelectedMapOnOpen = false
local focusSelectedGameModePendingIdx = 0
local focusSelectedMapPendingIdx = 0
local focusSelectedGameModePendingFrames = 0
local focusSelectedMapPendingFrames = 0
local GAME_MODES_LIST_ITEM_PADDING = 4
local GAME_MODES_LIST_ITEM_HEIGHT = 38
local GAME_MODES_LIST_ITEMS = 8
local GAME_MODES_LIST_HEIGHT = GAME_MODES_LIST_ITEMS * GAME_MODES_LIST_ITEM_HEIGHT + (GAME_MODES_LIST_ITEMS-1) * GAME_MODES_LIST_ITEM_PADDING
local GAME_MODES_INFO_PANEL_WIDTH = 320
local GAME_MODES_INFO_PANEL_PADDING = 14
local GAME_MODES_INFO_PANEL_GAP = 12
local GAME_MODES_INFO_PANEL_FONT_SCALE = 1.23
local GAME_MODES_LIST_TEXT_LEFT_PADDING = 10
local GAME_MODES_LIST_TEXT_RIGHT_PADDING = 44

local function initGameModes()
	gameModesAlpha = 0
	gameModesOnly = 0
	mapsAlpha = 0
	mapsOnly = 0

	local thumbBackground = 
	{
		w = 18,
		h = GAME_MODES_LIST_HEIGHT,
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
	}

	local thumb = 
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
	}

	gameModesScrollbar = UiCreateScrollBar(thumb, thumbBackground)
	gameModesScrollbar.itemsPadding = GAME_MODES_LIST_ITEM_PADDING
	gameModesScrollbar.allowListDrag = true
	gameModesScrollbar.forceShowScrollbar = true
	gameModesScrollbar.scrollbarOffset = 4

	mapsScrollbar = UiCreateScrollBar(thumb, thumbBackground)
	mapsScrollbar.itemsPadding = GAME_MODES_LIST_ITEM_PADDING
	mapsScrollbar.allowListDrag = true
	mapsScrollbar.forceShowScrollbar = true
	mapsScrollbar.scrollbarOffset = 4
end

function invertQuat(quat)
	return Quat(-quat[1], -quat[2], -quat[3], quat[4])
end

function init()
	gPaused = false
	gPauseBarWidth = 300
	gPauseBarScroll = 0
	gPauseBarScrollSmooth = 0
    gPauseBarPage = 1
	gAlarm = false

	gPlayerHitFactor = 0.0
	gPlayerKillFactor = 0.0

	gToolSelectWidth = 200
	gToolSelectAlpha = 0
	gToolGroupScrollPos = {1, 1, 1, 1, 1, 1}
	gToolGroupScrollSmooth = {1, 1, 1, 1, 1, 1}
	
	gPhotoMode = false
	gPhotoHideSettings = false
	gPhotoHideUi = false
	gPhotoDofDepth = 30
	gPhotoDofScale = 1
	gPhotoExposure = 1
	gPhotoBloom = 1
	gPhotoFov = 90
	gPhotoTool = false
	gPhotoCharacter = false
	gPhotoTransform = Transform()
	gPhotoTransformInitial = Transform()
	gPhotoRotYaw = 0
	gPhotoRotPitch = 0
	gPhotoRotRoll = 0
	gPhotoSpeed = 1.0
	gPhotoTimeFromLastZoomChange = 0.0
	gPhotoFreeSpacePrimaryTouchId = 0
	gPhotoFreeSpaceSecondaryTouchId = 0
	gPhotoFreeSpaceTouchStartTime = 0.0
	gPhotoFreeSpaceTouchPos = {0.0, 0.0}
	gPhotoRotTouchPendingYaw = 0
	gPhotoRotTouchPendingPitch = 0
	gPhotoFreeCam = false
	
	gActiveMods = false
	
	gNotification = ""
	gNotificationIcons = {}
	gNotificationTimer = 0

	gPickInfo = false
	gPickInfoText = ""
	gPickInfoAlpha = 0
	gPickInfoTimer = 0
	gPickInfoChars = 0
	
	gHurtFade = 0
	gLastHealth = 1

	gCashDisplay = GetInt("savegame.cash")
	gCashScale = 0
	gCashCount = 0
	gCashFlash = 0

	gPauseMenuSubtitle = ""

	endfade = 0
	pauseMenuAlpha = 0
	optionsAlpha = 0
	notificationAlpha = 0
	intentConfirmAlpha = 0
	initGameModes()

	showHealth = false
	healthFade = 0
	
	local gShowTitle = false
	gMissionMode = isInMission()
	gHubMode = false

	gHintInfoScale = 0
	gHintInfo = ""

	gTouchToolSelectMode = false
	gTouchGrabLockMode = false
	gTouchCrouchLockMode = false

	gMissionId = GetString("game.levelid")
	
	gSelectedTool = nil
	
	local showLargeUI = GetBool("game.largeui")
	gUiScaleUpFactor = 1.0
	if showLargeUI then
		gUiScaleUpFactor = 1.3
	end
	
	gEndingSequence = 0.0

	if GetString("game.mod") ~= "" then
		gMissions[gMissionId] = {}
		gMissions[gMissionId].title=GetString("game.mod.title")
		gMissions[gMissionId].desc=GetString("game.mod.description")
		gMissions[gMissionId].securityTitle=""
		gMissions[gMissionId].securityDesc=""
		gMissions[gMissionId].primary=0
		gMissions[gMissionId].secondary=0
		gMissions[gMissionId].required=0
		gMissions[gMissionId].bonus = {}
	elseif gMissionId == "about" or string.sub(gMissionId,1,6) == "ending" then
		gMissions[gMissionId] = {}
		gMissions[gMissionId].title=""
		gMissions[gMissionId].desc=""
		gMissions[gMissionId].securityTitle=""
		gMissions[gMissionId].securityDesc=""
		gMissions[gMissionId].primary=0
		gMissions[gMissionId].secondary=0
		gMissions[gMissionId].required=0
		gMissions[gMissionId].bonus = {}
	elseif gMissionId == "" then
		gMissionId = "tmp"
		gMissions[gMissionId] = {}
		gMissions[gMissionId].title="loc@TITLE_MISSION_TITLE"
		gMissions[gMissionId].desc="loc@DESC_MISSION_TITLE"
		gMissions[gMissionId].securityTitle="loc@SECURITYTITLE_UNKNOWN"
		gMissions[gMissionId].securityDesc="loc@SECURITYDESC_UNKNOWN"
		gMissions[gMissionId].primary=GetInt("level.primary")
		gMissions[gMissionId].secondary=GetInt("level.secondary")
		gMissions[gMissionId].required=GetInt("level.required")
		gMissions[gMissionId].bonus = {}
	elseif string.sub(gMissionId,1,3)=="hub" then
		gMissions[gMissionId] = {}
		gMissions[gMissionId].title="loc@TITLE_LCKELLE_TEARDOWN_SERVICES"
		gMissions[gMissionId].desc="loc@DESC_LCKELLE_TEARDOWN_SERVICES"
		if string.sub(gMissionId,1,4)=="hub3" and string.len(gMissionId)==5 then
			gMissions[gMissionId].title="loc@TITLE_MURATORI_BEACH"
			gMissions[gMissionId].desc="loc@DESC_MURATORI_BEACH_1"
		end
		if string.sub(gMissionId,1,5)=="hub_c" then
			gMissions[gMissionId].title="loc@TITLE_MURATORI_BEACH"
			gMissions[gMissionId].desc="loc@DESC_MURATORI_BEACH_2"
		end
		gMissions[gMissionId].securityTitle=""
		gMissions[gMissionId].securityDesc=""
		gMissions[gMissionId].primary=0
		gMissions[gMissionId].secondary=0
		gMissions[gMissionId].required=0
		gMissions[gMissionId].bonus = {}
		gHubMode = not GetBool("level.sandbox")
	elseif string.sub(gMissionId,1,3)=="ch_" then
		gMissions[gMissionId] = {}
		gMissions[gMissionId].title=gChallenges[gMissionId].title
		gMissions[gMissionId].desc=gChallenges[gMissionId].desc
		gMissions[gMissionId].securityTitle=""
		gMissions[gMissionId].securityDesc=""
		gMissions[gMissionId].primary=0
		gMissions[gMissionId].secondary=0
		gMissions[gMissionId].required=0
		gMissions[gMissionId].bonus = {}
	elseif gMissions[gMissionId] then
		if gMissions[gMissionId].primary~=GetInt("level.primary") then
			print(GetTranslatedStringByKey("WARNING_PRIMARY"))
		end
		if gMissions[gMissionId].secondary~=GetInt("level.secondary") then
			print(GetTranslatedStringByKey("WARNING_SECONDARY"))
		end
		if gMissions[gMissionId].required~=GetInt("level.required") then
			print(GetTranslatedStringByKey("WARNING_REQUIRED"))
		end
		gShowTitle = true
	else 
		for i=1,#gSandbox do
			if gSandbox[i].id == gMissionId then
				gMissions[gMissionId] = {}
				gMissions[gMissionId].title = gSandbox[i].name
				gMissions[gMissionId].desc = "loc@DESC_FREE_ROAM"
				gMissions[gMissionId].securityTitle=""
				gMissions[gMissionId].securityDesc=""
				gMissions[gMissionId].primary=0
				gMissions[gMissionId].secondary=0
				gMissions[gMissionId].required=0
				gMissions[gMissionId].bonus = {}
			end
		end
	end

	if gMissions[gMissionId] ~= nil then
	gMissionTitle = gMissions[gMissionId].title
	end

	spawnPos = GetPlayerPos()
	titleFade = 0
	titleTimer = 0
	if gShowTitle then
		titleFade = 1
		titleTimer = 3
	end

	gState = ""

	mapInit(gMissionId)

	Options.Tabs:Init()

	gButtonDown = nil
end

local function buttonDown(id, width, height)
	local hovered = UiIsMouseInRect(width, height) and UiReceivesInput()
	local down = gButtonDown == id

	if hovered and not down and InputPressed("lmb") then
		gButtonDown = id
		down = true
	end
	return down and hovered
end


-- TODO: remove when not needed
local mpTestInfoPanelOpen = false
function drawDebugInfo()

	if GetBool("game.test.enabled") then
		-- draw yellow border
		if GetBool("game.test.hasfocus") then
			UiPush()
				local thickness = 6
				UiColor(1.0, 1.0, 0.5)
				UiRect(UiWidth(), thickness)
				UiRect(thickness, UiHeight())
				UiTranslate(0, UiHeight()-thickness)
				UiRect(UiWidth(), thickness)
				UiTranslate(0, -(UiHeight()-thickness))
				UiTranslate(UiWidth() - thickness, 0)
				UiRect(thickness, UiHeight())
			UiPop()
		end
	
		UiPush()
			UiFont("bold.ttf", 32)
			local text = GetPlayerName()
			local textSize = UiGetTextSize(text)
	
			local isAudible = GetBool("game.test.audible")
	
			UiAlign("left middle")
			UiTranslate(20, 354)
			UiColor(0,0,0, 0.5)

			local width = textSize + 38

			if isAudible then
				width = width + 40
			end

			UiImageBox("common/box-solid-10.png", width, 54, 10, 10)
	
			if GetBool("game.test.hasfocus") then
				UiColor(1,1,0.5)
			else
				UiColor(1,1,1)
			end
	
			UiAlign("left middle")
			UiTranslate(18, 0)
			UiText(text)
			if isAudible then
				UiTranslate(width - 72, 0)
				UiImage("ui/menu/multiplayer/audio_ico.png")
			end	
		UiPop()

		if InputPressed("F6") then
			mpTestInfoPanelOpen = not mpTestInfoPanelOpen
		end

		
		local margin = 20
		if mpTestInfoPanelOpen then

			UiPush()
				UiAlign("top left")
				UiFont("bold.ttf", 32)

				local f7Text = GetTranslatedStringByKey("loc@UI_TEXT_MT_CLIENT_INPUT,".."F7")
				local f8Text = GetTranslatedStringByKey("loc@UI_TEXT_MT_CLIENT_AUDIO,".."F8")
				local f4Text = GetTranslatedStringByKey("loc@UI_TEXT_MT_CLOSE_ALL,".."F4")

				local panelWidth = math.max(UiGetTextSize(f7Text), UiGetTextSize(f8Text), UiGetTextSize(f4Text)) + margin * 2

				UiColor(0,0,0, 0.5)
				UiTranslate(margin, 470)
				UiImageBox("common/box-solid-10.png", panelWidth, 127, 10, 10)
				UiColor(1,1,1)
				UiTranslate(margin, 18)
				UiText(f7Text)
				UiTranslate(0, 34)
				UiText(f8Text)
				UiTranslate(0, 34)
				UiText(f4Text)
			UiPop()
		end

		UiPush()
			UiAlign("top left")
			UiFont("bold.ttf", 32)

			local headerWidth = UiGetTextSize(GetTranslatedStringByKey("loc@UI_TEXT_MT_INFO,".."F6")) + 2 * margin + 20

			UiColor(0,0,0, 0.5)
			UiTranslate(margin, 400)
			UiImageBox("common/box-solid-10.png", headerWidth, 54, 10, 10)
			
			if mpTestInfoPanelOpen then
				UiColor(1,1,0.5)
			else
				UiColor(1,1,1)
			end
			UiTranslate(margin, 18)
			UiText(GetTranslatedStringByKey("loc@UI_TEXT_MT_INFO,".."F6"))
			if not mpTestInfoPanelOpen then
				UiTranslate(headerWidth - margin - 34 + 23 ,23)
				UiRotate(180)
			else
				UiTranslate(headerWidth - margin - 34 ,0)
			end
			
			UiImage("common/arrow_down_header_ico.png")
		UiPop()
	end

	UiPush()


	UiTranslate(UiWidth() - 20,  200)
	UiColor(1,1,1)
	UiFont("bold.ttf", 24)
	UiAlign("right");

	UiTranslate(0,  20)

	if GetBool("game.network.checksum_mismatch") then
		UiColor(1,0.5,0.5)
		UiText("Client chksum mismatch")
    end

    UiPop()
end


function onLanguageChanged()
	if GetString("game.mod") ~= "" then
		gMissions[gMissionId].title = GetString("game.mod.title")
		gMissions[gMissionId].desc = GetString("game.mod.description")
	end

	if gPaused then
		PauseMenu.updateLoadSaveStatus()
	end
end


function onHudLoaded()
	if GetString("game.mod") ~= "" then
		gMissions[gMissionId].title = GetString("game.mod.title")
		gMissions[gMissionId].desc = GetString("game.mod.description")
	end
end


function drawTool()
	local isDesktop = IsRunningOnDesktop() --and not (LastInputDevice() == UI_DEVICE_GAMEPAD)
	UiPush()
		UiScale(gUiScaleUpFactor)	
		UiTranslate(0, UiHeight()/gUiScaleUpFactor)

		UiAlign("top left")
		
		local currentTool = string.lower(GetString("game.player.tool"))
		if not gSelectedTool then
			gSelectedTool = currentTool
			gSelectedToolFlash = 1
			gSelectedToolGroup = 0
		else
			if gSelectedTool ~= currentTool then
				gSelectedTool = currentTool
				gSelectedToolFlash = 1
				SetValue("gSelectedToolFlash", 0, "easeout", 0.3)
			end
		end
		
		gSelectedToolGroup = GetInt("game.tool."..currentTool..".group")

		local toolSelect = GetBool("game.player.toolselect")
		if gToolSelectAlpha == 0 and toolSelect then SetValue("gToolSelectAlpha", 1, "easeout", 0.25) end
		if gToolSelectAlpha == 1 and not toolSelect then SetValue("gToolSelectAlpha", 0, "easein", 0.25) end
		if gToolSelectAlpha > 0 then
			UiPush()
				UiColorFilter(1,1,1, gToolSelectAlpha)

				UiScale(1, gToolSelectAlpha)
				local toolItemWidth = 230/gUiScaleUpFactor
				local toolGroupSpacing = 20/gUiScaleUpFactor
				local w = toolItemWidth
				local windowToolWidth = 200/gUiScaleUpFactor
				local toolSelectWidth = gToolSelectWidth
				local groupIdFrameWidth = 28
				local currentToolItemHeight = 0
				local lockedSelection = GetBool("game.player.toolselectlocked")
				gToolSelectWidth = 0
				for g=1,6 do

					local toolList = {}
					local tools = ListKeys("game.tool")
					for i=1, #tools do
						local toolId = tools[i]
						local group = GetInt("game.tool."..toolId..".group")
						local enabled = GetBool("game.tool."..toolId..".enabled")
						if group == g and enabled then				
							toolList[#toolList+1] = { id=toolId, index=GetInt("game.tool."..toolId..".index")}
						end
					end

					if #toolList > 0 then
						table.sort(toolList, function(a, b) return a.index < b.index end)

						UiPush()
							UiTranslate(0, -121)
							UiTranslate(UiCenter() / gUiScaleUpFactor - toolSelectWidth / 2 + toolItemWidth, 0)

							Ui:MediumFont(isDesktop and 16 or 22)
							UiTextOutline(1, 1, 1, 1, 0.1)
							UiAlign("center")
							UiTextAlignment("center")
							UiWordWrap((windowToolWidth - 10))

							local toolsNames = {}
							local availability = {}
							local namesSizes = { w = {}, h = {}, x = {}, y = {} }
							for i=1,#toolList do
								local id = toolList[i].id
								local key = GetString("game.tool."..id..".name")
								local name = key
								if HasTranslationByKey(key) then
									name = GetTranslatedStringByKey(key)
								end
								toolsNames[i] = name
								availability[i] = GetBool("game.tool."..id..".selectable")
								namesSizes.w[i], namesSizes.h[i], namesSizes.x[i], namesSizes.y[i] = UiGetTextSize(name)
							end

							local currentToolIdx = 1
							local windowHeight = 0
							local renderFrom = 1
							local renderTo = 5

							if #toolList > 5 then
								for i=1, #toolList do
									if currentTool == toolList[i].id then
										currentToolIdx = i
									end
								end
								if currentToolIdx < gToolGroupScrollPos[g]+2 then
									gToolGroupScrollPos[g] = math.max(1, gToolGroupScrollPos[g] - 1)
								end
								if currentToolIdx > gToolGroupScrollPos[g]+2 then
									gToolGroupScrollPos[g] = math.min(#toolList-4, gToolGroupScrollPos[g] + 1)
								end

								if currentToolIdx < 3 then
									renderFrom = 1
									renderTo = 5
								elseif currentToolIdx > #toolList - 2 then
									renderFrom = #toolList - 4
									renderTo = #toolList
								else
									renderFrom = currentToolIdx - 2
									renderTo = currentToolIdx + 2
								end

								for i=renderFrom,renderTo do
									currentToolItemHeight = namesSizes.h[i] + 8
									windowHeight = windowHeight + currentToolItemHeight
								end
							else
								gToolGroupScrollPos[g] = 1
								windowHeight = 45 * 5
								renderTo = #toolList
							end

							local toolItemHeight = 45

							local isListOverscrolled = math.abs(currentToolIdx-gToolGroupScrollPos[g]) > 5
							if isListOverscrolled then
								gToolGroupScrollPos[g] = currentToolIdx
								if currentToolIdx > gToolGroupScrollPos[g] then
									gToolGroupScrollSmooth[g] = currentToolIdx - 1
								else
									gToolGroupScrollSmooth[g] = currentToolIdx + 1
								end
							end

							UiPush()
								local groupNumberPos = -106 - groupIdFrameWidth

								-- window size
								UiTranslate(-0.5 * toolItemWidth, -windowHeight - (0.7 * toolItemHeight))
								UiWindow(toolItemWidth, windowHeight + toolItemHeight * 0.1, #toolList > 5)
								UiTranslateToScreenBottomEdge(0, groupNumberPos + 20)

								-- list scroll
								UiTranslate(0.5 * toolItemWidth, 0)
								local diff = gToolGroupScrollPos[g] - gToolGroupScrollSmooth[g]
								gToolGroupScrollSmooth[g] = gToolGroupScrollSmooth[g] + diff * 0.2
								local bottomPadding = (-130 + diff*60)
								UiTranslateToScreenBottomEdge(0, bottomPadding)

								for i=renderTo, renderFrom, -1 do
									local id = toolList[i].id

									-- distance between tools in list
									
									currentToolItemHeight = namesSizes.h[i] + 8
									UiTranslate(0, -currentToolItemHeight)

									local usedWindowToolWidth = windowToolWidth
									if namesSizes.w[i] > usedWindowToolWidth then
										usedWindowToolWidth =  namesSizes.w[i]
									end

									if #toolList <= 5 or (i >= renderFrom and i <= renderTo) then
										UiPush()
											local linesCount = math.floor(namesSizes.h[i] / UiFontHeight())
											if (namesSizes.h[i] / UiFontHeight()) % 1.0 > 0.5 then
												linesCount = linesCount + 1
											end
											linesCount = linesCount < 1 and 1 or linesCount

											if id == currentTool then
												UiTranslate(-0.75 * usedWindowToolWidth, -0.75 * currentToolItemHeight)
												local clipHeight = 2 * currentToolItemHeight
												--UiClipRect(1.5 * usedWindowToolWidth, clipHeight)
												UiTranslate(0.75 * usedWindowToolWidth, 0.75 * currentToolItemHeight)
												UiScale(1 + gSelectedToolFlash * 0.4)
												
												UiPush()
													UiTranslate(namesSizes.x[i], namesSizes.y[i] - namesSizes.h[i] - 4)
													UiColor(0,0,0,0.4)
													UiImageBox("common/box-solid-10.png", usedWindowToolWidth, currentToolItemHeight, 8, 8)
												UiPop()
												UiColor(1,1,0.5,1)
											else
												if not availability[i] or lockedSelection and gSelectedToolGroup ~= g then
													UiColorFilter(1, 1, 1, 0.2)
												elseif g ~= gSelectedToolGroup then
													UiColorFilter(1, 1, 1, 0.6)
												end

												UiColor(1,1,1)
											end
											UiAlign("center bottom")
											UiPush()
											UiTranslate(namesSizes.x[i], namesSizes.y[i])
											UiText(toolsNames[i])
											UiPop()
										UiPop()
									end
								end
							UiPop()
						UiPop()
						UiPush()
							if isDesktop then
								if g ~= gSelectedToolGroup then
									UiColorFilter(1, 1, 1, 0.6)
								end
								UiTranslate(0, groupNumberPos)
								UiTranslate(UiCenter()/gUiScaleUpFactor-toolSelectWidth/2 + toolItemWidth/2, 0)
								UiAlign("center")
								UiTextAlignment("center")

								if lockedSelection and gSelectedToolGroup ~= g then
									UiColor(0.45, 0.45, 0.45, 1.0)
								else
									UiColor(1, 1, 1, 1)
								end

								UiImageBox("common/box-solid-6.png", groupIdFrameWidth, groupIdFrameWidth, 6, 6)
								UiColorFilter(1,1,1,1)
								UiColor(0,0,0)
								UiTranslate(0, 20)
								UiWordWrap(groupIdFrameWidth)
								Ui:BoldFont(16)

								UiColor(0,0,0)

								UiText(tostring(g))
								if gSelectedToolGroup == g then
									UiTranslate(0, 10)
									UiColor(1,1,0.5)
									UiRoundedRect(groupIdFrameWidth, 4, 2)
								end
							end
						UiPop()
						UiTranslate(w + toolGroupSpacing, 0)
						if gToolSelectWidth > 0 then
							gToolSelectWidth = gToolSelectWidth + toolGroupSpacing
						end
						gToolSelectWidth = gToolSelectWidth + w
					end
				end
			UiPop()
		end

		local t = currentTool
		UiTranslate(UiCenter()/gUiScaleUpFactor, -20)

		if currentTool ~= "none" then
			Ui:BoldFont(20)
			UiAlign("center bottom")

			local key = GetString("game.tool."..t..".name")
			local name = string.upper(key)
			if HasTranslationByKey(key.."_UPPERCASE") then
				name = GetTranslatedStringByKey(key.."_UPPERCASE")
			end
			UiText(name)

			UiPush()
				local w,_,_,_ = UiGetTextSize(name)
				local colorEnabled, r, g, b = GetPlayerColor()
				if colorEnabled then
					UiColor(r,g,b)
					UiTranslate(0,-20)
					UiRoundedRect(w, 4, 1)
					UiTranslate(0,28)
					UiRoundedRect(w, 4, 2)
				end				
			UiPop()


			UiTranslate(0, -30)
			local display = ""
			local ammo = GetInt("game.tool."..t..".ammo")
			--In sandbox mode, ammo is set to 9999, therefore do not display very large values
			if ammo < 9990 then
				if HasKey("game.tool."..t..".ammo.display") then
					display = GetString("game.tool."..t..".ammo.display")
				else
					display = (ammo == 0 and GetBool("game.tool."..t..".selectable")) and "" or tostring(ammo) -- custom tools with no ammo set should not display ammo
				end
				if display ~= "" then
					Ui:BoldFont(30)
					UiText(display)
				end
			end
		end
	UiPop()
end


function crosshair()
	if GetBool("game.player.tool.scope") then
		UiPush()
			UiAlign("center middle")
			local w = UiWidth()
			if w > 1920 then
				UiPush()
					local lb = (w-1920)*0.5+1
					UiColor(0,0,0)
					UiAlign("top left")
					UiRect(lb, UiHeight())
					UiTranslate(UiWidth(), 0)
					UiAlign("top right")
					UiRect(lb, UiHeight())
				UiPop()
			end
			local h = UiHeight()
			if h > 1080 then
				UiPush()
					local lb = (h-1080)*0.5+1
					UiColor(0,0,0)
					UiAlign("top left")
					UiRect(UiWidth(), lb)
					UiTranslate(0, UiHeight())
					UiAlign("bottom left")
					UiRect(UiWidth(), lb)
				UiPop()
			end
			UiTranslate(UiCenter(), UiMiddle());
			UiImage("hud/scope.png")
		UiPop()
	else
		if GetFloat("game.player.tool.zoom") > 1.0 and not GetBool("options.game.thirdperson") then
			UiPush()
				local alpha = (GetFloat("game.player.tool.zoom") - 1.0) / (GetFloat("game.player.tool.targetzoom") - 1.0)
				UiColor(0.0, 0.0, 0.0, 0.5 * clamp(alpha, 0.0, 1.0))
				local w,h = UiGetImageSize("hud/steroid.png")
				if w > 0 and h > 0 then
					UiScale(UiWidth()/w, UiHeight()/h)
					UiImage("hud/steroid.png")
				end
			UiPop()			
		end

		UiPush()			
			UiAlign("center middle")
			UiTranslate(UiCenter(), UiMiddle());
			local grabbing = GetBool("game.player.grabbing")
			if grabbing then
				UiPush()
					UiColor(1,1,1,0.75)
					UiTranslate(-3, -6)
					UiImage("hud/crosshair-hand.png")
				UiPop()
			end
			if not grabbing then
				if GetBool("hud.aimdot") then
					UiScale(1.0 + gPlayerHitFactor)
					UiColor(1.0, 1.0 - gPlayerKillFactor, 1.0 - gPlayerKillFactor)
					if GetBool("game.player.picking") then
						if GetBool("game.player.canusetool") then
							UiImage("hud/crosshair-ring.png")
						end
					end
					UiPush()
						UiImage("hud/crosshair-dot.png")
					UiPop()
					if GetString("game.player.tool") == "gun" then
						UiImage("hud/crosshair-gun.png")
					end
					if GetString("game.player.tool") == "shotgun" then
						UiPush()
						local spread = GetFloat("game.tool.shotgun.spread")
						UiScale(spread / 0.075)
						UiImage("hud/crosshair-shotgun.png")
						UiPop()
					end
					if GetString("game.player.tool") == "rocket" then
						UiImage("hud/crosshair-launcher.png")
					end
				end
			end
		UiPop()
	end
	SetBool("hud.aimdot", true)
end


function drawPickInfo()
	UiPush()
		local currentInfo = ""

		local pickBody = GetPlayerPickBody()
		if pickBody > 0 then
			--Prefer shape desc over body desc
			local shapeDesc = GetDescription(GetPlayerPickShape())
			if shapeDesc ~= "" then
				currentInfo = shapeDesc
			else
				currentInfo = GetDescription(GetPlayerPickBody())
			end
	
			--Only use part up to first semi-colon
			local i = string.find(currentInfo, ";")
			if i then
				currentInfo = string.sub(currentInfo, 1, i-1)
				currentInfo = trim(currentInfo)
			end

			if currentInfo ~= "" then
				currentInfo = GetTranslatedStringByKey(currentInfo)
			end
			
			--Add special info for targets and valuables
			if HasTag(pickBody, "target") then
				if currentInfo ~= "" then
					currentInfo = currentInfo .. " - "
				end
				if HasTag(pickBody, "optional") then
					currentInfo = currentInfo .. GetTranslatedStringByKey("CURRENTINFO_TARGET")
				else
					currentInfo = currentInfo .. GetTranslatedStringByKey("CURRENTINFO_PRIMARY_TARGET")
				end
			elseif HasTag(pickBody, "valuable") then
				local value = tonumber(GetTagValue(pickBody, "value"))
				if value > 0 then
					if currentInfo ~= "" then
						currentInfo = currentInfo .. " - "
					end
					currentInfo = currentInfo .. GetTranslatedStringByKey("CURRENTINFO_VALUE_$," .. value)
				end
			end
		end
		
		if GetBool("game.map.enabled") or GetBool("game.player.grabbing") or GetBool("game.player.usescreen") then
			currentInfo = ""
		end

		if currentInfo == "" then
			gPickInfoTimer = 0.5
		end
		if gPickInfoTimer > 0 then
			gPickInfoTimer = gPickInfoTimer - 0.01667
			currentInfo = ""
		end
		if currentInfo ~= "" then
			if gPickInfoText ~= currentInfo then
				gPickInfoText = currentInfo
				gPickInfoChars = 0
			end

			if GetBool("game.player.idling") then
				if not gPickInfo then
					SetValue("gPickInfoAlpha", 1, "linear", 0.2)
				end
				gPickInfo = true
			end
		else
			if gPickInfo then
				SetValue("gPickInfoAlpha", 0, "linear", 0.2)
			end
			gPickInfo = false
		end
		local alpha = gPickInfoAlpha
		if alpha > 0 then
			
			UiTranslate(UiCenter(), UiHeight()-150 - 120*gToolSelectAlpha)
			UiScale(gUiScaleUpFactor)			
			UiFont("bold.ttf", 28)
			UiWordWrap(1000)
			local w, h, px, py = UiGetTextSize(gPickInfoText)
			UiAlign("center middle")
			UiColor(0.5, 0.5, 0.5, 0.5)
			UiScale(1, alpha*0.5 + 0.5)
			UiColor(1,1,1,alpha*0.8)
			UiImageBox("common/box-solid-shadow-50.png", w, h, -50, -50)
			UiWindow(w, h)
			UiAlign("left")
			UiColor(0,0,0)
			UiTranslate(-px, h - py)
			gPickInfoChars = gPickInfoChars + 1
			UiText(gPickInfoText, false, gPickInfoChars)
		end
	UiPop()
end

local function count_in_string(s, p)
	local count = 0
	local i = 0
	local step = string.len(p)
	while true do
		i = string.find(s, p, i)
		if i == nil then break end
		i = i + step

		count = count + 1
	end

	return count
end

local ico = {}
ico.__index = function(_, key)
	local ico = Ui.ActionIcons[key]
	ico.style = "white"
	return ico
end
setmetatable(ico, ico)

function drawVehicle()
	UiPush()
		UiFont("bold.ttf", 20)
		UiTranslate(UiCenter(), UiHeight() - 40)	
		local health = GetFloat("game.vehicle.health")
		UiTranslate(-100, 0)
		progressBar(200, 20, health)
		UiColor(1,1,1)
		UiTranslate(100, -12)
		UiAlign("center middle")
		UiText("loc@UI_TEXT_VEHICLE_CONDITION")
	UiPop()

    local interact =  ico["driving:interact"]
    local handbrake = ico["driving:handbrake"]
    local action =    ico["driving:vehicle_action"]
    local lmb =       ico["driving:vehicle_raise"]
    local rmb =       ico["driving:vehicle_lower"]
    local fwd =       ico["driving:up"]
    local bwd =       ico["driving:down"]
    local left =      ico["driving:left"]
    local right =     ico["driving:right"]
    local leftStick = ico["gamepad_left_stick"]

	if left == right then
		right = ""
	end
	
	local lmbrmb = lmb / rmb
	local vehicle = GetPlayerVehicle()
	local isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD

	local info = {}

    if IsPlayerVehicleDriver(vehicle) then
	    if HasTag(vehicle, "CustomVehicleAction") then
		    if HasTag(vehicle, "CustomVehicleActionKey") then
			    info[#info+1] = {icon = ico[GetTagValue(vehicle, "CustomVehicleActionKey")], text =GetTranslatedStringByKey(GetTagValue(vehicle, "CustomVehicleAction"))}
		    else
			    info[#info+1] = {icon = action, text = GetTranslatedStringByKey(GetTagValue(vehicle, "CustomVehicleAction"))}
		    end
	    end

	    if HasTag(vehicle, "cranetop") then
		    info[#info+1] = {icon = left / right, text = "loc@UI_HUD_INFO_TURN"}
		    info[#info+1] = {icon = fwd / bwd, text = "loc@UI_HUD_INFO_EXTEND"}
		    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_RAISE_LOWER"}
		    info[#info+1] = {icon = action, text = "loc@UI_HUD_INFO_HOOK"}
	    else
		    info[#info+1] = {icon = fwd, text = "loc@UI_HUD_INFO_ACCELERATE"}
		    info[#info+1] = {icon = bwd, text = "loc@UI_HUD_INFO_REVERSE"}
		    if isGamepad then
			    info[#info+1] = {icon = leftStick, text = "loc@UI_HUD_INFO_STEER"}
		    else
			    info[#info+1] = {icon = left / right, text = "loc@UI_HUD_INFO_STEER"}
		    end
		    if HasTag(vehicle, "cranebottom") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_SUPPORT_LEGS"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "crane") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_ARM"}
			    info[#info+1] = {icon = action, text = "loc@UI_HUD_INFO_HOOK"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "dumptruck") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_BED"}
			    if not HasTag(vehicle, "boat") then
				    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
			    end
		    elseif HasTag(vehicle, "combine") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_THRESHER"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "frontloader") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_SHOVEL"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "skylift") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_LIFT"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "forklift") then
			    info[#info+1] = {icon = lmbrmb, text = "loc@UI_HUD_INFO_FORK"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "tank") then
			    info[#info+1] = {icon = lmb, text = "loc@UI_HUD_INFO_FIRE"}
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_BRAKE"}
		    elseif HasTag(vehicle, "boat") then
		    else
			    info[#info+1] = {icon = handbrake, text = "loc@UI_HUD_INFO_HANDBRAKE"}
		    end
	    end
    end
	if not HasTag(vehicle, "noexit") then
		info[#info+1] = {icon = interact, text = "loc@UI_HUD_INFO_EXIT_VEHICLE"}
	end

	UiPush()
	UiAlign("top left")

	local kw = 0
	local vw = 0
	for i=1, #info do
		UiFont("bold.ttf", 27)
		local w0 = 0
		w0 = info[i].icon.w + 5
		UiFont("regular.ttf", 27)
		local w1 = Ui.GetTextSize(info[i].text)
		kw = math.max(kw, w0)
		vw = math.max(vw, w1)
	end

	local iconSize = 42

	local w = kw + vw + 60
	local h = #info * (iconSize + 6) + 20

	SetInt("game.hud.hintH", h + GetInt("game.hud.hintH"))

	UiTranslate(UiWidth() - w - 20, UiHeight() - h - 20 - healthFade * 50)
	UiColor(0,0,0,0.75)
	UiRoundedRect(w, h, 8)
	UiTranslate(kw + 25, 10)
	UiColor(1,1,1)

	for i=1, #info do
		local icon = info[i].icon
		local func = info[i].text

		do
			UiPush()
				UiTranslate(0, iconSize / 2)
				UiAlign("right middle")
				UiFont("regular.ttf", 30)
				UiTranslate(-icon.w - 10, -info[i].icon.h / 2)
				icon:draw()
			UiPop()
		end

		UiPush()
			UiTranslate(0, iconSize / 2)
			UiAlign("left middle")
			UiFont("regular.ttf", 27)
			UiColorFilter(1, 1, 1, 0.7)
			UiText(func)
		UiPop()
		UiTranslate(0, iconSize+6)
	end
	UiPop()
end

function photoModeGamepad()
	if not GetBool("game.paused") then
		gPhotoMode = false
	end
	if gPhotoMode then
		local firstFrame = false
		if GetInt("game.screenshot") == 0 then
			SetInt("game.screenshot", 1)
			gPhotoFov = GetFloat("options.gfx.fov")
			local playerOrientation = GetPlayerOrientation()
			PhotomodeOptions.freeCamera = 
				playerOrientation[1] ~= 0 or playerOrientation[2] ~= 0 or 
				playerOrientation[3] ~= 0 or playerOrientation[4] ~= 1
			
			if PhotomodeOptions.freeCamera then
				gPhotoFreeCam = true
				freeCameraParams.currentIdx = 2
			else
				gPhotoFreeCam = false
				freeCameraParams.currentIdx = 1
			end
			gPhotoTransform = GetCameraTransform()
			gPhotoTransformInitial = TransformCopy(gPhotoTransform)
			gPhotoRotPitch, gPhotoRotYaw, _ = GetQuatEuler(gPhotoTransform.rot)
			gPhotoRotTouchPendingYaw = 0
			gPhotoRotTouchPendingPitch = 0
			gPhotoRotRoll = 0
			firstFrame = true
		end

		UiMute(1, GetBool("level.alarm"))

		-- TiltValue can be changed from multiple sources (input and UI), we need to keep it in sync
		PhotomodeOptions.TiltValue = gPhotoRotRoll

		if not gPhotoHideUi then
			drawPhotomode()
		end

		-- update parameters of generated UI
		if gPhotoFreeCam ~= PhotomodeOptions.freeCamera then
			if not PhotomodeOptions.freeCamera then
				gPhotoTransform = TransformCopy(gPhotoTransformInitial)
				gPhotoTransform.rot = QuatLookAt(gPhotoTransform.pos, VecAdd(gPhotoTransform.pos, QuatRotateVec(gPhotoTransform.rot, Vec(0,0,-1))))
				gPhotoRotPitch, gPhotoRotYaw, _ = GetQuatEuler(gPhotoTransform.rot)		
				gPhotoRotRoll = 0
			end
			SetInt("game.screenshot", 1)
		end

		gPhotoFreeCam = PhotomodeOptions.freeCamera

		-- for photomode we do not want to draw a cursor
		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)	
		end
	
		-- update parameters of generated UI
        PhotomodeOptions.showOptions = not gPhotoHideSettings
	    gPhotoDofScale = PhotomodeOptions.DOFValue
        gPhotoBloom = PhotomodeOptions.BloomValue
        gPhotoExposure = PhotomodeOptions.ExposureValue
	    gPhotoTool = PhotomodeOptions.showTool
	    gPhotoCharacter = PhotomodeOptions.showCharacter
	    PhotomodeOptions.yawValue = tonumber(string.format("%.1f", gPhotoRotYaw)) 
        PhotomodeOptions.pitchValue = tonumber(string.format("%.1f", gPhotoRotPitch))
       	PhotomodeOptions.rollValue = tonumber(string.format("%.1f", gPhotoRotRoll))
        PhotomodeOptions.heightValue = tonumber(string.format("%.1f", gPhotoTransform.pos[2]))
        PhotomodeOptions.scaleValue = tonumber(string.format("%.1f", -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)))

		if InputPressed("menu_accept") then
			if IsRunningOnPC() or IsRunningOnApple() then
				UiSound("hud/photo-shot.ogg")
				Command("game.screenshot")
			else
				gPhotoHideUi = not gPhotoHideUi	
			end
		end

		if InputPressed("menu_cancel") then
			gPhotoMode = false
			gPhotoHideUi = false
			SetPaused(false)
		end

		-- because photomode is running in MODE_MENU, engine disables "lmb" and "rmb" actions for InputPressed and InputReleased check.
		-- so, we are using InputDown, for zoom.
		if GetTime() - gPhotoTimeFromLastZoomChange > 0.15 then
			-- zoom in
			if InputDown("lmb") then
				local fov = gPhotoFov
				local zoom = -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)
				zoom = clamp(zoom + 0.1, 0.5, 3.0)
				fov = 180 / math.pow(2,zoom)
				gPhotoFov = clamp(fov, 20, 140)
			end

			-- zoom out
			if InputDown("rmb") then
				local fov = gPhotoFov
				local zoom = -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)
				zoom = clamp(zoom - 0.1, 0.5, 3.0)
				fov = 180 / math.pow(2,zoom)
				gPhotoFov = clamp(fov, 20, 140)
			end
			gPhotoTimeFromLastZoomChange = GetTime()
		end

		if InputPressed("mmb") then
			gPhotoHideSettings = not gPhotoHideSettings
		end
		
		if InputPressed("interact") then
			local ct = GetCameraTransform()
			local x,y = UiWidth() / 2, UiHeight() / 2
			local dir = UiPixelToWorld(x, y)
			QueryRequire("visible")
			QueryInclude("player tool")
			local hit, dist = QueryRaycast(ct.pos, dir, 1000)
			local oldDepth = gPhotoDofDepth
			local newDepth
			if hit then
				local fwd = TransformToParentVec(ct, Vec(0,0, -1))
				newDepth = VecDot(VecScale(dir, dist), fwd)
			else
				newDepth = 300
			end
			SetValue("gPhotoDofDepth", newDepth, "cosine", 0.25)
			local vol = clamp(math.abs(1.0/newDepth - 1.0/oldDepth)*10.0, 0.1, 1.0)
			UiSound("hud/photo-focus"..math.random(0, 2)..".ogg", vol)
		end

		local exposure = math.pow(gPhotoExposure, 5)
		local bloom = math.pow(gPhotoBloom, 5)
		if 	math.abs(GetFloat("game.screenshot.dof.min")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.max")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.scale")-gPhotoDofScale) > 0.01 or
			math.abs(GetFloat("game.screenshot.exposure")-exposure) > 0.01 or
			math.abs(GetFloat("game.screenshot.bloom")-bloom) > 0.01 or 
			math.abs(GetFloat("game.screenshot.fov")-gPhotoFov) > 0.001 or 
			GetBool("game.screenshot.tool") ~= gPhotoTool or
			GetBool("game.screenshot.character") ~= gPhotoCharacter then 
			SetInt("game.screenshot", 1) 
		end
		SetFloat("game.screenshot.dof.min", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.max", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.scale", gPhotoDofScale)
		SetFloat("game.screenshot.exposure", exposure)
		SetFloat("game.screenshot.bloom", bloom)
		SetFloat("game.screenshot.fov", gPhotoFov)
		SetBool("game.screenshot.tool", gPhotoTool)
		SetBool("game.screenshot.character", gPhotoCharacter)
		
		-- move
		local move = Vec()
		
		move[1] = InputValue("mousedx") * 0.03 / (math.max(GetInt("options.input.controller_sensitivity_x"), 1) / 100.0)
		move[3] = InputValue("mousedy") * 90 / gPhotoFov * 0.03 / (math.max(GetInt("options.input.controller_sensitivity_y"), 1) / 100.0)

		if InputPressed("zoom") and gPhotoSpeed == 1.0 then
			gPhotoSpeed = 2.5
		elseif InputPressed("zoom") and gPhotoSpeed == 2.5 then
			gPhotoSpeed = 1.0
		end
		
		if VecLength(move) > 0 then
			local speed = 5.0
			speed = speed * gPhotoSpeed
			move = VecScale(move, speed * GetTimeStep())
			gPhotoTransform.pos = VecAdd(gPhotoTransform.pos, TransformToParentVec(gPhotoTransform, move)) 
			SetInt("game.screenshot", 1)
		end
		local mdx = 0
		local mdy = 0 
		
		-- rotate
		if InputDown("up") then mdy = mdy - 1 * gPhotoFov/90 end
		if InputDown("down") then mdy = mdy + 1 * gPhotoFov/90 end
		if InputDown("left") then mdx = mdx - 1 * gPhotoFov/90 end
		if InputDown("right") then mdx = mdx + 1 * gPhotoFov/90 end
		
		if mdx ~= 0 or mdy ~= 0 then
			if gPhotoFreeCam then
				gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(-mdy, -mdx, 0))
			else
				gPhotoRotYaw = gPhotoRotYaw - mdx
				gPhotoRotPitch = clamp(gPhotoRotPitch - mdy, -80, 80)
			end
			SetInt("game.screenshot", 1)
		end
		
		-- tilt
		mdx = 0
		if InputDown("menu_next") then mdx = mdx + 1 end
		if InputDown("menu_prev") then mdx = mdx - 1 end
		
		if mdx ~= 0 then
			if gPhotoFreeCam then
				gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(0, 0, -mdx))				
			else
				gPhotoRotRoll = clamp(gPhotoRotRoll - mdx, -30, 30)
			end
			SetInt("game.screenshot", 1)
		end
		
		if gPhotoFreeCam then
			gPhotoRotPitch, gPhotoRotYaw, gPhotoRotRoll = GetQuatEuler(QuatRotateQuat(invertQuat(GetPlayerOrientation()), gPhotoTransform.rot))
		else
			gPhotoTransform.rot = QuatEuler(gPhotoRotPitch, gPhotoRotYaw, 0)
			gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(0, 0, gPhotoRotRoll))
		end

		if not firstFrame then
			SetCameraTransform(gPhotoTransform, gPhotoFov)
		end
	else
		SetInt("game.screenshot", 0)
	end
end

function photoModeMouse()
	if not GetBool("game.paused") then
		gPhotoMode = false
	end

    if GetBool("game.poser.active") and GetBool("game.photomode.loadsettings") then
        gPhotoMode = true
        gPhotoHideUi = false
        SetPaused(true)
    end

	if gPhotoMode then
		local firstFrame = false
		if GetInt("game.screenshot") == 0 then
			SetInt("game.screenshot", 1)
			gPhotoFov = GetFloat("options.gfx.fov")
			local playerOrientation = GetPlayerOrientation()
			PhotomodeOptions.freeCamera = 
				playerOrientation[1] ~= 0 or playerOrientation[2] ~= 0 or 
				playerOrientation[3] ~= 0 or playerOrientation[4] ~= 1

			gPhotoRotTouchPendingYaw = 0
			gPhotoRotTouchPendingPitch = 0
			gPhotoRotRoll = 0

			if GetBool("game.poser.active") and GetBool("game.photomode.loadsettings") then
				gPhotoTransform.pos[1] = GetFloat("game.photomode.loadsettings.pos.x")
				gPhotoTransform.pos[2] = GetFloat("game.photomode.loadsettings.pos.y")
				gPhotoTransform.pos[3] = GetFloat("game.photomode.loadsettings.pos.z")

				gPhotoTransform.rot[1] = GetFloat("game.photomode.loadsettings.rot.x")
				gPhotoTransform.rot[2] = GetFloat("game.photomode.loadsettings.rot.y")
				gPhotoTransform.rot[3] = GetFloat("game.photomode.loadsettings.rot.z")
				gPhotoTransform.rot[4] = GetFloat("game.photomode.loadsettings.rot.w")

			    gPhotoRotYaw   = GetFloat("game.photomode.loadsettings.roll.x")
			    gPhotoRotPitch = GetFloat("game.photomode.loadsettings.roll.y")
			    gPhotoRotRoll  = GetFloat("game.photomode.loadsettings.roll.z")

                gPhotoFov = GetFloat("game.photomode.loadsettings.fov")
                gPhotoDofDepth = GetFloat("game.photomode.loadsettings.dof.depth")
			    PhotomodeOptions.DOFValue = GetFloat("game.photomode.loadsettings.dof.scale")
			    PhotomodeOptions.ExposureValue = GetFloat("game.photomode.loadsettings.exposure")
			    PhotomodeOptions.BloomValue = GetFloat("game.photomode.loadsettings.bloom")

			    PhotomodeOptions.showOptions = GetBool("game.photomode.loadsettings.showoptions")
			    PhotomodeOptions.showGrid = GetBool("game.photomode.loadsettings.showgrid")
			    PhotomodeOptions.showPositionInfo = GetBool("game.photomode.loadsettings.showinfo")
			    PhotomodeOptions.showTool = GetBool("game.photomode.loadsettings.tool")
			    PhotomodeOptions.showCharacter = GetBool("game.photomode.loadsettings.character")
			    PhotomodeOptions.freeCamera = GetBool("game.photomode.loadsettings.freecam")

                gPhotoHideSettings = not PhotomodeOptions.showOptions

                SetBool("options.photomode.showGrid", PhotomodeOptions.showGrid)
                SetBool("options.photomode.showPositionInfo", PhotomodeOptions.showPositionInfo)
                SetBool("options.photomode.showTool", PhotomodeOptions.showTool)
                SetBool("options.photomode.showCharacter", PhotomodeOptions.showCharacter)
                SetFloat("options.photomode.dofvalue", PhotomodeOptions.DOFValue)
                SetFloat("options.photomode.exposurevalue", PhotomodeOptions.ExposureValue)
                SetFloat("options.photomode.bloomvalue", PhotomodeOptions.BloomValue)
                PhotomodeOptions.init()

			    ClearKey("game.photomode.loadsettings")
            else
			    gPhotoTransform = GetCameraTransform()
			    gPhotoRotPitch, gPhotoRotYaw, _ = GetQuatEuler(gPhotoTransform.rot)
			end
			gPhotoTransformInitial = TransformCopy(gPhotoTransform)
			firstFrame = true

			if PhotomodeOptions.freeCamera then
				gPhotoFreeCam = true
				freeCameraParams.currentIdx = 2
			else
				gPhotoFreeCam = false
				freeCameraParams.currentIdx = 1
			end
		end

		UiMute(1, GetBool("level.alarm"))

		-- TiltValue can be changed from multiple sources (input and UI), we need to keep it in sync
		PhotomodeOptions.TiltValue = gPhotoRotRoll

		drawPhotomode()
		
		-- update parameters of generated UI
		if gPhotoFreeCam ~= PhotomodeOptions.freeCamera then
			if not PhotomodeOptions.freeCamera then
				gPhotoTransform = TransformCopy(gPhotoTransformInitial)
				gPhotoTransform.rot = QuatLookAt(gPhotoTransform.pos, VecAdd(gPhotoTransform.pos, QuatRotateVec(gPhotoTransform.rot, Vec(0,0,-1))))
				gPhotoRotPitch, gPhotoRotYaw, _ = GetQuatEuler(gPhotoTransform.rot)		
				gPhotoRotRoll = 0
			end
			SetInt("game.screenshot", 1)
		end

		gPhotoFreeCam = PhotomodeOptions.freeCamera
        PhotomodeOptions.showOptions = not gPhotoHideSettings
	    gPhotoDofScale = PhotomodeOptions.DOFValue
        gPhotoBloom = PhotomodeOptions.BloomValue
        gPhotoExposure = PhotomodeOptions.ExposureValue
	    gPhotoTool = PhotomodeOptions.showTool
		gPhotoCharacter = PhotomodeOptions.showCharacter
	    PhotomodeOptions.yawValue = tonumber(string.format("%.1f", gPhotoRotYaw)) 
        PhotomodeOptions.pitchValue = tonumber(string.format("%.1f", gPhotoRotPitch))
        PhotomodeOptions.rollValue = tonumber(string.format("%.1f", gPhotoRotRoll))
        PhotomodeOptions.heightValue = tonumber(string.format("%.1f", gPhotoTransform.pos[2]))
        PhotomodeOptions.scaleValue = tonumber(string.format("%.1f", -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)))

		local width = 840 
		local height = 390

		-- settings
		if InputPressed("space") then
			gPhotoHideSettings = not gPhotoHideSettings
		end

		-- screenshot
		if InputPressed("return") then
			UiSound("hud/photo-shot.ogg")
			Command("game.screenshot")
		end

		-- zoom
		local deltaZoom = InputValue("mousewheel")
        if deltaZoom ~= 0 then
            local fov = gPhotoFov
            local zoom = -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)
            zoom = clamp(zoom + deltaZoom * 0.1, 0.5, 3.0)
            fov = 180 / math.pow(2,zoom)
            gPhotoFov = clamp(fov, 20, 140)                    
        end
		
		-- focus
		local mouseInRect = false
		UiPush()
			UiTranslateToPositionOnScreen(PhotomodeOptions.windowPosY, PhotomodeOptions.windowPosY)
			mouseInRect = UiIsMouseInRect(PhotomodeOptions.windowSizeX, PhotomodeOptions.windowSizeY)
		UiPop()
		if InputPressed("lmb") and not (mouseInRect and not gPhotoHideSettings) then
			local ct = GetCameraTransform()
			local x,y = UiGetMousePos()
			local dir = UiPixelToWorld(x, y)
			QueryRequire("visible")
			QueryInclude("player tool")
			local hit, dist = QueryRaycast(ct.pos, dir, 1000)
			local oldDepth = gPhotoDofDepth
			local newDepth
			if hit then
				local fwd = TransformToParentVec(ct, Vec(0,0, -1))
				newDepth = VecDot(VecScale(dir, dist), fwd)
			else
				newDepth = 300
			end
			SetValue("gPhotoDofDepth", newDepth, "cosine", 0.25)
			local vol = clamp(math.abs(1.0/newDepth - 1.0/oldDepth)*10.0, 0.1, 1.0)
			UiSound("hud/photo-focus"..math.random(0, 2)..".ogg", vol)
		end

		local exposure = math.pow(gPhotoExposure, 5)
		local bloom = math.pow(gPhotoBloom, 5)
		if 	math.abs(GetFloat("game.screenshot.dof.min")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.max")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.scale")-gPhotoDofScale) > 0.01 or
			math.abs(GetFloat("game.screenshot.exposure")-exposure) > 0.01 or
			math.abs(GetFloat("game.screenshot.bloom")-bloom) > 0.01 or 
			math.abs(GetFloat("game.screenshot.fov")-gPhotoFov) > 0.001 or 
			GetBool("game.screenshot.tool") ~= gPhotoTool or
			GetBool("game.screenshot.character") ~= gPhotoCharacter then 
			SetInt("game.screenshot", 1) 
		end
		SetFloat("game.screenshot.dof.min", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.max", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.scale", gPhotoDofScale)
		SetFloat("game.screenshot.exposure", exposure)
		SetFloat("game.screenshot.bloom", bloom)
		SetFloat("game.screenshot.fov", gPhotoFov)
		SetBool("game.screenshot.tool", gPhotoTool)
		SetBool("game.screenshot.character", gPhotoCharacter)
		
		local move = Vec()
		if InputDown("up") then move[3] = move[3] - 90/gPhotoFov end
		if InputDown("down") then move[3] = move[3] + 90/gPhotoFov end
		if InputDown("left") then move[1] = move[1] - 1 end
		if InputDown("right") then move[1] = move[1] + 1 end

		if InputDown("shift") then
			gPhotoSpeed = 2.5
		else
			gPhotoSpeed = 1.0
		end

		if VecLength(move) > 0 then
			local speed = 5.0
			speed = speed * gPhotoSpeed
			move = VecScale(move, speed * GetTimeStep())
			gPhotoTransform.pos = VecAdd(gPhotoTransform.pos, TransformToParentVec(gPhotoTransform, move)) 
			SetInt("game.screenshot", 1)
		end
		
		if InputDown("rmb") then
			local mdx = InputValue("mousedx") * 0.15 * gPhotoFov/90
			local mdy = InputValue("mousedy") * 0.15 * gPhotoFov/90
			if mdx ~= 0 or mdy ~= 0 then
				if gPhotoFreeCam then
					gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(-mdy, -mdx, 0))
				else
					gPhotoRotYaw = gPhotoRotYaw - mdx
					gPhotoRotPitch = clamp(gPhotoRotPitch - mdy, -80, 80)
				end

				SetInt("game.screenshot", 1)
			end
		elseif InputDown("mmb") then
			local mdx = InputValue("mousedx") * 0.15
			if mdx ~= 0 then
				if gPhotoFreeCam then
					gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(0, 0, -mdx))
				else
					gPhotoRotRoll = clamp(gPhotoRotRoll - mdx, -30, 30)
				end
				SetInt("game.screenshot", 1)
			end
		end		
		
		if gPhotoFreeCam then
			gPhotoRotPitch, gPhotoRotYaw, gPhotoRotRoll = GetQuatEuler(QuatRotateQuat(invertQuat(GetPlayerOrientation()), gPhotoTransform.rot))
		else
			gPhotoTransform.rot = QuatEuler(gPhotoRotPitch, gPhotoRotYaw, 0)
			gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(0, 0, gPhotoRotRoll))
		end

		if not firstFrame then
			SetCameraTransform(gPhotoTransform, gPhotoFov)
		end

		if GetBool("game.poser.active") and InputPressed("ctrl") then
			SetBool("game.photomode.savesettings", true)

			SetFloat("game.photomode.savesettings.pos.x", gPhotoTransform.pos[1])
			SetFloat("game.photomode.savesettings.pos.y", gPhotoTransform.pos[2])
			SetFloat("game.photomode.savesettings.pos.z", gPhotoTransform.pos[3])

			SetFloat("game.photomode.savesettings.rot.x", gPhotoTransform.rot[1])
			SetFloat("game.photomode.savesettings.rot.y", gPhotoTransform.rot[2])
			SetFloat("game.photomode.savesettings.rot.z", gPhotoTransform.rot[3])
			SetFloat("game.photomode.savesettings.rot.w", gPhotoTransform.rot[4])

			SetFloat("game.photomode.savesettings.roll.x", gPhotoRotYaw)
			SetFloat("game.photomode.savesettings.roll.y", gPhotoRotPitch)
			SetFloat("game.photomode.savesettings.roll.z", gPhotoRotRoll)

            SetFloat("game.photomode.savesettings.fov", gPhotoFov)
            SetFloat("game.photomode.savesettings.dof.depth", gPhotoDofDepth)
			SetFloat("game.photomode.savesettings.dof.scale", PhotomodeOptions.DOFValue)
			SetFloat("game.photomode.savesettings.exposure", PhotomodeOptions.ExposureValue)
			SetFloat("game.photomode.savesettings.bloom", PhotomodeOptions.BloomValue)

			SetBool("game.photomode.savesettings.showoptions", PhotomodeOptions.showOptions)
			SetBool("game.photomode.savesettings.showgrid", PhotomodeOptions.showGrid)
			SetBool("game.photomode.savesettings.showinfo", PhotomodeOptions.showPositionInfo)
			SetBool("game.photomode.savesettings.tool", PhotomodeOptions.showTool)
			SetBool("game.photomode.savesettings.character", PhotomodeOptions.showCharacter)
			SetBool("game.photomode.savesettings.freecam", PhotomodeOptions.freeCamera)
		end
	else
		SetInt("game.screenshot", 0)
		gPhotoHideUi = false
	end
end

function photoModeTouchScreen()
	if not GetBool("game.paused") then
		gPhotoMode = false
	end
	if gPhotoMode then
		local firstFrame = false
		if GetInt("game.screenshot") == 0 then
			SetInt("game.screenshot", 1)
			gPhotoFov = GetFloat("options.gfx.fov")
			gPhotoTransform = GetCameraTransform()
			gPhotoRotPitch, gPhotoRotYaw, _ = GetQuatEuler(gPhotoTransform.rot)
			gPhotoRotTouchPendingYaw = 0
			gPhotoRotTouchPendingPitch = 0
			gPhotoRotRoll = 0
			firstFrame = true
		end

		UiMute(1, GetBool("level.alarm"))

		-- TiltValue can be changed from multiple sources (input and UI), we need to keep it in sync
		PhotomodeOptions.TiltValue = gPhotoRotRoll

		if not gPhotoHideUi then
			drawPhotomode()
		end

		-- tilt
		if gPhotoRotRoll ~= PhotomodeOptions.TiltValue then
			gPhotoRotRoll = PhotomodeOptions.TiltValue
			SetInt("game.screenshot", 1)
		end

		-- update parameters of generated UI
		PhotomodeOptions.showOptions = not gPhotoHideSettings
		gPhotoDofScale = PhotomodeOptions.DOFValue
		gPhotoBloom = PhotomodeOptions.BloomValue
		gPhotoExposure = PhotomodeOptions.ExposureValue
		gPhotoTool = PhotomodeOptions.showTool
		gPhotoCharacter = PhotomodeOptions.showCharacter
		PhotomodeOptions.yawValue = tonumber(string.format("%.1f", gPhotoRotYaw))
		PhotomodeOptions.pitchValue = tonumber(string.format("%.1f", gPhotoRotPitch))
		PhotomodeOptions.rollValue = tonumber(string.format("%.1f", gPhotoRotRoll))
		PhotomodeOptions.heightValue = tonumber(string.format("%.1f", gPhotoTransform.pos[2]))
		PhotomodeOptions.scaleValue = tonumber(string.format("%.1f", -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)))

		if not gPhotoHideUi then
			UiDrawJoystickTouchControl(true, true)

			local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)

			UiPush()
				UiTranslateToScreenRightEdge(0, 0)
				UiTranslateToScreenTopEdge(0, 0)
				UiScale(scale)
				UiTranslate(0, 135)

				-- close
				local closeSize = 150.0
				UiTranslate(-60 - closeSize, 0)
				UiAlign("left middle")
				local closeTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(closeSize / 2.0)
				if closeTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(closeTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(closeSize / 2.0) then
					gPhotoMode = false
					gPhotoHideUi = false
					SetPaused(false)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/close.png", closeSize, closeSize, 0, 0)

				-- settings
				local settingsSize = 150.0
				UiTranslate(-60 - settingsSize, 0)
				UiAlign("left middle")
				local settingsTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(settingsSize / 2.0)
				if settingsTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(settingsTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(settingsSize / 2.0) then
					gPhotoHideSettings = not gPhotoHideSettings
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/settings.png", settingsSize, settingsSize, 0, 0)
			UiPop()

			-- screenshot
			UiPush()
				UiTranslateToScreenRightEdge(0, 0)
				UiTranslateToScreenBottomEdge(0, 0)
				UiScale(scale)
				UiTranslate(-250, -270)
				local screenshotSize = 180.0
				UiAlign("right bottom")
				local screenshotTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(screenshotSize / 2.0)
				if screenshotTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(screenshotTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(screenshotSize / 2.0) then
					if IsRunningOnPC() or IsRunningOnApple() then
						UiSound("hud/photo-shot.ogg")
						Command("game.screenshot")
					else
						gPhotoHideUi = not gPhotoHideUi
					end
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/screenshot.png", screenshotSize, screenshotSize, 0, 0)
			UiPop()

			-- zoom
			local fov = gPhotoFov
			local zoom = -(math.log(gPhotoFov/45)-2*math.log(2))/math.log(2)
			local zoomChanged = false
			local zoomMin = 0.5
			local zoomMax = 3.0
			local zoomStep = 0.1
			UiPush()
				UiTranslateToScreenRightEdge(0, 0)
				UiTranslateToScreenMiddle(0, 0)
				UiScale(scale)
				local zoomSliderWidth = 26.0
				local zoomSliderHeight = 290.0
				local zoomSliderGroovePadding = 8.0
				local zoomSliderButtonsMargin = 2.0
				local zoomSliderButtonsSize = 48.0
				local zoomSliderButtonsFontSize = 48.0
				UiTranslate(-120 - zoomSliderWidth / 2, zoomSliderHeight / 2)

				UiAlign("center bottom")
				UiColor(0.0, 0.0, 0.0, 0.4)
				UiImageBox("ui/common/box-9.png", zoomSliderWidth, zoomSliderHeight, 9, 9)

				UiPush()
					local zoomSliderHitboxWidth = math.max(zoomSliderWidth, UiGetTouchHitboxMinSize() / scale)
					local sliderTouchId = UiGetScreenTouchIdStartedInRect(zoomSliderHitboxWidth, zoomSliderHeight)
					if sliderTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(sliderTouchId)
						local _, y = UiGetScreenTouchPos(sliderTouchId)
						zoom = (-y / zoomSliderHeight) * (zoomMax - zoomMin) + zoomMin
						zoom = clamp(zoom, zoomMin, zoomMax)
						zoomChanged = true
					end

					local zoomSliderGrooveWidth = zoomSliderWidth - 2 * zoomSliderGroovePadding
					local zoomSliderGrooveHeight = ((zoom - zoomMin) / (zoomMax - zoomMin)) * (zoomSliderHeight - 2 * zoomSliderGroovePadding)
					zoomSliderGrooveHeight = clamp(zoomSliderGrooveHeight, zoomSliderGrooveWidth, zoomSliderHeight - 2 * zoomSliderGroovePadding)
					UiTranslate(0, -zoomSliderGroovePadding)
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiImageBox("ui/common/box-3.png", zoomSliderGrooveWidth, zoomSliderGrooveHeight, 3, 3)
				UiPop()

				-- zoom in
				UiTranslate(0, -zoomSliderHeight - zoomSliderButtonsMargin)
				UiAlign("center bottom")
				UiPush()
					local zoomInTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(zoomSliderButtonsSize, zoomSliderButtonsSize)
					if zoomInTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(zoomInTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingRect(zoomSliderButtonsSize, zoomSliderButtonsSize) then
						zoom = clamp(zoom + zoomStep, zoomMin, zoomMax)
						zoomChanged = true
					end
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiTranslate(0, -zoomSliderButtonsSize / 2)
					UiAlign("center middle")
					UiFont("bold.ttf", zoomSliderButtonsFontSize)
					UiText("+")
				UiPop()

				-- zoom out
				UiTranslate(0, zoomSliderHeight + zoomSliderButtonsMargin * 2)
				UiAlign("center top")
				UiPush()
					local zoomOutTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(zoomSliderButtonsSize, zoomSliderButtonsSize)
					if zoomOutTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(zoomOutTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingRect(zoomSliderButtonsSize, zoomSliderButtonsSize) then
						zoom = clamp(zoom - zoomStep, zoomMin, zoomMax)
						zoomChanged = true
					end
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiTranslate(0, zoomSliderButtonsSize / 2)
					UiAlign("center middle")
					UiFont("bold.ttf", zoomSliderButtonsFontSize)
					UiText("-")
				UiPop()
			UiPop()

			-- move
			local _, rightValue = UiGetInputScreenTouchAction("right")
			local _, leftValue = UiGetInputScreenTouchAction("left")
			local _, downValue = UiGetInputScreenTouchAction("down")
			local _, upValue = UiGetInputScreenTouchAction("up")
			local move = Vec()
			move[1] = (rightValue - leftValue)
			move[3] = (downValue - upValue) * 90 / gPhotoFov
			gPhotoSpeed = 1.0
			if VecLength(move) > 0 then
				local speed = 5.0
				speed = speed * gPhotoSpeed
				move = VecScale(move, speed * GetTimeStep())
				gPhotoTransform.pos = VecAdd(gPhotoTransform.pos, TransformToParentVec(gPhotoTransform, move))
				SetInt("game.screenshot", 1)
			end

			UiPush()
				UiTranslateToScreenLeftEdge(0, 0)
				UiTranslateToScreenTopEdge(0, 0)
				UiAlign("left top")

				if gPhotoFreeSpacePrimaryTouchId == 0 then
					gPhotoFreeSpacePrimaryTouchId = UiGetScreenTouchIdInRect(UiWidth(), UiHeight(), true)
					if gPhotoFreeSpacePrimaryTouchId ~= 0 then
						UiSetScreenTouchIdHandled(gPhotoFreeSpacePrimaryTouchId)
						gPhotoFreeSpaceTouchStartTime = GetTime()
					end
				end

				if gPhotoFreeSpacePrimaryTouchId ~= 0 then
					local isTap = false
					local isDrag = true
					local isZoom = false
					if UiIsScreenTouchValid(gPhotoFreeSpacePrimaryTouchId) then
						if gPhotoFreeSpaceSecondaryTouchId ~= 0 then
							gPhotoFreeSpaceTouchStartTime = 0.0
						end
						if not UiIsScreenTouchValid(gPhotoFreeSpaceSecondaryTouchId) then
							gPhotoFreeSpaceSecondaryTouchId = UiGetScreenTouchIdInRect(UiWidth(), UiHeight(), true)
							if gPhotoFreeSpaceSecondaryTouchId ~= 0 then
								UiSetScreenTouchIdHandled(gPhotoFreeSpaceSecondaryTouchId)
								gPhotoFreeSpaceTouchStartTime = 0.0
							end
						end
						if math.abs(GetTime() - gPhotoFreeSpaceTouchStartTime) <= UiGetTouchTapMaxTime() then
							local dx, dy = UiGetScreenTouchDrag(gPhotoFreeSpacePrimaryTouchId)
							if math.abs(dx) > UiGetTouchTapMaxMoveDelta() or math.abs(dy) > UiGetTouchTapMaxMoveDelta() then
								gPhotoFreeSpaceTouchStartTime = 0.0
							else
								local x, y = UiGetScreenTouchPos(gPhotoFreeSpacePrimaryTouchId)
								gPhotoFreeSpaceTouchPos[0] = x
								gPhotoFreeSpaceTouchPos[1] = y
							end
						end
						isTap = false
						isDrag = gPhotoFreeSpaceSecondaryTouchId == 0
						isZoom = gPhotoFreeSpaceSecondaryTouchId ~= 0
					else
						if UiIsScreenTouchValid(gPhotoFreeSpaceSecondaryTouchId) then
							gPhotoFreeSpacePrimaryTouchId = gPhotoFreeSpaceSecondaryTouchId
							gPhotoFreeSpaceSecondaryTouchId = UiGetScreenTouchIdInRect(UiWidth(), UiHeight(), true)
							if gPhotoFreeSpaceSecondaryTouchId ~= 0 then
								UiSetScreenTouchIdHandled(gPhotoFreeSpaceSecondaryTouchId)
							end
							gPhotoFreeSpaceTouchStartTime = 0.0
							isTap = false
							isDrag = gPhotoFreeSpaceSecondaryTouchId == 0
							isZoom = gPhotoFreeSpaceSecondaryTouchId ~= 0
						else
							isTap = math.abs(GetTime() - gPhotoFreeSpaceTouchStartTime) <= UiGetTouchTapMaxTime()
							isDrag = false
							isZoom = false
							gPhotoFreeSpacePrimaryTouchId = 0
						end
					end

					-- focus
					if isTap then
						local ct = GetCameraTransform()
						local dir = UiPixelToWorld(gPhotoFreeSpaceTouchPos[0], gPhotoFreeSpaceTouchPos[1])
						QueryRequire("visible")
						QueryInclude("player tool")
						local hit, dist = QueryRaycast(ct.pos, dir, 1000)
						local oldDepth = gPhotoDofDepth
						local newDepth
						if hit then
							local fwd = TransformToParentVec(ct, Vec(0, 0, -1))
							newDepth = VecDot(VecScale(dir, dist), fwd)
						else
							newDepth = 300
						end
						SetValue("gPhotoDofDepth", newDepth, "cosine", 0.25)
						local vol = clamp(math.abs(1.0 / newDepth - 1.0 / oldDepth) * 10.0, 0.1, 1.0)
						UiSound("hud/photo-focus"..math.random(0, 2)..".ogg", vol)
					end

					-- rotate
					if isDrag then
						local dx, dy = UiGetScreenTouchDiff(gPhotoFreeSpacePrimaryTouchId)
						local mdx = dx * gPhotoFov / 90
						local mdy = dy * gPhotoFov / 90
						if mdx ~= 0 or mdy ~= 0 then
							-- TODO: Add touch specific sensitivity settings
							local sensitivity = GetInt("options.input.sensitivity")
							if sensitivity == 0 then sensitivity = 100 end
							local sensitivityScale = (0.002 * (sensitivity / 100.0)) * 5000.0
							sensitivityScale = (sensitivity / 100.0) * 0.3
							mdx = mdx * sensitivityScale
							mdy = mdy * sensitivityScale
							gPhotoRotTouchPendingYaw = gPhotoRotTouchPendingYaw - mdx
							gPhotoRotTouchPendingPitch = gPhotoRotTouchPendingPitch - mdy
						end
					end
					if gPhotoRotTouchPendingYaw ~= 0 or gPhotoRotTouchPendingPitch ~= 0 then
						local factor = 1.0 - 0.7 * (GetInt("options.input.smoothing") / 100.0)
						local rotEpsilon = 0.01
						local dYaw = gPhotoRotTouchPendingYaw * factor
						if math.abs(dYaw) < rotEpsilon then
							dYaw = gPhotoRotTouchPendingYaw
							gPhotoRotTouchPendingYaw = 0
						else
							gPhotoRotTouchPendingYaw = gPhotoRotTouchPendingYaw - dYaw
						end
						local dPitch = gPhotoRotTouchPendingPitch * factor
						if math.abs(dPitch) < rotEpsilon then
							dPitch = gPhotoRotTouchPendingPitch
							gPhotoRotTouchPendingPitch = 0
						else
							gPhotoRotTouchPendingPitch = gPhotoRotTouchPendingPitch - dPitch
						end
						gPhotoRotYaw = gPhotoRotYaw + dYaw
						gPhotoRotPitch = clamp(gPhotoRotPitch + dPitch, -80, 80)
						SetInt("game.screenshot", 1)
					end

					-- zoom
					if isZoom then
						local zoomScale = UiGetScreenTouchDiffZoom(gPhotoFreeSpacePrimaryTouchId, gPhotoFreeSpaceSecondaryTouchId)
						zoom = clamp(zoom * zoomScale, zoomMin, zoomMax)
						zoomChanged = true
					end
				end

				if gPhotoFreeSpacePrimaryTouchId == 0 then
					gPhotoFreeSpaceSecondaryTouchId = 0
					gPhotoFreeSpaceTouchStartTime = 0.0
					gPhotoFreeSpaceTouchPos[0] = 0.0
					gPhotoFreeSpaceTouchPos[1] = 0.0
				end
			UiPop()

			if zoomChanged then
				fov = 180 / math.pow(2, zoom)
				gPhotoFov = clamp(fov, 20, 140)
				gPhotoTimeFromLastZoomChange = GetTime()
				SetInt("game.screenshot", 1)
			end
		else
			UiPush()
				UiTranslateToScreenLeftEdge(0, 0)
				UiTranslateToScreenTopEdge(0, 0)
				UiAlign("left top")
				if UiWasScreenTouchCompletedWithoutLeavingRect(UiWidth(), UiHeight()) then
					gPhotoHideUi = false
				end
			UiPop()
		end

		local exposure = math.pow(gPhotoExposure, 5)
		local bloom = math.pow(gPhotoBloom, 5)
		if 	math.abs(GetFloat("game.screenshot.dof.min")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.max")-gPhotoDofDepth) > 0.01 or
			math.abs(GetFloat("game.screenshot.dof.scale")-gPhotoDofScale) > 0.01 or
			math.abs(GetFloat("game.screenshot.exposure")-exposure) > 0.01 or
			math.abs(GetFloat("game.screenshot.bloom")-bloom) > 0.01 or
			math.abs(GetFloat("game.screenshot.fov")-gPhotoFov) > 0.001 or
			GetBool("game.screenshot.tool") ~= gPhotoTool or
			GetBool("game.screenshot.character") ~= gPhotoCharacter then
			SetInt("game.screenshot", 1)
		end
		SetFloat("game.screenshot.dof.min", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.max", gPhotoDofDepth)
		SetFloat("game.screenshot.dof.scale", gPhotoDofScale)
		SetFloat("game.screenshot.exposure", exposure)
		SetFloat("game.screenshot.bloom", bloom)
		SetFloat("game.screenshot.fov", gPhotoFov)
		SetBool("game.screenshot.tool", gPhotoTool)
		SetBool("game.screenshot.character", gPhotoCharacter)

		gPhotoTransform.rot = QuatEuler(gPhotoRotPitch, gPhotoRotYaw, 0)
		gPhotoTransform.rot = QuatRotateQuat(gPhotoTransform.rot, QuatEuler(0, 0, gPhotoRotRoll))
		if not firstFrame then
			SetCameraTransform(gPhotoTransform, gPhotoFov)
		end
	else
		SetInt("game.screenshot", 0)
		gPhotoHideUi = false
	end
end

function photoMode()
	local curinput = LastInputDevice()
	if curinput == UI_DEVICE_MOUSE then
		photoModeMouse()
	elseif curinput == UI_DEVICE_TOUCHSCREEN then
		photoModeTouchScreen()
	else
		photoModeGamepad()
	end
end

function drawPauseMenu(items, subtitle)
	if IsRunningOnPC() or IsRunningOnMac() then
		SPACE = SPACE_PC
	end
	local height = 0
	local width = BUTTON_WIDTH
	local menuWidth = PAUSE_WIDTH

	UiPush()
	UiFont("regular.ttf", 27)
	for index = 1,#items do
		local value = items[index]
		if value.text ~= nil and value.onPressed ~= nil then
			height = height + BUTTON_HEIGHT
		end
		if index > 1 then
			if value == "skip" then
				height = height + SPACE * 2
			else
				height = height + SPACE
			end
			local w, h, x, y = UiGetTextSize(value.text)
			width = math.max(width, w + 30)
		end
	end
	UiPop()

	local bottomSpace = BOTTOM_PADDING
	local topSpace = TITLE_HEIGHT + TOP_TEXT_PADDING + BOTTOM_TEXT_PADDING
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		bottomSpace = bottomSpace + HINT_OFFSET
	end
	if subtitle and subtitle ~= "" then
		topSpace = topSpace + SUBTITLE_HEIGHT
	end

	menuWidth = width + SIDE_PADDING * 2
	UiPush()
	UiAlign("center middle")
	UiTranslateToScreenCenter(0, 0)
    UiColor(0, 0, 0, 0.75)
    UiRoundedRect(menuWidth, height + topSpace + bottomSpace, 16)

	UiWindow(menuWidth, height + topSpace + bottomSpace)
	UiAlign("center top")
	UiColor(0.96, 0.96, 0.96)
	UiTranslate(menuWidth / 2, 0)
	UiPush()
	UiFont("bold.ttf", 36)
	UiTranslate(0, TOP_TEXT_PADDING)
	UiText("loc@PAUSE_UPPERCASE")
	if subtitle and subtitle ~= "" then
		UiTranslate(0, TITLE_HEIGHT)
		UiFont("bold.ttf", 27)
		UiText(subtitle)
	end
	UiPop()
	UiTranslate(0, topSpace)
	UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
	UiFont("regular.ttf", 27)
	for index = 1,#items do
		local value = items[index]
		if value.text ~= nil and value.onPressed ~= nil then
			UiPush()
			if value.disabled ~= nil and value.disabled then
				UiDisableInput()
				UiIgnoreNavigation()
				UiColorFilter(1,1,1,0.5)
			end
			
			if (value.backgroundColor) then
				UiPush()
				if buttonDown("pausemenu_" .. tostring(index), width, BUTTON_HEIGHT) then
					UiTranslate(2, 2)
				end
				UiColorFilter(value.backgroundColor.r, value.backgroundColor.g, value.backgroundColor.b, value.backgroundColor.a)
				UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", width - 4, BUTTON_HEIGHT - 2, 4, 4)
				UiPop()
			end
			
			if UiTextButton(value.text, width, BUTTON_HEIGHT) then
				UiSound("common/click.ogg")
				value.onPressed()
			end
			
			if value.hint then
				UiPush()
				UiTranslate(width / 2 + 5, BUTTON_HEIGHT / 2)
				drawHintArrow(GetTranslatedStringByKey(value.hint))
				UiPop()
			elseif value.tooltip then
				UiTranslate(menuWidth / 2 + 20, BUTTON_HEIGHT / 2)
				drawTooltip(value.tooltip)
			end
			UiPop()
			UiTranslate(0, BUTTON_HEIGHT)
		elseif value == "skip" then
			-- space between buttons groups ("skip" items)
			UiTranslate(0, SPACE * 2)
		end
		UiTranslate(0, SPACE)
	end

	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		UiFont("regular.ttf", 27)
		local textSelect = "loc@UI_BUTTON_SELECT"
		local textBack = "loc@UI_BUTTON_BACK"
		
		UiTranslate(0, HINT_OFFSET)
		UiDrawHintsCentered({
			{ ico = "[[menu:menu_accept;iconsize=42,42]]", txt = textSelect },
			{ ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = textBack }
		}, 20)
	end
	UiPop() 

	-- close pause menu if user clicked outside of it
	UiPush()
		local isMouseCursorOverMenu = not UiIsMouseInRect(menuWidth + 20, height + topSpace + bottomSpace + 20)
		UiTranslateToScreenBottomEdge(0, -59)
		local isMouseCursorOverBottomMenu = not UiIsMouseInRect(UiWidth(), 118)
		if InputReleased("lmb") and isMouseCursorOverMenu and isMouseCursorOverBottomMenu and not mouseInPlayerKickMenu then
			SetPaused(false)
		end
	UiPop()
end

PauseMenu = {}
PauseMenu.loadSaveError = ""
PauseMenu.updateLoadSaveStatus = function()
    if GetString("game.quickloaderror") ~= "ErrorModsUsed" then
        PauseMenu.loadSaveError = ""
        return
    end

    local turnedOffMods = splitString(GetString("game.quickloaderror.turnedoffmods"), ",")
    local deletedMods = splitString(GetString("game.quickloaderror.deletedmods"), ",")
    local extraMods = splitString(GetString("game.quickloaderror.turnedonextramods"), ",")

    local disabledDlc = {}
    local extraModsNames = {}

    tableForEach(
        deletedMods, 
        function(id)
            local modNode = "mods.info." .. id .. "."

            local lang = UiGetLanguage()
            local nameKey = modNode .. tostring(lang)
            local modName = HasKey(nameKey) and GetString(nameKey) or id

            local dlcKey = modNode .. "dlcname"
            local dlcId = GetString(dlcKey)
            
            if dlcId == "" then
                dlcId = "builtin"
            end

            disabledDlc[dlcId] = disabledDlc[dlcId] or {}
            disabledDlc[dlcId][#disabledDlc[dlcId] + 1] = { name = modName, isDeleted = true }
        end)

    tableForEach(
        turnedOffMods, 
        function(id)
            local modNode = "mods.info." .. id .. "."

            local lang = UiGetLanguage()
            local nameKey = modNode .. tostring(lang)
            local modName = HasKey(nameKey) and GetString(nameKey) or id

            local dlcKey = modNode .. "dlcname"
            local dlcId = GetString(dlcKey)

            if dlcId == "" then
                dlcId = "builtin"
            end

            disabledDlc[dlcId] = disabledDlc[dlcId] or {}
            disabledDlc[dlcId][#disabledDlc[dlcId] + 1] = { name = modName, isTurnedOff = true }
        end)

    tableForEach(
        extraMods,
        function(id)
            local modNode = "mods.info." .. id .. "."

            local lang = UiGetLanguage()
            local nameKey = modNode .. tostring(lang)
            local modName = GetString(nameKey)

            if modName then
                extraModsNames[#extraModsNames + 1] = modName
            end
        end)

    local extraModsString = ""
    extraModsString = tableAccumulate(extraModsNames, function(str, it) return str .. ", " .. it end)

    local modsString = ""
    local translate = function(key)
        if HasTranslationByKey(key) then
            return GetTranslatedStringByKey(key)
        end

        return key
    end

    local dlcs = tableFieldsToArray(disabledDlc)
    for i,dlc in ipairs(dlcs) do
        local dlcName = translate(gDlcs[dlc.key])
        modsString = modsString .. "\n" .. "<fmt color=255,255,255,255>" .. dlcName .. "</fmt>"
        if tableAny(dlc.value, function(it) return not it.isDeleted end) then
            local names = tableTransform(dlc.value, function(it) return it.name end)
            modsString = modsString .. "<fmt color=204,204,204,204> (" .. tableAccumulate(names, function(str, it) return str .. ", " .. it end) .. ")</fmt>"
        end

        if i ~= #dlcs then
            modsString = modsString .. "<fmt color=255,255,255,255>,</fmt>"
        end
    end

    local prepareString = function(str)
        local parsedFormatStr = RichTextHelpers.transformString(str)
        local escapedStr = ""
        for i = 1, #parsedFormatStr do
            local c = parsedFormatStr:sub(i,i)
            if c == "," then
                escapedStr = escapedStr .. "\\,"
            else
                escapedStr = escapedStr .. c
            end
        end

        return escapedStr
    end

    if IsRunningOnPC() then
        PauseMenu.loadSaveError = ""
    else
        local errorMsg = ""
        if #extraMods > 0 and (#turnedOffMods > 0 or #deletedMods > 0) then
            errorMsg = GetTranslatedStringByKey("UI_SAVE_UNAVAILABLE_EXTRA_DISABLED_FMT," .. prepareString(modsString) .. "," .. prepareString(extraModsString))
        elseif #extraMods > 0 and #turnedOffMods == 0 and #deletedMods == 0 then
            errorMsg = GetTranslatedStringByKey("UI_SAVE_UNAVAILABLE_EXTRA_FMT," .. prepareString(extraModsString))
        elseif #extraMods == 0 and (#turnedOffMods > 0 or #deletedMods > 0) then
            errorMsg = GetTranslatedStringByKey("UI_SAVE_UNAVAILABLE_FMT," .. prepareString(modsString))
        else
            errorMsg = ""
        end

        PauseMenu.loadSaveError = errorMsg
    end
end

PauseMenu.gpHint = function(obj)
    local icon = obj.icon
    local hintText = obj.text

    obj.icon = nil
    obj.text = nil

    icon.colorFilter = { 1, 1, 1, 0.7 }

    local view = Ui.HorizontalLayout
    {
        text = hintText,

            alignment = Ui.V.Middle,

            icon,

            Ui.Text
            {
                font = { "regular.ttf", 22 },
                text = Ui.bind().parent.text,
                color = { 1, 1, 1, 0.7 },
                uniformHeight = true
            }
        }

    return view:new(obj)
end

PauseMenu.pauseBarPanel = Ui.Frame
{
    w = 1716,
    h = 58,
    
    binds = Ui.HorizontalLayout
    {
        hAlign = Ui.H.Center,
        vAlign = Ui.V.Middle,
        padding = 30,

        PauseMenu.gpHint
        {
            action = "zoom",
            icon = Ui.ActionIcons["menu:zoom"],
            text = ""
        },

        PauseMenu.gpHint
        {
            action = "map",
            icon = Ui.ActionIcons["menu:map"],
            text = ""
        },

        PauseMenu.gpHint
        {
            action = "interact",
            icon = Ui.ActionIcons["menu:interact"],
            text = ""
        },

        PauseMenu.gpHint
        {
            action = "mmb",
            icon = Ui.ActionIcons["menu:mmb"],
            text = ""
        }
    },

    resetHints = function(self)
        for i,b in ipairs(self.binds.children) do
            b.visible = false
        end
    end,

    onCreate = function(self)
        if not IsRunningOnSteam() then
            self.binds:append(
                PauseMenu.gpHint
                {
                    action = "extra0",
                    icon = Ui.ActionIcons["menu:gamepad_button_r3"],
                    text = ""
                })
        end
    end
}

local function getGameModeKeys()
	local gameModeKeys = {""}
	local gameModeMods = ListKeys("gamemodes")
	for i = 1, #gameModeMods do
		local gameModes = ListKeys("gamemodes."..gameModeMods[i])
		for j = 1, #gameModes do
			gameModeKeys[#gameModeKeys+1] = gameModeMods[i].."."..gameModes[j]
		end
	end
	return gameModeKeys
end

local function findGameModeIndex(gameModeKeys, gameMode)
	for i = 1, #gameModeKeys do
		if gameModeKeys[i] == gameMode then
			return i
		end
	end
	return 1
end

local function ellipsizeTextToWidth(text, maxWidth)
	local textWidth = UiGetTextSize(text)
	if textWidth <= maxWidth then
		return text
	end

	local ellipsis = "..."
	local bestText = ellipsis
	local low = 0
	local high = #text

	while low <= high do
		local mid = math.floor((low + high) / 2)
		local candidate = UiTextSymbolsSub(text, 1, mid)..ellipsis
		local candidateWidth = UiGetTextSize(candidate)
		if candidateWidth <= maxWidth then
			bestText = candidate
			low = mid + 1
		else
			high = mid - 1
		end
	end

	return bestText
end

local function getGameModeListText(gameModeKey, maxWidth)
	if gameModeKey == "" then
		return "loc@UI_TEXT_NO_GAME_MODE"
	end

	local text = GetString("gamemodes."..gameModeKey..".name")
	return ellipsizeTextToWidth(text, maxWidth)
end

local function getGameModeInfo(gameModeKey)
	if gameModeKey == "" then
		return "loc@UI_TEXT_NO_GAME_MODE", "loc@UI_TEXT_NO_GAME_MODE_DESCRIPTION"
	end

	local key = "gamemodes."..gameModeKey
	return GetString(key..".name"), GetString(key..".description")
end

local function getMapKeys()
	local mapKeys = {}
	local mapMods = ListKeys("maps")
	for i = 1, #mapMods do
		local maps = ListKeys("maps."..mapMods[i])
		for j = 1, #maps do
			mapKeys[#mapKeys+1] = mapMods[i].."."..maps[j]
		end
	end
	return mapKeys
end

local function findMapIndex(mapKeys, map)
	for i = 1, #mapKeys do
		if mapKeys[i] == map then
			return i
		end
	end
	return 1
end

local function getMapListText(mapKey, maxWidth)
	local text = GetString("maps."..mapKey..".name")
	return ellipsizeTextToWidth(text, maxWidth)
end

local function getMapInfo(mapKey)
	local key = "maps."..mapKey
	return GetString(key..".name"), GetString(key..".description")
end

local function getMapModAndId(mapKey)
	local dotStart = string.find(mapKey, ".", 1, true)
	if dotStart == nil then
		return mapKey, ""
	end
	return string.sub(mapKey, 1, dotStart - 1), string.sub(mapKey, dotStart + 1)
end

local function findCurrentMapKey(mapKeys)
	local currentMap = GetString("game.mapId")
	for i = 1, #mapKeys do
		if mapKeys[i] == currentMap then
			return currentMap
		end
	end

	return mapKeys[1] or ""
end

local function isPlayingRegistryMap()
	return GetString("game.mapId") ~= ""
end

local function drawGameModeListItem(self)
	local gameModeKey = self.gameModeKey

	UiPush()
	local itemId = UiNavComponent(self.w, self.h)
	local isFocused = UiIsMouseInRect(self.w, self.h) or UiIsComponentInFocus(itemId)
	local isClicked = isFocused and (InputPressed("menu_accept") or InputPressed("lmb"))
	local isSelected = selectedGameMode == gameModeKey
	local text = getGameModeListText(gameModeKey, self.w - GAME_MODES_LIST_TEXT_LEFT_PADDING - GAME_MODES_LIST_TEXT_RIGHT_PADDING)

	UiColor(1,1,1)

	if isFocused then
		UiPush()
		UiColor(1, 1, 1, 0.15)
		UiRoundedRect(self.w, self.h, 8)
		UiPop()
		UiColor(1,1,0)
	end

	if isClicked then
		UiSound("spawn/select.ogg")
		selectedGameMode = gameModeKey
	end

	UiPush()
	UiAlign("middle")
	UiTranslate(10, self.h/2)
	if isFocused then
		UiColor(1, 1, 0.5)
	else
		UiColor(1,1,1, 0.8)
	end
	UiText(text)
	UiPop()

	UiPush()
	UiColor(1,1,1, 0.8)
	UiAlign("center middle")
	UiTranslate(self.w - 20, self.h/2)
	if isSelected then
		UiCircle(8)
	end
	UiCircleOutline(11, 2)
	UiPop()
	UiPop()
end

local function drawMapListItem(self)
	local mapKey = self.mapKey

	UiPush()
	local itemId = UiNavComponent(self.w, self.h)
	local isFocused = UiIsMouseInRect(self.w, self.h) or UiIsComponentInFocus(itemId)
	local isClicked = isFocused and (InputPressed("menu_accept") or InputPressed("lmb"))
	local isSelected = selectedMap == mapKey
	local text = getMapListText(mapKey, self.w - GAME_MODES_LIST_TEXT_LEFT_PADDING - GAME_MODES_LIST_TEXT_RIGHT_PADDING)

	UiColor(1,1,1)

	if isFocused then
		UiPush()
		UiColor(1, 1, 1, 0.15)
		UiRoundedRect(self.w, self.h, 8)
		UiPop()
		UiColor(1,1,0)
	end

	if isClicked then
		UiSound("spawn/select.ogg")
		selectedMap = mapKey
	end

	UiPush()
	UiAlign("middle")
	UiTranslate(10, self.h/2)
	if isFocused then
		UiColor(1, 1, 0.5)
	else
		UiColor(1,1,1, 0.8)
	end
	UiText(text)
	UiPop()

	UiPush()
	UiColor(1,1,1, 0.8)
	UiAlign("center middle")
	UiTranslate(self.w - 20, self.h/2)
	if isSelected then
		UiCircle(8)
	end
	UiCircleOutline(11, 2)
	UiPop()
	UiPop()
end

local function createGameModeListItems(gameModeKeys)
	local listItems = {}
	for i = 1, #gameModeKeys do
		listItems[#listItems+1] = {
			id = i,
			gameModeKey = gameModeKeys[i],
			w = GAME_MODES_LIST_WIDTH,
			h = GAME_MODES_LIST_ITEM_HEIGHT,
			draw = drawGameModeListItem,
		}
	end
	return listItems
end

local function createMapListItems(mapKeys)
	local listItems = {}
	for i = 1, #mapKeys do
		listItems[#listItems+1] = {
			id = i,
			mapKey = mapKeys[i],
			w = GAME_MODES_LIST_WIDTH,
			h = GAME_MODES_LIST_ITEM_HEIGHT,
			draw = drawMapListItem,
		}
	end
	return listItems
end

local function consumeOpenSelectedGameModeIndex(gameModeKeys)
	if not focusSelectedGameModeOnOpen then
		return 0
	end

	focusSelectedGameModeOnOpen = false
	return findGameModeIndex(gameModeKeys, selectedGameMode)
end

local function consumeOpenSelectedMapIndex(mapKeys)
	if not focusSelectedMapOnOpen then
		return 0
	end

	focusSelectedMapOnOpen = false
	return findMapIndex(mapKeys, selectedMap)
end

local function requestInitialGameModeScrollAndFocus(focusIdx, useGamepadNav)
	if focusIdx <= 0 then
		return
	end

	gameModesScrollbar.navIdx = focusIdx
	gameModesScrollbar.allowLerp = false

	if useGamepadNav then
		gameModesScrollbar.lastFocusedIdx = focusIdx
		focusSelectedGameModePendingIdx = focusIdx
		focusSelectedGameModePendingFrames = 2
	else
		focusSelectedGameModePendingIdx = 0
		focusSelectedGameModePendingFrames = 0
	end
end

local function requestInitialMapScrollAndFocus(focusIdx, useGamepadNav)
	if focusIdx <= 0 then
		return
	end

	mapsScrollbar.navIdx = focusIdx
	mapsScrollbar.allowLerp = false

	if useGamepadNav then
		mapsScrollbar.lastFocusedIdx = focusIdx
		focusSelectedMapPendingIdx = focusIdx
		focusSelectedMapPendingFrames = 2
	else
		focusSelectedMapPendingIdx = 0
		focusSelectedMapPendingFrames = 0
	end
end

local function updatePendingGameModeFocus(useGamepadNav, listItemsCount)
	local focusPending = focusSelectedGameModePendingIdx > 0
	if not focusPending then
		return false
	end

	if useGamepadNav then
		if focusSelectedGameModePendingFrames > 0 then
			focusSelectedGameModePendingFrames = focusSelectedGameModePendingFrames - 1
			UiForceFocus("")
		else
			local focusIdx = math.min(focusSelectedGameModePendingIdx, listItemsCount)
			gameModesScrollbar.lastFocusedIdx = focusIdx
			UiForceFocus("ITEM_" .. tostring(gameModesScrollbar._id) .. "_" .. tostring(focusIdx))
			focusSelectedGameModePendingIdx = 0
		end
		UiNavSkipUpdate()
	else
		focusSelectedGameModePendingIdx = 0
		focusSelectedGameModePendingFrames = 0
	end

	return focusPending
end

local function updatePendingMapFocus(useGamepadNav, listItemsCount)
	local focusPending = focusSelectedMapPendingIdx > 0
	if not focusPending then
		return false
	end

	if useGamepadNav then
		if focusSelectedMapPendingFrames > 0 then
			focusSelectedMapPendingFrames = focusSelectedMapPendingFrames - 1
			UiForceFocus("")
		else
			local focusIdx = math.min(focusSelectedMapPendingIdx, listItemsCount)
			mapsScrollbar.lastFocusedIdx = focusIdx
			UiForceFocus("ITEM_" .. tostring(mapsScrollbar._id) .. "_" .. tostring(focusIdx))
			focusSelectedMapPendingIdx = 0
		end
		UiNavSkipUpdate()
	else
		focusSelectedMapPendingIdx = 0
		focusSelectedMapPendingFrames = 0
	end

	return focusPending
end

local function drawGameModeList(listItems, initialFocusIdx, useGamepadNav)
	UiPush()
	UiAlign("top left") -- UiList always aligns top left
	local actualListWidth = GAME_MODES_LIST_WIDTH + 4 + 18 -- Add padding and scrollbar
	UiTranslate(-actualListWidth/2, 0)
	UiColor(1,1,1,0.1)
	UiRoundedRect(GAME_MODES_LIST_WIDTH, GAME_MODES_LIST_HEIGHT, 8)
	UiList(GAME_MODES_LIST_WIDTH, GAME_MODES_LIST_HEIGHT, listItems, gameModesScrollbar)
	UiPop()

	-- UiList resets stale scroll state on first draw, so request initial scroll/focus after item registration.
	requestInitialGameModeScrollAndFocus(initialFocusIdx, useGamepadNav)
	return updatePendingGameModeFocus(useGamepadNav, #listItems)
end

local function drawMapList(listItems, initialFocusIdx, useGamepadNav)
	UiPush()
	UiAlign("top left") -- UiList always aligns top left
	local actualListWidth = GAME_MODES_LIST_WIDTH + 4 + 18 -- Add padding and scrollbar
	UiTranslate(-actualListWidth/2, 0)
	UiColor(1,1,1,0.1)
	UiRoundedRect(GAME_MODES_LIST_WIDTH, GAME_MODES_LIST_HEIGHT, 8)
	UiList(GAME_MODES_LIST_WIDTH, GAME_MODES_LIST_HEIGHT, listItems, mapsScrollbar)
	UiPop()

	-- UiList resets stale scroll state on first draw, so request initial scroll/focus after item registration.
	requestInitialMapScrollAndFocus(initialFocusIdx, useGamepadNav)
	return updatePendingMapFocus(useGamepadNav, #listItems)
end

local function getGameModeOrMapInfoPanelY(focusedIdx, scrollbar, panelHeight)
	local itemOffset = GAME_MODES_LIST_ITEM_HEIGHT + GAME_MODES_LIST_ITEM_PADDING
	local focusedItemY = scrollbar:getOffset() + (focusedIdx - 1) * itemOffset
	return clamp(focusedItemY, 0, math.max(0, GAME_MODES_LIST_HEIGHT - panelHeight))
end

local function drawGameModeOrMapInfoPanelLine(text, font, fontSize, lineHeight)
	UiPush()
	UiAlign("left bottom")
	UiFont(font, fontSize)
	local _, _, _, y = UiGetTextSize(text)
	UiTranslate(0, lineHeight * 0.5 + y)
	UiText(text)
	UiPop()
end

local function drawGameModeOrMapInfoPanel(title, description, focusedIdx, scrollbar, menuWidth, alpha)
	if title == nil or title == "" then
		return
	end

	local titleFont = "bold.ttf"
	local titleFontSize = 25
	local titleLineHeight = titleFontSize / GAME_MODES_INFO_PANEL_FONT_SCALE
	local descriptionFont = "regular.ttf"
	local descriptionFontSize = 22
	local descriptionGap = 2

	UiPush()
	UiAlign("left top")
	local textWidth = GAME_MODES_INFO_PANEL_WIDTH - GAME_MODES_INFO_PANEL_PADDING * 2
	UiWordWrap(textWidth)
	UiFont(titleFont, titleFontSize)
	local _, titleH = UiGetTextSize(title)
	local titleBlockHeight = titleLineHeight
	local isTitleMultiline = titleH > titleLineHeight * 1.5
	if isTitleMultiline then
		titleBlockHeight = titleH
	end
	local actualDescriptionGap = isTitleMultiline and 7 or descriptionGap

	local descriptionH = 0

	if description ~= nil and description ~= "" then
		UiWordWrap(textWidth)
		UiFont(descriptionFont, descriptionFontSize)
		_, descriptionH = UiGetTextSize(description)
	end

	local height = GAME_MODES_INFO_PANEL_PADDING * 2 + titleBlockHeight
	if descriptionH > 0 then
		height = height + actualDescriptionGap + descriptionH
	end
	local y = getGameModeOrMapInfoPanelY(focusedIdx, scrollbar, height)

	UiTranslate(menuWidth/2 + GAME_MODES_INFO_PANEL_GAP, y)
	UiColor(0, 0, 0, 0.75 * alpha)
	UiRoundedRect(GAME_MODES_INFO_PANEL_WIDTH, height, 8)
	UiTranslate(GAME_MODES_INFO_PANEL_PADDING, GAME_MODES_INFO_PANEL_PADDING)
	UiColor(0.96, 0.96, 0.96, alpha)
	if isTitleMultiline then
		UiPush()
		UiWordWrap(textWidth)
		UiFont(titleFont, titleFontSize)
		UiText(title)
		UiPop()
	else
		drawGameModeOrMapInfoPanelLine(title, titleFont, titleFontSize, titleLineHeight)
	end

	if descriptionH > 0 then
		UiTranslate(0, titleBlockHeight + actualDescriptionGap)
		UiWordWrap(textWidth)
		UiFont(descriptionFont, descriptionFontSize)
		UiColor(0.72, 0.72, 0.72, alpha)
		UiText(description)
	end
	UiPop()
end

local function readGameModeMenuInput()
	return {
		left = InputPressed("menu_left"),
		right = InputPressed("menu_right"),
		up = InputPressed("menu_up"),
		down = InputPressed("menu_down"),
		cancel = InputPressed("menu_cancel"),
	}
end

local function drawGameModePlayButton(useGamepadNav, menuInput, moveFocusToPlay, listItemsCount)
	local buttonWidth = 178 * GAME_MODES_LIST_WIDTH/352
	local playPressed = false

	UiPush()
	if not useGamepadNav then
		UiTranslate(buttonWidth/2 + 10, 0)
	end

	if useGamepadNav then
		local playButtonWidth = GAME_MODES_LIST_WIDTH
		local playButtonId = UiNavComponent(playButtonWidth, BUTTON_HEIGHT)
		if moveFocusToPlay then
			UiForceFocus(playButtonId)
			UiNavSkipUpdate()
		end

		local playFocused = UiIsComponentInFocus(playButtonId)
		local returnToListIdx = math.min(gameModesScrollbar.lastFocusedIdx or 0, listItemsCount)
		local returnToList = playFocused and returnToListIdx > 0 and
			(menuInput.left or menuInput.up)
		if returnToList then
			local itemId = "ITEM_" .. tostring(gameModesScrollbar._id) .. "_" .. tostring(returnToListIdx)
			UiForceFocus(itemId)
			UiNavSkipUpdate()
			playFocused = false
		end

		UiPush()
		UiPush()
		UiColorFilter(0.56, 0.87, 0.66, 0.38)
		UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", playButtonWidth - 4, BUTTON_HEIGHT - 2, 4, 4)
		UiPop()

		UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
		local playClicked = UiTextButton("", playButtonWidth, BUTTON_HEIGHT)
		if playFocused then
			UiPush()
			UiColor(1, 1, 0.5, 1)
			UiImageBox("common/box-outline-6.png", playButtonWidth, BUTTON_HEIGHT, 6, 6)
			UiPop()
		end
		UiPush()
		UiAlign("center middle")
		UiTranslate(0, BUTTON_HEIGHT/2)
		if playFocused then
			UiColor(1, 1, 0.5)
		else
			UiColor(0.96, 0.96, 0.96)
		end
		UiText("loc@UI_BUTTON_PLAY")
		UiPop()
		UiPop()

		playPressed = playClicked or (playFocused and InputPressed("menu_accept"))
	else
		UiPush()
		if buttonDown("gamemodeplay", buttonWidth, BUTTON_HEIGHT) then
			UiTranslate(2, 2)
		end
		UiColorFilter(0.56, 0.87, 0.66, 0.38)
		UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", buttonWidth - 4, BUTTON_HEIGHT - 2, 4, 4)
		UiPop()
		playPressed = UiTextButton("loc@UI_BUTTON_PLAY", buttonWidth, BUTTON_HEIGHT)
	end

	UiPop()
	return playPressed, buttonWidth
end

local function drawMapPlayButton(useGamepadNav, menuInput, moveFocusToPlay, listItemsCount)
	local buttonWidth = 178 * GAME_MODES_LIST_WIDTH/352
	local playPressed = false

	UiPush()
	if not useGamepadNav then
		UiTranslate(buttonWidth/2 + 10, 0)
	end

	if useGamepadNav then
		local playButtonWidth = GAME_MODES_LIST_WIDTH
		local playButtonId = UiNavComponent(playButtonWidth, BUTTON_HEIGHT)
		if moveFocusToPlay then
			UiForceFocus(playButtonId)
			UiNavSkipUpdate()
		end

		local playFocused = UiIsComponentInFocus(playButtonId)
		local returnToListIdx = math.min(mapsScrollbar.lastFocusedIdx or 0, listItemsCount)
		local returnToList = playFocused and returnToListIdx > 0 and
			(menuInput.left or menuInput.up)
		if returnToList then
			local itemId = "ITEM_" .. tostring(mapsScrollbar._id) .. "_" .. tostring(returnToListIdx)
			UiForceFocus(itemId)
			UiNavSkipUpdate()
			playFocused = false
		end

		UiPush()
		UiPush()
		UiColorFilter(0.56, 0.87, 0.66, 0.38)
		UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", playButtonWidth - 4, BUTTON_HEIGHT - 2, 4, 4)
		UiPop()

		UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
		local playClicked = UiTextButton("", playButtonWidth, BUTTON_HEIGHT)
		if playFocused then
			UiPush()
			UiColor(1, 1, 0.5, 1)
			UiImageBox("common/box-outline-6.png", playButtonWidth, BUTTON_HEIGHT, 6, 6)
			UiPop()
		end
		UiPush()
		UiAlign("center middle")
		UiTranslate(0, BUTTON_HEIGHT/2)
		if playFocused then
			UiColor(1, 1, 0.5)
		else
			UiColor(0.96, 0.96, 0.96)
		end
		UiText("loc@UI_BUTTON_PLAY")
		UiPop()
		UiPop()

		playPressed = playClicked or (playFocused and InputPressed("menu_accept"))
	else
		UiPush()
		if buttonDown("mapplay", buttonWidth, BUTTON_HEIGHT) then
			UiTranslate(2, 2)
		end
		UiColorFilter(0.56, 0.87, 0.66, 0.38)
		UiImageBox("common/rect_c#ffffff_o1.00_cr3.png", buttonWidth - 4, BUTTON_HEIGHT - 2, 4, 4)
		UiPop()
		playPressed = UiTextButton("loc@UI_BUTTON_PLAY", buttonWidth, BUTTON_HEIGHT)
	end

	UiPop()
	return playPressed, buttonWidth
end

local function drawGameModeBackButton(buttonWidth)
	UiPush()
	UiTranslate(-buttonWidth/2 - 10, 0)
	local backPressed = UiTextButton("loc@UI_BUTTON_BACK", buttonWidth, BUTTON_HEIGHT)
	UiPop()
	return backPressed
end

local function drawMapBackButton(buttonWidth)
	UiPush()
	UiTranslate(-buttonWidth/2 - 10, 0)
	local backPressed = UiTextButton("loc@UI_BUTTON_BACK", buttonWidth, BUTTON_HEIGHT)
	UiPop()
	return backPressed
end

local function drawGameModeGamepadHints()
	UiFont("regular.ttf", 27)
	UiTranslate(0, HINT_OFFSET + BUTTON_HEIGHT + 10)
	UiDrawHintsCentered({
		{ ico = "[[menu:menu_accept;iconsize=42,42]]", txt = "loc@UI_BUTTON_SELECT" },
		{ ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = "loc@UI_BUTTON_BACK" }
	}, 40)
end

local function drawMapGamepadHints()
	UiFont("regular.ttf", 27)
	UiTranslate(0, HINT_OFFSET + BUTTON_HEIGHT + 10)
	UiDrawHintsCentered({
		{ ico = "[[menu:menu_accept;iconsize=42,42]]", txt = "loc@UI_BUTTON_SELECT" },
		{ ico = "[[menu:menu_cancel;iconsize=42,42]]", txt = "loc@UI_BUTTON_BACK" }
	}, 40)
end

local function playSelectedMap()
	if selectedMap == "" then
		return
	end

	local modId = getMapModAndId(selectedMap)
	local key = "maps."..selectedMap
	local layers = GetString(key..".layers")
	local path = GetString(key..".path")
	local mission = GetString(key..".mission")
	local modPath = GetString("mods.available."..modId..".path")

	local levelPath = "RAW:"..modPath.."/"..path

	StartLevel(mission, levelPath, layers)
	SetPaused(false)
end

function showGameModes()
	gameModesAlpha = 0
	mapsAlpha = 0
	mapsOnly = 0
	selectedGameMode = GetString("game.gamemode")
	focusSelectedGameModeOnOpen = true
	focusSelectedGameModePendingIdx = 0
	focusSelectedGameModePendingFrames = 0
	SetValue("gameModesAlpha", 1, "easeout", 0.25)
end

function showMaps()
	local mapKeys = getMapKeys()
	mapsAlpha = 0
	gameModesAlpha = 0
	gameModesOnly = 0
	selectedMap = findCurrentMapKey(mapKeys)
	focusSelectedMapOnOpen = true
	focusSelectedMapPendingIdx = 0
	focusSelectedMapPendingFrames = 0
	SetValue("mapsAlpha", 1, "easeout", 0.25)
end

function drawGameModes(alpha)

	local backPressed = false
	if alpha <= 0 then return true end

	local useGamepadNav = LastInputDevice() == UI_DEVICE_GAMEPAD

	UiPush()
	UiModalBegin()
	local menuInput = readGameModeMenuInput()
	UiTranslate(UiCenter(), UiMiddle())
	UiColor(.0, .0, .0, 0.75*alpha)
	UiAlign("center middle")
	UiScale(gUiScaleUpFactor)

	local sidePadding = 20
	local bottomPadding = 35
	local topTextPadding = 20
	local bottomTextPadding = 10

	local height = GAME_MODES_LIST_HEIGHT + SPACE + BUTTON_HEIGHT
	local width = GAME_MODES_LIST_WIDTH + 18 + 4

	local bottomSpace = bottomPadding
	local topSpace = TITLE_HEIGHT + topTextPadding + bottomTextPadding
	if useGamepadNav then
		bottomSpace = bottomSpace + HINT_OFFSET * 2
	end

	local menuWidth = width + sidePadding * 2
	local menuHeight = height + topSpace + bottomSpace

	UiPush()
	UiAlign("center middle")
	UiScale(1, alpha)
	UiRoundedRect(menuWidth, menuHeight, 16)

	UiAlign("center top")
	UiTranslate(0, -menuHeight/2)
	UiColor(0.96, 0.96, 0.96)

	UiPush()
		UiFont("bold.ttf", 36)
		UiTranslate(0, topTextPadding)
		UiText("loc@UI_TITLE_GAME_MODES")
		if subtitle then
			UiTranslate(0, TITLE_HEIGHT)
			UiFont("bold.ttf", 27)
			UiText(subtitle)
		end
	UiPop()

	UiTranslate(0, topSpace)

	UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
	UiFont("regular.ttf", 27)

	if selectedGameMode == "-" then
		selectedGameMode = GetString("game.gamemode")
	end

	local gameModeKeys = getGameModeKeys()
	local focusSelectedGameModeIdx = consumeOpenSelectedGameModeIndex(gameModeKeys)
	local listItems = createGameModeListItems(gameModeKeys)
	local selectedGameModeFocusPending = drawGameModeList(listItems, focusSelectedGameModeIdx, useGamepadNav)

	local focusedGameModeIdx = gameModesScrollbar.selectedIdx
	if focusedGameModeIdx > 0 and not selectedGameModeFocusPending then
		gameModesScrollbar.lastFocusedIdx = focusedGameModeIdx
		local title, description = getGameModeInfo(gameModeKeys[focusedGameModeIdx])
		drawGameModeOrMapInfoPanel(title, description, focusedGameModeIdx, gameModesScrollbar, menuWidth, alpha)
	end

	local moveFocusToPlay = useGamepadNav and not selectedGameModeFocusPending and focusedGameModeIdx > 0 and
		(menuInput.right or (menuInput.down and focusedGameModeIdx == #listItems))

	UiTranslate(0, GAME_MODES_LIST_HEIGHT + 20)

	local playPressed, buttonWidth = drawGameModePlayButton(useGamepadNav, menuInput, moveFocusToPlay, #listItems)
	if playPressed then
		UiSound("common/click.ogg")
		SetString("game.gamemode.next", selectedGameMode)
		SetPaused(false)
	end

	if not useGamepadNav and drawGameModeBackButton(buttonWidth) then
		backPressed = true
	end

	if useGamepadNav then
		drawGameModeGamepadHints()
	end
	UiPop()

	-- close pause menu if user clicked outside of it
	UiPush()
		local isMouseCursorOverMenu = not UiIsMouseInRect(menuWidth + 20, menuHeight)
		UiTranslateToScreenBottomEdge(0, -59)
		local isMouseCursorOverBottomMenu = not UiIsMouseInRect(UiWidth(), 118)

		if InputPressed("lmb") and isMouseCursorOverMenu and isMouseCursorOverBottomMenu then
			SetPaused(false)
		end
	UiPop()

	if useGamepadNav and menuInput.cancel then
		backPressed = true
	end

	UiPop()

	return not backPressed
end

function drawMaps(alpha)

	local backPressed = false
	if alpha <= 0 then return true end

	local useGamepadNav = LastInputDevice() == UI_DEVICE_GAMEPAD

	UiPush()
	UiModalBegin()
	local menuInput = readGameModeMenuInput()
	UiTranslate(UiCenter(), UiMiddle())
	UiColor(.0, .0, .0, 0.75*alpha)
	UiAlign("center middle")
	UiScale(gUiScaleUpFactor)

	local sidePadding = 20
	local bottomPadding = 35
	local topTextPadding = 20
	local bottomTextPadding = 10

	local height = GAME_MODES_LIST_HEIGHT + SPACE + BUTTON_HEIGHT
	local width = GAME_MODES_LIST_WIDTH + 18 + 4

	local bottomSpace = bottomPadding
	local topSpace = TITLE_HEIGHT + topTextPadding + bottomTextPadding
	if useGamepadNav then
		bottomSpace = bottomSpace + HINT_OFFSET * 2
	end

	local menuWidth = width + sidePadding * 2
	local menuHeight = height + topSpace + bottomSpace

	UiPush()
	UiAlign("center middle")
	UiScale(1, alpha)
	UiRoundedRect(menuWidth, menuHeight, 16)

	UiAlign("center top")
	UiTranslate(0, -menuHeight/2)
	UiColor(0.96, 0.96, 0.96)

	UiPush()
		UiFont("bold.ttf", 36)
		UiTranslate(0, topTextPadding)
		UiText("loc@UI_TITLE_MAPS")
		if subtitle then
			UiTranslate(0, TITLE_HEIGHT)
			UiFont("bold.ttf", 27)
			UiText(subtitle)
		end
	UiPop()

	UiTranslate(0, topSpace)

	UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
	UiFont("regular.ttf", 27)

	if selectedMap == "-" then
		selectedMap = findCurrentMapKey(getMapKeys())
	end

	local mapKeys = getMapKeys()
	local focusSelectedMapIdx = consumeOpenSelectedMapIndex(mapKeys)
	local listItems = createMapListItems(mapKeys)
	local selectedMapFocusPending = drawMapList(listItems, focusSelectedMapIdx, useGamepadNav)

	local focusedMapIdx = mapsScrollbar.selectedIdx
	if focusedMapIdx > 0 and not selectedMapFocusPending then
		mapsScrollbar.lastFocusedIdx = focusedMapIdx
		local title, description = getMapInfo(mapKeys[focusedMapIdx])
		drawGameModeOrMapInfoPanel(title, description, focusedMapIdx, mapsScrollbar, menuWidth, alpha)
	end

	local moveFocusToPlay = useGamepadNav and not selectedMapFocusPending and focusedMapIdx > 0 and
		(menuInput.right or (menuInput.down and focusedMapIdx == #listItems))

	UiTranslate(0, GAME_MODES_LIST_HEIGHT + 20)

	local playPressed, buttonWidth = drawMapPlayButton(useGamepadNav, menuInput, moveFocusToPlay, #listItems)
	if playPressed then
		UiSound("common/click.ogg")
		playSelectedMap()
	end

	if not useGamepadNav and drawMapBackButton(buttonWidth) then
		backPressed = true
	end

	if useGamepadNav then
		drawMapGamepadHints()
	end
	UiPop()

	-- close pause menu if user clicked outside of it
	UiPush()
		local isMouseCursorOverMenu = not UiIsMouseInRect(menuWidth + 20, menuHeight)
		UiTranslateToScreenBottomEdge(0, -59)
		local isMouseCursorOverBottomMenu = not UiIsMouseInRect(UiWidth(), 118)

		if InputPressed("lmb") and isMouseCursorOverMenu and isMouseCursorOverBottomMenu then
			SetPaused(false)
		end
	UiPop()

	if useGamepadNav and menuInput.cancel then
		backPressed = true
	end

	UiPop()

	return not backPressed
end

function pauseMenu()
	local paused = GetBool("game.paused")

	local gamepadControl = false

	if GetString("game.input.curdevice") == "gamepad" then
		gamepadControl = true
	end

	if gActiveMods then
		paused = false
	elseif gPhotoMode then 
		paused = false
	else
		gPhotoHideSettings = false
	end
	
	if GetBool("hud.disablepausemenu") then
		paused = false
		ClearKey("hud.disablepausemenu")
	end

	if paused and not gPaused then
        PauseMenu.updateLoadSaveStatus()
		SetValue("pauseMenuAlpha", 1, "easeout", 0.25)
		gPaused = true
		UiSound("hud/pause-on.ogg")
		optionsAlpha = 0
		gameModesAlpha = 0
		gameModesOnly = 0
		mapsAlpha = 0
		mapsOnly = 0
		UiForceFocus("")

		gPauseMenuSubtitle = GetString("game.pausemenu.subtitle")
		SetString("game.pausemenu.subtitle", "")
	end
	if not paused and gPaused then
		if optionsAlpha == 0 then
			SetValue("pauseMenuAlpha", 0, "easein", 0.25)
			SetValue("gameModesAlpha", 0, "easein", 0.25)
			SetValue("mapsAlpha", 0, "easein", 0.25)
			gPaused = false
			UiSound("hud/pause-off.ogg")
		else
			SetPaused(true)
		end
	end

	-- Show game modes menu without entering pause menu
	if GetBool("game.pausemenu.gamemodes") then
		ClearKey("game.pausemenu.gamemodes")
		if IsPlayerHost() then
			if not gPaused then
				SetPaused(true)
				gPaused = true
				pauseMenuAlpha = 1
				gameModesOnly = 1
			end
			showGameModes()
		end
	end

	-- Show maps menu without entering pause menu
	if GetBool("game.pausemenu.maps") then
		ClearKey("game.pausemenu.maps")
		if IsPlayerHost() and isPlayingRegistryMap() then
			if not gPaused then
				SetPaused(true)
				gPaused = true
				pauseMenuAlpha = 1
				mapsOnly = 1
			end
			showMaps()
		end
	end

	mouseInPlayerKickMenu = false
	UiPush()
		UiTranslate(PlayerKickMenu.x, PlayerKickMenu.y)
		mouseInPlayerKickMenu = UiIsMouseInRect(PlayerKickMenu.w, PlayerKickMenu.h)
	UiPop()

    if IsPlayerHost() then
		local a = pauseMenuAlpha
        if a > 0 and not PlayerKickMenu.visible then
            PlayerKickMenu:show()
        elseif a == 0 and PlayerKickMenu.visible then
            PlayerKickMenu:hide()
        end
    end
    if not IsMultiplayer() or gameModesAlpha > 0 or mapsAlpha > 0 or mapsOnly > 0 or optionsAlpha > 0 then
        PlayerKickMenu.visible = false
    end

	local visible = pauseMenuAlpha
	if visible == 0 then return end

	-- for pause menu we do not want to draw a cursor
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
	end

	UiModalBegin()

	--Mute world sound. Also mute music if in alarm mode
	UiMute(visible, GetBool("level.alarm"))

	UiBlur(visible)
	
	UiPush()
		if visible < 1 then
			UiDisableInput()
			UiIgnoreNavigation()
		end
		UiColor(0.7,0.7,0.7, 0.25*visible)

		UiRect(UiWidth(), UiHeight())
		UiColorFilter(1,1,1,visible*(1-optionsAlpha-intentConfirmAlpha-gameModesAlpha-gameModesOnly-mapsAlpha-mapsOnly))

		local mouseInBottomBar = false
		UiPush()
			UiTranslate(0, UiHeight()-80)
			mouseInBottomBar = UiIsMouseInRect(UiWidth(), 80)
		UiPop()

		UiTranslate(UiCenter(), UiMiddle())
		UiAlign("center middle")
		UiColor(.0, .0, .0, 0.6*visible)
		UiScale(gUiScaleUpFactor)
		UiScale(1, visible)
		
		local bottom_ids = ListKeys("game.pausemenu.mainmenu.main_top")
		local modPrimary = GetString("game.pausemenu.primary")

		if (optionsAlpha == 0 and gameModesAlpha == 0 and mapsAlpha == 0 and
			not UiIsMouseInRect(UiWidth(), UiHeight()) and
			not mouseInBottomBar and
			(InputPressed("menu_cancel") or (InputPressed("lmb") and GetBool("game.cursor.enabled")))) then

			SetPaused(false)
		end

		local table = {}
		table[#table + 1] = {
			text = "loc@UI_BUTTON_CONTINUE",
			backgroundColor = { r = 0.56, g = 0.87, b = 0.66, a = 0.38 },
			onPressed = function ()
				SetPaused(false)
			end
		}

		if IsRunningOnXbox() or IsRunningOnPlaystation() or LastInputDevice() == UI_DEVICE_GAMEPAD then
			table[#table + 1] = {
				text = GetBool("options.game.thirdperson") and "loc@UI_FIRST_PERSON_VIEW" or "loc@UI_THIRD_PERSON_VIEW",
				onPressed = function ()
					SetBool("options.game.thirdperson", not GetBool("options.game.thirdperson"))
					SetPaused(false)
				end
			}
		end

		table[#table+1] = {
			disabled = not GetBool("game.canquicksave") or GetBool("level.alarm") or GetBool("level.dispatch") or GetBool("level.disablequicksave") or GetBool("game.quicksaveinprogress") or GetFloat("game.player.health") == 0 or IsRunningOnClient(),
			text = "loc@UI_BUTTON_QUICK_SAVE",
			onPressed = function ()
				Command("game.quicksave")
				SetPaused(false)

			end,
			hint = GetBool("hud.quicksavehint") and not GetBool("game.canquickload") and not GetBool("game.quicksaveinprogress") and "loc@USE_QUICKSAVE_BEFORE_ALARM" or nil
		}

		if IsRunningOnPC() or IsRunningOnMac() then
			table[#table+1] = "skip"
		end

		local canDrawQlTooltip = PauseMenu.loadSaveError ~= "" and optionsAlpha ~= 1

		table[#table+1] = {
			disabled = (not GetBool("game.canquickload")) or IsRunningOnClient(),
			text = "loc@UI_BUTTON_QUICK_LOAD",
			tooltip = canDrawQlTooltip and {
				colorFilter = { 1, 1, 1, visible * (1 - optionsAlpha - intentConfirmAlpha) },
				scale = { 1, visible },
				txtColor = { 1, 1, 1, 1 },
				header = "",
				description = PauseMenu.loadSaveError,
				adaptWidth = true,
				anchorInMiddle = true,
				showProtrusion = true
			} or nil,
			onPressed = function ()
				stopRecording()
				Command("game.quickload")
			end
		}
		if gMissionMode then
			table[#table+1] = {
				disabled = IsRunningOnClient(),
				text = "loc@UI_BUTTON_RESTART_MISSION",
				onPressed = function ()
					stopRecording()
					Restart()							
				end
			}
			table[#table+1] = {
				disabled = IsRunningOnClient(),
				text = "loc@UI_BUTTON_ABORT_MISSION",
				onPressed = function ()
					stopRecording()
					exitMission()
				end
			}
		else
			table[#table+1] = {
				disabled = IsRunningOnClient(),
				text = "loc@UI_BUTTON_RESTART",
				onPressed = function ()
					stopRecording()
					Restart()
				end
			}
		end

		local isPlayingVersion2 = GetBool("mods.available."..GetString("game.mod")..".multiplayer") or IsMultiplayer()
		if not GetBool("level.campaign") and isPlayingVersion2 then
			table[#table+1] = "skip"
			if isPlayingRegistryMap() then
				table[#table+1] = {
					disabled = IsRunningOnClient(),
					text = "loc@UI_BUTTON_MAPS",
					tooltip = nil,
					onPressed = function ()
						showMaps()
					end
				}
			end
			table[#table+1] = {
				disabled = IsRunningOnClient(),
				text = "loc@UI_BUTTON_GAME_MODES",
				tooltip = nil,
				onPressed = function ()
					showGameModes()
				end
			}
		end
		
		if IsRunningOnPC() or IsRunningOnMac() then
			table[#table+1] = "skip"
		end

		table[#table+1] = {
			text = "loc@UI_BUTTON_OPTIONS",
			onPressed = function ()
				SetValue("optionsAlpha", 1, "easeout", 0.25)
			end
		}

		for i = 1, #bottom_ids do
			local id = bottom_ids[i]

			local mainText = GetString("game.pausemenu.mainmenu.main_top." .. id)

			if mainText ~= "" then
				table[#table+1] = {
					text = mainText,
					onPressed = function ()
						SetPaused(false)
						Command("game.pausemenu", id, "main_top")
					end
				}
			end
		end

		if IsTestingMp() then 
			if not IsPlayerHost() then
				table[#table + 1] = {
					text = "loc@UI_BUTTON_REJOIN",
					onPressed = function ()
						RejoinClient()
					end
				}
			end
			
			table[#table + 1] = {
				text = "loc@UI_BUTTON_QUIT",
				onPressed = function ()
					KillClient()
				end
			}
		else
            if IsMultiplayer() then
			    if IsPlayerHost() then
			        table[#table+1] = {text = "loc@UI_BUTTON_MULTIPLAYER_MENU", onPressed = Menu}
                else
			        table[#table+1] = {text = "loc@UI_BUTTON_LEAVE_SESSION", onPressed = Menu}
                end
            else
			    table[#table+1] = {text = "loc@UI_BUTTON_MAIN_MENU", onPressed = Menu}
            end
		end

		if modPrimary ~= "" then
			local id = modPrimary
			local title = GetTranslatedStringByKey(GetString("game.pausemenu.items."..id))

			if #title > 16 then
				title = string.sub(title, 1, 14).."..."
			end
			
			table[#table+1] = {
				text = title,
				onPressed = function ()
					SetPaused(false)
					Command("game.pausemenu", id)
				end
			}
		end

		drawPauseMenu(table, gPauseMenuSubtitle)
	UiPop()

	UiPush()
    
		local modsBarVisible = math.max(visible - math.min(optionsAlpha + intentConfirmAlpha + gameModesAlpha + gameModesOnly + mapsAlpha + mapsOnly, 1.0), 0.0)
		if not gamepadControl then
			gPauseBarScroll = gPauseBarScroll - InputValue("mousewheel") * 100
			if InputPressed("left") then
				gPauseBarScroll = gPauseBarScroll - 100
			end
			if InputPressed("right") then
				gPauseBarScroll = gPauseBarScroll + 100
			end
			if gPauseBarWidth < UiWidth() then
				gPauseBarScroll = 0
			else
				gPauseBarScroll = clamp(gPauseBarScroll, 0, gPauseBarWidth-UiWidth())
			end
			gPauseBarScrollSmooth = gPauseBarScrollSmooth + (gPauseBarScroll - gPauseBarScrollSmooth) * 0.3
			
            UiTranslate(0, UiHeight()+38-(gUiScaleUpFactor*108*modsBarVisible))

			UiPush()
				UiTranslate(0, -38)
				UiColor(0, 0, 0, 0.75)
			    UiRect(gUiScaleUpFactor*UiWidth(), gUiScaleUpFactor*118)
			UiPop()
			
			local left = math.min(UiWidth()*0.5, gPauseBarWidth*0.5) + gPauseBarScrollSmooth
			UiTranslate(UiCenter()-left, 0)
			UiPush()
				UiScale(gUiScaleUpFactor)
				UiAlign("top left")
				UiFont("regular.ttf", 27)
				UiColor(0.96, 0.96, 0.96)
				local maxWidth = 240
				local textPhotoMode = "loc@UI_BUTTON_PHOTO_MODE"
				local buttonSize = GetTextSize(textPhotoMode)
				local textActiveMods = GetTranslatedStringByKey("UI_TEXT_ACTIVE_MODS")
				local sizeActiveMods = UiGetTextSize(textActiveMods)
				if buttonSize > maxWidth then
					maxWidth = buttonSize
				end
				if sizeActiveMods > maxWidth then
					maxWidth = sizeActiveMods
				end
				local itemTitleLengthLimit = 25
				modPrimary = GetString("game.pausemenu.primary")
				local items = ListKeys("game.pausemenu.items")
				local titles = {}
				for i=1, #items do
					local id = items[i]
					if id ~= modPrimary then
						titles[i] = GetTranslatedStringByKey(GetString("game.pausemenu.items."..id))
						if UiGetSymbolsCount(titles[i]) > itemTitleLengthLimit then
							titles[i] = UiTextSymbolsSub(titles[i], 1, itemTitleLengthLimit) .. "..."
						end
						local textWidth,_ = UiGetTextSize(titles[i])
						local itemWidth = textWidth + 20
						if itemWidth > maxWidth then
							maxWidth = itemWidth
						end
					end
				end
				UiTranslate(20, 0)
				
				UiButtonImageBox("common/box-outline-fill-6.png", 6, 6, 0.96, 0.96, 0.96, 0.8)
				
				local panelWidth = ((#items + 2) * (maxWidth + 20) + 40) * gUiScaleUpFactor 
				if panelWidth > UiWidth() then
					local maxPanelWidth = (((7 * (maxWidth + 20)) + 40) * gUiScaleUpFactor)
					local scale =  UiWidth() / maxPanelWidth
					UiScale(scale)
				end

				local photoModeAvailable = not IsMultiplayer()

				if photoModeAvailable and UiTextButton(textPhotoMode, maxWidth, BUTTON_HEIGHT) then
					gPhotoMode = true
				end

				if photoModeAvailable then
					UiTranslate(maxWidth + 20, 0)
				end
				
				local mods = ListKeys("mods.available")
				local activeMod = false
				for i=1, #mods do
					local active = GetBool("mods.available."..mods[i]..".active")
					if active then
						activeMod = true
						break
					end
				end
				
				if activeMod then
					if UiTextButton(textActiveMods, maxWidth, BUTTON_HEIGHT) then
						gActiveMods = true
					end

					UiTranslate(maxWidth + 20, 0)
				end
				
				local actionNames = { 
					["loc@CHANGE_WEATHER"] = "interact",
					["loc@SPAWN"] = "mmb",
					["loc@UI_TEXT_CREATIVE_MODE"] = "menu_prev",
					["loc@SCREEN_RECORDER"] = "menu_next",
					["loc@RETURN_HOME"] = "zoom"}

				-- localization isn't calculated for table keys automatically, so we do it manually
				for key, value in pairs(actionNames) do
					actionNames[GetTranslatedStringByKey(key)] = value
					actionNames[key] = nil
				end

				for i=1, #items do
					local id = items[i]
					if id ~= modPrimary then
						local textButton = titles[i]

						UiPush()
							if GetBool("game.pausemenu.items."..id..".disabled") then
								UiDisableInput()
								UiColorFilter(1, 1, 1, 0.4)
							end
							if UiTextButton(textButton, maxWidth, BUTTON_HEIGHT) then
								SetPaused(false)
								Command("game.pausemenu", id)
							end
						UiPop()
						UiTranslate(maxWidth+20, 0)
					end
				end

				gPauseBarWidth,_ = UiGetRelativePos()	
			UiPop()
		else
            local panelActions = {}

			if not IsMultiplayer() then
				panelActions[#panelActions + 1] =
					{
						title = "loc@UI_BUTTON_PHOTO_MODE", 
						callback = function() gPhotoMode = true end
					}
			end

            local mods = ListKeys("mods.available")
            for i=1, #mods do
                local active = GetBool("mods.available."..mods[i]..".active")
                if active then
                    panelActions[#panelActions + 1] = 
                    { 
                        title = "loc@UI_TEXT_ACTIVE_MODS", 
                        callback = function() gActiveMods = true end
                    }
                    break
                end
            end

            modPrimary = GetString("game.pausemenu.primary")
            local items = ListKeys("game.pausemenu.items")
            local titleLimit = 25

            for i=1, #items do
                local id = items[i]
                if id ~= modPrimary then
                    local title = GetTranslatedStringByKey(GetString("game.pausemenu.items."..id))
                    if UiGetSymbolsCount(title) > titleLimit then
                        title = UiTextSymbolsSub(title, 1, titleLimit) .. "..."
                    end
                    panelActions[#panelActions + 1] = 
                    { 
                        title = title, 
						disabled = GetBool("game.pausemenu.items."..id..".disabled"),
                        callback = function() 
                            SetPaused(false)
                            Command("game.pausemenu", id) 
                        end
                    }
                end
            end

            local perPage = #PauseMenu.pauseBarPanel.binds.children
            local totalPages = math.ceil(#panelActions / perPage)
            gPauseBarPage = gPauseBarPage > totalPages and 1 or gPauseBarPage
            local aRangeL, aRangeR = (gPauseBarPage - 1) * perPage + 1, (gPauseBarPage - 1) * perPage + perPage
            local actionsPage = tableSlice(panelActions, aRangeL, aRangeR)

            UiTranslate(0, UiHeight() - (gUiScaleUpFactor * 100 * modsBarVisible))
            UiColor(0, 0, 0, 0.6)
            UiPush()
                UiTranslateToScreenCenter()
                UiAlign("center")
                UiRoundedRect(1716, 58, 9)
            UiPop()

            if totalPages > 1 then
                UiPush()
                    local iconMenuPrev = Ui.ActionIcons["menu:menu_prev"]
                    UiTranslate(40, (58 - iconMenuPrev.h) / 2)
                    iconMenuPrev:draw()
                UiPop()

                UiPush()
                    local iconMenuNext = Ui.ActionIcons["menu:menu_next"]
                    UiTranslateToScreenRightEdge(-40 - iconMenuNext.w, (58 - iconMenuNext.h) / 2)
                    iconMenuNext:draw()
                UiPop()
            end

            UiTranslate(110, 0)

            local isMenuInTransition = pauseMenuAlpha < 1.0
            PauseMenu.pauseBarPanel:resetHints()

            for i,b in ipairs(actionsPage) do
                local bind = PauseMenu.pauseBarPanel.binds.children[i]
                bind.visible = true
                bind.text = b.title

				if b.disabled then
					bind.colorFilter = { 1, 1, 1, 0.4 }
				else
					bind.colorFilter = { 1, 1, 1, 1.0 }
				end

                if not b.disabled and InputPressed(bind.action) and not isMenuInTransition then
                    b.callback()
                end
            end

            PauseMenu.pauseBarPanel:draw()
           
            if totalPages > 1 then
                UiPush()
                    local dotR = 7
                    local dotPad = 8
                    local dotsPanelW = (dotR * 2 + dotPad) * totalPages - dotPad

                    UiTranslateToScreenCenter(-dotsPanelW / 2, 70)

                    UiPush()
                        for i=1,totalPages do
                            UiPush()
                                UiColor(0, 0, 0, gPauseBarPage == i and 0.6 or 0.2)
                                UiCircle(dotR)
                            UiPop()
                            UiTranslate(2 * dotR + dotPad, 0)
                        end
                    UiPop()
                UiPop()
            end

            if InputPressed("menu_next") then
                local nextPage = gPauseBarPage + 1
                if nextPage <= totalPages then
                    gPauseBarPage = nextPage
                end
            elseif InputPressed("menu_prev") then
                local prevPage = gPauseBarPage - 1
                if prevPage >= 1 then
                    gPauseBarPage = prevPage
                end 
            end
        end
	UiPop()
	
	SetBool("game.menu.active", false)
	if not drawOptions(optionsAlpha) and optionsAlpha == 1.0 then
		SetValue("optionsAlpha", 0, "easein", 0.25)
	end

	if not drawGameModes(gameModesAlpha) and gameModesAlpha > 0 then
		if gameModesOnly >= 1 then
			SetPaused(false)
		else
			SetValue("gameModesAlpha", 0, "easein", 0.25)
		end
	end

	if not drawMaps(mapsAlpha) and mapsAlpha > 0 then
		if mapsOnly >= 1 then
			SetPaused(false)
		else
			SetValue("mapsAlpha", 0, "easein", 0.25)
		end
	end

	local userTagOffset = optionsAlpha > 0.0 and { x = 70, y = 60 } or { x = 70, y = 170 }
	drawLocalUserTag { withBackground = true, offset = userTagOffset }

	drawIntentConfirm()

	UiModalEnd()
end

function notify(str, t)
	SetValue("notificationAlpha", 1, "linear", 0.25)
	gNotification = GetTranslatedStringByKey(str)
	gNotificationIcons = {}
	gNotificationTimer = t
	gHidingNotifications = false
end

function notifyIcons(str, icons, t)
	SetValue("notificationAlpha", 1, "linear", 0.25)
	gNotification = GetTranslatedStringByKey(str)
	gNotificationIcons = icons
	gNotificationTimer = t
	gHidingNotifications = false
end

function hideNotifications()
	if notificationAlpha > 0 and not gHidingNotifications then
		SetValue("notificationAlpha", 0, "linear", 0.25)
		gHidingNotifications = true
	end
end


function notifications()
	local n = notificationAlpha
	SetBool("hud.hasnotification", n > 0)
	if n > 0 then
		UiPush()
			UiAlign("center middle")
			UiFont("bold.ttf", 27)
			UiScale(gUiScaleUpFactor)
			local iconSize = 42
			local padding = 5

			if #gNotificationIcons > 0 then
				local w1, _ = UiGetTextSize(gNotification)
				local s1 = ""
				local s2 = ""
				local idx = string.find(gNotification, "#")
				if idx ~= nil then
					if idx > 1 then
						s1 = string.sub(gNotification, 1, idx - 1)
					end
					if idx < string.len(gNotification) then
						s2 = string.sub(gNotification, idx + 1, -1)
					end
				else
					s1 = gNotification
					s2 = ""
				end
				w1 = 0
				if s1 ~= "" then
					w1 = UiGetTextSize(s1)
				end
				local w2 = 0
				if s2 ~= "" then
					w2 = UiGetTextSize(s2)
				end
				local totalw = w1 + w2 + 35 + iconSize * #gNotificationIcons
				local margin = (totalw - 422)/4
				UiTranslateToWindowCenter(-margin, 100)

				UiColor(0, 0, 0, 0.7 * n)
				UiImageBox("common/box-solid-10.png", totalw, iconSize + 2 * padding, 10, 10)

				UiAlign("left middle")
				UiColor(1, 1, 1, n)
				UiTranslate(-totalw / 2 + 12, 0)
				if s1 ~= "" then
					UiText(s1)
				end
				UiTranslate(w1 + 5, 0)

				for i=1, #gNotificationIcons do
					UiPush()
						UiColor(1, 1, 1, n)
						local iconSizeScale = 1.0
						if IsRunningOnSteamDeck() then
							iconSizeScale = 0.9
						end

                        local specialCase = string.sub(gNotificationIcons[i], 1, 1) == "$"
                        if specialCase then
                            local icoSize = iconSize * iconSizeScale
                            local specialString = 
                                string.format(
                                    "[[%s;iconsize=%i,%i]]", 
                                    string.sub(gNotificationIcons[i], 2, #gNotificationIcons[i]), 
                                    icoSize, 
                                    icoSize)
                            UiText(specialString)
                        else
						  UiImageBox(gNotificationIcons[i], iconSize * iconSizeScale, iconSize * iconSizeScale, 0, 0)
                        end
					UiPop()
					UiTranslate(iconSize + 2, 0)
				end
				--UiTranslate(0, 16)
				if s2 ~= "" then
					UiText(s2)
				end
			else
				UiTranslateToWindowCenter(0, 100)
				local w,h = UiGetTextSize(gNotification)
				UiColor(0, 0, 0, 0.7 * n)
				UiImageBox("common/box-solid-10.png", w + 32, h + 16, 10, 10)
				UiColor(1,1,1, n)
				UiText(gNotification)
			end
		UiPop()
	end

	if gNotificationTimer > 0 then
		gNotificationTimer = gNotificationTimer - GetTimeStep()
		if gNotificationTimer <= 0 then
			gNotificationTimer = 0
			SetValue("notificationAlpha", 0, "linear", 0.5)
		end
	end
end


function interactInfo()
    -- if we have interactive UI on the screen there is no point to draw hints for objects
    if GetBool("game.ui.interactive") then
        return
    end
	
	if GetPlayerHealth() <= 0.0 then
		return
	end

	local info = ""
	local body = GetPlayerInteractBody()
	if body ~= 0 then
		local pos
		local shape = GetPlayerInteractShape()
		if HasTag(shape, "interact") then
			local mi, ma = GetShapeBounds(shape)
			pos = VecLerp(mi, ma, 0.5)
			info = GetTagValue(shape, "interact")
		else
			pos = GetBodyTransform(body).pos
			info = GetTagValue(body, "interact")
		end
		if HasTag(body, "valuable") then
			--Special case for valuables, place interact info in body center
			local mi, ma = GetBodyBounds(body)
			pos = VecLerp(mi, ma, 0.5)
		end
		if not HasTag(shape, "interact") and not HasTag(body, "interact") then
			local v = GetBodyVehicle(body)
			if v ~= 0 then
				--Special case for vehicles, place interact info on driver position
                local num, seats, hasDriver = GetVehiclePassengerCount(v)
                if hasDriver then
				    info = GetTranslatedStringByKey("INFO_ENTER_VEHICLE")
                else
				    info = GetTranslatedStringByKey("INFO_DRIVE_VEHICLE")
                end
                if seats > 0 then
                    info = info.."["..num.."/"..seats.."]"
                end
				pos = GetVehicleAvailableSeatPos(v)
			end
		end
		UiPush()
		    UiScale(gUiScaleUpFactor)
			local x, y, d = UiWorldToPixel(pos)
			if d > 0 then
				UiFont("bold.ttf", 24)

				local str = GetString("game.input.interact.icon")
				if str ~= "" then
					UiAlign("center middle")
					UiTranslate(x, y)
					UiColor(1,1,1)
					UiImageBox(str, 42, 42, 0, 0)

					UiColor(0,0,0)
					if info ~= "" then
						UiFont("bold.ttf", 22)
						UiColor(1,1,1)
						UiTranslate(0, 40)
						UiText(info)
					end
				elseif LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
					UiAlign("center middle")
					UiTranslate(x, y)
					local useSize = 60
					UiPush()
						UiTouchPressDefaultColorFilter()
						UiColor(1.0, 1.0, 1.0, 1.0)
						UiImageBox("hud/touch/use.png", useSize, useSize, 0, 0)
					UiPop()
					if info ~= "" then
						UiFont("bold.ttf", 22)
						UiColor(1.0, 1.0, 1.0, 1.0)
						UiTranslate(0, useSize / 2 + 20)
						UiText(info)
					end
				else
					str = string.upper(GetString("game.input.interact"))
					local w = 23 + UiGetTextSize(str)
					UiAlign("center middle")
					UiTranslate(x, y)
					UiImageBox("common/box-solid-6.png", w, 34, 6, 6)
					UiColor(0,0,0)
					UiText(str)
					if info ~= "" then
						UiFont("bold.ttf", 22)
						UiColor(1,1,1)
						UiTranslate(0, 34)
						UiText(info)
					end
				end
			end
		UiPop()
	end
end


function handleCommand(cmd, arg0, arg1, arg2)
	if cmd == "quicksave" then
		notify(GetTranslatedStringByKey("PROGRESS_SAVED"), 1.4)
	end
	
	if cmd == "quickload" then
		notify(GetTranslatedStringByKey("PROGRESS_RESTORED"), 1.4)
		titleFade = 0
		titleTimer = 0
	end

	if cmd == "intent" then
		handleIntent()
	end
end


function handleIntent()
	if GetString("options.intent") == "campaign" and GetBool("level.campaign") then
		return
	elseif GetString("options.intent") == "challenge_mansion_race" and GetString("game.levelid") == "mansion_race" then
		return
	end
	intentConfirmAlpha = 0
	SetValue("intentConfirmAlpha", 1, "easeout", 0.25)
	SetPaused(true)
end


function drawIntentConfirm()
	if intentConfirmAlpha and intentConfirmAlpha > 0 then
		UiBlur(intentConfirmAlpha)
		UiPush()
			UiColor(1, 1, 1, 0.1*intentConfirmAlpha)
			UiRect(UiWidth(), UiHeight())
		UiPop()
		UiTranslate(UiCenter(), UiMiddle())
		UiModalBegin()
		UiPush()
			UiTranslate(0, 400*(1-intentConfirmAlpha))
			UiScale(intentConfirmAlpha)
			UiColorFilter(1, 1, 1, intentConfirmAlpha)
			UiColor(.0, .0, .0, 0.55)
			UiAlign("center middle")
			UiImageBox("common/box-solid-shadow-50.png", 500, 200, -50, -50)
			UiWindow(500, 200)
			UiColor(0.9, 0.9, 0.9)
			UiPush()
				UiTranslate(UiCenter(), 30)
				UiFont("bold.ttf", 32)
				UiText("loc@UI_TEXT_ARE_YOU")
			UiPop()
			UiPush()
				UiTranslate(50, 70)
				UiAlign("left")
				UiWordWrap(400)
				UiColor(1,1,1)
				UiFont("regular.ttf", 20)
				UiText("loc@UI_TEXT_WARNING_UNSAVED")
			UiPop()

			UiFont("regular.ttf", 24)
			UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 1, 0.5)
			UiPush()
				UiTranslate(130, UiHeight()-40)
				UiColor(1, 1, 1)
				if UiTextButton("loc@UI_BUTTON_CANCEL", 200, 40) or InputPressed("esc") then
					SetValue("intentConfirmAlpha", 0, "easein", 0.25)
					SetPaused(false)
				end
			UiPop()
			UiPush()
				UiTranslate(UiWidth()-130, UiHeight()-40)
				UiColor(1, 1, 1)
				if UiTextButton("loc@UI_BUTTON_OK", 200, 40) then
					SetBool("options.intentConfirmed", true)
					SetValue("intentConfirmAlpha", 0, "easein", 0.25)
					SetPaused(false)
				end
			UiPop()
		UiPop()
		UiModalEnd()
	end
end


function drawCash()
	local currentCash = GetInt("savegame.cash")
	if currentCash > 0 then
		if gCashDisplay > currentCash then
			gCashDisplay = currentCash
		end
		if currentCash > gCashDisplay then
			if gCashScale == 0 then
				SetValue("gCashScale", 1, "easeout", 1)
				gCashCount = 0
			end
			if gCashScale == 1 and gCashCount==0 then
				SetValue("gCashCount", 1, "linear", 1.2)
				UiSound("terminal/cash-counter.ogg")
				gCashFlash = 1
				SetValue("gCashFlash", 0, "easeout", 1.0)
			end
			if gCashCount == 1 then
				gCashDisplay = currentCash
			end
		else
			if gCashScale == 1 then
				SetValue("gCashScale", 0, "easein", 1)
			end
		end
		if not gAlarm and gEndScreenScale == 0 and not GetBool("game.player.usescreen") then
			if gHubMode then
				gCashScale = 1
			end
			if gCashScale > 0 then
				UiPush()
					UiScale(gUiScaleUpFactor)
					UiTranslate(UiWidth()/gUiScaleUpFactor-180, -50+60*gCashScale)
					UiColor(1,1,1, 0.5+gCashFlash)
					local width = 160
					UiImageBox("common/box-solid-10.png", width, 34, 10, 10)
					UiColor(0,0,0)
					UiFont("bold.ttf", 22)
					local textCash = GetTranslatedStringByKey("UI_TEXT_CASH_$," .. math.floor(gCashDisplay + (currentCash-gCashDisplay)*gCashCount))
					local sizeCash = UiGetTextSize(textCash)
					UiTranslate((width - sizeCash) / 2, 24)
					UiText(textCash)
				UiPop()
			end
		end
	end
end


function drawHealth()
	local health = GetFloat("game.player.health")
	
	if not accumDamage then
		accumDamage = 0
		decayDamage = 0
		prevHealth = health
	end

	if health < prevHealth then
		accumDamage = accumDamage + (prevHealth - health)
		decayDamage = 2.0
	end

	decayDamage = decayDamage - GetTimeStep()

	if decayDamage <= 0 then
		decayDamage = 0
		accumDamage = clamp(accumDamage - GetTimeStep(), 0, 1)
	end
		
	local show = health > 0 and health < 1
	if show and not showHealth then
		SetValue("healthFade", 1, "easeout", 0.5)
	elseif not show and showHealth then
		SetValue("healthFade", 0, "easein", 0.5)
	end
	showHealth = show

	prevHealth = health

	if healthFade == 0 then
		return
	end

	UiPush()
		UiScale(gUiScaleUpFactor)
		UiTranslate(UiWidth()/gUiScaleUpFactor - 144,  UiHeight()/gUiScaleUpFactor - 44*healthFade)
		UiColor(0,0,0, 0.5)
		UiPush()
			UiColor(1,1,1)
			UiFont("bold.ttf", 24)
			UiTranslate(0, 22)
			if health < 0.1 then
				if math.fmod(GetTime(), 1.0) < 0.5 then
					UiColor(1, 0, 0,  1.0)
				else
					UiColor(1, 0, 0,  0.1)
				end
			elseif health < 0.5 then
				UiColor(1, 0, 0)
			end
			UiAlign("right")
			UiText("loc@UI_TEXT_HEALTH")
		UiPop()

		UiTranslate(10, 4)

		UiPush()
			UiAlign("left top")
			if health > 0 then
				local radius = 10
				local width = 110
				local height = 20
				UiColor(0, 0, 0, 0.5)
				UiRoundedRect(width, height, radius)

				local healthBefore = clamp(health + accumDamage, 0, 1)
				UiTranslate(3, 3)
				if health ~= healthBefore and healthBefore > 0 then
					local w = (width-6)*healthBefore
					if w < 12 then w = 12 end
					local h = height-6
					UiColor(0.65,0.11,0.11,1)
					UiRoundedRect(w, h, radius - 3)
				end

				if health > 0 then
					local w = (width-6)*health
					if w < 12 then w = 12 end
					local h = height-6
					UiColor(1,1,1,1)
					UiRoundedRect(w, h, radius - 3)
				end
			end
		UiPop()
	UiPop()
end


function drawHurt()
	UiPush()
		local health = GetFloat("game.player.health")
		if health < gLastHealth then
			local hurt = gLastHealth - health
			SetValue("gHurtFade", math.min(hurt*2, 1))
			SetValue("gHurtFade", 0, "linear", math.min(hurt*5))
		end
		gLastHealth = health
		if gHurtFade > 0 then
			UiColor(1, 0, 0, gHurtFade * 0.5)
			UiRect(UiWidth(), UiHeight())
		end
	UiPop()
end


function drawSteroid()
	UiPush()
		local steroid = GetFloat("game.player.steroid")
		if steroid > 0 then
			if HasKey("game.tool.steroid.color") then
				local color = GetColor("game.tool.steroid.color")
				UiColor(color[1], color[2], color[3], steroid * 0.5)
			else
				UiColor(0.2, 0.4, 1.0, steroid * 0.5)
			end

			local w,h = UiGetImageSize("hud/steroid.png")
			if w > 0 and h > 0 then
				UiScale(UiWidth()/w, UiHeight()/h)
				UiImage("hud/steroid.png")
			end
		end
	UiPop()
end


function tick(dt)

	gPlayerHitFactor = gPlayerHitFactor * 0.95^(dt*60.0)
	gPlayerKillFactor = gPlayerKillFactor * 0.95^(dt*60.0)

	local count = GetEventCount("jipavailabilitychanged")
	for i=1,count do		
		local available = GetEvent("jipavailabilitychanged", i)

		if available then
			SetString("hud.notification", "loc@UI_HUD_NOTE_JIP_ENABLED")
		else
			SetString("hud.notification", "loc@UI_HUD_NOTE_JIP_DISABLED")
		end
	end

	local count = GetEventCount("playerhurt")
	for i=1,count do
		local _, _, _, attacker, _, _ = GetEvent("playerhurt", i)
		if IsPlayerLocal(attacker) then
			gPlayerHitFactor = 1.0
		end
	end

	count = GetEventCount("playerdied")
	for i=1,count do
		local _, attacker = GetEvent("playerdied", i)
		if IsPlayerLocal(attacker) then
			gPlayerKillFactor = 1.0
		end
	end

	if gMissionMode and gMissions[gMissionId].alarmPath then
		--Start recording when alarm goes off
		if not gAlarm and GetBool("level.alarm") then
			startRecording()
		end

		--Stop recording if play state changes
		if gAlarm and GetString("level.state")~="" then
			stopRecording()
		end

		--Stop recording if alarm was disabled
		if gAlarm and not GetBool("level.alarm") and GetBool("game.path.recording") then
			stopRecording()
		end

	end
	gAlarm = GetBool("level.alarm")

	if GetBool("game.path.animating") then
		if InputPressed("lmb") then
			toggleFlyOverPlayerId(true)			
		elseif InputPressed("rmb") then
			toggleFlyOverPlayerId(false)
		end
	end
	if not InputDown("lmb") then
		gButtonDown = nil
	end
end


function toggleFlyOverPlayerId(up)
	local players = {}
	local index = 0
	for p in Players() do
		players[1 + #players] = p
		if p == flyoverPlayerId then
			index = #players
		end
	end

	index = index + (up and 1 or -1)

	if index > #players then
		index = 1
	elseif index < 1 then
		index = #players
	end
	flyoverPlayerId = players[index]
end


local hintFrame = Ui.Frame
{
	hintLayout = Ui.HorizontalLayout
	{
		vAlign = Ui.ContentLayout.Vertical.Top,
		hAlign = Ui.ContentLayout.Horizontal.Center,
		alignment = Ui.ContentLayout.Vertical.Middle,
	},
}

function drawHint()
	-- dont show tutorial hints while map is shown
	if GetFloat("game.map.fade") > 0 then
		return
	end

	UiPush()

	-- raise all tutorial hints higher from bottom edge of the screen if heist stats are shown
	if GetBool("game.hud.heistStatsVisible") then
		UiTranslate(0, -50)
	end

	UiScale(gUiScaleUpFactor)
	local hintImage = GetString("hud.hintimage")
	if hintImage ~= "" then
		UiPush()
			local imgWidth, imgHeight = UiGetImageSize(hintImage)
			SetInt("hud.hintimage.size.width", imgWidth+20)
			SetInt("hud.hintimage.size.height", imgHeight)
			UiAlign("bottom right")
			UiTranslate(UiWidth()/gUiScaleUpFactor - 20, UiHeight()/gUiScaleUpFactor - 60)
			UiImageBox("hud/infobox.png", imgWidth+20, imgHeight, 12, 12)
			UiImage(hintImage)
		UiPop()
		SetString("hud.hintimage", "")
	end

	local hintImageText = GetString("hud.hintimage.text")
	if hintImageText ~= "" then
		UiPush()
			UiFont("bold.ttf", 20)
			local x = GetInt("hud.hintimage.text.offsetx")
			local y = GetInt("hud.hintimage.text.offsety")
			local imgWidth = GetInt("hud.hintimage.size.width")
			x = imgWidth + 20	--align text in the middle of image
			UiTranslate(UiWidth()/gUiScaleUpFactor - x, UiHeight()/gUiScaleUpFactor - y)
			UiColor(1,1,1)
			UiAlign("bottom center")
			UiTextAlignment("center")
			UiWordWrap(imgWidth)
			UiTranslate(imgWidth / 2, 0)
			UiText(hintImageText)
		UiPop()
		SetString("hud.hintimage.text", "")
	end

	-- to avoid manual calculation of offsets...
	do
		local hintInputLength = GetInt("hud.hintimage.input.length")
		local padding = GetInt("hud.hintimage.input.padding")
		if hintInputLength > 0 then
			SetInt("hud.hintimage.input.length", 0)
			local bw = GetInt("hud.hintimage.size.width")
			local bh = GetInt("hud.hintimage.size.height")
			local hintLayout = hintFrame.hintLayout
			hintFrame.w = bw
			hintFrame.h = bh
			hintLayout.margin.top = GetInt("hud.hintimage.margin.top")
			hintLayout:clear()
			hintLayout.padding = padding
			for i = 1, hintInputLength, 1 do
				local hintInput = "hud.hintimage.input"..i
				local hintInputStr = GetString(hintInput)
				local iw, ih = UiGetImageSize(hintInputStr)
				hintLayout:append(
					Ui.Image
					{
						path=hintInputStr,
						w = iw,
						h = ih
					}
				)
				SetString(hintInput, "")
			end
			UiPush()
				UiAlign("top left")
				UiTranslate(UiWidth()/gUiScaleUpFactor - 20 - bw, UiHeight()/gUiScaleUpFactor - 60 - bh)
				UiPush()
					UiColorFilter(0,0,0,0)
					hintLayout:draw()
				UiPop()
				hintFrame:draw()
			UiPop()
			SetString("hud.hintimage.input", "")
		end
	end
	local hintInput = GetString("hud.hintimage.input")
	if hintInput ~= "" then
		UiPush()
			UiAlign("bottom right")
			local x = GetInt("hud.hintimage.offsetx")
			local y = GetInt("hud.hintimage.offsety")
			UiTranslate(UiWidth()/gUiScaleUpFactor - x, UiHeight()/gUiScaleUpFactor - y)
			UiImage(hintInput)
		UiPop()
		SetString("hud.hintimage.input", "")
	end
	local hintInput1 = GetString("hud.hintimage.input1")
	if hintInput1 ~= "" then
		UiPush()
			UiAlign("bottom right")
			local x = GetInt("hud.hintimage.offsetx1")
			local y = GetInt("hud.hintimage.offsety1")
			UiTranslate(UiWidth()/gUiScaleUpFactor - x, UiHeight()/gUiScaleUpFactor - y)
			UiImage(hintInput1)
		UiPop()
		SetString("hud.hintimage.input1", "")
	end
	local hintInput2 = GetString("hud.hintimage.input2")
	if hintInput2 ~= "" then
		UiPush()
			UiAlign("bottom right")
			local x = GetInt("hud.hintimage.offsetx2")
			local y = GetInt("hud.hintimage.offsety2")
			UiTranslate(UiWidth()/gUiScaleUpFactor - x, UiHeight()/gUiScaleUpFactor - y)
			UiImage(hintInput2)
		UiPop()
		SetString("hud.hintimage.input2", "")
	end
	local hintInput3 = GetString("hud.hintimage.input3")
	if hintInput3 ~= "" then
		UiPush()
			UiAlign("bottom right")
			local x = GetInt("hud.hintimage.offsetx3")
			local y = GetInt("hud.hintimage.offsety3")
			UiTranslate(UiWidth()/gUiScaleUpFactor - x, UiHeight()/gUiScaleUpFactor - y)
			UiImage(hintInput2)
		UiPop()
		SetString("hud.hintimage.input3", "")
	end

	local hintInfo = GetString("hud.hintinfo")
	if hintInfo ~= gHintInfo then
		if gHintInfoScale == 1 then
			SetValue("gHintInfoScale", 0, "easein", 0.5)
		end
		if gHintInfoScale == 0 and GetTime() > 5 then
			gHintInfo = hintInfo
			if gHintInfo ~= "" then
				SetValue("gHintInfoScale", 1, "easeout", 0.5)
			end
		end
	end
	if gHintInfo ~= "" then
		UiPush()
			UiFont("bold.ttf", 32)
			local w, _ = UiGetTextSize(gHintInfo)
			UiTranslate(UiCenter()/gUiScaleUpFactor, -40+gHintInfoScale*80)
			UiAlign("center middle")
			UiColor(0,0,0,0.75)
			UiImageBox("common/box-solid-10.png", w+50, 50, 10, 10)
			UiColor(1,1,1)
			UiText(gHintInfo)
		UiPop()
		SetString("hud.hintinfo", "")
	end
	UiPop()
end


function getImagePathForTool(tool)
	if tool == "none" then
		return ""
	elseif tool == "blowtorch" then
		return "terminal/tool/blowtorch.png"
	elseif tool == "bomb" then
		return "terminal/tool/bomb.png"
	elseif tool == "booster" then
		return "terminal/tool/booster.png"
	elseif tool == "explosive" then
		return "terminal/tool/explosive.png"
	elseif tool == "extinguisher" then
		return "terminal/tool/extinguisher.png"
	elseif tool == "gun" then
		return "terminal/tool/gun.png"
	elseif tool == "leafblower" then
		return "terminal/tool/leafblower.png"
	elseif tool == "pipebomb" then
		return "terminal/tool/pipebomb.png"
	elseif tool == "plank" then
		return "terminal/tool/plank.png"
	elseif tool == "rifle" then
		return "terminal/tool/rifle.png"
	elseif tool == "rocket" then
		return "terminal/tool/rocket.png"
	elseif tool == "shotgun" then
		return "terminal/tool/shotgun.png"
	elseif tool == "sledge" then
		return "terminal/tool/sledge.png"
	elseif tool == "spraycan" then
		return "terminal/tool/spraycan.png"
	elseif tool == "steroid" then
		return "terminal/tool/steroid.png"
	elseif tool == "turbo" then
		return "terminal/tool/turbo.png"
	elseif tool == "wire" then
		return "terminal/tool/wire.png"
	end
	return "hud/touch/tool_unknown.png"
end


function drawToolTouchControls()
	local currentTool = string.lower(GetString("game.player.tool"))
	local toolList = {}
	local tools = ListKeys("game.tool")
	for i = 1, #tools do
		local toolId = tools[i]
		if GetBool("game.tool."..toolId..".enabled") then
			toolList[#toolList + 1] = {
				id = toolId,
				index = GetInt("game.tool."..toolId..".index"),
				group = GetInt("game.tool."..toolId..".group")
			}
		end
	end
	table.sort(toolList, function(a, b)
			if a.group < b.group then
				return true
			end
			if a.group > b.group then
				return false
			end
			return a.index < b.index
		end)

	local isToolLocked = GetBool("game.input.locktool") or GetBool("game.player.grabbing") or GetBool("game.vehicle.interactive")
	if isToolLocked then
		drawZoomTouchControls()
		return
	end

	if #toolList < 1 then
		return
	end

	local touchToolSelectModeSwitchedNow = false

	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
	local variant = UiGetTouchLayoutVariant()

	UiPush()
		UiTranslate(UiWidth(), UiHeight())
		UiScale(scale)
		if variant == 1 then
			UiTranslate(-1137, -273)
		elseif variant == 2 then
			UiTranslate(-1148, -236)
		else
			UiTranslate(-1000, -190)
		end

		-- Previous tool button
		UiPush()
			local prevToolsSize = 140.0
			UiTranslate(0, 0)
			UiAlign("left top")
			local prevToolsTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(prevToolsSize, prevToolsSize)
			if prevToolsTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(prevToolsTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingRect(prevToolsSize, prevToolsSize) then
				-- HACK: Cyclic switch is emulated :(
				if #toolList > 1 and currentTool == toolList[1].id then
					SetString("game.player.tool", toolList[#toolList].id)
				else
					UiSendInputScreenTouchAction("scroll_up", prevToolsTouchId, 1)
				end
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("hud/touch/tool_left.png", prevToolsSize, prevToolsSize, 0, 0)
		UiPop()

		-- Select tool button
		UiPush()
			local selectToolsSize = 140.0
			UiTranslate(156, 0)
			UiAlign("left top")
			UiPush()
				local selectToolsTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(selectToolsSize, selectToolsSize)
				if selectToolsTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(selectToolsTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingRect(selectToolsSize, selectToolsSize) then
					touchToolSelectModeSwitchedNow = true
					gTouchToolSelectMode = not gTouchToolSelectMode
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/tool_bg.png", selectToolsSize, selectToolsSize, 0, 0)
			UiPop()
			UiPush()
				local currentToolImage = getImagePathForTool(currentTool)
				if currentToolImage ~= "" then
					local currentToolImageW, currentToolImageH = UiGetImageSize(currentToolImage)
					local currentToolImageScale = selectToolsSize / math.max(currentToolImageW, currentToolImageH)
					currentToolImageW = currentToolImageW * currentToolImageScale
					currentToolImageH = currentToolImageH * currentToolImageScale
					UiAlign("center middle")
					UiTranslate(selectToolsSize / 2.0, selectToolsSize / 2.0)
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox(currentToolImage, currentToolImageW, currentToolImageH, 0, 0)
				end
			UiPop()
		UiPop()

		-- Next tool button
		UiPush()
			local nextToolsSize = 140.0
			UiTranslate(312, 0)
			UiAlign("left top")
			local nextToolsTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(nextToolsSize, nextToolsSize)
			if nextToolsTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(nextToolsTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingRect(nextToolsSize, nextToolsSize) then
				-- HACK: Cyclic switch is emulated :(
				if #toolList > 1 and currentTool == toolList[#toolList].id then
					SetString("game.player.tool", toolList[1].id)
				else
					UiSendInputScreenTouchAction("scroll_down", nextToolsTouchId, 1)
				end
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("hud/touch/tool_right.png", nextToolsSize, nextToolsSize, 0, 0)
		UiPop()

	UiPop()

	UiPush()
		UiScale(gUiScaleUpFactor)
		UiTranslate(UiCenter() / gUiScaleUpFactor, UiHeight() / gUiScaleUpFactor - 20)

		if currentTool ~= "none" then
			Ui:BoldFont(20)
			UiAlign("center bottom")

			local key = GetString("game.tool."..currentTool..".name")
			local name = string.upper(key)
			if HasTranslationByKey(key.."_UPPERCASE") then
				name = GetTranslatedStringByKey(key.."_UPPERCASE")
			end
			UiText(name)

			UiTranslate(0, -30)
			local display = ""
			local ammo = GetInt("game.tool."..currentTool..".ammo")
			--In sandbox mode, ammo is set to 9999, therefore do not display very large values
			if ammo < 9990 then
				if HasKey("game.tool."..currentTool..".ammo.display") then
					display = GetString("game.tool."..currentTool..".ammo.display")
				else
					display = (ammo == 0 and GetBool("game.tool."..t..".selectable")) and "" or tostring(ammo) -- custom tools with no ammo set should not display ammo
				end
				if display ~= "" then
					Ui:BoldFont(30)
					UiText(display)
				end
			end
		end
	UiPop()

	if gTouchToolSelectMode then
		local cols = math.min(4, math.max(#toolList, 2))
		local rows = math.max(1, math.ceil(#toolList / cols))
		while rows > 7 do
			cols = cols + 1
			rows = math.ceil(#toolList / cols)
		end
		local itemW = 188
		local itemH = 160
		local itemSpace = 32
		local itemMargin = 40
		local titleH = 48
		local windowW = itemW * cols + itemSpace * (cols - 1) + itemMargin * 2
		local windowH = itemH * rows + titleH + itemSpace * rows + itemMargin * 2

		UiPush()
			UiAlign("left top")
			local hasAnyTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiWidth(), UiHeight())
			UiTranslate(UiCenter(), UiHeight() / 2)
			UiScale(scale)
			UiTranslate(-windowW / 2, -windowH / 2)
			UiColor(0, 0, 0, 0.6)
			UiImageBox("common/box-solid-shadow-50.png", windowW, windowH, -50, -50)
			UiWindow(windowW, windowH)
			local hasWindowTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiWidth(), UiHeight())
			if hasAnyTouchId and not hasWindowTouchId and not touchToolSelectModeSwitchedNow then
				gTouchToolSelectMode = false
			end

			-- Header
			UiPush()
				UiTranslate(UiCenter(), itemMargin + titleH / 2)
				UiFont("bold.ttf", 48)
				UiAlign("center middle")
				UiTextAlignment("center")
				UiColor(1, 1, 1, 1)
				UiText("loc@UI_TEXT_TOOLS_UPPERCASE")
			UiPop()

			-- Table
			UiPush()
				UiTranslate(itemMargin, itemMargin + titleH + itemSpace)
				for i = 1, #toolList do
					local toolId = toolList[i].id
					local row = math.ceil(i / cols) - 1
					local col = math.fmod(i - 1, cols)
					UiPush()
						UiTranslate(col * (itemW + itemSpace), row * (itemH + itemSpace))
						UiAlign("left top")
						local itemTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(itemW, itemH)
						if itemTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(itemTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingRect(itemW, itemH) then
							SetString("game.player.tool", toolId)
							gTouchToolSelectMode = false
						end

						UiColor(0, 0, 0, 0.40)
						UiImageBox("box-solid-6.png", itemW, itemH, 6, 6)
						if toolId == currentTool then
							UiColor(1, 1, 0.5, 1)
							UiImageBox("common/box-outline-fill-6.png", itemW, itemH, 6, 6)
						else
							UiColor(1, 1, 1, 1)
						end

						UiTranslate(itemW / 2, 6)
						UiFont("regular.ttf", 24)
						UiWordWrap(itemW - 12)
						UiAlign("center top")
						UiTextAlignment("center")
						local name = GetString("game.tool."..toolId..".name")
						if HasTranslationByKey(name) then
							name = GetTranslatedStringByKey(name)
						end
						UiText(name)

						UiTranslate(-itemW / 2, 12)
						local image = getImagePathForTool(toolId)
						if image ~= "" then
							UiPush()
								local imagePlaceW = itemW
								local imagePlaceH = itemH - 18 * 2
								local imageW, imageH = UiGetImageSize(image)
								local imageScale = math.min(imagePlaceW / imageW, imagePlaceH / imageH)
								imageW = imageW * imageScale
								imageH = imageH * imageScale
								UiAlign("center middle")
								UiTranslate(imagePlaceW / 2.0, imagePlaceH / 2.0)
								UiColor(1.0, 1.0, 1.0, 1.0)
								UiImageBox(image, imageW, imageH, 0, 0)
							UiPop()
						end

						UiTranslate(itemW / 2, itemH - 18 - 6)
						UiAlign("center bottom")
						local display = ""
						local ammo = GetInt("game.tool."..toolId..".ammo")
						--In sandbox mode, ammo is set to 9999, therefore do not display very large values
						if ammo < 9990 then
							if HasKey("game.tool."..toolId..".ammo.display") then
								display = GetString("game.tool."..toolId..".ammo.display")
							else
								display = (ammo == 0 and GetBool("game.tool."..t..".selectable")) and "" or tostring(ammo) -- custom tools with no ammo set should not display ammo
							end
							if display ~= "" then
								UiText(display)
							end
						end
					UiPop()
				end
			UiPop()
		UiPop()
	end
end


function drawZoomTouchControls()
	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
	local variant = UiGetTouchLayoutVariant()

	local inVehicle = GetBool("game.vehicle.interactive")
	local invertZoom = inVehicle

	UiPush()
		UiTranslate(UiWidth(), UiHeight())
		UiScale(scale)
		if variant == 1 and not inVehicle then
			UiTranslate(-1137, -273)
		elseif variant == 2 and not inVehicle then
			UiTranslate(-1148, -236)
		else
			UiTranslate(-1000, -190)
			if inVehicle then
				UiTranslate(0, -20)
			end
		end

		-- Zoom out tool button
		UiPush()
			local zoomOutSize = 140.0
			UiAlign("left top")
			local zoomOutTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(zoomOutSize, zoomOutSize)
			if zoomOutTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(zoomOutTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingRect(zoomOutSize, zoomOutSize) then
				if invertZoom then
					UiSendInputScreenTouchAction("scroll_down", zoomOutTouchId, 1)
				else
					UiSendInputScreenTouchAction("scroll_up", zoomOutTouchId, 1)
				end
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("hud/touch/tool_bg.png", zoomOutSize, zoomOutSize, 0, 0)
			UiAlign("center middle")
			UiTextAlignment("center")
			UiTranslate(zoomOutSize / 2, zoomOutSize / 2)
			UiFont("bold.ttf", 72)
			UiText("-")
		UiPop()

		-- Zoom in tool button
		UiPush()
			local zoomInSize = 140.0
			UiTranslate(156, 0)
			UiAlign("left top")
			local zoomInTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(zoomInSize, zoomInSize)
			if zoomInTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(zoomInTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingRect(zoomInSize, zoomInSize) then
				if invertZoom then
					UiSendInputScreenTouchAction("scroll_up", zoomInTouchId, 1)
				else
					UiSendInputScreenTouchAction("scroll_down", zoomInTouchId, 1)
				end
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("hud/touch/tool_bg.png", zoomInSize, zoomInSize, 0, 0)
			UiAlign("center middle")
			UiTextAlignment("center")
			UiTranslate(zoomInSize / 2, zoomInSize / 2)
			UiFont("bold.ttf", 72)
			UiText("+")
		UiPop()

	UiPop()
end


function drawPlayerTouchControls()
	UiDrawJoystickTouchControl(true, true)

	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
	local variant = UiGetTouchLayoutVariant()

	UiPush()

		-- Top right icon block
		UiPush()
			UiTranslate(UiWidth(), 0)
			UiScale(scale)

			-- Menu button
			UiPush()
				local menuSize = 150.0
				UiTranslate(-50 - menuSize, 50)
				UiAlign("left top")
				local menuTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(menuSize / 2.0)
				if menuTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(menuTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(menuSize / 2.0) then
					UiSendInputScreenTouchAction("pause", menuTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/menu.png", menuSize, menuSize, 0, 0)
			UiPop()

			-- Save button
			local saveDisabled = GetBool("level.alarm") or GetBool("level.dispatch") or GetBool("level.disablequicksave") or GetBool("game.quicksaveinprogress") or GetFloat("game.player.health") == 0
			if not saveDisabled then
				UiPush()
					local saveSize = 140.0
					UiTranslate(-232 - saveSize, 55)
					UiAlign("left top")
					local saveTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(saveSize / 2.0)
					if saveTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(saveTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingCircle(saveSize / 2.0) then
						Command("game.quicksave")
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/save.png", saveSize, saveSize, 0, 0)
				UiPop()
			end
		UiPop()

		-- Bottom right icon block
		UiPush()
			UiTranslate(UiWidth(), UiHeight())
			UiScale(scale)

			-- Crouch button
			UiPush()
				local crouchSize = 180.0
				if variant == 1 then
					UiTranslate(-120 - crouchSize, -120 - crouchSize)
				elseif variant == 2 then
					crouchSize = 160.0
					UiTranslate(-94 - crouchSize, -96 - crouchSize)
				else
					UiTranslate(-50 - crouchSize, -50 - crouchSize)
				end
				UiAlign("left top")
				local crouchTouchId = UiGetScreenTouchIdStartedInCircle(crouchSize / 2.0)
				if crouchTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(crouchSize / 2.0) then
					gTouchCrouchLockMode = not gTouchCrouchLockMode
				end
				if gTouchCrouchLockMode then
					UiSendInputScreenTouchAction("crouch", crouchTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				if gTouchCrouchLockMode then
					UiImageBox("hud/touch/crouch_on.png", crouchSize, crouchSize, 0, 0)
				else
					UiImageBox("hud/touch/crouch_off.png", crouchSize, crouchSize, 0, 0)
				end
			UiPop()

			-- Jump button
			UiPush()
				local jumpSize = 180.0
				if variant == 1 then
					UiTranslate(-324 - jumpSize, -120 - jumpSize)
				elseif variant == 2 then
					jumpSize = 160.0
					UiTranslate(-94 - jumpSize, -348 - jumpSize)
				else
					UiTranslate(-255 - jumpSize, -50 - jumpSize)
				end
				UiAlign("left top")
				local jumpTouchId = UiGetScreenTouchIdStartedInCircle(jumpSize / 2.0)
				if jumpTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction("jump", jumpTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/jump.png", jumpSize, jumpSize, 0, 0)
			UiPop()

			-- Shoot button
			UiPush()
				local shootSize = 271.0
				if variant == 1 then
					shootSize = 220.0
					UiTranslate(-200 - shootSize, -300 - shootSize)
				elseif variant == 2 then
					shootSize = 210.0
					UiTranslate(-254 - shootSize, -192 - shootSize)
				else
					UiTranslate(-106 - shootSize, -236 - shootSize)
				end
				UiAlign("left top")
				local shootTouchId = UiGetScreenTouchIdStartedInCircle(shootSize / 2.0)
				if shootTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction("usetool", shootTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/shoot.png", shootSize, shootSize, 0, 0)
			UiPop()

			-- Grab button
			UiPush()
				local isGrabbing = GetBool("game.player.grabbing") or GetBool("game.player.tool.scope") or GetFloat("game.player.tool.zoom") > 1.0
				local grabSize = 140.0
				if variant == 1 then
					UiTranslate(-440 - grabSize, -300 - grabSize)
				elseif variant == 2 then
					UiTranslate(-478 - grabSize, -138 - grabSize)
				else
					UiTranslate(-387 - grabSize, -214 - grabSize)
				end
				UiAlign("left top")
				local grabTouchId = UiGetScreenTouchIdStartedInCircle(grabSize / 2.0)
				if grabTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(grabTouchId)
					UiSendInputScreenTouchAction("grab", grabTouchId, 1)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(grabSize / 2.0) then
					gTouchGrabLockMode = isGrabbing and not gTouchGrabLockMode
				end
				if gTouchGrabLockMode then
					if isGrabbing then
						UiSendInputScreenTouchAction("grab", grabTouchId, 1)
					else
						gTouchGrabLockMode = false
					end
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				if gTouchGrabLockMode then
					UiImageBox("hud/touch/grab_on.png", grabSize, grabSize, 0, 0)
				else
					UiImageBox("hud/touch/grab_off.png", grabSize, grabSize, 0, 0)
				end
			UiPop()

			-- Use button
			UiPush()
				local useSize = 140.0
				if variant == 1 then
					UiTranslate(-414 - useSize, -460 - useSize)
				elseif variant == 2 then
					UiTranslate(-478 - useSize, -306 - useSize)
				else
					UiTranslate(-387 - useSize, -370 - useSize)
				end
				UiAlign("left top")
				local useTouchId = UiGetScreenTouchIdStartedInCircle(useSize / 2.0)
				if useTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(useTouchId)
					UiSendInputScreenTouchAction("interact", useTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/use.png", useSize, useSize, 0, 0)
			UiPop()
		UiPop()

		-- Center right icon block
		UiPush()
			UiTranslate(UiWidth(), 0)
			UiScale(scale)
			if variant == 1 or variant == 2 then
				UiTranslate(-50, 408)
			else
				UiTranslate(-50, 508)
			end

			-- Map button
			UiPush()
				local mapSize = 140.0
				UiTranslate(-mapSize, 0)
				UiAlign("left top")
				local mapTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(mapSize / 2.0)
				if mapTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(mapTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(mapSize / 2.0) then
					UiSendInputScreenTouchAction("map", mapTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/map_off.png", mapSize, mapSize, 0, 0)
			UiPop()

			-- Flashlight button
			UiPush()
				local flashlightSize = 140.0
				UiTranslate(-flashlightSize, 172)
				UiAlign("left top")
				local flashlightTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(flashlightSize / 2.0)
				if flashlightTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(flashlightTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(flashlightSize / 2.0) then
					UiSendInputScreenTouchAction("flashlight", flashlightTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				if GetBool("game.flashlight.active") then
					UiImageBox("hud/touch/flashlight_on.png", flashlightSize, flashlightSize, 0, 0)
				else
					UiImageBox("hud/touch/flashlight_off.png", flashlightSize, flashlightSize, 0, 0)
				end
			UiPop()
		UiPop()

	UiPop()
end


function drawVehicleTouchControls()
	UiDrawJoystickTouchControl(true, false)
	drawZoomTouchControls()

	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
	local variant = UiGetTouchLayoutVariant()

	UiPush()
		UiFont("bold.ttf", 20)
		UiTranslate(UiCenter(), UiHeight() - 40)
		local health = GetFloat("game.vehicle.health")
		UiTranslate(-100, 0)
		progressBar(200, 20, health)
		UiColor(1, 1, 1)
		UiTranslate(100, -12)
		UiAlign("center middle")
		UiText("loc@UI_TEXT_VEHICLE_CONDITION")
	UiPop()

	local vehicle = GetPlayerVehicle()
	local hasShoot = false
	local hasBrake = false
	local hasHook = false
	local hasUpDown = false
	if HasTag(vehicle, "cranetop") then
		hasHook = true
		hasUpDown = true
	elseif HasTag(vehicle, "cranebottom") then
		hasUpDown = true
		hasBrake = true
	elseif HasTag(vehicle, "crane") then
		hasUpDown = true
		hasHook = true
		hasBrake = true
	elseif HasTag(vehicle, "dumptruck") then
		hasUpDown = true
		if not HasTag(vehicle, "boat") then
			hasBrake = true
		end
	elseif HasTag(vehicle, "combine") then
		hasUpDown = true
		hasBrake = true
	elseif HasTag(vehicle, "frontloader") then
		hasUpDown = true
		hasBrake = true
	elseif HasTag(vehicle, "skylift") then
		hasUpDown = true
		hasBrake = true
	elseif HasTag(vehicle, "forklift") then
		hasUpDown = true
		hasBrake = true
	elseif HasTag(vehicle, "tank") then
		hasShoot = true
		hasBrake = true
	elseif HasTag(vehicle, "boat") then
	else
		hasBrake = true
	end

	UiPush()

		-- Top right icon block
		UiPush()
			UiTranslate(UiWidth(), 0)
			UiScale(scale)

			-- Menu button
			UiPush()
				local menuSize = 150.0
				UiTranslate(-50 - menuSize, 50)
				UiAlign("left top")
				local menuTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(menuSize / 2.0)
				if menuTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(menuTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(menuSize / 2.0) then
					UiSendInputScreenTouchAction("pause", menuTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/menu.png", menuSize, menuSize, 0, 0)
			UiPop()

			-- Save button
			local saveDisabled = GetBool("level.alarm") or GetBool("level.dispatch") or GetBool("level.disablequicksave") or GetBool("game.quicksaveinprogress") or GetFloat("game.player.health") == 0
			if not saveDisabled then
				UiPush()
					local saveSize = 140.0
					UiTranslate(-232 - saveSize, 55)
					UiAlign("left top")
					local saveTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(saveSize / 2.0)
					if saveTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(saveTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingCircle(saveSize / 2.0) then
						Command("game.quicksave")
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/save.png", saveSize, saveSize, 0, 0)
				UiPop()
			end
		UiPop()

		-- Bottom right icon block
		UiPush()
			UiTranslate(UiWidth(), UiHeight())
			UiScale(scale)

			-- Accelerate button
			UiPush()
				local accelerateW = 211
				local accelerateH = 378
				UiTranslate(-110 - accelerateW, -64 - accelerateH)
				UiAlign("left top")
				local accelerateTouchId = UiGetScreenTouchIdStartedInRect(accelerateW, accelerateH)
				if accelerateTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction("up", accelerateTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/accelerate.png", accelerateW, accelerateH, 0, 0)
			UiPop()

			-- Reverse button
			UiPush()
				local reverseW = 257
				local reverseH = 158
				UiTranslate(-387 - reverseW, -64 - reverseH)
				UiAlign("left top")
				local reverseTouchId = UiGetScreenTouchIdStartedInRect(reverseW, reverseH)
				if reverseTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction("down", reverseTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/reverse.png", reverseW, reverseH, 0, 0)
			UiPop()

			-- Brake button
			if hasBrake then
				UiPush()
					local brakeSize = 180.0
					UiTranslate(-125 - brakeSize, -498 - brakeSize)
					UiAlign("left top")
					local brakeTouchId = UiGetScreenTouchIdStartedInCircle(brakeSize / 2.0)
					if brakeTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSendInputScreenTouchAction("handbrake", brakeTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/brake.png", brakeSize, brakeSize, 0, 0)
				UiPop()
			end

			-- Shoot button
			if hasShoot then
				UiPush()
					local shootSize = 271.0
					UiTranslate(-387 - shootSize, -317 - shootSize)
					UiAlign("left top")
					local shootTouchId = UiGetScreenTouchIdStartedInCircle(shootSize / 2.0)
					if shootTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSendInputScreenTouchAction("vehicle_raise", shootTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/shoot.png", shootSize, shootSize, 0, 0)
				UiPop()
			end
		UiPop()

		-- Center left icon block
		UiPush()
			UiScale(scale)
			UiTranslate(50, 655)

			-- Hook button
			if hasHook then
				UiPush()
					local hookSize = 140.0
					UiTranslate(0, -hookSize / 2.0)
					UiAlign("left top")
					local hookTouchId = UiGetScreenTouchIdStartedInRect(hookSize, hookSize)
					if hookTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSendInputScreenTouchAction("vehicle_action", hookTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/vehicle_hook.png", hookSize, hookSize, 0, 0)
				UiPop()
			end

			if hasUpDown then
				-- Up button
				UiPush()
					local upSize = 140.0
					UiTranslate(0, -upSize - 16)
					if hasHook then
						UiTranslate(0, -upSize / 2.0)
					end
					UiAlign("left top")
					local upTouchId = UiGetScreenTouchIdStartedInRect(upSize, upSize)
					if upTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSendInputScreenTouchAction("vehicle_raise", upTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/vehicle_up.png", upSize, upSize, 0, 0)
				UiPop()

				-- Down button
				UiPush()
					local downSize = 140.0
					UiTranslate(0, 16)
					if hasHook then
						UiTranslate(0, downSize / 2.0)
					end
					UiAlign("left top")
					local downTouchId = UiGetScreenTouchIdStartedInRect(downSize, downSize)
					if downTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSendInputScreenTouchAction("vehicle_lower", downTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("hud/touch/vehicle_down.png", downSize, downSize, 0, 0)
				UiPop()
			end
		UiPop()

		-- Center right icon block
		UiPush()
			UiTranslate(UiWidth(), 0)
			UiScale(scale)
			if variant == 1 or variant == 2 then
				UiTranslate(-50, 408)
			else
				UiTranslate(-50, 508)
			end

			-- Map button
			UiPush()
				local mapSize = 140.0
				UiTranslate(-mapSize, 0)
				UiAlign("left top")
				local mapTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(mapSize / 2.0)
				if mapTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(mapTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(mapSize / 2.0) then
					UiSendInputScreenTouchAction("map", mapTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/map_off.png", mapSize, mapSize, 0, 0)
			UiPop()

			-- Exit Vehicle button
			UiPush()
				local exitVehicleSize = 140.0
				UiTranslate(-exitVehicleSize, 172)
				UiAlign("left top")
				local exitVehicleTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(exitVehicleSize / 2.0)
				if exitVehicleTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(exitVehicleTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(exitVehicleSize / 2.0) then
					UiSendInputScreenTouchAction("interact", exitVehicleTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("hud/touch/exit_vehicle.png", exitVehicleSize, exitVehicleSize, 0, 0)
			UiPop()
		UiPop()

	UiPop()
end


function draw()
    if pauseMenuAlpha == 0 then
        PlayerKickMenu.visible = false
    end

   	if GetBool("hud.disable") then
        gPhotoMode = false
        SetInt("game.screenshot", 0)
        gPhotoHideUi = false
		SetBool("hud.disable", false)
        PlayerKickMenu.visible = false
		return
	end

    Ui.Init()

	UiButtonHoverColor(1.0,1.0,0.5,1)

	if gEndScreenScale == 0 then
		drawMap(gMissionId)
	end

	local mapFade = GetFloat("game.map.fade")
	if  mapFade > 0 and mapFade < 1 then
		hideNotifications()
	end
	if GetBool("game.map.enabled") then
		if titleTimer > 0.1 then titleTimer = 0.1 end		
	end

	if titleFade > 0 then
		if titleTimer > 0 then
			if VecLength(VecSub(GetPlayerPos(), spawnPos)) > 0.5 and gMissionId ~= "frustrum_chase" then
				titleTimer = 0
			end
			titleTimer = titleTimer - GetTimeStep()
			if titleTimer <= 0 then
				SetValue("titleFade", 0, "easein", 0.3)
			end
		end
		UiPush()
			UiTranslate(0, -(1-titleFade)*140)
			UiColor(0,0,0,0.75*titleFade)
			UiRect(UiWidth(), 140)
			UiFont("bold.ttf", 96)
			UiTranslate(UiCenter(), 70)
			UiAlign("center middle")
			UiColor(1,1,1, titleFade)
			UiText(GetTranslatedStringByKey(gMissionTitle.."_UPPERCASE"))
			UiTranslate(0, 70) -- translate to the bottom of the border
			
			local threatLevel = math.min(4, GetPlayerCount())
			
			if threatLevel > 1 and GetBool("level.campaign") then
				UiFont("bold.ttf", 30)
				local margin = 8
				local gap = 10
				
				local line2 = GetTranslatedStringByKey("UI_SECURITY_TIMER_ADJUSTED,"..computeHeistAlarmTimer(GetPlayerCount()))
				local w, h, x, y = UiGetTextSize(line2)
				
				UiAlign("center top")
				UiTranslate(0, 30)
				UiColor(0,0,0,0.75*titleFade)
				UiRoundedRect(margin + w + margin, margin + h + margin, 8)
				
				UiTranslate(0, margin)
				UiColor(1,1,1, titleFade)
				UiText(line2)
			end
		UiPop()
	end

	if GetBool("hud.hide") then
		SetBool("hud.hide", false)
		return
	end

	local n = GetString("hud.notification") 
	if n~="" then
		if n == "hide" then
			hideNotifications()
		else
			local numIcons = GetInt("hud.notification.numicons")
			if numIcons > 0 then
				local icons = {}
				for i=1,numIcons do
					local s = "hud.notification.icon"..i
					local icon = GetString(s)
					if icon ~= "" then
						icons[#icons + 1] = icon
						SetString(s, "")
					end
				end
				notifyIcons(n, icons, 4)
				SetInt("hud.notification.numicons", 0)
			else
				notify(n, 4)
			end
		end
		SetString("hud.notification", "")
	end

	notifications()

	if not GetBool("game.map.enabled") and not gPhotoMode then
		interactInfo()
	end

	if GetString("level.state") ~= "win" then
		local pathAlpha = GetFloat("game.path.alpha")
		if pathAlpha > mapFade then
			SetFloat("game.path.alpha", mapFade)
		end
	end

	--SetString("level.state", "win")
	SetInt("game.hud.hintH", healthFade * 50)
	if GetBool("game.vehicle.interactive") and gState == "" and GetFloat("game.map.fade") == 0 then
		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			drawVehicleTouchControls()
		else
			drawVehicle()
		end
	end

	if not GetBool("level.inescapevehicle") and GetBool("game.player.interactive") and gState == "" then
		crosshair()
		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			drawToolTouchControls()
			drawPlayerTouchControls()
		else
			drawTool()
		end
		drawPickInfo()
	end

	SetBool("level.inescapevehicle", false)

	if not GetBool("level.end") then
		drawHurt()
	end

	if GetBool("game.player.interactive") then
		drawSteroid()
	end

	local canDrawHealth = gState == "" and GetFloat("game.map.fade") == 0 and
		(GetBool("game.player.interactive") or GetBool("game.vehicle.interactive"))
	if canDrawHealth then
		drawHealth()
	elseif showHealth then
		showHealth = false
		SetValue("healthFade", 0, "easein", 0.5)
	end

	if GetFloat("game.map.fade") == 0 and IsPlayerHost() then
		drawCash()
	end
	
	drawHint()

	if gMissionMode then
		local s = GetString("level.state")
		if gState ~= s then
			gState = s
			if s ~= "" then
				endfade = 0
				SetValue("endfade", 1, "linear", 4)
				gState = s
			else
				endfade = 0
			end
		end
		if endfade == 1 and not GetBool("game.paused") then
			SetPaused(true)
		end
		if endfade > 0.8 and not gPaused then
			if gEndScreenScale == 0 then
				SetValue("gEndScreenScale", 1, "easeout", 0.5)
				resetEndScreenTime()
				hideNotifications()
				initDrawScore()
			end
		else
			SetValue("gEndScreenScale", 0)
		end
		
		if endfade > 0 then
			if endfade >= 1.0 then
				flyover()
			else
				UiPush()
					local a = clamp((endfade - 0.5)*2, 0, 1)
					UiColor(0,0,0,a)
					UiRect(UiWidth(), UiHeight())
				UiPop()
			end
			UiMute(endfade)
		end
	end
		
	if gEndScreenScale == 0.0 then
		pauseMenu()
		photoMode()
	else
		-- for end screen we do not want to draw a cursor
		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)	
		end
		EndScreen.draw(gEndScreenScale, gState)
	end

	if gEndingSequence > 0 then
		UiPush()
			UiColor(0,0,0,gEndingSequence)
			UiRect(UiWidth(), UiHeight())
		UiPop()
		if gEndingSequence == 1.0 then
			if gMissionId == "frustrum_chase" then
				startCinematic("ending1", true)
			else
				startCinematic("ending2", true)
			end
		end
	end
	
	if gActiveMods then
		UiMakeInteractive()
		SetBool("game.disablepause", true)
		drawActiveMods()
		if not GetBool("game.paused") then
			gActiveMods = false
		end
		UiPush()
            UiTranslate(UiCenter() - 484 / 2, UiMiddle() - 890 / 2)
		    if InputPressed("menu_cancel") or (InputPressed("lmb") and not UiIsMouseInRect(484, 890)) then
			    gActiveMods = false
			    SetPaused(false)
		    end
		UiPop()
	end

	drawDebugInfo()
    local canShowTutor = 
        IsRunningOnPC()
        and GetBool("game.player.interactive") 
        and gState == "" 
        and GetBool("savegame.tutorshown") ~= true

    if canShowTutor then
        if not TutorialWindow.tutorLaunchTimer then
            TutorialWindow.tutorLaunchTimer = 5
        else
            TutorialWindow.tutorLaunchTimer = TutorialWindow.tutorLaunchTimer - GetTimeStep()
        end

        if TutorialWindow.tutorLaunchTimer < 0 then
            TutorialWindow:show()
            SetBool("savegame.tutorshown", true)
            TutorialWindow.tutorLaunchTimer = nil
        end
    end
end


-------------------------------------------------------------------------------------------
-- PATH AND FLYOVER END SEQUENCE
-------------------------------------------------------------------------------------------

function startRecording()
	Command("game.path.record")
end


function stopRecording()
	if GetBool("game.path.recording") then
		Command("game.path.stop")
		Command("game.path.save", gMissionId.."-last")
	end
end

local flyoverFirst
local targetPos
local eyePos
local flyoverHasPath
local flyoverAngle

function flyoverInit(usePath)
	if not flyoverFirst then
		if usePath then
			flyoverHasPath = GetBool("game.path.loaded")
			if flyoverHasPath then
				Command("game.path.load", gMissionId.."-last")
				SetFloat("game.path.alpha", 1)
			end
		end
		flyoverFirst = true
	end

	flyoverPlayerId = GetLocalPlayer()

	flyoverUsePath = usePath
	if flyoverUsePath and not flyoverHasPath then
		flyoverUsePath = false
	end

	if flyoverUsePath then
		flyoverPos = 0
		flyoverLength = GetFloat("game.path.length")
	else
		if gState=="fail_dead" then
			flyoverBase = GetPlayerPos(flyoverPlayerId)
		else
			local location = FindLocation("flyover", true)
			if location ~= 0 then
				flyoverBase = GetLocationTransform(location).pos
				flyoverBase = VecAdd(flyoverBase, Vec(math.random(-5,5), math.random(0,0), math.random(-5, 5)))
			else
				flyoverBase = Vec(math.random(-40,40), math.random(0,0), math.random(-40,40))
			end
		end
		local dir = VecNormalize(Vec(math.random(-100, 100), 0.0, math.random(-100, 100)))
		flyoverOffsetStart = VecScale(dir, 30)
		flyoverOffsetEnd = VecAdd(flyoverOffsetStart, Vec(math.random(-10, 10), math.random(-10,10), math.random(-10,10)))
		flyoverPos = 0
		flyoverLength = 8
	end

	flyoverAngle = math.random()*6.28
	flyoverAngVel = (math.random()-0.5)*0.2

	flyoverPos = 0
	flyoverFrame = 0
end


function flyover()
	if not flyoverFirst or flyoverPos == flyoverLength then
		flyoverInit(gState=="win")
	end

	flyoverPos = math.min(flyoverLength, flyoverPos + GetTimeStep())
	local alpha = 1.0
	if flyoverPos < 1.0 then alpha = flyoverPos end
	if flyoverPos > flyoverLength-1.0 then alpha = flyoverLength-flyoverPos end
	if alpha < 1 then
		UiPush()
		UiColor(0,0,0,1-alpha)
		UiRect(UiWidth(), UiHeight())
		UiPop()
	end

	local target, eye
	flyoverAngle = flyoverAngle + GetTimeStep()*flyoverAngVel
	if flyoverUsePath then
		local x = GetFloat("game.path.current."..flyoverPlayerId..".x");
		local y = GetFloat("game.path.current."..flyoverPlayerId..".y");
		local z = GetFloat("game.path.current."..flyoverPlayerId..".z");

		target = Vec(x,y,z)
		eye = VecAdd(target, Vec(math.sin(flyoverAngle)*20, 30, math.cos(flyoverAngle)*20))
		local location = FindLocation("flyover", true)
		if location ~= 0 then
			eye = GetLocationTransform(location).pos
		end
		SetFloat("game.path.pos", flyoverPos)
	else
		local t = flyoverPos / flyoverLength
		target = VecCopy(flyoverBase)
		eye = VecAdd(target, VecScale(flyoverOffsetStart, 1-t))
		eye = VecAdd(eye, VecScale(flyoverOffsetEnd, t))
		eye = VecAdd(eye, Vec(0, 30, 0))
	end
	local t
	if flyoverFrame < 2 then
		t = 1.0
	else
		t = 0.02
	end
	flyoverFrame = flyoverFrame + 1
	targetPos = VecAdd(VecScale(targetPos, 1-t), VecScale(target, t))
	eyePos = VecAdd(VecScale(eyePos, 1-t), VecScale(eye, t))
	SetCameraTransform(Transform(eyePos, QuatLookAt(eyePos, targetPos)))
end
