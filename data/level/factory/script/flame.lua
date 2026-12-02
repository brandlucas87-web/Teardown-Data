#version 2

t1 = GetFloatParam("t1", 3.7)
t2 = GetFloatParam("t2", 5.12)
timer = 0
broken = false

function client.init()
	torch = FindShape("torch")
	firelight = FindLight("torchlight")
end

function client.render(dt)
	if broken then
		return -- NOTE(grundlett) this should be fine because we expect the torch in the level to have an emissive scale of 0 on server side
	end

	if IsShapeBroken(torch) then
		SetShapeEmissiveScale(torch, 0)
		broken = true
		return
	end

	local intensity = 0.25 + ((math.sin(timer/2)+1)/8)+((math.sin(timer*t1)+1)/4)+((math.sin(timer*t2)+1)/4)
	SetShapeEmissiveScale(torch, intensity)
	--SetLightIntensity(firelight, intensity)
	timer = timer + dt
end