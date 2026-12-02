#version 2

#include "script/include/player.lua"

pOffset = GetFloatParam("offset", 0)

function server.init()
	joint = FindJoint()
	mi, ma = GetJointLimits(joint)
	trigger = FindTrigger("pusheractive", true)
	timer = pOffset
	extend = 0
	
end

function server.tick(dt)

	local anyPlayerInTrigger = false

	for i in Players() do
		if IsPointInTrigger(trigger, GetPlayerEyeTransform(i).pos) then
			anyPlayerInTrigger = true
		end
	end

	if anyPlayerInTrigger then
		if timer > 0 then
			extend = 0
			timer = timer - dt
		else
			extend = extend + dt
			if extend > 0.7 then
				timer = 5.0
			end
		end
	else
		extend = 0
	end
	if extend == 0 then
		SetJointMotorTarget(joint, ma, 3, 2000)
	else
		SetJointMotorTarget(joint, mi, 3, 2000)
	end
end


