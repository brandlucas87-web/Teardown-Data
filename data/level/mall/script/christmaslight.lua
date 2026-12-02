#version 2

timer = nil

intensity1 = nil
intensity2 = nil

lights1 = nil
lights2 = nil

function client.init()
	intensity1 = 0.8
	intensity2 = 0.1

	timer = 1.1

	lights1 = FindShapes("blink1")
	lights2 = FindShapes("blink2")
end

function client.render(dt)
	timer = timer + dt
	if timer > 1 then
		timer = 0
		if intensity1 == 0.8 then
			intensity1 = 0.1
			intensity2 = 0.8
		else
			intensity1 = 0.8
			intensity2 = 0.1
		end
	end
	for i=1,#lights1 do
		SetShapeEmissiveScale(lights1[i],intensity1)
	end
	for i=1,#lights2 do
		SetShapeEmissiveScale(lights2[i],intensity2)
	end
end

