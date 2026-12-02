#include "challenges.lua"
#include "activities.lua"
#include "script/common.lua"
#include "ui/ui_helpers.lua"
#include "ui/ui_extensions.lua"
#include "ui/components/end_screen.lua"

pMusic = GetStringParam("music", "lee-noheist.ogg")
pFlyOver = GetBoolParam("flyover", true)

flyoverFirst = nil
targetPos = nil
eyePos = nil
flyoverAngle = nil

-- challenge.state				String for current state: "", "done" or "fail"
-- challenge.score				Floating point score for highscore comparison (higher is better)
-- challenge.stars				Integer with number of stars, always between 0 and 5
-- challenge.type				String for usage in the description
-- challenge.fetch.timeleft		Time left for Fetch challenge
-- challenge.music				Plays this music if set, otherwise default

function init()
	gChallengeId = GetString("game.levelid")
	if gChallenges[gChallengeId] then
		gChallengeTitle = gChallenges[gChallengeId].title
		gTitleFade = 1
		gTitleTimer = 3
	else
		gChallengeTitle = ""
		gTitleFade = 0
		gTitleTimer = 0
	end
	gSpawnPos = GetPlayerTransform().pos

	SetString("challenge.state", "")
	EndScreen.scale = 0
	targetPos = Vec(0, 0, 0)
	eyePos = Vec(0, 0, 0)
end


function tick(dt)
	if GetString("challenge.state") ~= "" and EndScreen.scale == 0 then
		SetValueInTable(EndScreen, "scale", 1, "linear", 0.25)
	end
	
	if GetString("challenge.state") == "done" then
		SetPlayerHidden()
		PlayMusic("win.ogg")
	elseif GetString("challenge.state") == "fail" then
		PlayMusic("fail.ogg")
	else
		if GetString("challenge.music") ~= "" then
			PlayMusic(GetString("challenge.music"))
		else
			PlayMusic(pMusic)
		end
	end
end


function draw()
	--Title
	if gTitleFade > 0 then
		if gTitleTimer > 0 then
			if VecLength(VecSub(GetPlayerTransform().pos, gSpawnPos)) > 0.5 then
				gTitleTimer = 0
			end
			gTitleTimer = gTitleTimer - GetTimeStep()
			if gTitleTimer <= 0 then
				SetValue("gTitleFade", 0, "easein", 0.3)
			end
		end
		UiPush()
			UiTranslate(0, -(1-gTitleFade)*140)
			UiColor(0,0,0,0.7*gTitleFade)
			UiRect(UiWidth(), 140)
			UiFont("bold.ttf", 64)
			UiTranslate(UiCenter(), 70)
			UiAlign("center middle")
			UiScale(1.5)
			UiColor(1,1,1, gTitleFade)
			local title = ""
			if string.match(gChallengeId, "fetch") then
				title = "loc@UI_TITLE_CHALLENGE_FETCH"
			elseif string.match(gChallengeId, "hunted") then
				title = "loc@UI_TITLE_CHALLENGE_HUNTED"
			else
				title = "loc@UI_TITLE_CHALLENGE_MAYHEM"
			end
			UiText(title)
		UiPop()
	end

	--End screen
	if EndScreen.scale == 1 then
		if pFlyOver then
			flyover()
		end
		UiMakeInteractive()
	end

	if EndScreen.scale > 0 then
		drawEndScreen(EndScreen.scale, GetString("challenge.state"))
	end
end


function drawChallengeEndScreenButtons()
	local useGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
	UiNavGroupBegin()
	UiPush()
		UiTranslate(UiCenter(), 20)
		UiFont("regular.ttf", 33)
		UiAlign("center middle")
		UiButtonHoverColor(1, 1, 0.5, 1)

		if EndScreenButtons.drawButton("loc@UI_BUTTON_QUICK_LOAD", not GetBool("game.canquickload")) then
			Command("game.quickload")
		end
		UiTranslate(0, EndScreenButtons.spacing)

		if EndScreenButtons.drawButton("loc@UI_BUTTON_RESTART") then
			Restart()
		end
		UiTranslate(0, EndScreenButtons.spacing)


		if EndScreenButtons.drawButton("loc@UI_BUTTON_MAIN_MENU") then
			Menu()
		end
		UiTranslate(0, EndScreenButtons.spacing)


		if useGamepad then
			UiPush()
				UiAlign("center middle")
				UiColor(1, 1, 1, 1)
				UiDrawHintsCentered({
					{ico = "[[menu:menu_accept;iconsize=42,42]]", txt="loc@UI_BUTTON_SELECT"}
				})
			UiPop()
			UiTranslate(0, EndScreenButtons.spacing)
		end

		_, EndScreenButtons.totatHeight = UiGetRelativePos()
	UiPop()
	UiNavGroupEnd()
end


function drawEndScreen(f, state)
	UiPush()
		-- for challenges end screen we do now want to draw a cursor
		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)	
		end
		UiTranslate(-EndScreen.w + EndScreen.w * f, 0)

		--Dialog
		UiAlign("top left")
		UiColor(0, 0, 0, 0.7 * f)
		UiRect(EndScreen.w, UiHeight())
		UiWindow(EndScreen.w, UiHeight())
		UiColor(1,1,1)
		UiPush()
			if state == "done" then
				UiColor(1, 1, 1, 1)
				UiTranslate(UiCenter(), 60)
				UiAlign("top center")
				local th = fixedWidthText(GetTranslatedStringByKey(gChallengeTitle.."_UPPERCASE"), EndScreen.titleWidth, "bold.ttf", 117)
				UiTranslate(0, th + 15)
				th = fixedWidthText(GetTranslatedStringByKey("H_CHALLENGE"), EndScreen.titleWidth, "bold.ttf", 61)
				UiTranslate(0, th + 15)
				th = fixedWidthText(GetTranslatedStringByKey("H_RESULTS"), EndScreen.titleWidth, "bold.ttf", 86)

				local score = GetFloat("challenge.score")
				local stars = GetInt("challenge.stars")
				local challengeType = GetString("challenge.type")
				local timeleft = GetFloat("challenge.timeleft")
				if timeleft < 0 then
					timeleft = GetFloat("challenge.fetch.timeleft")
				end

				if stars < 0 then stars = 0 end
				if stars > 5 then stars = 5 end

				if gChallengeId ~= "" then
					local bestScore = GetFloat("savegame.challenge."..gChallengeId..".score")
					local bestStars = GetInt("savegame.challenge."..gChallengeId..".stars")
					if score > bestScore then
						SetFloat("savegame.challenge."..gChallengeId..".score", score)
						SetInt("savegame.challenge."..gChallengeId..".stars", stars)
						SetString("savegame.challenge."..gChallengeId..".type", challengeType)

						if timeleft ~= 0 then
							SetFloat("savegame.challenge."..gChallengeId..".timeleft", timeleft)
						end
					end
					syncChallengeActivities(gChallengeId, stars, bestStars)
				end

				UiTranslate(0, 55 + th)

				UiBeginFrame()
				UiPush()
					local starSize = 50
					UiTranslate(-125 + starSize / 2, 0)
					UiAlign("center middle")
					UiColor(1, 1, 1)
					for i=1,stars do
						UiImageBox("data/ui/common/new_star.png", starSize, starSize, 0, 0)
						UiTranslate(starSize, 0)
					end
					for i=stars+1, 5 do
						UiImageBox("data/ui/common/new_star-outline.png", starSize, starSize, 0, 0)
						UiTranslate(starSize, 0)
					end
				UiPop()
				local _, sh = UiEndFrame()

				UiTranslate(0, 20 + sh)			

				UiAlign("center")
				UiTextAlignment("center")
				UiWordWrap(EndScreen.contentWidth)
				UiTextLineSpacing(10)
				UiFont("bold.ttf", 37)
				UiText(getScoreDescription(score, challengeType, GetFloat("challenge.fetch.timeleft")))
			else
				UiColor(1, 1, 1, 1)
				UiTranslate(UiCenter(), 60)
				UiAlign("top center")
				local th = fixedWidthText(GetTranslatedStringByKey(gChallengeTitle.."_UPPERCASE"), EndScreen.titleWidth, "bold.ttf", 117)
				UiTranslate(0, th + 15)
				th = fixedWidthText(GetTranslatedStringByKey("H_CHALLENGE"), EndScreen.titleWidth, "bold.ttf", 61)
				UiTranslate(0, th + 15)
				UiColor(1, 0, 0, 1)
				fixedWidthText(GetTranslatedStringByKey("H_FAILED"), EndScreen.titleWidth, "bold.ttf", 106)
			end
		UiPop()
		
		UiTranslate(0, UiHeight() - EndScreenButtons.totatHeight)
		drawChallengeEndScreenButtons()
	UiPop()
end


function flyoverInit()
	if not flyoverFirst then
		flyoverFirst = true
	end

	local attemptsLeft = 10
	repeat 
		flyoverBase = Vec(math.random(-40,40), math.random(0,0), math.random(-40,40))
		attemptsLeft = attemptsLeft - 1
	until IsPointInBoundaries(flyoverBase) or attemptsLeft == 0

	local dir = VecNormalize(Vec(math.random(-100, 100), 0.0, math.random(-100, 100)))
	flyoverOffsetStart = VecScale(dir, 30)
	flyoverOffsetEnd = VecAdd(flyoverOffsetStart, Vec(math.random(-10, 10), math.random(-10,10), math.random(-10,10)))
	flyoverPos = 0
	flyoverLength = 8

	flyoverAngle = math.random()*6.28
	flyoverAngVel = (math.random()-0.5)*0.2

	flyoverPos = 0
	flyoverFrame = 0
end


function flyover()
	if not flyoverFirst or flyoverPos == flyoverLength then
		flyoverInit()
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

	local target, eye, t
	flyoverAngle = flyoverAngle + GetTimeStep()*flyoverAngVel

	t = flyoverPos / flyoverLength
	target = VecCopy(flyoverBase)
	eye = VecAdd(target, VecScale(flyoverOffsetStart, 1-t))
	eye = VecAdd(eye, VecScale(flyoverOffsetEnd, t))
	eye = VecAdd(eye, Vec(math.sin(flyoverAngle)*0, 30, math.cos(flyoverAngle)*0))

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
