#version 2
-- Animated escape vehicle forward when global state is win
#include "common.lua"
#include "wheels.lua"
#include "script/include/player.lua"
#include "script/mp/lib/spectate.lua"
#include "script/mp/lib/inputactions.lua"

pSound = GetStringParam("sound", "escape-boat.ogg")
pAcceleration = GetFloatParam("acceleration", 6)
pMaxSpeed = GetFloatParam("maxspeed", 20)
pFollowCam = GetIntParam("followcam", 1)
pDynamic = GetBoolParam("dynamic", false)
pMap = GetStringParam("map", "")
pArrowSize = 2

followCameraTransform = nil
speed = 0

mapCameraTransform = Transform()
mapCameraTransition = 0.0

vehicleCameraTransition = 1.0
vehicleCameraTransform = Transform()

local function getEscapeInputActionsHeistOffset()
	if not GetBool("game.hud.heistStatsVisible") then
		return 0
	end

	local primary = GetInt("level.primary")
	local secondary = GetInt("level.secondary")
	local required = GetInt("level.required")
	local requiredSecondary = math.max(required - primary, 0)
	local optional = math.max(secondary - requiredSecondary, 0)

	local safeOffset = 56
	if optional > 0 then
		safeOffset = safeOffset + 48
	end

	return safeOffset
end

local function getEscapeInputActionsOptions()
	return {
		x = UiWidth() - 20,
		y = UiHeight() - 20 - GetInt("game.hud.hintH") - getEscapeInputActionsHeistOffset(),
		anchor = "bottom right",
	}
end



server.transformBeforeEnteringEscapeVehicle = {}
client.predictedPosition = Vec()

function initVehicle()
	body = FindBody("escapevehicle")
	shapes = GetBodyShapes(body)
	transform = GetBodyTransform(body)
	dir = TransformToParentVec(transform, Vec(0, 0, -1))
	hatch = FindShape("hatch")
	wheelInit(body)
end

function server.init()
	shared.playersInVehicle = {}

	initVehicle()
	for i=1,#shapes do
		SetShapeEmissiveScale(shapes[i], 0.0)
	end
	setInteractTag()

	if pMap ~= "" then
		SetTag(body, "escapevehicle", pMap)
	end
	SetTag(body, "nocull")
	followCameraTransform = Transform()
end

function isAllPlayersInVehicles()
	for i in Players() do
		if not shared.playersInVehicle[i] then
			return false
		end
	end

	return true
end

function setInteractTag()
	if isAllPlayersInVehicles() then
		hasInteract = false
		RemoveTag(body, "interact")
	else
		hasInteract = true

		local seats = GetPlayerCount()
		local info = GetTranslatedStringByKey("PMESSAGE_ESCAPE")
		if seats > 1 then
			local num = 0
			for p in Players() do
				if shared.playersInVehicle[p] then
					num = num + 1
				end
			end
			SetTag(body, "interact", "loc@PMESSAGE_ESCAPE_NUMBERED,"..num..","..seats)
		else
			SetTag(body, "interact", "loc@PMESSAGE_ESCAPE")
		end
	end
end

function server.tick(dt)

	for p in PlayersAdded() do
		shared.playersInVehicle[p] = false
		setInteractTag()
	end

	for p in PlayersRemoved() do
		table.remove(shared.playersInVehicle, p)
	end

	if GetBool("level.escapevehicle.disabled") then
		return
	end

	local state = GetString("level.state")
	local complete = GetBool("level.complete") 

	if state == "" then
		for i in Players() do
			if shared.playersInVehicle[i] and InputPressed("interact", i) then
				shared.playersInVehicle[i] = false
				SetPlayerTransform(server.transformBeforeEnteringEscapeVehicle[i], i)
				setInteractTag()
				
			elseif InputPressed("interact", i) and GetPlayerInteractBody(i) == body then
				if complete then
					shared.playersInVehicle[i] = true

					server.transformBeforeEnteringEscapeVehicle[i] = GetPlayerTransform(i)

					local min, max = GetBodyBounds(body)
					local t = GetPlayerTransform(i)
					local extents = {0.0,0.0,0.0}
					for j = 1, 3 do
						extents[j] = max[j] - min[j]
					end
					local p = VecAdd(min, VecScale(extents, 0.5))
					p[2] = max[2] - 1.0

					t.pos = p
					SetPlayerTransform(t, i)
					
					setInteractTag()

					if isAllPlayersInVehicles() then
						SetString("level.state", "win", true)
					end
				else
					for j in Players() do
						ClientCall(j, "client.warnNotDone")
					end
				end
			end
		end
	elseif state ~= "win" and hasInteract == true then
		hasInteract = false
		RemoveTag(body, "interact")
	end

	for i in Players() do
		if shared.playersInVehicle[i] or state == "win" then
			DisablePlayer(i)
		end
	end
end

function server.update(dt)
	if pDynamic then
		updateVehicle(dt)
	end
end

function client.warnNotDone()
	SetString("hud.notification", "loc@UI_HUD_NOTE_YOU_NEED")
end

function lightsOn()
	for i=1,#shapes do
		SetShapeEmissiveScale(shapes[i], 1.0)
	end
end

function closeHatch()
	--Close hatch on trucks
	if hatch ~= 0 then
		local t = GetShapeLocalTransform(hatch)
		t.rot = Quat()
		SetShapeLocalTransform(hatch, t)
	end
end

function updateVehicle(dt)
	--Drive away
	if GetString("level.state") == "win" then
		if speed == 0 then
			PlaySound(sound)
			if pDynamic then
				lightsOn()
				closeHatch()
			end
		end

		speed = speed + pAcceleration * dt
		if speed > pMaxSpeed then speed = pMaxSpeed end
		local vel = VecScale(dir, speed)
		transform.pos = VecAdd(transform.pos, VecScale(vel, dt))
		if pDynamic then
			SetBodyDynamic(body, true)
			SetBodyVelocity(body, vel)
		else
			lightsOn()
			closeHatch()
		end
	
		SetBodyTransform(body, transform)
	end
end

function interpolateTransform(t1, t2, alpha)
	local t = Transform()
	t.pos = VecLerp(t1.pos, t2.pos, alpha)
	t.rot = QuatSlerp(t1.rot, t2.rot, alpha)
	return t
end

function updateCamera(dt)

	if GetBool("game.paused") then
		return
	end

	local map = GetBool("game.map.enabled")

	if map then
		mapCameraTransition = 0.0
		mapCameraTransform = GetCameraTransform()
	end

	if isMissionOver() then
		SetBool("game.disablemap", true)
	end

	if isMissionOver() or client.isInVehicle() then
		if followCam then
			followCameraTransform  = Transform(cameraPos, QuatLookAt(cameraPos, transform.pos))
			if pFollowCam == 0 then
				followCam = false
			end
		end

		if not map then

			if not _spectateState.enabled then
				local ct = interpolateTransform(mapCameraTransform, followCameraTransform, mapCameraTransition)
				SetCameraTransform(ct, 90)
			end

			local overrideMapFadeValue = mapCameraTransition > 0.0 and mapCameraTransition < 1.0
			if overrideMapFadeValue then
				SetFloat("game.map.fade", 1.0 - (mapCameraTransition^0.5))
			end
		end
	else
		if vehicleCameraTransition < 1.0 then
			local ct = interpolateTransform(vehicleCameraTransform, GetPlayerCameraTransform(), vehicleCameraTransition)
			SetCameraTransform(ct)
		end
	end

	mapCameraTransition = clamp(mapCameraTransition + GetTimeStep() * 1.5, 0.0, 1.0)
end

function isMissionOver()
	local state = GetString("level.state")
	return state == "win" or state == "fail_alarmtimer" or state == "fail_missiontimer"
end

function tickPredWithSmoothing(dt)
	local t = GetBodyTransform(body)
	local v = GetBodyVelocity(body)
	client.predictedPosition = VecAdd(client.predictedPosition, VecScale(v, dt))
	client.predictedPosition = VecLerp(client.predictedPosition, t.pos, 0.1)
	transform.pos = VecCopy(client.predictedPosition)
end

function client.init()
	cameraPos = GetLocationTransform(FindLocation("escapecamera")).pos

	initVehicle();
	client.predictedPosition = transform.pos

	followCam = true
	sound = LoadSound(pSound)

	local arrow = FindLocation("arrow")
	if arrow ~= 0 then
		arrowSprite = LoadSprite("gfx/arrowdown.png")
		arrowPos = GetLocationTransform(arrow).pos
		arrowPos[2] = arrowPos[2] + pArrowSize/2
	end
end

function client.isInVehicle()
	return shared.playersInVehicle[GetLocalPlayer()]
end


function client.tick(dt)

	local state = GetString("level.state")
	local complete = GetBool("level.complete")

	_spectateState.playerList = {}
	for p in Players() do
		if not shared.playersInVehicle[p] or IsPlayerLocal(p) then
			table.insert(_spectateState.playerList, p)
		end
	end

	if state ~= "" then
		_disableSpectate()
	else

		if client.isInVehicle() then
			if not _spectateState.enabled then
				_enableSpectate()
				_setCurrentPlayer(GetLocalPlayer())
				_spectateState.delay = 0.0
				_spectateState.initialCameraTransform = GetCameraTransform()
				_spectateState.mapAllowed = true
			end

		else
			if _spectateState.enabled then
				if _spectateState.currPlayer ~= GetLocalPlayer() then
					_setCurrentPlayer(GetLocalPlayer())
					_calculateCameraTransform(GetLocalPlayer(), dt)
				end
				
				_disableSpectate()
				vehicleCameraTransform = _spectateState.transform
				vehicleCameraTransition = 0.0
				SetValue("vehicleCameraTransition", 1, "cosine", 0.5)
			end
		end
	end

	if state == "" then
		SetBool("level.inescapevehicle", client.isInVehicle())
		if complete then
			if GetPlayerInteractBody() == body and not inVehicle then
				--Outline escape vehicle when mission is complete
				DrawBodyOutline(body, 1)
			end
			--Draw escape vehicle arrow
			if arrowSprite and not client.isInVehicle() and not GetBool("game.map.enabled") then
				local c = GetCameraTransform().pos
				c[2] = arrowPos[2]
				local p = VecCopy(arrowPos)
				p[2] = p[2] + math.sin(GetTime()*5)*0.3+0.3
				local t = Transform(p, QuatLookAt(arrowPos, c))
				DrawSprite(arrowSprite, t, pArrowSize, pArrowSize, 1, 1, 1, 1, true, false)
			end
		end
	end
	--Third person win/lose camera
	if pDynamic then
		tickPredWithSmoothing(dt)
	end
	updateCamera(dt)
end

function client.draw(dt)
	_spectateState.hideLabel = false
	if _spectateState.enabled and _spectateState.currPlayer == GetLocalPlayer() then
		_spectateState.hideLabel = true
	end
	
	spectateDraw()

	local actions = inputActionsCreate()
	spectateAppendInputActions(actions)
	inputActionsDraw(actions, getEscapeInputActionsOptions())
end

function client.render(dt)
	if pDynamic then
		speed = VecLength(GetBodyVelocity(body))
		SetBodyTransform(body, transform)
	else
		updateVehicle(dt)
	end
	wheelUpdate(speed)
	spectateRender(dt)
end
