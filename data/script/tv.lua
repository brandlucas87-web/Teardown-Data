#version 2

#include "script/include/player.lua"

function server.init()
	screen = FindScreen("tv")
	body = GetShapeBody(GetScreenShape(screen))
end

function server.tick(dt)
	if HasTag(body, "interact") then
		if IsBodyBroken(body) then
			RemoveTag(body, "interact")
		else
			if IsScreenEnabled(screen) then
				SetTag(body, "interact", "loc@TURN_OFF")
			else
				SetTag(body, "interact", "loc@TURN_ON")
			end
		end
	end
	for i in Players() do
		if GetPlayerInteractBody(i) == body and InputPressed("interact", i) then
			if IsScreenEnabled(screen) then
				SetScreenEnabled(screen, false)
				SetTag(body, "interact", "loc@TURN_ON")
			else
				SetScreenEnabled(screen, true)
				SetTag(body, "interact", "loc@TURN_OFF")
			end
		end
	end
end


