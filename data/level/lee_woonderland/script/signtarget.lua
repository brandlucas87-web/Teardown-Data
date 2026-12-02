#include "script/common.lua"

#version 2

function server.init()
	signs = FindShapes("sign")
	done = false
end

function server.tick(dt)
	if not done then
		local broken = 0
		for i=1, #signs do
			local shape = signs[i]
			if IsShapeBroken(shape) or not IsHandleValid(shape) then
				broken = broken + 1
				if not GetBool("level.alarm") then
					SetBool("level.alarm", true, true)
					SetString("hud.notification", "loc@UI_HUD_NOTE_BROKEN_NEON")
				end
				local joints = GetShapeJoints(shape)
				for j=1, #joints do
					if HasTag(joints[j], "anim") then
						RemoveTag(joints[j], "anim")
					end
				end
			end
		end
	end
end

