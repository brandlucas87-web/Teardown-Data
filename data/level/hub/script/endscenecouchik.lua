--positions the player in the couch for the end cutscene.
#version 2

#include "script/include/player.lua"

function client.init()
	--find the ik setup 
    rig = FindRig("couch_rig")
end

function client.tick(dt)
	--set the player to the ik setup each frame
    if rig ~= 0 then
        SetPlayerRig(rig)
    end
	for p in Players() do
		if not IsPlayerLocal(p) then
			SetPlayerHidden(p)
		end
	end
end
