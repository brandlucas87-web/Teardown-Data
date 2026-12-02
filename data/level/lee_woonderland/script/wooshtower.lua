#version 2
#include "script/include/player.lua"

function server.init()
	motor = FindJoint("motor")	
	min, max = GetJointLimits(motor)
	target = 0
	speed = 0

	startbutton = FindShape("startbutton")
	dropbutton = FindShape("dropbutton")
	stopbutton = FindShape("stopbutton")
	
	SetTag(startbutton, "interact", "loc@START")
	SetTag(dropbutton, "interact", "loc@DROP")
	SetTag(stopbutton, "interact", "loc@EMERGENCY_STOP")
	
	buttonClick = LoadSound("clickup.ogg")
	motorSound = LoadLoop("vehicle/hydraulic-loop.ogg")
	oldMotorPos = GetJointMovement(motor)
	body = FindBody("body")
end


function server.tick(dt)
	local current = GetJointMovement(motor)
	for i in Players() do
		if GetPlayerInteractShape(i) == startbutton then
			if InputPressed("interact", i) then
				target = max
				speed = 1
				PlaySound(buttonClick,GetShapeWorldTransform(startbutton).pos)
			end
		end
		if GetPlayerInteractShape(i) == dropbutton then
			if InputPressed("interact", i) then
				target = min
				speed = 10
				PlaySound(buttonClick,GetShapeWorldTransform(dropbutton).pos)
			end
		end
		if GetPlayerInteractShape(i) == stopbutton then
			if InputPressed("interact", i) then
				target = current
				speed = 0
				PlaySound(buttonClick,GetShapeWorldTransform(stopbutton).pos)
			end
		end
	end

	if GetJointMovement(motor) - oldMotorPos > 0.01 then
		PlayLoop(motorSound,GetBodyTransform(body).pos)
	end

	oldMotorPos = GetJointMovement(motor)
	SetJointMotorTarget(motor, target, speed)	
end

