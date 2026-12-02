#version 2

#include "script/common.lua"
#include "script/include/player.lua"

function server.init()
	bodies = FindBodies()
	target = FindBody("target")
	hinges = FindJoints("wall_joint")

	for b=1, #bodies do
		SetBodyActive(bodies[b], true)
	end
	shared.done = false
end

function server.tick(dt)
	if not shared.done then
		if not IsHandleValid(target) then
			for i=1, #bodies do
				Delete(bodies[i])
			end
			shared.done = true
		else
			if #hinges > 0 then
				for b=1, #bodies do
					local interacted = false
					for p in Players() do						
						if GetPlayerGrabBody(p) == bodies[b] then
							interacted = true
							break
						end
					end

					if interacted then					
						for h=1, #hinges do
							Delete(hinges[h])
						end
						hinges = {}
						break
					end
				end
			end
		end
	end
end

function client.init()
	bodies = FindBodies()
	target = FindBody("target")
	lights = FindLights()
	offsets = {}
	for i=1, #lights do
		offsets[i] = math.random()
	end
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

function client.render()
	if not shared.done then
		for i=1, #lights do
			local _,f = math.modf(GetTime()+offsets[i])
			SetLightEnabled(lights[i], f < 0.5)
		end
	end
end
