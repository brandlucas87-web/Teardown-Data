#include "script/common.lua"
#include "game.lua"
#include "ui/ui_extensions.lua"
#include "ui/ui_helpers.lua"

gScoreShown = 0
gScoreCanvasHeight = 0
gScoreTimer = 0
gScoreBonusScale = 0
gScoreStatsScale = 0

EndScreen = {}
EndScreenButtons = {}


gEndScreenScale = 0
EndScreenButtons.totatHeight = 300
gEndScreenTime = 0
gEndScreenHintScale = 0


EndScreenButtons.height = 50
EndScreenButtons.defaultWidth = 300
EndScreenButtons.width = {}
EndScreenButtons.spacing = 28 + EndScreenButtons.height
EndScreenButtons.totatHeight = 300
EndScreenButtons.capturedFocus = false

local wasSkipPressed = false
local bigFontSize = 32

EndScreenButtons.getMaxWidth = function(self)
	local maxWidth = 0
	for k, v in pairs(self.width) do 
		if maxWidth < v then
			maxWidth = v
		end 
	end

	return maxWidth
end


EndScreenButtons.drawButton = function(key, disabled, forceFocus, r, g, b, a)
	disabled = disabled or false
	forceFocus =  forceFocus or false
	r = r or 0
	g = g or 0
	b = b or 0
	a = a or 0

	if EndScreenButtons.width[key] == nil then
		EndScreenButtons.width[key] = EndScreenButtons.defaultWidth
	end

	local useGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
	if disabled then
		UiPush()
			UiDisableInput()
			UiColorFilter(1,1,1,0.5)
			UiButtonImageBox("ui/common/box-outline-7.png", 6, 6, 1, 1, 1, 1)
			local pressed =  UiTextButton(key, EndScreenButtons:getMaxWidth(), EndScreenButtons.height)
		UiPop()
		return pressed
	else
		UiPush()
			UiEnableInput()
			local id = UiNavGroupBegin()
			UiNavGroupSize(EndScreenButtons:getMaxWidth(), EndScreenButtons.height)

			UiColor(r, g, b, a)
			UiRoundedRect(EndScreenButtons:getMaxWidth(), EndScreenButtons.height, 6)
			
			if useGamepad and UiIsComponentInFocus(id) then
				UiButtonHoverColor(1, 1, 1, 1)
				UiButtonImageBox("ui/common/box-outline-fill-6.png", 6, 6, 1, 1, 0.5, 1)
				UiColor(1, 1, 0.5)
			else
				UiButtonImageBox("ui/common/box-outline-7.png", 6, 6, 1, 1, 1, 1)
				UiColor(1,1,1)
			end

			if forceFocus and not EndScreenButtons.capturedFocus then
				UiForceFocus(id)
				EndScreenButtons.capturedFocus = true
			end

			UiBeginFrame()
			local result = UiTextButton(key, EndScreenButtons:getMaxWidth(), EndScreenButtons.height)
			EndScreenButtons.width[key] = UiEndFrame()
			UiNavGroupEnd()
		UiPop()
		return result
	end
end


EndScreen.drawEndScreenButtons = function(state, missions, missionId, callbacks)
	local useGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
	UiNavGroupBegin()
	callbacks = callbacks or {}
	callbacks.restart = callbacks.restart or Restart
	callbacks.menu = callbacks.menu or Menu
	callbacks.exit = callbacks.exit or exitMission
	callbacks.skip = callbacks.skip or skipMission
	UiPush()
		UiTranslate(UiCenter(), 20)
		UiFont("regular.ttf", 33)
		UiAlign("center middle")

		if state == "win" then
			if not IsRunningOnClient() and EndScreenButtons.drawButton("loc@UI_BUTTON_CONTINUE", false, true, 0.56, 0.87, 0.66, 0.38) then
				if missionId == "lee_flooding" then
					local id = "frustrum_chase"
					SetBool("savegame.mission."..id, true)
					StartLevel(id, missions[id].file, missions[id].layers)
				elseif missionId == "frustrum_chase" or missionId == "cullington_bomb" then
					SetValue("gEndingSequence", 1, "linear", 1.0)
				else
					callbacks.exit()
				end
			end
			UiTranslate(0, EndScreenButtons.spacing)
		end

		local canQLoad = GetBool("game.canquickload")
		if not IsRunningOnClient() and EndScreenButtons.drawButton("loc@UI_BUTTON_QUICK_LOAD", not canQLoad, canQLoad and state ~= "win") then
			Command("game.quickload")
		end

		UiPush()
			if IsPlayerHost() and GetInt("savegame.mission.lee_tower.score") == 0 and canQLoad == false and GetBool("game.quicksaveinprogress")==false and state ~= "win" and gEndScreenHintScale > 0 then
				UiTranslate(170, 0)
				UiColorFilter(1,1,1,gEndScreenHintScale)
				drawHintArrow(GetTranslatedStringByKey("USE_QUICKSAVE"))
			end
		UiPop()
		UiTranslate(0, EndScreenButtons.spacing)

		if not IsRunningOnClient() and EndScreenButtons.drawButton("loc@UI_BUTTON_RESTART_MISSION", false, not canQLoad) then
			callbacks.restart()
		end
		UiTranslate(0, EndScreenButtons.spacing)

		if state ~= "win" then
			if not IsRunningOnClient() and EndScreenButtons.drawButton("loc@UI_BUTTON_ABORT_MISSION") then
				callbacks.exit()
			end
			UiTranslate(0, EndScreenButtons.spacing)

			if wasSkipPressed or (GetInt("game.missionskipping") == 1 and GetInt("savegame.mission."..missionId..".score")==0) then
				wasSkipPressed = true
				if not IsRunningOnClient() and EndScreenButtons.drawButton("loc@UI_BUTTON_SKIP_MISSION") then
					callbacks.skip(missionId)
					if missionId == "frustrum_chase" then
						startCinematic("ending1")
					elseif missionId == "cullington_bomb" then
						startCinematic("ending2")
					else
						callbacks.exit()
					end
				end
				UiTranslate(0, EndScreenButtons.spacing)
			end
		end

		if IsRunningOnClient() then
			UiTranslate(0, -EndScreenButtons.spacing)
			UiText("loc@UI_TEXT_WAITING_FOR_HOST")
			UiTranslate(0, EndScreenButtons.spacing)
		end

		if EndScreenButtons.drawButton((IsMultiplayer() and IsPlayerHost()) and "loc@UI_BUTTON_BACK_TO_LOBBY" or "loc@UI_BUTTON_MAIN_MENU", false, false, 0.9, 0.28, 0.28, 0.38) then
			callbacks.menu()
		end
		UiTranslate(0, EndScreenButtons.spacing)

		if useGamepad then
			UiPush()
				UiTranslate(0, 6)
				UiAlign("center middle")
				UiColor(1, 1, 1, 1)
				UiDrawHintsCentered({
					{ico = "[[menu:menu_accept;iconsize=42,42]]", txt="loc@UI_BUTTON_SELECT"}
				})
			UiPop()
			UiTranslate(0, 68)
		else
			UiTranslate(0, -15)
		end

		_,EndScreenButtons.totatHeight = UiGetRelativePos()
	UiPop()
	UiNavGroupEnd()
end


EndScreen.w = 510
EndScreen.h = 1080
EndScreen.titleWidth = 300
EndScreen.contentWidth = 410


EndScreen.drawScoreGroup = function(width, group)
	if #group.items == 0 then
		return
	end

	UiFont("bold.ttf", 33)
	UiColor(group.color[1], group.color[2], group.color[3])
	UiAlign("left")
	UiText(group.title)
	if group.value ~= nil then
		UiPush()
			UiAlign("right")
			UiTranslate(width, 0)
			UiText(group.value)
		UiPop()
	end
	UiTranslate(0, 45)
	for _, it in pairs(group.items) do
		if it.count ~= nil and it.count > 0 then
			UiPush()
				UiAlign("left bottom")
				UiFont("regular.ttf", 27)
				UiColorFilter(1, 1, 1, 0.7)
				UiText(it.title)
			UiPop()
			UiPush()
				UiTranslate(width, 0)
				UiAlign("bottom")
				UiColorFilter(1, 1, 1, 1)
				UiFont("regular.ttf", 33)
				UiPush()
					local circleR = 13
					local offset = circleR * 2
					UiColor(1, 1, 1)
					for i = 1, it.taken do
						UiTranslate(-(offset + 6), 0)
						UiCircle(circleR)
					end
					for i = 1, it.count - it.taken do
						UiTranslate(-(offset + 6), 0)
						UiCircleOutline(circleR, 2)
					end
				UiPop()
			UiPop()
		else
			UiPush()
				UiAlign("left bottom")
				UiFont("regular.ttf", 27)
				UiColorFilter(1, 1, 1, 0.7)
				UiText(it.title)
			UiPop()
			if it.value ~= nil then
				UiPush()
					UiTranslate(width, 0)
					UiAlign("right bottom")
					UiColorFilter(1, 1, 1, 1)
					UiFont("regular.ttf", 33)
					UiText(it.value)
				UiPop()
			end
		end
		UiTranslate(0, 45)
	end
	UiTranslate(0, 15)
end


EndScreen.drawScore = function(id, score, timeLeft, missionTime, width, missions)
	UiPush()
		UiAlign("left")
		UiTextAlignment("left")

		if gScoreStatsScale == 0 then
			SetValue("gScoreStatsScale", 1, "linear", 0.7)
			UiSound("common/score-stats-500.ogg")
		end

		local details = nil

		if gScoreStatsScale == 1 then
			local eval = false
			if gScoreShown < score + 1 then
				gScoreTimer = gScoreTimer - GetTimeStep()
				if gScoreTimer < 0.0 then
					gScoreShown = gScoreShown + 1
					gScoreTimer = 0.15
					if gScoreShown ~= score+1 then
						eval = true
					end
				end
			end

			if gScoreShown < score then
				score = gScoreShown
			end

			details = getScoreDetails(id, score, missions)
			if eval then
				if score <= details.required + details.optional then
					UiSound("score.ogg")
				else
					UiSound("common/score-bonus.ogg")
				end

				if score == details.required then
					gScoreTimer = gScoreTimer + 0.2
				end
				if score == details.required + details.optional then
					gScoreTimer = gScoreTimer + 0.4
					if gScoreBonusScale == 0.0 and details.bonuses > 0 then
						SetValue("gScoreBonusScale", 1, "linear", 0.3)
						UiSound("common/score-bonus-shown.ogg")
					end
				end
				if score > details.required + details.optional then
					gScoreTimer = gScoreTimer + 0.2
				end
			end
		else
			details = getScoreDetails(id, 0, missions)
		end

		UiFont("bold.ttf", bigFontSize)
		UiColor(.5, .5, .5)
		UiTranslate(0, 46)

		-- draw stats
		local statsItems = {}
		if timeLeft > 0 then
			table.insert(statsItems, { title = "loc@UI_TEXT_TIME_LEFT", value = math.floor(timeLeft*gScoreStatsScale*10+0.5)/10 .." "..GetTranslatedStringByKey("TIME_SECONDS_SHORT")})
		end
		if missionTime > 0 then
			local function timeValue()
				local m = math.floor(gScoreStatsScale * missionTime / 60)
				local s = math.floor(gScoreStatsScale * missionTime - m * 60)
				if m > 0 then
					return m.." "..GetTranslatedStringByKey("TIME_MINUTES_SHORT").." "..s.." "..GetTranslatedStringByKey("TIME_SECONDS_SHORT")
				else
					return s.." "..GetTranslatedStringByKey("TIME_SECONDS_SHORT")
				end
			end

			table.insert(statsItems, { title = "loc@UI_TEXT_MISSION_TIME", value = timeValue() })
		end
		if timeLeft == 0 and missionTime == 0 then
			table.insert(statsItems, { title = "loc@UI_TEXT_MISSION_SKIPPED"})
		end

		EndScreen.drawScoreGroup(width, { title = "loc@UI_TEXT_STATS", color = {1, 1, 0.5}, items = statsItems})

		local targetItems = {}
		table.insert(targetItems, {count = details.required, taken = details.requiredTaken, title = "loc@UI_TEXT_REQUIRED", items = targetItems})
		if details.optional > 0 then
			table.insert(targetItems, {count = details.optional, taken = details.optionalTaken, title = "loc@UI_TEXT_OPTIONAL", blink = true, items = targetItems })
		end

		EndScreen.drawScoreGroup(width, { title = "loc@UI_TEXT_TARGETS", color = { 1, 1, 1}, items = targetItems })

		_,gScoreCanvasHeight = UiGetRelativePos()
	UiPop()

	return gScoreCanvasHeight
end


EndScreen.draw = function(f, state, missionList, currentMissionId, callbacks)
	if f <= 0 then 
		return
	end

	local missions = missionList or gMissions
	local missionId = currentMissionId or GetString("game.levelid")

	SetBool("game.disablepause", true)
	gEndScreenTime = gEndScreenTime + GetTimeStep()
	if gEndScreenHintScale == 0.0 and gEndScreenTime > 2.0 then
		SetValue("gEndScreenHintScale", 1, "linear", 0.5)
	end
	if gEndScreenHintScale == 1.0 and gEndScreenTime > 10.0 then
		SetValue("gEndScreenHintScale", 0.0001, "linear", 0.5)
	end

	UiPush()
		UiTranslate(-EndScreen.w + EndScreen.w * f, 0)

		--Dialog
		UiAlign("top left")
		UiColor(0, 0, 0, 0.7 * f)
		UiRect(EndScreen.w, UiHeight())
		UiWindow(EndScreen.w, UiHeight())
		UiColor(1, 1, 1)
		UiPush()
			if state == "win" then
				UiPush()
					UiTranslate(UiCenter(), 53)
					UiAlign("top center")
					local th = fixedWidthText(GetTranslatedStringByKey("UI_TEXT_MISSION"), EndScreen.titleWidth, "bold.ttf", 86)
					UiTranslate(0, th + 15)
					fixedWidthText(GetTranslatedStringByKey("UI_TEXT_COMPLETED"), EndScreen.titleWidth, "bold.ttf", 60)
				UiPop()

				UiPush()
					UiTranslate(UiCenter(), 238)
					UiAlign("middle center")
					UiTextAlignment("center")
					UiWordWrap(EndScreen.contentWidth)
					UiFont("bold.ttf", 37)
					Ui.Color(0xBBBBBB)
					local missionTitle = GetTranslatedStringByKey(missions[missionId].title)
					UiText(missionTitle)
				UiPop()

				UiPush()
					local primary = GetInt("level.clearedprimary")
					local secondary = GetInt("level.clearedsecondary")
					local timeLeft = GetFloat("level.timeleft")
					local missionTime = GetFloat("level.missiontime")
					local score = primary + secondary

					UiTranslate(UiCenter(), 305)
					UiAlign("top center")
					UiFont("bold.ttf", 37)
					Ui.Color(0xBBBBBB)
					if GetBool("level.highscore") then
						UiText(GetTranslatedStringByKey("UI_TEXT_NEW_HIGHSCORE") .. " " ..score, true)
					else
						UiText(GetTranslatedStringByKey("UI_TEXT_SCORE") .. " " ..score, true)
					end

					UiTranslate(-UiCenter() + 50, 19)
					local h = EndScreen.drawScore(missionId, score, timeLeft, missionTime, EndScreen.contentWidth, missions)
				UiPop()
				UiTranslate(0, h)
			else
				UiPush()
					UiTranslate(UiCenter(), 60)
					UiAlign("top center")
					UiColor(1,0,0)
					local th = fixedWidthText(GetTranslatedStringByKey("UI_TEXT_MISSION"), EndScreen.titleWidth, "bold.ttf", 86)
					UiTranslate(0, th + 15)
					fixedWidthText(GetTranslatedStringByKey("UI_TEXT_FAILED"), EndScreen.titleWidth, "bold.ttf", 105)
				UiPop()

				UiPush()
					UiFont("regular.ttf", 27)
					UiAlign("top center")
					UiTextAlignment("center")
					UiTranslate(UiCenter(), 260)
					UiColor(.8, .8, .8)
					UiWordWrap(EndScreen.contentWidth)
					local reason = ""
					if state == "fail_dead" then
						reason = GetTranslatedStringByKey("REASON_YOU_DIED")
					elseif state == "fail_alarmtimer" then
						reason = GetTranslatedStringByKey("REASON_YOU_FAILED")
					elseif state == "fail_missiontimer" then
						reason = GetTranslatedStringByKey("REASON_YOU_RAN")
					elseif state == "fail_busted" then
						reason = GetTranslatedStringByKey("REASON_YOUR_ACTIONS")
					end
					local _, h = UiText(reason)
				UiPop()
				UiTranslate(0, 40 + h)
			end
		UiPop()
		UiTranslate(0, UiHeight() - EndScreenButtons.totatHeight)

		--Buttons at bottom
		EndScreen.drawEndScreenButtons(state, missions, missionId, callbacks)
	UiPop()
end

function resetEndScreenTime()
	gEndScreenTime = 0
end
