#version 2

timer = nil

function server.init()
	target = FindBody("target")
	shapes = GetBodyShapes(target)
	timer = 0
	done = false
	submergedSound = LoadSound("submerged.ogg")
	warningSound = LoadLoop("warning-beep.ogg")
	warningTimer = 0
end

function server.tick(dt)
	local alarm = GetBool("level.alarm")

	-- NOTE(grundlett): I'm moving the blinking animation to client-side for the sake of setting a good example, but
	-- for simplicity, whether the warning is in threshold I'll animate server-side (it only changes when you move the
	-- safe over the inside/outside boundary)
	local e = 0
	if warningTimer  > 0.0 then
		e = 1
	end
	for i=1, #shapes do
		SetShapeEmissiveScale(shapes[i], e)
	end

	if not done then
		local pos = GetBodyTransform(target).pos
		local inWater, _ = IsPointInWater(pos)
		if inWater then
			SetTag(target, "target", "cleared")
			PlaySound(submergedSound, pos)
			if not alarm then
				SetBool("level.alarm", true, true)
				SetString("hud.notification", "loc@UI_HUD_NOTE_ALARM_TRIGGERED_WATER")
			end
			warningTimer = 0
			done = true
		elseif not alarm then
			QueryRejectBody(target)
			local inDoors, _ = QueryRaycast(pos, Vec(0,1,0), 100)
 			if inDoors then
				warningTimer = 0
			else
				if warningTimer == 0 then
					SetString("hud.notification", "loc@UI_HUD_NOTE_RAIN_DETECTED")
				end
				warningTimer = warningTimer + dt
				PlayLoop(warningSound, pos)
				if warningTimer > 2 then
					SetString("hud.notification", "loc@UI_HUD_NOTE_ALARM_TRIGGERED_RAIN")
					SetBool("level.alarm", true, true)
					warningTimer = 0
				end
			end
		end
	end
end

function client.init()
	target = FindBody("target")
	shapes = GetBodyShapes(target)
	timer = 0
end

function client.render(dt)	
	local alarm = GetBool("level.alarm")

	--Blink light
	timer = timer + dt
	local t = math.fmod(timer, 1.0)
	local e = 0
	local period = 0.8
	if alarm then
		period = 0.5
	end
	if t > period then
		e = 1
	end

	if e ~= 0 then
		for i=1, #shapes do
			SetShapeEmissiveScale(shapes[i], e)
		end
	end
end

