#version 2

function server.init()
	local lights = FindLights("eye")
	for i = 1,#lights do
		SetLightEnabled(lights[i], false)
	end
end