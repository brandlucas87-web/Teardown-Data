#version 2
#include "script/mp/lib/mp.lua"

function server.init()
	server.startLoc = FindLocation("hoststartloc")
end

function server.tick(dt)
	for player in PlayersAdded() do
		if IsPlayerHost(player) then
			SetPlayerTransform(GetLocationTransform(server.startLoc), player)
		end
	end
end