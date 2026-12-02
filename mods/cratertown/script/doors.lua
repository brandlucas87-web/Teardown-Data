#version 2

#include "script/include/player.lua"

timer = nil

function server.init()
	motor = FindJoint("motor")
	trigger = FindTrigger("open")
	pos = GetTriggerTransform(trigger).pos
	open = false
	timer = 0
	doors = LoadSound("doors.ogg")
end


function server.update(dt)
	timer = timer + dt

	local shouldOpen = false
	for p in Players() do
		local playerPos = VecAdd(GetPlayerTransform(p).pos, Vec(0, 1, 0))
		if IsPointInTrigger(trigger, playerPos) then
			shouldOpen = true
			break
		end
	end
	
	if shouldOpen then
		if timer < 8 then
			SetJointMotor(motor, -5)
		end
		if not open then
			PlaySound(doors, pos)
			timer = 0
		end
		open = true
	else
		if timer < 8 then
			SetJointMotor(motor, 2)
		end
		if open then
			PlaySound(doors, pos)
			timer = 0
		end
		open = false
	end
end

