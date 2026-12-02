#version 2

#include "common.lua"


function server.init()
	targets = FindBodies("target", true)
end


function server.tick(dt)
	for i=1, #targets do
		if IsPointInWater(GetBodyTransform(targets[i]).pos) and GetTagValue(targets[i], "target") == "custom" then
			SetTag(targets[i], "target", "cleared")
		end
	end
end
