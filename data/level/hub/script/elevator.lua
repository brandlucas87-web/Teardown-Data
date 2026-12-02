#version 2

#include "script/include/player.lua"

pSpeed = GetFloatParam("speed", 2.0)
flickerSpeed = GetFloatParam("flickerSpeed", 2.0)
power = GetFloatParam("power", 5000)

function server.init()
	motor = FindJoint("motor")
	wLight = FindShape("warninglight")
	mLight = FindShape("machinelight")
	button = FindShape("button")
	body = FindBody("elevatorbody")
	bt = GetBodyTransform(body)
	limitMin, limitMax = GetJointLimits(motor)

	SetTag(button, "interact", "loc@FLIP_SWITCH")

	clickUp = LoadSound("clickup.ogg")
	clickDown = LoadSound("clickdown.ogg")
	motorSound = LoadLoop("vehicle/hydraulic-loop.ogg")
	stuckSound = LoadLoop("LEVEL/script/elevator/hydraulic-loop-stuck.ogg")
	stopSound = LoadSound("LEVEL/script/elevator/elevator_stop.ogg")
	startSound = LoadSound("LEVEL/script/elevator/elevator_start.ogg")
	sparkSound = LoadSound("LEVEL/script/elevator/spark-0.ogg")

	mLightTimer = 0.0
	mLightEmissive = 0
	timer = 0.0
	buttonUp = false
	isMoving = false
	lastMotorPos = GetJointMovement(motor)
	stuckTimer = 0
end

function machinelightflicker(delta)
	if timer - mLightTimer > 0 then
		local mLightEmissiveNew = math.random(1,10)/10.0
		if mLightEmissiveNew > mLightEmissive then
			mLightEmissive = mLightEmissiveNew
			PlaySound(sparkSound, bt.pos)
		end
		mLightTimer = timer + (math.random(1,flickerSpeed)/10);
	end

	mLightEmissive = mLightEmissive - delta * 4.0

	if mLightEmissive <= 0 then
		mLightEmissive = 0
	end

	SetShapeEmissiveScale(mLight, mLightEmissive)
end

function server.tick(dt)
	timer = timer + dt
	bt = GetBodyTransform(body)

	if isMoving and stuckTimer < 1 then
		machinelightflicker(dt)
		SetShapeEmissiveScale(wLight, 1)
	else
		SetShapeEmissiveScale(mLight, 0)
		SetShapeEmissiveScale(wLight, 0)
	end

	for i in Players() do
		if GetPlayerInteractShape(i) == button and InputPressed("interact", i) then
			local t = GetShapeLocalTransform(button)
			PlaySound(startSound, bt.pos)
			if buttonUp then
				PlaySound(clickDown, bt.pos)
				t.pos[3] = t.pos[3] + 0.1
				SetShapeLocalTransform(button, t)
				lastMotorPos = GetJointMovement(motor) + 0.1
				buttonUp = false
				stuckTimer = 0
			else
				PlaySound(clickUp,bt.pos)
				t.pos[3] = t.pos[3] - 0.1
				SetShapeLocalTransform(button, t)
				lastMotorPos = GetJointMovement(motor) - 0.1
				buttonUp = true
				stuckTimer = 0
			end
		end
	end

	local eps = 0.01
	if stuckTimer < 1 then
		if buttonUp then -- Moving on up!!
			if GetJointMovement(motor) <= lastMotorPos and isMoving then -- Are we stuck?
				PlayLoop(stuckSound, bt.pos)
				stuckTimer = stuckTimer + dt
			else
				stuckTimer = 0
				lastMotorPos = GetJointMovement(motor)
				if GetJointMovement(motor) < limitMax-eps and stuckTimer < 1 then
					SetJointMotor(motor, -pSpeed, power)
					PlayLoop(motorSound, bt.pos)
					isMoving = true
				else
					if isMoving then
						PlaySound(stopSound, bt.pos)
					end
					isMoving = false
				end
			end
		else -- Getting back down...
			if GetJointMovement(motor) >= lastMotorPos and isMoving then -- Are we stuck?
				PlayLoop(stuckSound, bt.pos)
				stuckTimer = stuckTimer + dt
			else
				stuckTimer = 0
				lastMotorPos = GetJointMovement(motor)
				if GetJointMovement(motor) > limitMin+eps and stuckTimer < 1 then
				SetJointMotor(motor, pSpeed, power)
				PlayLoop(motorSound, bt.pos)
				isMoving = true
				else
					if isMoving then
						PlaySound(stopSound, bt.pos)
					end
					isMoving = false
				end
			end
		end
	end

end
