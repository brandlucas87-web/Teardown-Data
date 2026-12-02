#version 2

#include "script/common.lua"
#include "script/include/player.lua"
#include "ui/ui_helpers.lua"

--- Global variables
pAmmo = GetIntParam("ammo",3)
pGun = GetBoolParam("gun",false)

worldMuzzlePos = nil

function server.init()
    cabmotor = FindJoint("cabmotor")
    armmotor = FindJoint("armmotor")    

	armSnd = LoadLoop("snd/turretarm.ogg")
	hutSnd = LoadLoop("snd/turrethut.ogg")
	
    armTurn = 0    
    armSpeed = 0.3

    hutTurn = 0
    hutSpeed = 0.6

	armAngleMin, armAngleMax = GetJointLimits(armmotor)
	armAngle = GetJointMovement(armmotor)
    SetJointMotorTarget(armmotor, armAngle, 1.0, 1000.0)
    SetJointMotorTarget(cabmotor, 0, 1000.0)
	
	armCurrent = GetJointMovement(armmotor)
	hutCurrent = GetJointMovement(cabmotor)

    --tank
    shared.ammo = pAmmo
	reach = 2500
	reloadTime = 0

	explosionSize = 1.5

	didImpact = false
	impactPoint = Vec(0,0,0)

	projectileTime = 0.0
	projectileTimeMax = 0.3
	projectileStartPos = Vec(0,0,0)
	projectileHitPos = Vec(0,0,0)

    direction = Vec(0,0,0)

    armBody = FindBody("arm")
    armTransform = GetBodyTransform(armBody)
	
    playerRig = FindRig("driver")

	SetTag(armBody, "interact", "loc@OPERATE")

    local muzzleLocation = FindLocation("muzzle")
    local muzzleTransform = GetLocationTransform(muzzleLocation)
    localMuzzlePos = TransformToLocalPoint(armTransform, muzzleTransform.pos)

    local directionLocation = FindLocation("direction")
    local directionTransform = GetLocationTransform(directionLocation)
    localDirectionPos = TransformToLocalPoint(armTransform, directionTransform.pos)

    cabBody = FindBody("cab")
    localExitTransform = TransformToLocalTransform(GetBodyTransform(cabBody), GetLocationTransform(FindLocation("exit")))

	if pGun then
		shootSnd = LoadSound("tools/gun0.ogg")
	else
		shootSnd = LoadSound("tools/tankgun0.ogg")
	end
	
	shared.activePlayer = -1
	
	localCameraTransform = GetLocationTransform(FindLocation("camera"))
	localCameraTransform = TransformToLocalTransform(GetBodyTransform(armBody), localCameraTransform)
	localThirdCameraTransform = GetLocationTransform(FindLocation("third_camera"))
	localThirdCameraTransform = TransformToLocalTransform(GetBodyTransform(armBody), localThirdCameraTransform)

	cameraAnim = 0
	shared.recoil = 0
end

function server.tick(dt)
	local activePlayer = shared.activePlayer
    if activePlayer > 0 then
		--DisablePlayer(activePlayer)--SetBool("game.player.disableinput", true)
		
		if InputPressed("interact", activePlayer) or InputPressed("pause", activePlayer) then
			SetTag(armBody, "interact", "loc@OPERATE")
			ClientCall(activePlayer, "client.setCameraAnim", 0.0, "cosine", 0.5)
            SetPlayerTransform(TransformToParentTransform(GetBodyTransform(cabBody), localExitTransform), activePlayer)
			shared.activePlayer = -1
		end
        armTransform = GetBodyTransform(armBody)
        worldMuzzlePos = TransformToParentPoint(armTransform,localMuzzlePos)
        local worldDirectionPos = TransformToParentPoint(armTransform,localDirectionPos)

        direction = VecSub(worldDirectionPos, worldMuzzlePos)
        direction = VecNormalize(direction)
        --if GetBool("game.thirdperson") then
        --    local _, _, _, d = GetPlayerAimInfo(worldMuzzlePos)
        --    direction = VecCopy(d)
        --end

        shoot(dt)
        if projectileTime > 0 then
            projectileTime = projectileTime - dt
            local projectTilePos = VecLerp(projectileHitPos, projectileStartPos, projectileTime/projectileTimeMax)

            local size = 1
            ParticleReset()
            ParticleType("smoke")
            ParticleDrag(0)
            ParticleGravity(-2, -4)
            ParticleColor(1, 1, 1)
            ParticleAlpha(0.5, 0.0, "linear", 0.05)
            ParticleRadius(0.5 * size, size)
            ParticleCollide(0, 1)
            SpawnParticle(projectTilePos, VecScale(VecNormalize(VecSub(projectTilePos,projectileHitPos)),2), 0.5)

            PointLight(projectTilePos, 0.5, 0.5, 0.5, math.random(1,15))
        elseif didImpact then
            didImpact = false
            Explosion(impactPoint,explosionSize)
        end

        SetPlayerRig(playerRig, activePlayer)
	else
		for p in Players() do
			if GetPlayerInteractBody(p) == armBody and InputPressed("interact", p) then
				shared.activePlayer = p
				RemoveTag(armBody, "interact")
				ClientCall(p, "client.setCameraAnim", 1.0, "cosine", 0.5)
			end
		end
    end
end

function server.update(dt)
	local activePlayer = shared.activePlayer
	if activePlayer > 0 then
    	local armTurnTarget = 0
		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			local _, downValue = UiGetInputScreenTouchAction("down")
			local _, upValue = UiGetInputScreenTouchAction("up")
			armTurnTarget = upValue - downValue
		else
			if InputDown("down", activePlayer) then
				armTurnTarget = -1.0
			elseif InputDown("up", activePlayer) then
				armTurnTarget = 1.0
			end
		end
		armTurn = armTurn + clamp(armTurnTarget-armTurn, -0.06, 0.06)

		local current = GetJointMovement(armmotor)
		armAngle = clamp(armAngle, current-5, current+5)
		armAngle = clamp(armAngle + armTurn*armSpeed*180.0/math.pi*dt, armAngleMin, armAngleMax)
		
		local hutTurnTarget = 0
		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			local _, rightValue = UiGetInputScreenTouchAction("right")
			local _, leftValue = UiGetInputScreenTouchAction("left")
			hutTurnTarget = rightValue - leftValue
		else
			if InputDown("right", activePlayer) then
				hutTurnTarget = 1.0
			elseif InputDown("left", activePlayer) then
				hutTurnTarget = -1.0
			end
		end
		hutTurn = hutTurn + clamp(hutTurnTarget-hutTurn, -0.06, 0.06)
		
		local ac = GetJointMovement(armmotor)
		local av = math.abs(armCurrent - ac)
		armCurrent = ac
		local hc = GetJointMovement(cabmotor)
		local hv = math.abs(hutCurrent - hc)
		hutCurrent = hc

		if av > 0.1 then PlayLoop(armSnd, GetPlayerPos(), av*3) end
		if hv > 0.1 then PlayLoop(hutSnd, GetPlayerPos(), hv*3) end

		SetJointMotorTarget(armmotor, armAngle, 1.0, 1000)
		SetJointMotor(cabmotor, hutTurn * hutSpeed, 1000)        
	else
		SetJointMotorTarget(armmotor, armAngle, 1.0, 1000)
		SetJointMotor(cabmotor, 0, 1000)        
	end
end

function shoot(dt)
	if pGun then
		if reloadTime > 0 then
			reloadTime = reloadTime - dt
			return
		end

		if InputDown("usetool", shared.activePlayer) then
			if shared.ammo > 0  or GetInt("level.sandbox") == 1 then
				Shoot(worldMuzzlePos, direction, "bullet")
				
				PlaySound(shootSnd, worldMuzzlePos)
				reloadTime = 0.042
				shared.ammo = shared.ammo - 1
				
				local size = 2
				ParticleReset()
				ParticleType("smoke")
				ParticleDrag(0)
				ParticleGravity(-2, -4)
				ParticleColor(1, 1, 1)
				ParticleAlpha(0.5, 0.0, "linear", 0.05)
				ParticleRadius(0.5 * size, size)
				ParticleCollide(0, 1)
				SpawnParticle(worldMuzzlePos, VecScale(direction,3), 5)
				PointLight(worldMuzzlePos,1,1,1,math.random()+3)
			end
		end
	else
		QueryRejectBody(armBody)
		local hit, dist, _, _ = QueryRaycast(worldMuzzlePos, direction, reach)
		
		local hitPoint = VecAdd(worldMuzzlePos, VecScale(direction, dist))
		projectileHitPos = VecCopy(hitPoint)

		if hit then
			DrawLine(worldMuzzlePos, hitPoint, 1, 0, 0, 0.2)
			PointLight(hitPoint,1, 0.1, 0.1, 0.2+0.1*math.random())
		else
			DrawLine(worldMuzzlePos, VecAdd(worldMuzzlePos,VecScale(direction, reach)), 1, 0, 0, 0.2)
		end

		if reloadTime > 0 then
			reloadTime = reloadTime - dt
			return
		end


		if InputPressed("usetool", shared.activePlayer) then
			if shared.ammo > 0 or GetInt("level.sandbox") == 1 then
				
				shared.recoil = 1.0
				SetValueInTable(shared, "recoil", 0, "easeout", 1.0)
				
				--animate projectile light
				projectileTime = projectileTimeMax
				projectileStartPos = VecCopy(worldMuzzlePos)

				PlaySound(shootSnd, worldMuzzlePos)
				reloadTime = 1
				shared.ammo = shared.ammo - 1
				
				local size = 2
				ParticleReset()
				ParticleType("smoke")
				ParticleDrag(0)
				ParticleGravity(-2, -4)
				ParticleColor(1, 1, 1)
				ParticleAlpha(0.5, 0.0, "linear", 0.05)
				ParticleRadius(0.5 * size, size)
				ParticleCollide(0, 1)
				SpawnParticle(worldMuzzlePos, VecScale(direction,3), 5)
				
				didImpact = hit
				
				if hit then
					hitPoint = VecAdd(worldMuzzlePos, VecScale(direction, dist))
					impactPoint = VecCopy(hitPoint)
					projectileHitPos = VecCopy(hitPoint)
				else
					projectileHitPos = VecAdd(worldMuzzlePos,VecScale(VecNormalize(direction),50))--reach/4)
				end
			end
		end
	end	
end

function client.init()
	cameraAnim = 0
	shared.recoil = 0
    armBody = FindBody("arm")
	localCameraTransform = GetLocationTransform(FindLocation("camera"))
	localCameraTransform = TransformToLocalTransform(GetBodyTransform(armBody), localCameraTransform)
	localThirdCameraTransform = GetLocationTransform(FindLocation("third_camera"))
	localThirdCameraTransform = TransformToLocalTransform(GetBodyTransform(armBody), localThirdCameraTransform)
end

function client.setCameraAnim(value, transition, time)
	SetValue("cameraAnim", value, transition, time)
end

function client.isPlayerThirdPerson(p)
	return (not IsPlayerLocal(p) or (IsPlayerLocal(p) and GetBool("game.thirdperson")))
end


function client.tick(dt)
	local activePlayer = shared.activePlayer
	if IsPlayerLocal(activePlayer) then
		SetBool("game.disablemap", true)
		SetBool("game.disablepause", true)
	end

	if cameraAnim > 0 then
		local pt = GetPlayerCameraTransform()
		local lt = nil
		if client.isPlayerThirdPerson(activePlayer) then
			lt = TransformCopy(localThirdCameraTransform)
        else
            lt = TransformCopy(localCameraTransform)
        end
		lt.pos = VecAdd(lt.pos, Vec(0, 0, -0.5*shared.recoil))
		local ct = TransformToParentTransform(GetBodyTransform(armBody), lt)
		SetCameraTransform(Transform(VecLerp(pt.pos, ct.pos, cameraAnim), QuatSlerp(pt.rot, ct.rot, cameraAnim)))
	end
end

function client.draw(dt)
	if IsPlayerLocal(shared.activePlayer) and GetString("level.state") == "" then
		drawTool()
	end
end

function drawTool()
	UiPush()
		UiTranslate(UiCenter(), UiHeight()-70)
		UiAlign("top left")
		UiPush()
			UiFont("bold.ttf", 26)
			UiAlign("center")	
			UiScale(1)
			UiTextOutline(0,0,0,1, 0.1)
			UiColor(1, 1, 1, 1.0)			
			UiText("loc@UI_TEXT_TURRET")
			UiTranslate(0, -24)
			UiScale(1.6)
			if shared.ammo < 2001 and GetInt("level.sandbox") ~= 1 then
				local a = math.floor(shared.ammo)
				UiText(a)
			end
		UiPop()
		UiTranslate(150, 0)
	UiPop()

	if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
		drawTurretTouchControl()
	end
end

function drawTurretTouchControl()
	-- TODO: Which option is better?
	local hasUpDown = false

	UiDrawJoystickTouchControl(true, not hasUpDown)

	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)

	UiPush()

		-- Bottom right icon block
		UiPush()
			UiTranslateToScreenRightEdge(0, 0)
			UiTranslateToScreenBottomEdge(0, 0)
			UiScale(scale)

			-- Shoot button
			UiPush()
				local shootSize = 271.0
				UiTranslate(-106 - shootSize, -236 - shootSize)
				UiAlign("left top")
				local shootTouchId = UiGetScreenTouchIdStartedInCircle(shootSize / 2.0)
				if shootTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(shootTouchId)
					UiSendInputScreenTouchAction("usetool", shootTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("ui/hud/touch/shoot.png", shootSize, shootSize, 0, 0)
			UiPop()
		UiPop()

		-- Center left icon block
		UiPush()
			UiTranslateToScreenLeftEdge(0, 0)
			UiTranslateToScreenTopEdge(0, 0)
			UiScale(scale)
			UiTranslate(50, 655)

			if hasUpDown then
				-- Up button
				UiPush()
					local upSize = 140.0
					UiTranslate(0, -upSize - 16)
					UiAlign("left top")
					local upTouchId = UiGetScreenTouchIdStartedInRect(upSize, upSize)
					if upTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(upTouchId)
						UiSendInputScreenTouchAction("up", upTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("ui/hud/touch/vehicle_up.png", upSize, upSize, 0, 0)
				UiPop()

				-- Down button
				UiPush()
					local downSize = 140.0
					UiTranslate(0, 16)
					UiAlign("left top")
					local downTouchId = UiGetScreenTouchIdStartedInRect(downSize, downSize)
					if downTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(downTouchId)
						UiSendInputScreenTouchAction("down", downTouchId, 1)
					end
					UiColor(1.0, 1.0, 1.0, 1.0)
					UiImageBox("ui/hud/touch/vehicle_down.png", downSize, downSize, 0, 0)
				UiPop()
			end
		UiPop()

		-- Center right icon block
		UiPush()
			UiTranslateToScreenRightEdge(0, 0)
			UiTranslateToScreenTopEdge(0, 0)
			UiScale(scale)
			UiTranslate(-50, 508)

			-- Exit Vehicle button
			UiPush()
				local exitVehicleSize = 140.0
				UiTranslate(-exitVehicleSize, 172)
				UiAlign("left top")
				local exitVehicleTouchId = UiGetScreenTouchIdStartedInCircle(exitVehicleSize / 2.0)
				if exitVehicleTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(exitVehicleTouchId)
					UiSendInputScreenTouchAction("interact", exitVehicleTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("ui/hud/touch/exit_vehicle.png", exitVehicleSize, exitVehicleSize, 0, 0)
			UiPop()
		UiPop()

	UiPop()
end

