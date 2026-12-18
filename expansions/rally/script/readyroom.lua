#version 2

#include "script/include/common.lua"
#include "script/include/player.lua"
#include "script/mp/lib/hud.lua"
#include "script/mp/lib/mp.lua"
#include "playerarrival.lua"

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
server.readytimer = 5.0
shared.resettimer = 5.0
shared.autoAssignTimer = 0

shared.team1 = {}
shared.team2 = {}
shared.team3 = {}
shared.team4 = {}
shared.team5 = {}
shared.team6 = {}

shared.initialized = false

SOLO_CHECKPOINT_LOGIC = 4
SOLO_TEAM_COUNT = 12
local PLAYER_ARRIVAL_MAX_WAIT = 10.0
local READY_INFO_FADE_DURATION = 0.25
local AUTO_ASSIGN_DELAY = 30.0
local readyInfoFadeTime = 0

function toHex(num)
    local n = math.floor(num * 255 + 0.5)
    return string.format("%02X", n)
end

function readyRoomIsSolo()
	return GetBool("mod.rally.settingsApplied") and GetFloat("savegame.mod.settings.checkpointlogic") == SOLO_CHECKPOINT_LOGIC
end

function buildSoloTeams()
	local teams = {}
	for i = 1, SOLO_TEAM_COUNT do
		teams[i] = {}
	end

	local players = GetAllPlayers()
	for i = 1, math.min(#players, #teams) do
		teams[i][#teams[i] + 1] = players[i]
	end
	return teams
end

function autoAssignReadyRoomTeams(teams)
	local activeTeams = {}
	local assigned = {}
	for i, team in ipairs(teams) do
		if #team > 0 then
			activeTeams[#activeTeams + 1] = i
		end
		for _, p in ipairs(team) do
			assigned[p] = true
		end
	end

	if #activeTeams == 1 then
		local firstTeam = teams[activeTeams[1]]
		local emptyTeams = {}
		for i, team in ipairs(teams) do
			if #team == 0 then
				emptyTeams[#emptyTeams + 1] = i
			end
		end
		activeTeams[2] = emptyTeams[math.random(1, #emptyTeams)]
		local secondTeam = teams[activeTeams[2]]
		-- A single selected team must be split into two balanced teams.
		while #firstTeam > #secondTeam + 1 do
			secondTeam[#secondTeam + 1] = table.remove(firstTeam)
		end
	end

	for p in Players() do
		if not assigned[p] then
			local smallest = activeTeams[1]
			for _, i in ipairs(activeTeams) do
				if #teams[i] < #teams[smallest] then
					smallest = i
				end
			end
			teams[smallest][#teams[smallest] + 1] = p
		end
	end

	for i, team in ipairs(teams) do
		local color = shared["team" .. i .. "color"]
		for _, p in ipairs(team) do
			SetPlayerColor(color[1], color[2], color[3], p)
		end
	end
end

function server.init()
	shared.state = WAITING

	team1SelectTrigger = FindTrigger("team1select", true)
	team2SelectTrigger = FindTrigger("team2select", true)
	team3SelectTrigger = FindTrigger("team3select", true)
	team4SelectTrigger = FindTrigger("team4select", true)
	team5SelectTrigger = FindTrigger("team5select", true)
	team6SelectTrigger = FindTrigger("team6select", true)

	local readyRoomSpawn = FindLocation("readyroomspawn",true)
	lobbyTransform = GetLocationTransform(readyRoomSpawn)

	skipReadyRoom = false--GetBool("game.test.enabled")
end

function server.tick(dt)
	if shared.state == DONE then return end

	local str = ""
	if GetBool("savegame.mod.tournament") then
		str = GetString("savegame.mod.tournament.savedTeams")
	end
    if str and str ~= "" then
        local s = GetString("savegame.mod.tournament.savedTeams") or ""
		if s == "" then
			DebugPrint("[loadTeams] No saved teams found")
			return
		end

		-- Split by "|" preserving empties (add trailing delimiter trick)
		local teams = {}
		for part in (s .. "|"):gmatch("([^|]*)|") do
			local team = {}
			for pid in part:gmatch("(%d+)") do
				team[#team + 1] = tonumber(pid)
			end
			teams[#teams + 1] = team
		end
		PostEvent("ReadyRoomCompleted", teams)
		shared.state = DONE
		
		return
    end
	
	if skipReadyRoom then
		local players = GetAllPlayers()
		local teams = {{},{},{},{},{},{}}

		if readyRoomIsSolo() then
			teams = buildSoloTeams()
			PostEvent("ReadyRoomCompleted", teams)
			shared.state = DONE
			return
		end

		--Automatic team assignment
		if #players < 3 then
			table.insert(teams[1], players[1])
			table.insert(teams[2], players[2])
		else
			local teamIndex = 1
			for i = 1, #players do
				if #teams[teamIndex] < 2 then
					table.insert(teams[teamIndex], players[i])
				end
				if #teams[teamIndex] >= 2 then
					teamIndex = teamIndex + 1
				end 
			end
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
			local init = GetEvent("InitReadyRoom", i)
			server.arrivalDeadline = GetTime() + PLAYER_ARRIVAL_MAX_WAIT
			local colors = type(init) == "table" and (init[1] or init.colors) or {}
			local names = type(init) == "table" and (init[2] or init.names) or {}
			shared.team1color = colors[1] or {0.8, 0.251, 0.2}
			shared.team2color = colors[2] or {0.2, 0.55, 0.8}
			shared.team3color = colors[3] or {0.247, 0.635, 0.306}
			shared.team4color = colors[4] or {0.871, 0.698, 0.216}
			shared.team5color = colors[5] or {0.651, 0.345, 0.804}
			shared.team6color = colors[6] or {0.835, 0.400, 0.090} --orange #D56617
			team1name, team2name, team3name, team4name, team5name, team6name = names[1] or "loc@MRALLY_TEAM_RED", names[2] or "loc@MRALLY_TEAM_BLUE", names[3] or "loc@MRALLY_TEAM_GREEN", names[4] or "loc@MRALLY_TEAM_YELLOW", names[5] or "loc@MRALLY_TEAM_PURPLE", names[6] or "loc@MRALLY_TEAM_ORANGE"
			shared.team1name = team1name
			shared.team2name = team2name
			shared.team3name = team3name
			shared.team4name = team4name
			shared.team5name = team5name
			shared.team6name = team6name
		end

		if not shared.initialized then return end
	end

	if readyRoomIsSolo() then		
		PostEvent("ReadyRoomCompleted", buildSoloTeams())
		shared.state = DONE
		return
	end

	shared.team1 = {}
	shared.team2 = {}
	shared.team3 = {}
	shared.team4 = {}
	shared.team5 = {}
	shared.team6 = {}

	for p in Players() do
		local pPos = GetPlayerTransform(p).pos
		if IsPointInTrigger(team1SelectTrigger, pPos) then
			shared.team1[#shared.team1+1] = p
			SetPlayerColor(shared.team1color[1], shared.team1color[2], shared.team1color[3], p)
		elseif IsPointInTrigger(team2SelectTrigger, pPos) then
			shared.team2[#shared.team2+1] = p
			SetPlayerColor(shared.team2color[1], shared.team2color[2], shared.team2color[3], p)
		elseif IsPointInTrigger(team3SelectTrigger, pPos) then
			shared.team3[#shared.team3+1] = p
			SetPlayerColor(shared.team3color[1], shared.team3color[2], shared.team3color[3], p)
		elseif IsPointInTrigger(team4SelectTrigger, pPos) then
			shared.team4[#shared.team4+1] = p
			SetPlayerColor(shared.team4color[1], shared.team4color[2], shared.team4color[3], p)
		elseif IsPointInTrigger(team5SelectTrigger, pPos) then
			shared.team5[#shared.team5+1] = p
			SetPlayerColor(shared.team5color[1], shared.team5color[2], shared.team5color[3], p)
		elseif IsPointInTrigger(team6SelectTrigger, pPos) then
			shared.team6[#shared.team6+1] = p
			SetPlayerColor(shared.team6color[1], shared.team6color[2], shared.team6color[3], p)
		end
	end

	local teams = {shared.team1, shared.team2, shared.team3, shared.team4, shared.team5, shared.team6}
	local sumReady = 0
	local hostReady = false
	for _, team in ipairs(teams) do
		sumReady = sumReady + #team
		for _, p in ipairs(team) do
			if IsPlayerHost(p) then hostReady = true end
		end
	end

	-- Wait a bounded time for session members, independently of team selection.
	local arrivalsReady = rallySessionPlayersArrived() or GetTime() >= server.arrivalDeadline

	if GetBool("mod.rally.settingsApplied") and (sumReady >= 2 or hostReady) then
		server.autoAssignTimer = (server.autoAssignTimer or AUTO_ASSIGN_DELAY) - dt
		shared.autoAssignTimer = math.max(0, math.ceil(server.autoAssignTimer))
	else
		server.autoAssignTimer = nil
		shared.autoAssignTimer = 0
	end

	if arrivalsReady and server.autoAssignTimer and server.autoAssignTimer <= 0 then
		autoAssignReadyRoomTeams(teams)
		shared.state = DONE
		PostEvent("ReadyRoomCompleted", teams)
		return
	end

	if arrivalsReady and sumReady > 0 and sumReady == GetPlayerCount() then
		-- everyone is ready
		if shared.state ~= COUNTDOWN then
			shared.state = COUNTDOWN
			server.readytimer = 5.0
			
			for p in Players() do	
				ClientCall(p, "client.resetCountdown")
			end
		end
		server.readytimer = math.min(server.readytimer, 5.0)
	else
		-- not everyone is ready
		shared.state = WAITING
	end

	if shared.state == COUNTDOWN then
		server.readytimer = server.readytimer - dt
		shared.readytimer = math.ceil(server.readytimer)
	end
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
	team3SelectTrigger = FindTrigger("team3select", true)
	team4SelectTrigger = FindTrigger("team4select", true)
	team5SelectTrigger = FindTrigger("team5select", true)
	team6SelectTrigger = FindTrigger("team6select", true)
end

function client.tick()
	local pPos = GetPlayerTransform().pos
	isInTrigger = IsPointInTrigger(team1SelectTrigger, pPos) or IsPointInTrigger(team2SelectTrigger, pPos) or IsPointInTrigger(team3SelectTrigger, pPos) or IsPointInTrigger(team4SelectTrigger, pPos) or IsPointInTrigger(team5SelectTrigger, pPos) or IsPointInTrigger(team6SelectTrigger, pPos)	
end

function client.draw(dt)
	local hostInSetup = shared.state == WAITING and IsPlayerHost(GetLocalPlayer())
		and not GetBool("mod.rally.settingsApplied")
	if not shared.initialized or shared.state == DONE or GetBool("game.player.usescreen") or hostInSetup then
		readyInfoFadeTime = 0
		return
	end

	readyInfoFadeTime = math.min(READY_INFO_FADE_DURATION, readyInfoFadeTime + dt)
	local t = readyInfoFadeTime / READY_INFO_FADE_DURATION
	local alpha = t * t * (3 - 2 * t)

	UiPush()
		UiColorFilter(1, 1, 1, alpha)
		UiFont(FONT_BOLD, 36)
		UiTranslate(UiCenter(),0)
		UiAlign("center middle")
		UiTextAlignment("center")

		local txt = GetTranslatedStringByKey("MRALLY_READY_JOIN_TEAM")

		if shared.state == WAITING then
			if isInTrigger then
				txt = GetTranslatedStringByKey("MRALLY_READY_WAITING_PLAYERS")
				if shared.autoAssignTimer > 0 then
					txt = txt.."\n"..GetTranslatedStringByKey("MRALLY_READY_ASSIGNING_TEAMS_COUNTDOWN,"..shared.autoAssignTimer)
				end
			elseif shared.autoAssignTimer > 0 then
				txt = txt.."\n"..GetTranslatedStringByKey("MRALLY_READY_AUTO_ASSIGN_COUNTDOWN,"..shared.autoAssignTimer)
			end
		elseif shared.state == COUNTDOWN then
			if isInTrigger then
				txt = GetTranslatedStringByKey("MRALLY_READY_LOCKING_TEAMS")
			else
				txt = GetTranslatedStringByKey("MRALLY_READY_AUTO_ASSIGN")
			end
		end

		local w, h = UiGetTextSize(txt)

		UiPush()
			UiTranslate(0, 40 + h/2)
			UiFont(FONT_BOLD, 36)
			UiColor(COLOR_BLACK_TRNSP)
			UiRoundedRect(w+28, h+20, 8)
			UiColor(COLOR_WHITE)
			UiTextShadow(0,0,0,0.66,2.0,0.5)
			UiText(txt,true)
		UiPop()
	UiPop()
	if shared.state == COUNTDOWN then
		hudDrawCountDown(shared.readytimer)
	end

	if client.countdownSeconds == nil then
		client.countdownSeconds = math.ceil(shared.readytimer)
	end

	local currSeconds = math.ceil(shared.readytimer)
	if currSeconds < client.countdownSeconds then
		if currSeconds == 0.0 then
			UiSound("mp/timer/game-start.ogg") -- TODO: final sound
		elseif currSeconds <= 5.0 then
			UiSound("mp/timer/1-s-countdown.ogg")
		end

		client.countdownSeconds = currSeconds
	end

end
function client.resetCountdown()
	client.countdownSeconds = 5.0
end
