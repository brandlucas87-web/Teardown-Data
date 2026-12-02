#version 2

#include "explosion.lua"

function client.tick(dt)
	if HasKey("game.explosion") then
		local strength = GetFloat("game.explosion.strength")
		local pos = Vec(GetFloat("game.explosion.x"), GetFloat("game.explosion.y"), GetFloat("game.explosion.z"))
		if strength >= 2 then
			explosionLarge(pos)
		elseif strength >= 1 then
			explosionMedium(pos)
		else
			explosionSmall(pos)
		end
		ClearKey("game.explosion")
	end
	
	flashTick(explosionPos, dt)
	lightTick(explosionPos, dt)
end


function client.update(dt)
	trailsUpdate(dt)
	fireUpdate(explosionPos, dt)
	smokeUpdate(explosionPos, dt)
end
