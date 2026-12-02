#version 2

#include "script/include/player.lua"

function server.init()
	target = FindBody("target")
	pos = GetBodyTransform(target).pos
	done = false
end

function server.tick(dt)
	if not done then
		for p in Players() do
			local dist = VecLength(VecSub(GetPlayerPos(p), pos))
			if dist < 15 then
				SetTag(target, "target", "cleared")
				done = true
			end
		end
	end
end

