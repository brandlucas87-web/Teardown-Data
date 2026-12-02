#version 2
#include "script/include/common.lua"
#include "script/include/player.lua"

pDefaultTools = true
REVIVE_DIST = 3
REVIVE_TIME = 4

shared.revive = {}

shared.playerList = {}
shared.teamColors = {}
shared.playerBeingRevived = {}
server.playerIsReviving = {}

function GetPlayerTeam(playerId)
	return shared.playerList[playerId]
end

function initTools(player)
	local tools = ListKeys("game.tool")
	for i=1, #tools do
		local t = tools[i]
		SetToolEnabled(t, false, player)
	end
	if pDefaultTools then
		SetToolEnabled("sledge", true, player)
		SetToolEnabled("spraycan", true, player)
		SetToolEnabled("extinguisher", true, player)
		SetPlayerTool("sledge", player)
	end
end

function server.init()
	server.reviveStartSound = LoadSound("../snd/revive-start.ogg")
	server.reviveLoopSound = LoadLoop("../snd/revive-loop.ogg")
	server.reviveStopSound = LoadSound("../snd/revive-stop.ogg")
	server.reviveAbortSound = LoadSound("../snd/revive-abort.ogg")
end

function server.tick(dt)

	for p in PlayersAdded() do
		shared.revive[p] = 0
		server.playerIsReviving[p] = false
		shared.playerBeingRevived[p] = false
	end

	for p in PlayersRemoved() do
		shared.revive[p] = nil
	end

	local c = GetEventCount("teamsupdated")
	for i=1,c do
		shared.playerList, shared.teamColors = GetEvent("teamsupdated", i)
	end

	for i in Players() do
		shared.playerBeingRevived[i] = false
		--only loop through dead players
		if GetPlayerHealth(i) == 0 then
			
			local deadPlayerTransform = GetPlayerTransform(i)
			local playersReviving = 0
			for j in Players() do
				--is another player alive and team players
				if j~=i and GetPlayerHealth(j) > 0 and GetPlayerTeam(i)==GetPlayerTeam(j) then
					--check if they are within revive distance
					local alivePlayerTransform = GetPlayerTransform(j)
					local playerDistance = VecLength(VecSub(deadPlayerTransform.pos, alivePlayerTransform.pos))
					if playerDistance < REVIVE_DIST then
						playersReviving = playersReviving + 1
						shared.playerBeingRevived[i] = true
					end
				end
			end
			if playersReviving > 0 then
				if server.playerIsReviving[i] == false then --on starting to revive
					server.playerIsReviving[i] = true
					server.PlayReviveStartSound(i)
				end
				server.PlayReviveLoopSound(i)
				shared.revive[i] = shared.revive[i] + (playersReviving * dt) 
				if shared.revive[i] >= REVIVE_TIME then
					shared.revive[i] = 0
					server.PlayReviveStopSound(i)
					initTools(i)
					ClientCall(0, "client.revived", i)
					RespawnPlayerAtTransform(deadPlayerTransform, i)
				end
			else
				
				if server.playerIsReviving[i] == true then --on stopping to revive
					server.playerIsReviving[i] = false
					server.PlayReviveAbortSound(i)
				end
				--if there's no one reviving, count down isntead of up
				shared.revive[i] = shared.revive[i] - dt
				if shared.revive[i] <= 0 then
					shared.revive[i] = 0
				end
			end
		else
			--if they're alive, zero revive progress
			shared.revive[i] = 0
		end
	end
end



function server.PlayReviveStartSound(player)
	local position = GetPlayerPos(player)
	PlaySound(server.reviveStartSound, position)
end

function server.PlayReviveLoopSound(player)
	local position = GetPlayerPos(player)
	PlayLoop(server.reviveLoopSound, position)
end

function server.PlayReviveStopSound(player)
	local position = GetPlayerPos(player)
	PlaySound(server.reviveStopSound, position)
end

function server.PlayReviveAbortSound(player)
	local position = GetPlayerPos(player)
	PlaySound(server.reviveAbortSound, position)
end

function client.draw()
	for p in Players() do
		if GetPlayerTeam(GetLocalPlayer()) == GetPlayerTeam(p) then
			if GetPlayerHealth(p) == 0 and shared.revive[p] ~= nil  then
				local t = GetPlayerTransform(p)
				t.pos[2] = t.pos[2] + 1


				local ct = GetCameraTransform()
				local cd = VecSub(t.pos, ct.pos)
				local d = VecLength(cd)

				QueryRejectPlayer(GetLocalPlayer())
				QueryRejectPlayer(p)
				local hit, dist, normal, shape = QueryRaycast(ct.pos, VecScale(cd, 1/d), d, 0.1, false)

				if not hit then

					local x, y, d = UiWorldToPixel(t.pos)

					UiPush()	
						local dist = VecLength(VecSub(GetPlayerPos(p), GetPlayerPos(GetLocalPlayer())))
						
						UiAlign("center bottom")

						local r = shared.revive[p] / REVIVE_TIME
						local col = shared.teamColors[GetPlayerTeam(p)]
						local alpha = clamp(1.0 - ((dist-10) / 50.0), 0.0, 1.0)
						UiColor(col[1], col[2], col[3], alpha)

						if d > 0 then
							UiPush()
								local imgPath = shared.playerBeingRevived[p] and "MOD/main/gfx/revive_2_ico.png" or "MOD/main/gfx/revive_ico.png"
								local w, h = UiGetImageSize(imgPath)
								local scale = 0.75 * clamp(1.0 - ((dist-5) / 25.0), 0.5, 1.0)
								UiTranslate(x, y)
								UiImageBox(imgPath, w * scale, h * scale)
							UiPop()
						end
						UiAlign("left top")
						local radius = 10
						local width = 144
						local height = 17

						local renderBar = false
						if d > 0 then
							UiTranslate(x, y)
							renderBar = true
						elseif GetLocalPlayer() == p then
							renderBar = true
							UiTranslate(UiWidth() * 0.5, UiHeight() * 0.5)
						end

						if renderBar and shared.revive[p] > 0 then
							local reviveBarAlpha = alpha * clamp(r / 0.1, 0.0, 1.0) * clamp(1.0 - ((dist-7) / 25.0), 0.0, 1.0)
							UiColor(col[1], col[2], col[3], reviveBarAlpha)
							UiTranslate(-width*0.5 - 5, 10)
							UiRoundedRectOutline(width + 6, height + 6, radius, 3)	
							UiTranslate(5, 6)
							if r > 0 then
								local w = (width-6)*r
								if w < 12 then w = 12 end
								UiRoundedRect(w, 11, radius - 5)
							end
						end
					UiPop()
				end
			end
		end
	end
end

function client.revived(player)
	if IsPlayerLocal(player) then
		PostEvent("hudFade", 0.0,0.5,0.25)
	end
end

