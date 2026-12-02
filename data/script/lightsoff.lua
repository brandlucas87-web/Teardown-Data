#version 2

tag = GetStringParam("tag","turnoff")
everywhere = GetBoolParam("global",false)

function server.init()
	lights = FindLights(tag,everywhere)
	for i=1, #lights do
		SetLightEnabled(lights[i], false)
	end
end