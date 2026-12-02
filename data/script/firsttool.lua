#version 2

#include "common.lua"
#include "script/include/player.lua"

pTool = GetStringParam("tool", "none")

function server.init()
	body = FindBody("tool")
	snd = LoadSound("tool_pickup.ogg")
	SetTag(body, "interact", "loc@PICK_UP")
end

function server.tick(dt)
	if body ~= nil then
		if IsToolEnabled(pTool) then
			Delete(body)
			body = nil
		end
		for i in Players() do
			if GetPlayerInteractBody(i) == body and InputPressed("interact", i) then
				PlaySound(snd, GetPlayerPos(i))
				SetBool("savegame.tool."..pTool..".enabled", true)
				SetString("game.player.tool", pTool)
				SetBool("game.tool."..pTool..".enabled", true)
				Delete(body)
				body = nil
			end
		end
	end
end
