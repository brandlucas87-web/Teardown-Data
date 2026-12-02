#version 2

#include "script/include/common.lua"
#include "script/include/player.lua"
#include "../../mplib/hud.lua"

--[[
States:
0	Lobby, awaiting role assignment
1	All ready, counting down to start
2	Spawn and rearm players
3	Game is on
--]]

WAITING = 0
COUNTDOWN = 1
DONE = 2

shared.state = WAITING
shared.readytimer = 5.0
shared.team1name = "Team A"
shared.team2name = "Team B"
server.readytimer = 5.0
shared.resettimer = 5.0

shared.team1 = {}
shared.team2 = {}

shared.initialized = false

function toHex(num)
    local n = math.floor(num * 255 + 0.5)
    return string.format("%02X", n)
end

function server.init()
	shared.state = WAITING

	team1SelectTrigger = FindTrigger("team1select", true)
	team2SelectTrigger = FindTrigger("team2select", true)

	local readyRoomSpawn = FindLocation("readyroomspawn",true)
	lobbyTransform = GetLocationTransform(readyRoomSpawn)

	--skipReadyRoom = GetBool("game.test.enabled")
	skipReadyRoom = false
end

function server.tick(dt)
	if shared.state == DONE then return end
	
	if skipReadyRoom then
		local players = GetAllPlayers()
		local teams = {{},{}}

		local mid = math.ceil(#players / 2)
		for i = 1, #players do			
			table.insert(i<=mid and teams[1] or teams[2], players[i])
		end

		PostEvent("ReadyRoomCompleted", teams)
		shared.state = DONE
		return
	end

	for p in PlayersAdded() do
		SetToolEnabled("sledge", false, p)
		SetToolEnabled("spraycan", true, p)
		SetPlayerTool("spraycan", p)
		RespawnPlayerAtTransform(lobbyTransform, p)
	end

	if not shared.initialized then
		local c = GetEventCount("InitReadyRoom")

		for i=1,c do
			shared.initialized = true
			shared.team1color, shared.team2color, team1name, team2name = GetEvent("InitReadyRoom", i)
			shared.team1name = team1name
			shared.team2name = team2name
		end

		if not shared.initialized then return end
	end

	shared.team1 = {}
	shared.team2 = {}

	for p in Players() do
		local pPos = GetPlayerTransform(p).pos
		if IsPointInTrigger(team1SelectTrigger, pPos) then
			shared.team1[#shared.team1+1] = p
			SetPlayerColor(shared.team1color[1], shared.team1color[2], shared.team1color[3], p)
		elseif IsPointInTrigger(team2SelectTrigger, pPos) then
			shared.team2[#shared.team2+1] = p
			SetPlayerColor(shared.team2color[1], shared.team2color[2], shared.team2color[3], p)
		end
	end

	local team1Count = #shared.team1
	local team2Count = #shared.team2
	local sumReady = team1Count + team2Count

	if sumReady == GetPlayerCount() and team1Count > 0 and team2Count > 0 then
		-- everyone is ready
		if shared.state ~= COUNTDOWN then
			shared.state = COUNTDOWN
			server.readytimer = 5.0
		end
		server.readytimer = math.min(server.readytimer, 5.0)
	elseif sumReady == GetPlayerCount() - 1 and team1Count > 0 and team2Count > 0 then
		-- everyone but one is ready
		if shared.state ~= COUNTDOWN then
			shared.state = COUNTDOWN
			server.readytimer = 10.0
		end
	else
		-- not everyone is ready
		shared.state = WAITING
	end

	if shared.state == COUNTDOWN then
		server.readytimer = server.readytimer - dt
		shared.readytimer = math.ceil(server.readytimer)
	end

	local teams = {shared.team1, shared.team2}

	if server.readytimer <= 0 then
		--shared.state = 2
		shared.state = DONE
		PostEvent("ReadyRoomCompleted", teams)
	else
		PostEvent("ReadyRoomUpdated", teams)
	end
end

------------------------ Client Side ------------------------

function client.init()
	isInTrigger = false
	team1SelectTrigger = FindTrigger("team1select", true)
	team2SelectTrigger = FindTrigger("team2select", true)
end

function client.tick()
	local pPos = GetPlayerTransform().pos
	isInTrigger = IsPointInTrigger(team1SelectTrigger, pPos) or IsPointInTrigger(team2SelectTrigger, pPos)	
end

function client.draw()
	if not shared.initialized or shared.state == DONE then return end

	if wasInTrigger == nil then
		wasInTrigger = false
	end
	
	if isInTrigger ~= wasInTrigger then
		wasInTrigger = isInTrigger
		if isInTrigger then
			UiSound("MOD/main/snd/tt-go-into-square.ogg")
		else
			UiSound("MOD/main/snd/tt-leave-square.ogg")
		end
	end

	UiPush()
		UiFont("bold.ttf", 36)
		UiTranslate(UiCenter(),0)
		UiAlign("center middle")
		UiTextAlignment("center")

		local col1 = toHex(shared.team1color[1])..toHex(shared.team1color[2])..toHex(shared.team1color[3]).."FF"
		local col2 = toHex(shared.team2color[1])..toHex(shared.team2color[2])..toHex(shared.team2color[3]).."FF"

		local formattedTeam1Name = "[[game://;label="..shared.team1name..";color=#"..col1..";underline=false]]"
		local formattedTeam2Name = "[[game://;label="..shared.team2name..";color=#"..col2..";underline=false]]"
		local txt = GetTranslatedStringByKey("READY_ROOM_INSTRUCTIONS,"..formattedTeam1Name..","..formattedTeam2Name)

		if shared.state == WAITING then
			if isInTrigger then
				txt = txt.."\n"..GetTranslatedStringByKey("READY_ROOM_WAITING_FOR_PLAYERS")
			else
				txt = txt.."\n"..GetTranslatedStringByKey("READY_ROOM_WAITING_FOR_PLAYERS_NOTE")
			end
		elseif shared.state == COUNTDOWN then
			if isInTrigger then
				txt = "loc@READY_ROOM_COUNTDOWN"
			else
				txt = "loc@READY_ROOM_COUNTDOWN_AUTO_ASSIGN"
			end
		end

		local w, h = UiGetTextSize(txt)

		UiPush()
			UiTranslate(0, 170 + h/2)
			UiFont("bold.ttf", 36)
			UiColor(0,0,0,0.75)
			UiRoundedRect(w+28, h+20, 8)
			UiColor(1,1,1)
			UiTextShadow(0,0,0,0.66,2.0,0.5)
			UiText(txt,true)
		UiPop()
	UiPop()
	if shared.state == COUNTDOWN then
		hudDrawCountDown(shared.readytimer)
	end
end
