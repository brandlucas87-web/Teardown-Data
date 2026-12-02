#version 2

#include "script/include/player.lua"

shared.airplane = true
shared.black = 1.0

function server.init()
	airtime = 10
	time = 0.0
	SetBool("level.flightdone", false, true)
	SetBool("level.hidenameplates", true, true)
end

function server.tick(dt)
	time = time + dt

	if not GetBool("level.flightdone") then
		for p in Players() do
			DisablePlayer(p)
		end
	end

	if time >= airtime then
		shared.airplane = false
	end

	if shared.airplane then
		for p in Players() do
			SetPlayerHidden(p)
		end
	end

	if time >= airtime then
		SetBool("level.flightdone", true, true)
		SetBool("level.hidenameplates", false, true)
	end

	shared.black = server.getBlack()
end

function server.getBlack()
	local t = time

	if t <= 1.0 then
		return 1.0-t
	elseif t >= (airtime - 3) and t <= airtime then
		return (t - (airtime - 3.0)) / 3.0
	elseif t >= airtime and t <= (airtime+1.0) then
		return 1.0 - (t-airtime)
	end

	return 0
end

function client.init()
	airtime = 10
	bx = 0
	by = 0
	vx = 0
	vy = 0
	
	pos0 = GetLocationTransform(FindLocation("pos0")).pos
	pos1 = GetLocationTransform(FindLocation("pos1")).pos
	target0 = GetLocationTransform(FindLocation("target0")).pos
	target1 = GetLocationTransform(FindLocation("target1")).pos
end

function client.tick(dt)	
	if shared.airplane then
		vx = (vx + math.random(-400, 400)*dt)*0.95
		vy = (vy + math.random(-400, 400)*dt)*0.95
		bx = (bx + vx*dt)*0.99
		by = (by + vy*dt)*0.99
		SetBool("game.disableinput", true)
	end
end

function client.draw(dt)
	if shared.airplane then
		UiColor(1,1,1)
		UiTranslate(UiCenter(), UiMiddle())
		UiAlign("center middle")
		UiTranslate(bx, by)
		UiScale(1.2 + GetTime()*0.1)
		local w = UiWidth()/1920
		if w > 1.0 then UiScale(w) end
		UiImage("cabin.png")
		local t = GetTime()/airtime
		local pos = VecLerp(pos0, pos1, t)
		local target = VecLerp(target0, target1, t)
		SetCameraTransform(Transform(pos, QuatLookAt(pos, target)))
		UiSoundLoop("cabin.ogg")
	end

	if shared.black > 0 then
		UiColor(0,0,0,shared.black)
		UiRect(UiWidth(), UiHeight())
		UiMute(shared.black)
	end
end
