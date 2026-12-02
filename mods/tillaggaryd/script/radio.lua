#version 2

#include "script/include/player.lua"

on = false
function server.init()	
	--Find handle to radio
	radio = FindShape("radio")
	
	--Make sure the light is turned off and make interactable
	SetShapeEmissiveScale(radio, 0)
	SetTag(radio, "interact", "loc@TURN_ON")
	
	--Load click sound and music from game assets
	clickSound = LoadSound("clickdown.ogg")
	musicLoop = LoadLoop("MOD/music/car_mechanic_radio.ogg")
	
end


function server.tick(dt)
	--If radio is broken it should not be interactable and not function
	if IsShapeBroken(radio) then
		RemoveTag(radio, "interact")
		return
	end

	--Turn on/off radio
	for p in Players() do
		if GetPlayerInteractShape(p) == radio and InputPressed("interact", p) then
			PlaySound(clickSound, GetShapeWorldTransform(radio).pos)
			if on then
				on = false
				SetShapeEmissiveScale(radio, 0)
				SetTag(radio, "interact", "loc@TURN_ON")
			else
				on = true
				SetShapeEmissiveScale(radio, 1)
				SetTag(radio, "interact", "loc@TURN_OFF")
			end
		end
	end

	--If radio is on, play music at the world position
	if on then 
		local pos = GetShapeWorldTransform(radio).pos
		PlayLoop(musicLoop, pos)
	end
end


