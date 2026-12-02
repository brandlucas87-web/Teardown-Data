#version 2
#include "script/include/player.lua"

pExplosion = GetIntParam("explosion",3)

function server.init()
	button = FindShape("button")
	charges = FindBodies("remote_explosive")
	local body = FindBody("body")
	bt = GetBodyTransform(body)

	SetTag(button, "interact", "loc@DETONATE")
	detonateSound = LoadSound("clickdown.ogg")
	
	detonated = false
end

function server.tick(dt)
	for i in Players() do
		if InputPressed("interact", i) and GetPlayerInteractShape(i) == button and not detonated then
			detonated = true
			local t = GetShapeLocalTransform(button)
			t.pos[1] = t.pos[1] - 0.1
			SetShapeLocalTransform(button, t)
			PlaySound(detonateSound, bt.pos)
	
			RemoveTag(button, "interact")
	
			for i=1,#charges do
				local dbt = GetBodyTransform(charges[i])
				Explosion(dbt.pos, pExplosion)
				Delete(charges[i])
			end
		end
	end
end