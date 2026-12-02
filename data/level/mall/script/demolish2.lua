#version 2

#include "script/common.lua"
#include "script/include/player.lua"
#include "script/wheels.lua"

pHighlightPercentage = GetFloatParam("highlight", 0.0)
pTimeLimit = GetFloatParam("timelimit", 120)

pSound = GetStringParam("sound", "escape-boat.ogg")
pAcceleration = GetFloatParam("acceleration", 6)
pMaxSpeed = GetFloatParam("maxspeed", 22)
pFollowCam = GetIntParam("followcam", 1)
pDynamic = GetBoolParam("dynamic", false)
playersInVehicle = {}

followCameraTransform = nil
shared.rested = false

function server.init()
	for p in Players() do
		playersInVehicle[p] = false
	end

	SetBool("level.escapevehicle.disabled", true, true)
	done = false
	body = FindBody("escapevehicle")
	transform = GetBodyTransform(body)
	dir = TransformToParentVec(transform, Vec(0, 0, -1))
	speed = 0

	--The trigger indicates where to count voxels
	local trigger = FindTrigger("demolish2")
	aabbMin, aabbMax = GetTriggerBounds(trigger)

	label = FindLocation("label")

	SetFloat("level.demolish.percentage", 100)

	percentage = 100

	--Count initial static voxels in aabb
	totalVoxCount = 0
	QueryRequire("static")
	local allShapes = QueryAabbShapes(aabbMin, aabbMax)
	for i=1, #allShapes do
		totalVoxCount = totalVoxCount + GetShapeVoxelCount(allShapes[i])
	end

	warnPercent = 100
	gracePercent = 1

	fadeToBlackAlpha = 0
	fadeInAlpha = 4

	cameraPos = GetLocationTransform(FindLocation("escapecamera")).pos
	shapes = GetBodyShapes(body)
	for i=1,#shapes do
		SetShapeEmissiveScale(shapes[i], 0.0)
	end
	hasInteract = true
	
	SetTag(body, "nocull")
	SetTag(body, "interact", "loc@REST")
	shared.rested = false
	fadeDone = false
	followCameraTransform = Transform()
end

function isAllPlayersInVehicles()
	for p in Players() do
		if not playersInVehicle[p] then
			return false
		end
	end

	return true
end

function server.tick(dt)
	for p in PlayersAdded() do
		playersInVehicle[p] = false
	end

	for p in PlayersRemoved() do
		playersInVehicle[p] = nil
	end

	local state = GetString("level.state")
	local complete = GetBool("level.complete")

	if not fadeDone and shared.rested then
		-- Start fireworks when fade is done
		if fadeToBlackAlpha <= 0 then
			--SetBool("game.disableinput", false)
			fadeDone = true
			SetTag(body, "interact", "loc@ESCAPE")
			
			SetBool("level.demolish.fireworks",true, true)

			if state == "" then
				SetFloat("level.timelimit", pTimeLimit + GetFloat("level.missiontime") + GetFloat("options.game.campaign.time"))
			end
		end
		SetBool("hud.disable",true)		
		SetBool("game.disableinput", true)
		return
	end

	if state == "" then
		for j in Players() do
			if GetPlayerInteractBody(j) == body and not GetBool("level.demolish.fireworks") and not shared.rested then
				if InputPressed("interact", j) then
					shared.rested = true
					for j in Players() do
						ClientCall(j, "client.doRest")
					end
					fadeInAlpha = 4
					SetValue("fadeInAlpha",0,"linear",0.5)

					fadeToBlackAlpha = 4
					SetValue("fadeToBlackAlpha",0,"linear",4)
					RemoveTag(body, "interact")
					SetBool("level.disablequicksave", true)
					SetBool("level.escapevehicle.disabled", false, true)
				end
			elseif playersInVehicle[j] and InputPressed("interact", j) then
				playersInVehicle[j] = false
				ClientCall(j, "client.exitVehicle")
			elseif InputPressed("interact", j) and GetPlayerInteractBody(j) == body then
				if complete then
					playersInVehicle[j] = true
					ClientCall(j, "client.enterVehicle")
					if isAllPlayersInVehicles() then
						hasInteract = false
						RemoveTag(body, "interact")
						SetString("level.state", "win", true)
					end
				else
					for p in Players() do
						ClientCall(p, "client.warnNotDone")
					end
				end
			end
		end
	elseif state ~= "win" and hasInteract == true then
		hasInteract = false
		RemoveTag(body, "interact")
	end
	
	for p in Players() do
		if playersInVehicle[p] then
			DisablePlayer(p)
		end
	end

	if done then
		return
	end

	if GetString("level.state") == "" then
		if GetBool("level.demolish.fireworks") then
			PlayMusic("mall-hunted.ogg")
		else
			PlayMusic("mall-destruction-1.ogg")
		end
	end

	local currentVoxCount = 0

	--Count all static voxels in aabb
	QueryRequire("static")
	local allShapes = QueryAabbShapes(aabbMin, aabbMax)
	for i=1, #allShapes do
		currentVoxCount = currentVoxCount + GetShapeVoxelCount(allShapes[i])
	end

	local newPercentage = math.floor(currentVoxCount / totalVoxCount*1000)/10
	if percentage < 100 and not GetBool("level.demolish.fireworks") then
		if percentage < warnPercent then
			SetString("hud.notification","loc@UI_HUD_NOTE_BE_CAREFUL")
			warnPercent = percentage
		end
		if percentage < 100-gracePercent then
			SetString("hud.notification","loc@UI_HUD_NOTE_THE_FOOD")
			SetString("level.state","fail_busted", true)
		end
	end


	if newPercentage < percentage then
		percentage = newPercentage
		SetFloat("level.demolish.percentage", percentage, true)

		if percentage < 100-gracePercent then
			SetBool("level.disablequicksave", true)
		end
		if percentage <= 10 then			
			done = true
		end
	end

	if state == "win" and pDynamic then
		speed = speed + pAcceleration * dt
		if speed > pMaxSpeed then speed = pMaxSpeed end
		local vel = VecScale(dir, speed)
		SetBodyDynamic(body, true)
		SetBodyVelocity(body, vel)
    end
end

function client.init()
	inVehicle = false
	cameraPos = GetLocationTransform(FindLocation("escapecamera")).pos
	body = FindBody("escapevehicle")
	shapes = GetBodyShapes(body)
	followCam = true
	transform = GetBodyTransform(body)
	dir = TransformToParentVec(transform, Vec(0, 0, -1))
	sound = LoadSound(pSound)
	speed = 0
	hatch = FindShape("hatch")
	wheelInit(body)

	--Escape setup
	pArrowSize = 2
	local arrow = FindLocation("arrow")
	if arrow ~= 0 then
		arrowSprite = LoadSprite("gfx/arrowdown.png")
		arrowPos = GetLocationTransform(arrow).pos
		arrowPos[2] = arrowPos[2] + pArrowSize/2
	end

	--center = FindBody("center")
	label = FindLocation("label")
	fadeToBlackAlpha = 0
	fadeInAlpha = 4
	percentage = 100
end

function client.warnNotDone()
	SetString("hud.notification", "loc@UI_HUD_NOTE_YOU_NEED")
end

function client.enterVehicle()
	inVehicle = true
end

function client.exitVehicle()
	inVehicle = false
end

function client.doRest()
	fadeToBlackAlpha = 4
	SetValue("fadeToBlackAlpha",0,"linear",4)
	fadeInAlpha = 4
	SetValue("fadeInAlpha",0,"linear",0.5)
end

function client.tick(dt)
	local state = GetString("level.state")
	if not shared.rested and GetTime() > 5 then
		--Draw rested arrow
		if arrowSprite and not GetBool("game.map.enabled") then
			local c = GetCameraTransform().pos
			c[2] = arrowPos[2]
			local p = VecCopy(GetBodyTransform(body).pos)
			p[2] = p[2] + math.sin(GetTime()*5)*0.3+3.8
			local t = Transform(p, QuatLookAt(arrowPos, c))
			DrawSprite(arrowSprite, t, pArrowSize, pArrowSize, 1, 1, 1, 1, true, false)
		end
	end

	if state == "" and GetPlayerInteractBody() == body and not GetBool("level.demolish.fireworks") and not shared.rested then
		DrawBodyOutline(body, 1)
	end

	client.processDriveAway(dt)
end

function client.processDriveAway(dt)
	local state = GetString("level.state")

	--Third person win/lose camera
	if inVehicle or state == "win" or state == "fail_alarmtimer" or state == "fail_missiontimer" then
		if followCam then
			followCameraTransform = Transform(cameraPos, QuatLookAt(cameraPos, GetBodyTransform(body).pos))
			if pFollowCam == 0 then
				followCam = false
			end
		end
		if not GetBool("game.path.animating") then
			SetCameraTransform(followCameraTransform, 90)
		end
	end

	--Drive away
	if GetString("level.state") == "win" then
		if speed == 0 then
			PlaySound(sound)
		end
		speed = speed + pAcceleration * dt
		if speed > pMaxSpeed then speed = pMaxSpeed end
		local vel = VecScale(dir, speed)
		transform.pos = VecAdd(transform.pos, VecScale(vel, dt))
	end
end

function client.render()
	if GetString("level.state") == "win" then
		for i=1,#shapes do
			SetShapeEmissiveScale(shapes[i], 1.0)
		end
		--Close hatch on trucks
		if hatch ~= 0 then
			local t = GetShapeLocalTransform(hatch)
			t.rot = Quat()
			SetShapeLocalTransform(hatch, t)
		end
		
		wheelUpdate(speed)		
		SetBodyTransform(body, transform)
	end
end

function client.draw()
	percentage = GetFloat("level.demolish.percentage")

	-- Rest notification
	if not shared.rested then
		local x, y, d = UiWorldToPixel(GetBodyTransform(body).pos)
		if d > 0 then
			local restInVanAlpha = math.min(math.max(1.0-(d-10)/5, 0.0), 1.0)
			UiPush()
				UiFont("bold.ttf", 24)
				UiTranslate(x, y - 50)
				UiAlign("center middle")
				local msg = GetTranslatedStringByKey("MSG_PREPARE_CAREFULLY")
				local w, h = UiGetTextSize(msg)
				UiColorFilter(1, 1, 1, restInVanAlpha)
				UiColor(1,1,1,0.5)
				UiImageBox("ui/common/box-solid-10.png", w+20, h+10, 6, 6)
				UiColor(0, 0, 0)
				UiText(msg)
			UiPop()
		end
	end

	if GetString("level.state") ~= "" then
		return
	end

	if label ~= 0 and GetBool("level.demolish.fireworks") then
		local y = 70
		if GetBool("hud.hasnotification") then
			y = y + 50
		end
		UiTranslate(UiCenter()+10, y)
		UiFont("bold.ttf", 22)
		UiPush()
			local food_court_str = GetTranslatedStringByKey("UI_TEXT_FOOD_COURT")
			local w, _ = UiGetTextSize(food_court_str)
			UiTranslate(-107 - w, 26)
			UiTextOutline(0,0,0,1)
			UiText("loc@UI_TEXT_FOOD_COURT")
		UiPop()
		UiTranslate(-100, 10)
		progressBar(200, 20, math.max(math.min(percentage/100, 100), 0))
		UiTranslate(205, 16)
		UiText(string.format("%.1f", percentage) .. "%")
	end

	if fadeToBlackAlpha > 0 then
		UiPush()
			UiColor(0, 0, 0, fadeToBlackAlpha-fadeInAlpha)
			UiTranslate(UiCenter(), UiMiddle())
			UiAlign("center middle")
			UiRect(UiWidth(), UiHeight())
		UiPop()
	end
end
