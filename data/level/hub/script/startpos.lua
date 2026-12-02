#version 2

#include "script/include/player.lua"

function server.init()
	local id = GetString("game.levelid")

	local loc = FindLocation("defaultplayer", true)
	spawntransform = GetLocationTransform(loc)
	setAfterTime = -1.0
	respawnPlayers = false

	if string.find(id, "hub") and id ~= "hub46" then
		local reg = "savegame.hub."..id
		if GetBool(reg) then
			respawnPlayers = true
		else
			setAfterTime = 2.0
			SetBool(reg, true)
		end
	end
end


function server.tick(dt)
	for i in PlayersAdded() do
		if respawnPlayers then
			SetPlayerSpawnTransform(spawntransform, i)
			RespawnPlayer(i)
		end
	end

	if setAfterTime > 0 then
		setAfterTime = setAfterTime - dt
		if setAfterTime <= 0 then			
			for i in Players() do
				SetPlayerSpawnTransform(spawntransform, i)
			end
		end
	end
end