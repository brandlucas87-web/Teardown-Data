#version 2

#include "common.lua"
#include "game.lua"
#include "script/include/player.lua"

pCash = GetIntParam("cash", 0)

function server.init()
	shared.body = FindBody("cash")
	transform = GetBodyTransform(shared.body)
	SetBodyTransform(shared.body, Transform(Vec(0,-20,0)))
	SetTag(shared.body, "interact", "loc@PICK_UP")
	snd = LoadSound("valuable.ogg")
	shared.spawned = false
end

function server.tick(dt)
	if not shared.spawned and not GetBool("savegame.reward."..pCash) then
		local score = GetInt("savegame.hub.score")
		for i=1,#gRanks do
			if score >= gRanks[i].score and gRanks[i].cash == pCash then
				SetBodyTransform(shared.body, transform)
				shared.spawned = true
				SetBool("level.toolspawn", true)
			end
		end
	end
	
	if shared.spawned then
		--Make sure cash reward cannot be picked up twice after quickload
		if GetBool("savegame.reward."..pCash) then
			Delete(shared.body)
			shared.body = nil
		end
		if shared.body ~= nil then
			for i in Players() do
				if GetPlayerInteractBody(i) == shared.body then
					if InputPressed("interact", i) then
						PlaySound(snd)
						SetBool("savegame.reward."..pCash, true)
						SetInt("savegame.cash", GetInt("savegame.cash")+pCash)
						Delete(shared.body)
						shared.body = nil
						SetBool("level.toolspawn", false)
						SetString("hud.notification", "loc@UI_HUD_NOTE_PICKED_UP_CASH," .. pCash)
					end
				end
			end
		end
	end	
end

function client.init()
	arrow = LoadSprite("gfx/arrowdown.png")
end

function client.tick()
	if not shared.spawned or shared.body == nil then
		return
	end

	transform = GetBodyTransform(shared.body)

	if not GetBool("game.map.enabled") then
		local t = TransformCopy(transform)
		t.rot = QuatLookAt(t.pos, GetCameraTransform().pos)
		local offset = 3 + math.sin(4.0*GetTime())*0.5
		t.pos[2] = t.pos[2] + offset
		DrawSprite(arrow, t, 2, 2, 1, 1, 1, 1, false, true)
	end

end