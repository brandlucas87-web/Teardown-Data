#version 2

#include "script/common.lua"
#include "script/toolanimation.lua"
#include "script/include/player.lua"

firstPersonTimer = 0.0
toolAnimators = {}

function server.init()
	--Register tool and enable it
	RegisterTool("camera", "loc@TOOL_CAMERA", "LEVEL/prefab/camera.xml")
	for p in Players() do
		SetToolEnabled("camera", true, p)
	end
end

function server.tick()
	for p in PlayersAdded() do
		SetToolEnabled("camera", true, p)
		SetPlayerTool("camera", p)
		SetToolAmmo("camera", 1, p)
	end

	if GetTime() < 0.5 then
		--Make sure camera is selected when entering level
		for p in Players() do
			SetPlayerTool("camera", p)
		end
	end
end

function initToolAnimator(p)
	toolAnimators[p] = ToolAnimator()
	toolAnimators[p].maxActionPoseTime = 0.3
end

function client.init()
	inShot = false
	focusTimer = 0
	focusSound = LoadLoop("camera-focus.ogg")
	errorSound = LoadSound("error.ogg")
	currentDist = 100
	targetInFocus = {}
	targets = FindBodies("target", true)
	focusDist = 0
	toolAnimators = {}
	firstPersonTimer = 0.0
	shotSound = LoadSound("camera-shot.ogg")
end

function client.runFlash(playerId)
	local position = TransformToParentPoint(GetPlayerEyeTransform(playerId), Vec(0, 0, -1))
	PointLight(position, 1, 1, 1, 30)
	PlaySound(shotSound, position)
end

function client.tick(dt)
	for p in PlayersAdded() do
		initToolAnimator(p)
	end
	for p in PlayersRemoved() do
		toolAnimators[p] = nil
	end

	firstPersonTimer = firstPersonTimer - dt -- TODO: MERGE - camera needs player data for tool anim and timers
	for p in Players() do
		if GetPlayerTool(p) == "camera" then
			tickToolAnimator(toolAnimators[p], dt, nil, p)

			if IsPlayerLocal(p) then
				SetString("game.tool.camera.ammo.display", "")
				local ct = GetPlayerCameraTransform()
				local fwd = TransformToParentVec(ct, Vec(0, 0, -1))
				local hit, dist = QueryRaycast(ct.pos, fwd, 100)
				if hit then
					currentDist = dist
				else
					currentDist = 100
				end

				if GetPlayerCanUseTool(p) then
					if InputPressed("usetool") then
						inShot = true
						focusTimer = 0
						focusDist = currentDist
						targetInFocus = {}
					end
					if inShot then
						if InputDown("usetool") then

							local thirdPerson = GetBool("options.game.thirdperson")
							if thirdPerson then
								firstPersonTimer = 5.0
							end

							if not GetBool("game.thirdperson") then
							focusTimer = focusTimer + dt
							SetCameraDof(clamp(focusTimer, 0.0, 1.0) * focusDist)
							if focusTimer < 1.0 then
								PlayLoop(focusSound)
							else
								local clearedTargets = {}
								for i=1, #targets do
									local target = targets[i]
									if targetInFocus[target] then
										clearedTargets[#clearedTargets+1] = target
									end
								end

								ServerCall("server.snapPhoto", clearedTargets, GetLocalPlayer())
								targetInFocus = {}
								inShot = false
								focusTimer = 0
							end
							end
						else
							focusTimer = 0
							inShot = false
						end
					end
				else
					inShot = false
					firstPersonTimer = 0.0
				end

				if firstPersonTimer > 0.0 then
					RequestFirstPerson(true)
				else
					firstPersonTimer = 0.0
				end
			end
		end
	end
end

function server.snapPhoto(clearedTargets, playerId)
	ClientCall(0, "client.runFlash", playerId)

	for i=1, #clearedTargets do
		SetTag(clearedTargets[i], "target", "cleared")
	end

	SetBool("level.cameraclick", true)
end


function client.draw()

	-- TODO: MERGE - draw only for local player
	if GetBool("game.thirdperson") then
		return
	end

	if GetString("level.state")=="" and GetString("game.player.tool") == "camera" and GetFloat("game.map.fade") < 0.1 and not GetBool("game.thirdperson") then
		UiPush()
			UiTranslate(100, 100)
			UiAlign("top left")
			UiImage("camera-ul.png")
		UiPop()
		UiPush()
			UiTranslate(UiWidth()-100, 100)
			UiAlign("top right")
			UiImage("camera-ur.png")
		UiPop()
		UiPush()
			UiTranslate(100, UiHeight()-100)
			UiAlign("bottom left")
			UiImage("camera-ll.png")
		UiPop()
		UiPush()
			UiTranslate(UiWidth()-100, UiHeight()-100)
			UiAlign("bottom right")
			UiImage("camera-lr.png")
		UiPop()
		UiPush()
			UiTranslate(UiCenter(), UiHeight()-65)
			UiAlign("center middle")
			UiImage("camera-lc.png")
		UiPop()
		local hasTarget = false
		local focusSize = 106 - 53 * focusTimer
		local player = GetPlayerEyeTransform().pos
		for i=1, #targets do
			local target = targets[i]
			local inFocus = false
			if HasTag(target, "target") then
				local t = GetBodyTransform(target)
				local pos = TransformToParentPoint(t, Vec(0, 0.5, 0))
				local toPos = VecSub(pos, player)
				local dist = VecLength(toPos)
				toPos = VecScale(toPos, 1.0/dist)
				local bodies = GetJointedBodies(target)
				for j=1,#bodies do
					QueryRejectBody(bodies[j])
				end
				local hit = QueryRaycast(player, toPos, dist)
				if not hit then
					local x, y, distPx = UiWorldToPixel(pos)
					if distPx > 0 and distPx < 8 then
						UiPush()
							local alpha = 1.0
							alpha = clamp((distPx - 1.0), 0.0, alpha)
							alpha = clamp((8.0 - distPx), 0.0, alpha)
							UiTranslate(x, y)
							UiAlign("center middle")
							local inside = true
							if math.abs(x-UiCenter()) > focusSize then inside = false end
							if math.abs(y-UiMiddle()) > focusSize then inside = false end
							if inShot and targetInFocus[target] == false then inside = false end
							if alpha > 0 then
								if inside then
									UiColor(0.7,1,0.7,alpha)
									UiScale(1.1)
									UiImage("camera-icon.png")
									inFocus = true

								else
									UiColor(1,1,1,alpha)
									UiScale(0.9)
									UiImage("camera-icon-false.png")
								end
							end
						UiPop()
					end
				end
			end
			if inFocus then
				hasTarget = true
				if targetInFocus[target] == nil then
					targetInFocus[target] = true
				end
			else
				if targetInFocus[target] == true then
					inShot = false
					PlaySound(errorSound)
				end
				targetInFocus[target] = false
			end
		end
		if inShot or not InputDown("usetool") then
			UiPush()
				UiTranslate(UiCenter(), UiMiddle())
				UiAlign("center middle")
				if hasTarget then
					UiColor(0.7,1,0.7)
				end
				UiScale(1-focusTimer*0.5)
				UiImage("camera-mc.png")
			UiPop()
		end
	end
end


