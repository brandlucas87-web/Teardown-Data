#version 2

#include "game.lua"
#include "common.lua"
#include "script/include/player.lua"

amount = GetIntParam("amount", 4)
tool = GetStringParam("tool", "none")
remain = GetBoolParam("remain", false)


function server.init()
	refillSound = LoadSound("tool_pickup.ogg")
	ammo = FindBody("ammo")
	if ammo > 0 then
		SetTag(ammo, "interact", "loc@PICK_UP")
		if gTools[tool] then
			SetDescription(ammo, gTools[tool].name)
		end
	end
end

function server.tick(dt)
	for i in Players() do
		if ammo > 0 and GetPlayerInteractBody(i) == ammo and InputPressed("interact", i) then
			SetToolEnabled(tool, true, i)
			SetPlayerTool(tool, i)

			local currentAmmo = GetToolAmmo(tool, i)
			PlaySound(refillSound, GetBodyTransform(ammo).pos)
			if remain then
				SetToolAmmo(tool, amount, i)
			else
				SetToolAmmo(tool, currentAmmo + amount, i)
				Delete(ammo)
			end
		end
	end
end
