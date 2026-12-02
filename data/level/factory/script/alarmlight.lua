#version 2
-- Control light tagged with "alarm" when alarm is active. There are four types:
-- 1) Slow blink
-- 2) Three short flashes
-- 3) Fast blink
-- 4) Rotating light (no sound)

pType = GetIntParam("type", 1)

light = nil
pos = nil
snd = nil
loop = nil
frame = nil

function server.init()
	light = FindLight("alarm")
	setLightEnabled(false)
end

function server.update()
	if GetBool("level.espionagealarm") then
		if pType == 4 then
			local shape = GetLightShape(light)
			local joints = GetShapeJoints(shape)
			SetJointMotor(joints[1], 10)
		end
	end
end

function client.init()
	light = FindLight("alarm")
	pos = GetLightTransform(light).pos
	
	if pType == 1 then snd = LoadSound("alarm1.ogg") end
	if pType == 2 then loop = LoadLoop("alarm2-loop.ogg") end
	if pType == 3 then loop = LoadLoop("alarm3-loop.ogg") end
	if pType == 4 then loop = LoadLoop("alarm3-loop.ogg") end

	frame = math.random(0, 60)
end

function setLightEnabled(isEnabled)
	SetLightEnabled(light, isEnabled)
end

function client.update(dt)
	frame = frame + 1
end

function client.render(dt)
	if GetBool("level.espionagealarm") then
		if pType == 1 then
			local period = 60
			local t = frame%period
			if t == 0 then PlaySound(snd, pos) end
			if t < 30 then setLightEnabled(true) end
		end
		if pType == 2 then
			PlayLoop(loop, pos)
			local period = 60
			local t = frame%period
			if t < 5 then setLightEnabled(true) end
			if t >= 10 and t < 15 then setLightEnabled(true) end
			if t >= 20 and t < 25 then setLightEnabled(true) end
		end
		if pType == 3 then
			PlayLoop(loop, pos)
			local period = 14
			local t = frame%period
			if t < 10 then setLightEnabled(true) end
		end
		if pType == 4 then
			PlayLoop(loop, pos)
			setLightEnabled(true)
		end
	end
end

