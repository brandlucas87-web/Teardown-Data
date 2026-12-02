#version 2

timer = nil

#include "script/include/player.lua"

function server.init()
	motor = FindJoint("motor")
	trigger = FindTrigger("open")
	pos = GetTriggerTransform(trigger).pos
	open = false
	doors = LoadSound("doors.ogg")
	timer = 0
end

function server.update(dt)
	
	timer = timer + GetTimeStep()

	local hasPlayerInTrigger = false
	for i in Players() do
		local p = GetPlayerPos(i)
		if IsPointInTrigger(trigger, p)	then
			hasPlayerInTrigger = true
			break
		end
	end

	if hasPlayerInTrigger then
		if timer < 8 then
			SetJointMotor(motor, -3)
		end
		if not open then
			PlaySound(doors, pos)
			timer = 0
		end
		open = true
	else
		if timer < 8 then
			SetJointMotor(motor, 1)
		end
		if open then
			PlaySound(doors, pos)
			timer = 0
		end
		open = false
	end
end

