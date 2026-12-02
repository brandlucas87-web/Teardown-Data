#version 2

#include "script/chopper.lua"

function server.init()
	timer = 0
	chopperInit()
	boatSnd = LoadLoop("vehicle/mediumboat-drive.ogg")
	SetBool("level.cinematic.done", false, true)
	SetBool("level.cinematic.active", true, true)
end

function cam(name, target)
	local c = FindLocation(name)
	local ct = GetLocationTransform(c)
	local t = FindBody(target)
	local tt = GetBodyTransform(t)
	ct.rot = QuatLookAt(ct.pos, tt.pos)
	SetCameraTransform(ct)
end

function server.tick(dt)
	if GetBool("game.restarted") then
		SetBool("level.cinematic.done", true, true)
	end
	local done = GetBool("level.cinematic.done")
	SetBool("level.endchopper", done, true)
	SetBool("level.disablequicksave", true, true)
	if not done then
		if GetBool("level.cinematic.active") then
			SetBool("game.disableinput", true, true)
			SetBool("hud.hide", true, true)
			timer = timer + dt
			local b = FindBody("cutsceneboat")
			local t = GetBodyTransform(b)
			t.pos[1] = t.pos[1] - dt*10
			SetBodyTransform(b, t)
			if timer < 2.5 then
				PlayLoop(boatSnd, t.pos)
			elseif timer < 5 then
				local cb = FindBody("chopper")
				local ct = GetBodyTransform(cb)
				ct.pos[1] = ct.pos[1] - dt*10
				chopperTick(dt, ct.pos, t.pos, t.pos)
			else
				SetBool("level.cinematic.active", false, true)
			end
		else
			local v = FindVehicle("playerboat", true)
			local b = GetVehicleBody(v)	
			local t = GetBodyTransform(b)
			local vel = TransformToParentVec(t, Vec(0, 0, -10))
			SetBodyVelocity(b, vel)
			SetBool("level.cinematic.done", true, true)

			local firstPlayer = 1
			SetPlayerVehicle(v, firstPlayer)
		end
	end
end

function client.init()
	timer = 0 
end

function client.tick(dt)
	local done = GetBool("level.cinematic.done")
	if not done then
		if GetBool("level.cinematic.active") then
			timer = timer + dt 
			if timer < 2.5 then
				cam("cam1", "cutsceneboat")
			elseif timer < 5 then
				cam("cam2", "chopper")
			end
		end
	end
end

function client.draw()
	if GetBool("level.cinematic.done") and not GetBool("game.map.enabled") then
		local arrow = FindLocation("endarrow", true)
		local pos = GetLocationTransform(arrow).pos
		local x, y, dist = UiWorldToPixel(pos)
		if dist > 5 and GetString("level.state") == "" then
			UiPush()
			UiTranslate(x, y)
			UiAlign("bottom center")
			UiImage("chase/arrow.png")
			UiPop()
		end
	end
end

