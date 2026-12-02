#version 2

#include "script/wheels.lua"

function server.init()
	shared.enabled = true
	shared.time = 0.0
	if GetBool("savegame.mission.frustrum_vehicle") or GetBool("savegame.mission.mall_decorations") then
		shared.enabled = false
		local loc = FindLocation("defaultplayer", true)
		SetPlayerSpawnTransform(GetLocationTransform(loc))
		Delete(FindBody("taxi"))
		return
	end
	
	taxi = FindBody("taxi")
	taxiVel = Vec(0,0,0)
	taxiTransform = GetBodyTransform(taxi)

	wheelInit(taxi)
end

function server.tick(dt)
	if shared.enabled and GetTime() > 1.5 then
		local fwd = TransformToParentVec(taxiTransform, Vec(0, 0, 1))
		taxiVel = VecAdd(taxiVel, VecScale(fwd, dt*4.0))
		taxiTransform.pos = VecAdd(taxiTransform.pos, VecScale(taxiVel, dt))
		wheelUpdate(-VecLength(taxiVel))
		SetBodyTransform(taxi, taxiTransform)
	end

	if shared.time < 5.0 then
		shared.time = shared.time + dt
	end
end

function client.init()
	taxiSound = LoadSound("taxi.ogg")
	taxiSoundPlayed = false
end

function client.tick(dt)
	if not taxiSoundPlayed and shared.enabled and shared.time < 2.0 then
		taxi = FindBody("taxi")
		taxiTransform = GetBodyTransform(taxi)
		
		local instance = PlaySound(taxiSound, taxiTransform.pos)
		SetSoundProgress(instance, shared.time)

		taxiSoundPlayed = true
	end
end

function client.draw()
	if GetTime() < 1.5 then
		SetBool("hud.disable", true)
		UiColor(0,0,0)
		UiRect(UiWidth(), UiHeight())
	end
end
