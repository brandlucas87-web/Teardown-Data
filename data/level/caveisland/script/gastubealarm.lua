#version 2

-- Alarm box will blink periodically when alarm is not triggered and
-- faster when alarm is triggered. Alarm is triggered if ay of:
-- 1) Box is broken
-- 2) Box becomes dynamic (detached from static object)
-- 3) Any joint (or rope) connected to this box is detached
blinkTimer = nil

function server.init()
	box = FindShape("alarmbox")
	tube = FindShape("tube")
	SetShapeEmissiveScale(box, 0)
end


function server.tick()
	local alarm = GetBool("level.alarm")

	--Check if alarm should be triggered
	if not alarm then
		--print(IsShapeBroken(tube), IsShapeBroken(box), IsHandleValid(tube), IsHandleValid(box))
		if IsShapeBroken(tube) or IsShapeBroken(box) then
			SetBool("level.alarm", true, true)
		end
	end
end


function client.init()
	box = FindShape("alarmbox")
	tube = FindShape("tube")
	blinkTimer = 0
end


function client.render(dt)
	blinkTimer = blinkTimer + dt
	local t = math.fmod(blinkTimer, 1.0)
	local alarm = GetBool("level.alarm")
	local doBlink = not (IsShapeBroken(tube) or IsShapeBroken(box))

	if doBlink then
		if alarm then
			--Alarm blink
			if t < 0.5 then
				SetShapeEmissiveScale(box, 1)
			else
				SetShapeEmissiveScale(box, 0)
			end
		else
			--Regular blink
			if t > 0.9 then
				SetShapeEmissiveScale(box, 0.5)
			else
				SetShapeEmissiveScale(box, 0)
			end
		end
	else
		SetShapeEmissiveScale(box, 0)
	end
end

