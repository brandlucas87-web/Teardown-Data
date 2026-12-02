#version 2
#include "script/include/player.lua"

function server.init()
	motors = FindJoints("motor")
	
	dir = 0
	speed = 0.95
	accelerationTime = 1

	startbutton = FindShape("startbutton")
	reversebutton = FindShape("reversebutton")
	stopbutton = FindShape("stopbutton")
	
	SetTag(startbutton, "interact", "loc@START")
	SetTag(reversebutton, "interact", "loc@REVERSE")
	SetTag(stopbutton, "interact", "loc@EMERGENCY_STOP")
	
	buttonClick = LoadSound("clickup.ogg")
	motorSound = LoadLoop("vehicle/hydraulic-loop.ogg")
	body = FindBody("body")
end


function server.tick(dt)
	for i in Players() do
		if GetPlayerInteractShape(i) == startbutton then
			if InputPressed("interact", i) then
				SetValue("dir", 1, "linear", accelerationTime)
				PlaySound(buttonClick,GetShapeWorldTransform(startbutton).pos)
			end
		end
		if GetPlayerInteractShape(i) == reversebutton then
			if InputPressed("interact", i) then
				SetValue("dir", -1, "linear", accelerationTime)
				PlaySound(buttonClick,GetShapeWorldTransform(reversebutton).pos)
			end
		end
		if GetPlayerInteractShape(i) == stopbutton then
			if InputPressed("interact", i) then
				dir = 0
				PlaySound(buttonClick,GetShapeWorldTransform(stopbutton).pos)
			end
		end
	end

	if dir ~= 0 then
		PlayLoop(motorSound,GetBodyTransform(body).pos)
	end

	for i=1,#motors do
		local tagValue = 1
		if GetTagValue(motors[i], "motor") ~= "" then
			tagValue = GetTagValue(motors[i],"motor")
		end
		
		SetJointMotor(motors[i], dir*speed*tagValue)
	end
end

