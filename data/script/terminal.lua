#version 2

#include "script/include/player.lua"

function server.init()
	screen = FindScreen("terminal")
	body = GetShapeBody(GetScreenShape(screen))
	wasInteractedWith = false
end

function server.tick(dt)

	local busy = false
	for i in Players() do
		if GetPlayerScreen(i) == screen then
			busy = true
			break
		end
	end
	
	if not busy and not HasTag(body, "interact") and wasInteractedWith then
		SetTag(body, "interact", "loc@OPERATE")
	end

	if HasTag(body, "interact") then
		for i in Players() do
			if GetPlayerScreen(i) ~= screen and GetPlayerInteractBody(i) == body and InputPressed("interact", i) then
				wasInteractedWith = true
				SetPlayerScreen(screen, i)
				RemoveTag(body, "interact")
			end
		end
	end	
end


