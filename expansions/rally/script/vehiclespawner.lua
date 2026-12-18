#version 2

#include "script/common.lua"
#include "script/include/player.lua"

button = nil
loc = nil
click = nil
clickUp = nil
light = nil

ready = true
timer = 10

function server.init()
    button = FindShape("button")
    loc = FindLocation("loc")

    light = FindShape("light")
	click = LoadSound("clickdown.ogg")    
    
	clickUp = LoadSound("clickup.ogg")

	SetTag(button, "interact", "loc@MRALLY_SPAWN_VEHICLE")

    SetShapeEmissiveScale(light, 1)
end

function server.tick(dt)
    for p in Players() do
		if InputPressed("interact", p) and ready then
			if GetPlayerInteractShape(p) == button then
                
                PlaySound(click, GetShapeWorldTransform(button).pos)
                Spawn("MOD/prefab/rally1.xml", GetLocationTransform(loc))                
                SetShapeEmissiveScale(light, 0)
                ready = false
                timer = 10
            end
        end
    end
    if not ready then
        timer = timer - dt
        if timer < 0 then
            ready = true
            PlaySound(clickUp, GetShapeWorldTransform(button).pos)
            SetShapeEmissiveScale(light, 1)
        end
    end
end
