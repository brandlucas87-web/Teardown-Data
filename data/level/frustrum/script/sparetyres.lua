#version 2

#include "script/common.lua"

function server.init()
	bodies = FindBodies()
	joints = FindJoints()
	target = FindBody("target")
	shared.done = false
end

function server.tick(dt)
	if not shared.done then
		if not IsHandleValid(target) then
			for i=1, #bodies do
				Delete(bodies[i])
			end
			for i=1, #joints do
				Delete(joints[i])
			end
			shared.done = true
		end
	end
end

function client.init()
	bodies = FindBodies()
	target = FindBody("target")
end

function client.tick(dt)
	if not shared.done then
		local dist = VecLength(VecSub(GetCameraTransform().pos, GetBodyTransform(target).pos))
		local alpha = clamp(10 - dist, 0.0, 1.0)
		if alpha > 0.0 then
			for i=1, #bodies do
				DrawBodyOutline(bodies[i], 1, 1, 1, 0.5*alpha)
			end
		end
	end
end
