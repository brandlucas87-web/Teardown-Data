#version 2
-- Controls an elevator on a prismatic joint with two buttons
-- The elevator continues at given speed until reaching the joint limit or the timer runs out

#include "script/include/player.lua"

pTimer = GetFloatParam("timer", 0.5)
pSpeed = GetFloatParam("speed", 2.0)

motor = nil
limitMin = nil
limitMax = nil
down = nil
up = nil
upPos = nil
downPos = nil
clickUp = nil
clickDown = nil
motorSound = nil
downPressed = nil
downTimer = nil
upPressed = nil
upTimer = nil

function server.init()
	motor = FindJoint("motor")
	limitMin, limitMax = GetJointLimits(motor)
	down = FindShape("down")
	up = FindShape("up")
	
	upPos = GetShapeWorldTransform(up).pos
	downPos = GetShapeWorldTransform(down).pos

	clickUp = LoadSound("clickup.ogg")
	clickDown = LoadSound("clickdown.ogg")
	motorSound = LoadLoop("vehicle/hydraulic-loop.ogg")
	
	SetShapeEmissiveScale(down, 0)
	SetShapeEmissiveScale(up, 0)

	SetTag(up, "interact", "loc@RAISE_CAR")
	SetTag(down, "interact", "loc@LOWER_CAR")
	
	downPressed = false
	downTimer = 0
	upPressed = false
	upTimer = 0
end

function press(shape)
	PlaySound(clickDown,  GetShapeWorldTransform(shape).pos)
	local t = GetShapeLocalTransform(shape)
	t.pos[3] = t.pos[3] - 0.05
	SetShapeLocalTransform(shape, t)
	SetShapeEmissiveScale(shape, 1)
end


function unpress(shape)
	PlaySound(clickUp,  GetShapeWorldTransform(shape).pos)
	local t = GetShapeLocalTransform(shape)
	t.pos[3] = t.pos[3] + 0.05
	SetShapeLocalTransform(shape, t)
	SetShapeEmissiveScale(shape, 0)
end


function server.tick(dt)
	downTimer = downTimer - dt
	upTimer = upTimer - dt

	for p in Players() do
		if InputPressed("interact", p) and not downPressed and not upPressed then
			if GetPlayerInteractShape(p) == down then
				upTimer = 0
				downTimer = pTimer
				downPressed = true
				press(down)
			end
			if GetPlayerInteractShape(p) == up then
				downTimer = 0
				upTimer = pTimer
				upPressed = true
				press(up)
			end
		end
	end
	
	if downTimer <= 0 then
		downTimer = 0
		if downPressed then
			unpress(down)
		end
		downPressed = false
	end
	if upTimer <= 0 then
		upTimer = 0
		if upPressed then
			unpress(up)
		end
		upPressed = false
	end

	local eps = 0.01
	if downPressed then
		SetJointMotor(motor, pSpeed)
		PlayLoop(motorSound, downPos)
		if GetJointMovement(motor) < limitMin+eps then
			downTimer = 0.0			
		end
	elseif upPressed then
		SetJointMotor(motor, -pSpeed)
		PlayLoop(motorSound, upPos)
		if GetJointMovement(motor) > limitMax-eps then
			upTimer = 0.0			
		end
	else
		SetJointMotor(motor, 0.0)
	end
end

