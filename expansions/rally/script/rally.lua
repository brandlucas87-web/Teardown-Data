#version 2
--Original Owner: Olle
--Current Owner: Olle

#include "script/include/common.lua"
#include "script/mp/lib/mp.lua"
#include "playerarrival.lua"
#include "rally_hud.lua"
#include "script/include/player.lua"
#include "tournamentdata.lua"
#include "leveldata.lua"
#include "rally_laptimes.lua"

lootTableLo = {
	{name = "plank", weight = .1},
	{name = "wire", weight = .1},    
	{name = "shotgun", weight = .05},
	{name = "gun", weight = .05},
    {name = "booster", weight = .8},
	{name = "turbo", weight = 1},
	{name = "steroid", weight = .2}
}

lootTableMd = {
    {name = "gun", weight = 1.0}, 
    {name = "shotgun", weight = 1.0},
    {name = "explosive", weight = 0.5}
}

lootTableHi = {
	{name = "shotgun", weight = .1},
	{name = "gun", weight = .1},
	{name = "rifle", weight = 0.4},
	{name = "rocket", weight = .7},
	{name = "explosive", weight = 1},
}

server.checkpoints = {}
server.nextCheckpointIndex = {}
server.initialized = false
shared.score = {}
shared.individualscore = {}
shared.teamCheckpointTime = {}
shared.individualCheckpointTime = {}
shared.tournamentScore = {}
shared.tournamentRaceScore = {}
shared.tournamentRoundScore = {}
shared.tournamentRound = 1
shared.playersReady = false
shared.hudSetupDone = false
shared.settings = {}
client.scoreSound = nil
spawnTransforms = {}
playersInitialized = false
readyroomCreated = false
NORMAL_TEAM_COUNT = 6
SOLO_TEAM_COUNT = 12
TOURNAMENT_RACE_COUNT = 4
RALLY_COMPASS_TOP = 109
teamCount = NORMAL_TEAM_COUNT
toolSpawns = {}

local function rallyTranslateDisplayText(text)
    if type(text) == "string" and string.sub(text, 1, 4) == "loc@" then
        return GetTranslatedStringByKey(text)
    end
    return text
end

local TOURNAMENT_SCORE_TEAM_NAMES = {
    "Team Red", "Team Blue", "Team Green", "Team Yellow", "Team Purple", "Team Orange"
}

local function rallyGetTournamentScoreKey(teamId)
    local teamName = TOURNAMENT_SCORE_TEAM_NAMES[teamId] or ("Solo "..tostring(teamId))
    return "savegame.mod.tournament.score."..teamName
end

local function rallyGetTournamentRoundScoreKey(teamId, round)
    return rallyGetTournamentScoreKey(teamId)..".round."..tostring(round)
end

shared.designatedDriver = false
shared.designatedDriverTeam = {}
shared.designatedDrivers = {}
server.designatedDriverFirstPick = {}

shared.powerups = false
shared.playerPowerup = {}
shared.playerPowerupAmmo = {}
shared.playerInputDevice = {}
client.lastInputDevice = nil

client.coolDownPowerUp = {}
client.playerPowerup = {}
client.playerPowerupAmmo = {}
client.lastSharedPowerup = {}
client.lastSharedPowerupAmmo = {}
server.coolDownPowerUp = {}

NONE = 0
GUN = 1
CALTROP = 2
BOOST = 3
MINE = 4
ENGINE_FAILURE = 5

GUN_AMMO = 20
CALTROP_AMMO = 1
BOOST_AMMO = 3
MINE_AMMO = 3
ENGINE_FAILURE_AMMO = 1

server.poweruptriggers = {}
server.poweruptriggersCooldown = {}
client.poweruptriggers = {}
shared.activePowerupTriggers = {}

shared.individualTrack = false
shared.soloMode = false
shared.checkpointLogic = 1
weakestLinkByPlayer = {}

CHECKPOINT_LOGIC_TEAM = 1
CHECKPOINT_LOGIC_DESIGNATED_DRIVER = 2
CHECKPOINT_LOGIC_WEAKEST_LINK = 3
CHECKPOINT_LOGIC_SOLO = 4

#include "rally_setup.lua"

function rallyIsSoloMode()
    return shared.soloMode
end

function rallyUseIndividualLapTiming()
    if shared.checkpointLogic ~= nil then
        return shared.checkpointLogic == CHECKPOINT_LOGIC_WEAKEST_LINK or shared.checkpointLogic == CHECKPOINT_LOGIC_SOLO
    end
    return shared.individualTrack or rallyIsSoloMode()
end

function rallyUseTeamLapTiming()
    return not rallyUseIndividualLapTiming()
end

function rallyGetModeTeamCount()
    if rallyIsSoloMode() then
        return SOLO_TEAM_COUNT
    end
    return NORMAL_TEAM_COUNT
end

function rallyGetSoloUiColor()
    return hudGetSoloUiColor()
end

function rallyHasTeamState()
    return shared._teamState ~= nil and shared._teamState.teams ~= nil
end

function rallyEnsureTeamState()
    if rallyHasTeamState() then return end

    teamsInit(teamCount or NORMAL_TEAM_COUNT)
    teamsSetNames(rallyGetModeTeamNames())
    teamsSetColors(rallyGetModeTeamColors())
end

function rallyGetUiColor(teamId)
    if rallyIsSoloMode() then
        return rallyGetSoloUiColor()
    end
    if not rallyHasTeamState() then
        return COLOR_WHITE
    end
    return teamsGetColor(teamId) or COLOR_WHITE
end

function rallyGetTeamDisplayName(teamId)
    if not rallyHasTeamState() then
        if rallyIsSoloMode() then
            return "loc@MRALLY_PLAYER"
        end
        return "loc@MRALLY_TEAM_NUMBER,"..tostring(teamId or 0)
    end
    if rallyIsSoloMode() then
        local players = teamsGetTeamPlayers(teamId) or {}
        if #players > 0 then
            return GetPlayerName(players[1]) or "loc@MRALLY_PLAYER"
        end
    end
    return teamsGetName(teamId)
end

function rallyCompareTeamPosition(a, b)
    local scoreA = (shared.score and shared.score[a]) or 0
    local scoreB = (shared.score and shared.score[b]) or 0
    if scoreA ~= scoreB then
        return scoreA > scoreB
    end

    local timeA = shared.teamCheckpointTime and shared.teamCheckpointTime[a] or nil
    local timeB = shared.teamCheckpointTime and shared.teamCheckpointTime[b] or nil
    if timeA ~= timeB then
        if timeA == nil then return false end
        if timeB == nil then return true end
        return timeA < timeB
    end

    return a < b
end

function rallyGetTeamPlaces(sortedTeamIds)
    local places = {}
    local previousScore = nil
    local place = 0

    for i = 1, #sortedTeamIds do
        local teamId = sortedTeamIds[i]
        local score = (shared.score and shared.score[teamId]) or 0
        if score ~= previousScore then
            place = i
            previousScore = score
        end
        places[teamId] = place
    end

    return places
end

function rallyCompareIndividualPosition(a, b)
    local scoreA = (shared.individualscore and shared.individualscore[a]) or 0
    local scoreB = (shared.individualscore and shared.individualscore[b]) or 0
    if scoreA ~= scoreB then
        return scoreA > scoreB
    end

    local timeA = shared.individualCheckpointTime and shared.individualCheckpointTime[a] or nil
    local timeB = shared.individualCheckpointTime and shared.individualCheckpointTime[b] or nil
    if timeA ~= timeB then
        if timeA == nil then return false end
        if timeB == nil then return true end
        return timeA < timeB
    end

    return (GetPlayerName(a) or "") < (GetPlayerName(b) or "")
end

function rallyGetResultDisplayGroups(groups)
    if not rallyIsSoloMode() then return groups end
    if #groups == 0 then return groups end

    local rows = {}
    for i=1,#groups do
        if groups[i].rows and groups[i].rows[1] then
            rows[#rows+1] = groups[i].rows[1]
        end
    end

    return {{
        name = "",
        color = hudGetSoloPanelColor(),
        outline = true,
        rows = rows
    }}
end

function rallyGetModeTeamColors()
    local colors = { team1Color, team2Color, team3Color, team4Color, team5Color, team6Color }

    if rallyIsSoloMode() then
        colors = {}
        for i = 1, SOLO_TEAM_COUNT do
            colors[i] = COLOR_WHITE
        end
    end

    return colors
end

function rallyGetModeTeamNames()
    local names = {team1Name, team2Name, team3Name, team4Name, team5Name, team6Name}

    if rallyIsSoloMode() then
        names = {}
        for i = 1, SOLO_TEAM_COUNT do
            names[i] = "loc@MRALLY_SOLO_"..i
        end
    end

    return names
end

function rallyTeamsTick(dt)
    if rallyIsSoloMode() then return false end
    return teamsTick(dt)
end

function rallyGetCurrentTeams()
    local teams = {}
    for i = 1, teamCount do
        teams[i] = teamsGetTeamPlayers(i) or {}
    end
    return teams
end

function rallyAssignSoloPlayer(teams, player, preferredTeam)
    if preferredTeam and preferredTeam >= 1 and preferredTeam <= #teams and #teams[preferredTeam] == 0 then
        teams[preferredTeam][#teams[preferredTeam] + 1] = player
        return preferredTeam
    end

    for i = 1, #teams do
        if #teams[i] == 0 then
            teams[i][#teams[i] + 1] = player
            return i
        end
    end

    return 0
end

function rallyLoadTournamentSavedTeams()
    if not shared.tournament then return nil end

    local s = GetString("savegame.mod.tournament.savedTeams") or ""
    if s == "" then return nil end

    local teams = {}
    for part in (s .. "|"):gmatch("([^|]*)|") do
        local team = {}
        for pid in part:gmatch("(%d+)") do
            team[#team + 1] = tonumber(pid)
        end
        teams[#teams + 1] = team
    end

    if #teams == 0 then return nil end
    return teams
end

function rallyCompleteReadyRoom(teams)
    teamsSetTeams(teams)
    teamsStart(true)

    for p in Players() do
        SetInt("savegame.mod.user."..GetPlayerName(p)..".team", teamsGetTeamId(p))
    end

    if readyroomEnts then
        for i=1,#readyroomEnts do
            Delete(readyroomEnts[i])
        end
        readyroomEnts = {}
    end

    shared.playersReady = true
    PlayMusic(musicIntro)
end

notificationAlpha = 0

musicIntro = GetStringParam("musicInto", "MOD/music/gubbgrill_intro.ogg")
musicCountdown = GetStringParam("musicCountdown", "MOD/music/gubbgrill_countdown.ogg")
musicMain = GetStringParam("musicMain", "MOD/music/gubbgrill_main.ogg")

shared.tournament = false
server.checkpointsInited = false
server.playersSetup = {}
server.soloPlayerNames = {}
shared.raceStarted = false
shared.raceDone = false

shared.countdownActive = false
shared.countdownTime = 0
shared.countdownTotal = 3
shared.introReturnActive = false
shared.introReturnTime = 0
shared.introSlowdownTotal = 1.25
shared.introReturnDuration = 3.0
shared.introReturnTotal = shared.introSlowdownTotal + shared.introReturnDuration

server.respawnTrigger = nil
server.respawnLocations = {}

function server.resetRaceScores()
    -- Reconnect scores belong to this race, including those of absent players.
    ClearKey("level.rally.scores")
    shared.score = {}
    for teamId = 1, teamCount do
        shared.score[teamId] = 0
    end
    for p in pairs(shared.individualscore) do
        shared.individualscore[p] = 0
    end
    for p in Players() do
        shared.individualscore[p] = 0
    end
    shared.teamCheckpointTime = {}
    shared.individualCheckpointTime = {}
end

function server.init()
    server.continueRequested = false
    server.playersArrived = false
    server.raceIntroEndTime = nil
    shared.tournament = GetBool("savegame.mod.tournament")
    shared.hudSetupDone = GetBool("savegame.mod.tournament.hudSetup")
    shared.soloMode = false
    teamCount = rallyGetModeTeamCount()
    SetBool("mod.rally.settingsApplied", false)

    server.resetRaceScores()
    

    SetBool("level.sandbox.disabled", true, true)
    local loc = FindLocations("playerspawn", true) --all spawn locations
    local initialSpawns = {}
    for i = 1, #loc do
        spawnTransforms[i] = GetLocationTransform(loc[i])
        initialSpawns[i] = spawnTransforms[i]
    end
    for i = #initialSpawns, 2, -1 do
        local j = math.random(i)
        initialSpawns[i], initialSpawns[j] = initialSpawns[j], initialSpawns[i]
    end
    server.initialSpawnTransforms = initialSpawns
     
    toolSpawns[1] = utilLoadLevelToolSpawns("low")
    toolSpawns[2] = utilLoadLevelToolSpawns("medium")
    toolSpawns[3] = utilLoadLevelToolSpawns("high")

    shared.time = 5 * 60

    server.resetTeamLapTiming()
    server.resetIndividualLapTiming()
    statsInit()
    hudInit(true)
    team1Color = {0.8, 0.251, 0.2} --red rgb(204, 64, 51)
	team2Color = {0.2, 0.55, 0.8} --blue rgba(51, 140, 204, 1)
	team3Color = {0.247, 0.635, 0.306} --green rgba(63, 162, 78, 1)
	team4Color = {0.871, 0.698, 0.216} --yellow rgba(222, 178, 55, 1)
	team5Color = {0.651, 0.345, 0.804} --purple rgba(166, 88, 205, 1)
	team6Color = {0.835, 0.400, 0.090} --orange #D56617 rgb(213, 102, 23)
	team1Name = "loc@MRALLY_TEAM_RED"
	team2Name = "loc@MRALLY_TEAM_BLUE"
	team3Name = "loc@MRALLY_TEAM_GREEN"
	team4Name = "loc@MRALLY_TEAM_YELLOW"
	team5Name = "loc@MRALLY_TEAM_PURPLE"
	team6Name = "loc@MRALLY_TEAM_ORANGE"

    team7Name = "loc@MRALLY_SOLO_7"
	team8Name = "loc@MRALLY_SOLO_8"
	team9Name = "loc@MRALLY_SOLO_9"
	team10Name = "loc@MRALLY_SOLO_10"
	team11Name = "loc@MRALLY_SOLO_11"
	team12Name = "loc@MRALLY_SOLO_12"

    toolsInit()
	toolsSetRespawnTime(10.0)

	toolsAddLootTier(toolSpawns[1], lootTableLo)
	toolsAddLootTier(toolSpawns[2], lootTableMd)
	toolsAddLootTier(toolSpawns[3], lootTableHi)
	toolsSetDropToolsOnDeath(true)
    
    teamsInit(teamCount)
	teamsSetNames(rallyGetModeTeamNames())
	teamsSetColors(rallyGetModeTeamColors())

    spawnInit()
    spawnSetRespawnTime(4.0)
    server.defaultLoadout = {{"sledge", 0}, {"extinguisher", 0}, {"plank", 36}, {"spraycan", 0}}
	spawnSetDefaultLoadout(server.defaultLoadout)
	spawnSetSpawnTransforms(spawnTransforms,1)

    --Special respawn in custom respawn trigger
    server.respawnTrigger = FindTrigger("respawntrigger",true)
    local loc = FindLocations("respawnlocation", true) --all respawnlocation locations
	for i=1,#loc do
		server.respawnLocations[i] = GetLocationTransform(loc[i])
    end
    spawnSetSpawnTransforms(server.respawnLocations,2)

    server.poweruptriggers = FindTriggers("poweruptrigger",true)

    for i=1,#server.poweruptriggers do
        shared.activePowerupTriggers[i] = true
    end

    

    SetBool("mod.racestarted", false)

    if shared.tournament then
        tournamentInit()
    end
end

function server.spawnPlayer(p)
	local transform = table.remove(server.initialSpawnTransforms)
	if not transform and #spawnTransforms > 0 then
		transform = spawnTransforms[math.random(#spawnTransforms)]
	end
	spawnSpawnPlayer(transform, server.defaultLoadout, p)
end

function tournamentInit()
    local maxTeamCount = math.max(SOLO_TEAM_COUNT, NORMAL_TEAM_COUNT)
    shared.tournamentRound = math.max(1, GetInt("savegame.mod.tournament.trackIndex"))
    for round = 1, TOURNAMENT_RACE_COUNT do
        shared.tournamentRoundScore[round] = {}
    end
    if GetBool("savegame.mod.tournament.scoreSetup") then 
        -- Solo mode is applied later, so restore every supported slot.
        for i = 1, maxTeamCount do
            shared.tournamentScore[i] = GetInt(rallyGetTournamentScoreKey(i))
            for round = 1, TOURNAMENT_RACE_COUNT do
                local key = rallyGetTournamentRoundScoreKey(i, round)
                if HasKey(key) then shared.tournamentRoundScore[round][i] = GetInt(key) end
            end
        end
        return
    end
    SetBool("savegame.mod.tournament.scoreSetup",true)

    for i = 1, maxTeamCount do
        ClearKey(rallyGetTournamentScoreKey(i)..".round")
        SetInt(rallyGetTournamentScoreKey(i), 0)
        shared.tournamentScore[i] = 0
    end
end

function server.disableModdedTools(player)
    for _, toolId in ipairs(ListKeys("game.tool")) do
        if GetBool("game.tool."..toolId..".custom") then
            SetToolEnabled(toolId, false, player)
            SetToolAmmo(toolId, 0, player)
            if GetPlayerTool(player) == toolId then
                SetPlayerTool("none", player)
            end
        end
    end
end

function server.tick(dt)
    -- Mod tools start enabled; clear them before ready-room early returns and
    -- before a new player can collect tools during the race.
    for p in Players() do
        if not teamsIsSetup() or not server.playersSetup[p] then
            server.disableModdedTools(p)
        end
    end

    server.tickRace(dt)

    -- Run even when race logic returns early or tool pickups are disabled.
    -- Leave normal death drops to toolsTick before clearing remaining modded tools.
    for i = 1, GetEventCount("playerdied") do
        local victim = GetEvent("playerdied", i)
        if victim ~= nil then
            server.disableModdedTools(victim)
        end
    end
end

function server.tickRace(dt)
    local disconnectedTeams = {}
    for p in PlayersRemoved() do
        shared.playerInputDevice[p] = nil
        -- Release disconnected drivers before selecting replacements or processing checkpoints.
        for teamId, driverId in pairs(shared.designatedDriverTeam) do
            if driverId == p then
                shared.designatedDriverTeam[teamId] = nil
            end
        end
        for i = #shared.designatedDrivers, 1, -1 do
            if shared.designatedDrivers[i] == p then
                table.remove(shared.designatedDrivers, i)
            end
        end
        -- Remove departures early for solo assignment and weakest-link scoring before results.
        if (rallyIsSoloMode() or shared.individualTrack) and rallyHasTeamState() then
            for teamId = 1, teamCount do
                local players = teamsGetTeamPlayers(teamId)
                for i = #players, 1, -1 do
                    if players[i] == p then
                        table.remove(players, i)
                        disconnectedTeams[teamId] = true
                    end
                end
            end
        end
    end

    if shared.individualTrack and not shared.raceDone then
        -- Recalculate after all departures so simultaneous disconnects use the final roster.
        for teamId in pairs(disconnectedTeams) do
            local lowest = nil
            local players = teamsGetTeamPlayers(teamId)
            for i = 1, #players do
                local score = shared.individualscore[players[i]] or 0
                lowest = lowest == nil and score or math.min(lowest, score)
            end
            local score = lowest or 0
            if score ~= (shared.score[teamId] or 0) then
                shared.score[teamId] = score
                shared.teamCheckpointTime[teamId] = #players > 0 and GetTime() or nil
            end
        end
    end

    -- spawn ready room
    if not readyroomCreated then
        readyroomCreated = true

        local loc =FindLocation("readyroom",true)
        local t = GetLocationTransform(loc)
        readyroomEnts = Spawn("MOD/prefab/readyroom.xml", t, true)
    end

	if not server.initialized then
		server.initialized = true
		-- Initialize the ready room with team colors & team names
		PostEvent("InitReadyRoom", {
            rallyGetModeTeamColors(),
            rallyGetModeTeamNames()
        })
	end

    -- Saved tournament teams can load before the host applies this round's settings.
    -- Wait so weakest-link players get individual checkpoint state during setup.
    if not GetBool("mod.rally.settingsApplied") then return end

    --Setting up checkpoints for server and clients
    if hudGameIsSetup() and teamsIsSetup() then
        if not server.checkpointsInited then
            server.checkpoints = FindTriggers("checkpoint",true)
            server.checkpointsInited = true
        end
    end

    if not teamsIsSetup() then
        local savedTeams = rallyLoadTournamentSavedTeams()
        if savedTeams then
            rallyCompleteReadyRoom(savedTeams)
            return
        end

		-- lock in teams when the ready room is completed.
		c = GetEventCount("ReadyRoomCompleted")
		for i=1,c do
			local teams = GetEvent("ReadyRoomCompleted", i)
			rallyCompleteReadyRoom(teams)

            if rallyIsSoloMode() then
                saveTeams()
            end

            --spawnRespawnAllPlayers()
		end

		-- update teams while in ready room so that nameplates can show correct color
		c = GetEventCount("ReadyRoomUpdated")
		for i=1,c do
			local teams = GetEvent("ReadyRoomUpdated", i)
			teamsSetTeams(teams)

            for p in Players() do
                SetInt("savegame.mod.user."..GetPlayerName(p)..".team", teamsGetTeamId(p))
            end
		end

		return
	end
    
    rallyEnsureTeamState()

    for p in Players() do
        if not server.playersSetup[p] then
            server.playersSetup[p] = true

            server.spawnPlayer(p)
            shared.playerPowerup[p] = NONE
            shared.playerPowerupAmmo[p] = 0
            server.coolDownPowerUp[p] = 0

            local username = GetPlayerName(p)
            local knownIndividualScore = GetInt("level.rally.scores."..username)

            if teamsGetTeamId(p) == 0 then
                local knownTeam = GetInt("savegame.mod.user."..username..".team")
                local teams = rallyGetCurrentTeams()
                local assignedTeam = 0

                if rallyIsSoloMode() then
                    assignedTeam = rallyAssignSoloPlayer(teams, p, knownTeam)
                elseif knownTeam ~= 0 and knownTeam <= NORMAL_TEAM_COUNT then
                    teams[knownTeam][#teams[knownTeam] + 1] = p
                    assignedTeam = knownTeam
                else
                    local activeTeamCount = 0
                    local lowestPlayerCount = 99
                    local lowestTeamIndex = 1
                    for i=1, teamCount do
                        local t = teamsGetTeamPlayers(i)
                        if t then
                            if #t>0 then
                                activeTeamCount = activeTeamCount + 1
                            end
                        end
                    end

                    for i = 1, #teams do
                        if (#teams[i] > 0 or activeTeamCount == 1) and #teams[i] < lowestPlayerCount then
                            lowestPlayerCount = #teams[i]
                            lowestTeamIndex = i
                        end
                    end
                    teams[lowestTeamIndex][#teams[lowestTeamIndex] + 1] = p
                    assignedTeam = lowestTeamIndex
                end

                if shared.individualTrack then
                    knownIndividualScore = shared.score[assignedTeam] or knownIndividualScore
                end

                shared.individualscore[p] = knownIndividualScore

                teamsSetTeams(teams)
            end

            local teamId = teamsGetTeamId(p)
            if rallyIsSoloMode() and teamId > 0 then
                -- A vacant solo slot only keeps race progress for the same player name.
                if server.soloPlayerNames[teamId] ~= username then
                    shared.score[teamId] = 0
                    server.nextCheckpointIndex[teamId] = 1
                    shared.teamCheckpointTime[teamId] = nil
                end
                server.soloPlayerNames[teamId] = username
                knownIndividualScore = shared.score[teamId] or 0
                shared.individualCheckpointTime[p] = shared.teamCheckpointTime[teamId]
                SetInt("savegame.mod.user."..username..".team", teamId)
                SetInt("level.rally.scores."..username, knownIndividualScore)
            end
            ClientCall(p, "client.setTrackName", GetString("savegame.mod.trackName"))
            ClientCall(p, "client.initRoute")
            shared.score[teamId] = shared.score[teamId] or 0
            shared.individualscore[p] = knownIndividualScore

            if shared.individualTrack then
                server.nextCheckpointIndex[p] = server.nextCheckpointIndex[p] or 1
                ClientCall(p, "client.cpis", 1)
            else
                server.nextCheckpointIndex[teamId] = server.nextCheckpointIndex[teamId] or 1
                ClientCall(p, "client.cpis", server.nextCheckpointIndex[teamId])
            end
        end
	end

    -- Keep the ten-second fallback, but shorten the intro once all session members
    -- have arrived and completed player setup. The camera return runs before countdown.
    if shared.playersReady and not shared.raceStarted and not shared.countdownActive and not shared.introReturnActive then
        if server.raceIntroEndTime == nil then
            server.raceIntroEndTime = GetTime() + 10
        end
        if not server.playersArrived and rallySessionPlayersArrived(server.playersSetup) then
            server.raceIntroEndTime = math.min(server.raceIntroEndTime, GetTime() + 3)
            server.playersArrived = true
        end
        if GetTime() >= server.raceIntroEndTime then
            server.startRace()
        end
    end

    -- Return the intro camera to the local player before the countdown begins.
    if shared.introReturnActive then
        for p in Players() do
            DisablePlayerInput(p)
        end

        shared.introReturnTime = (shared.introReturnTime or 0) - dt
        if shared.introReturnTime <= 0 then
            server.startCountdown()
        end

        rallyTeamsTick(dt)
        return
    end

    -- Countdown handling (server-authoritative input lock + start)
    if shared.countdownActive then
        for p in Players() do
            DisablePlayerInput(p)
        end

        shared.countdownTime = (shared.countdownTime or 0) - dt
        if shared.countdownTime <= 0 then
            server.beginRacing()
        end

        rallyTeamsTick(dt)
        return
    end

    if not shared.raceStarted then
        for p in Players() do
            DisablePlayerInput(p)
        end
        rallyTeamsTick(dt)
        return
    end

    if shared.powerups then
        for i=1,#server.poweruptriggers do
            if not shared.activePowerupTriggers[i] then
                server.poweruptriggersCooldown[i] = server.poweruptriggersCooldown[i] - dt
                if server.poweruptriggersCooldown[i] < 0 then
                    shared.activePowerupTriggers[i] = true
                end
            end
        end

        for p in Players() do
            local pos = GetPlayerEyeTransform(p).pos
            local v = GetPlayerVehicle(p)
            for i=1,#server.poweruptriggers do
                if shared.activePowerupTriggers[i] then
                    if IsPointInTrigger(server.poweruptriggers[i], pos) and v > 0 then
                        server.poweruptriggersCooldown[i] = 10
                        if shared.playerPowerup[p] == NONE then
                            powerupToGet = math.random(1, 4)
                            
                            local myScore = shared.score[teamsGetTeamId(p)]
                            local isLowest = true
                            for _, score in pairs(shared.score) do
                                if score < myScore and score > 0 then
                                    isLowest = false
                                    break
                                end
                            end
                            --If you have the lowest score you get a 10% chance to get the engine failure powerup
                            if isLowest and math.random(1,10) == 1 then
                                powerupToGet = ENGINE_FAILURE
                            end

                            if powerupToGet == GUN then
                                server.activateGun(p)
                            end
                            if powerupToGet == CALTROP then
                                server.activateCaltrop(p)
                            end
                            if powerupToGet == BOOST then
                                server.activateBoost(p)
                            end
                            if powerupToGet == MINE then
                                server.activateMine(p)
                            end
                            if powerupToGet == ENGINE_FAILURE then
                                server.activateEngineFailure(p)
                            end

                            ClientCall(p, "client.puSnd")
                        else
                            ClientCall(p, "client.puSndAlt")
                        end
                        shared.activePowerupTriggers[i] = false
                    end
                end
            end
        end 
        
    end
    

    --setup designated drivers
    if shared.designatedDriver then
        for p in Players() do
            local team = teamsGetTeamId(p)
            
            if shared.designatedDriverTeam[team] == nil then
                local vehicle = GetPlayerVehicle(p)
                local isDriver = IsPlayerVehicleDriver(vehicle, p)
                if vehicle ~= 0 and isDriver then
                    shared.designatedDriverTeam[team] = p
                    shared.designatedDrivers[#shared.designatedDrivers+1] = p

                    local tid = teamsGetTeamId(p)
                    if server.designatedDriverFirstPick[team] == nil then
                        server.designatedDriverFirstPick[team] = false
                        server.nextCheckpointIndex[tid] = server.nextCheckpointIndex[tid] or 1
                    end

                    -- Driver changes should keep the team's authoritative checkpoint progress.
                    local checkpointIndex = server.nextCheckpointIndex[tid] or 1
                    server.nextCheckpointIndex[tid] = checkpointIndex

                    local teamList = teamsGetTeamPlayers(tid) or {}
                    for i = 1, #teamList do
                        ClientCall(teamList[i], "client.cpis", checkpointIndex)
                    end

                end
            end
        end
        
        local count = GetEventCount("playerdied")
        for i = 1, count do
            local victim, attacker, _, _, cause, _, _ = GetEvent("playerdied", i)

            if victim ~= nil then
                -- Remove victim as designated driver for their team
                for teamId, driverId in pairs(shared.designatedDriverTeam) do
                    if driverId == victim then                        
                        shared.designatedDriverTeam[teamId] = nil
                        break
                    end
                end

                -- Remove victim from designatedDrivers list
                for idx = #shared.designatedDrivers, 1, -1 do
                    if shared.designatedDrivers[idx] == victim then
                        table.remove(shared.designatedDrivers, idx)
                        break
                    end
                end
            end
        end
    end

    -- return if time is up
    if shared.time <= 0 then
        for p in Players() do
            DisablePlayerInput(p)
        end
        if not shared.raceDone then
            if shared.tournament then
                server.awardTournamentScore()
            end
        end
        shared.raceDone = true
        
        return
    end
    
    -- game mode logic
    if shared.designatedDriver then
        for i = 1, #shared.designatedDrivers do
            local p = shared.designatedDrivers[i]
            local pos = GetPlayerEyeTransform(p).pos
            local teamId = teamsGetTeamId(p)
            local clearedCheckpointIndex = server.nextCheckpointIndex[teamId]
            if IsPointInTrigger(server.checkpoints[clearedCheckpointIndex], pos) then
                local checkpointTime = GetTime()
                shared.score[teamId] = shared.score[teamId] + 1
                shared.individualscore[p] = shared.individualscore[p] + 1
                shared.teamCheckpointTime[teamId] = checkpointTime
                shared.individualCheckpointTime[p] = checkpointTime
                SetInt("level.rally.scores."..GetPlayerName(p),shared.individualscore[p])
                server.updateTeamLapTiming(teamId, clearedCheckpointIndex)
                server.nextCheckpoint(p)
            end
        end
    elseif shared.individualTrack then
        for p in Players() do
            local pos = GetPlayerEyeTransform(p).pos
            local clearedCheckpointIndex = server.nextCheckpointIndex[p]
            if IsPointInTrigger(server.checkpoints[clearedCheckpointIndex], pos) then
                local checkpointTime = GetTime()
                shared.individualscore[p] = shared.individualscore[p] + 1
                shared.individualCheckpointTime[p] = checkpointTime
                SetInt("level.rally.scores."..GetPlayerName(p),shared.individualscore[p])

                local lowest = 999999
                local teamId = teamsGetTeamId(p)
                local previousTeamScore = shared.score[teamId] or 0
                local teamList = teamsGetTeamPlayers(teamId)

                for i=1,#teamList do
                    local score = shared.individualscore[teamList[i]] or 0
                    if score < lowest then
                        lowest = score
                    end
                end
                if lowest == 999999 then 
                    lowest = 0 
                end
                shared.score[teamId] = lowest
                if lowest ~= previousTeamScore then
                    shared.teamCheckpointTime[teamId] = checkpointTime
                end
                --old accumelated scoring
                --shared.score[teamsGetTeamId(p)] = shared.score[teamsGetTeamId(p)] + 1
                
                server.updateIndividualLapTiming(p, clearedCheckpointIndex)
                server.nextCheckpoint(p)
            end
        end
    else
        for p in Players() do
            local pos = GetPlayerEyeTransform(p).pos
            local teamId = teamsGetTeamId(p)
            local clearedCheckpointIndex = server.nextCheckpointIndex[teamId]
            if IsPointInTrigger(server.checkpoints[clearedCheckpointIndex], pos) then
                local checkpointTime = GetTime()
                shared.score[teamId] = shared.score[teamId] + 1
                shared.individualscore[p] = shared.individualscore[p] + 1
                shared.teamCheckpointTime[teamId] = checkpointTime
                shared.individualCheckpointTime[p] = checkpointTime
                SetInt("level.rally.scores."..GetPlayerName(p),shared.individualscore[p])
                if rallyUseIndividualLapTiming() then
                    server.updateIndividualLapTiming(p, clearedCheckpointIndex)
                else
                    server.updateTeamLapTiming(teamId, clearedCheckpointIndex)
                end
                server.nextCheckpoint(p)
            end
        end
    end   

    shared.time = shared.time - dt
    --the event log is the death info in the top right corner of the screen.
	
    rallyTeamsTick(dt)
    eventlogTick(dt)
    statsTick()

    local respawnGroups = {}
    for p in Players() do
        local pos = GetPlayerEyeTransform(p).pos
        if IsPointInTrigger(server.respawnTrigger, pos) then
            respawnGroups[p] = 2
        else
            respawnGroups[p] = 1
        end
    end

    spawnTick(dt, respawnGroups)
    if GetFloat("savegame.mod.settings.tools") ~= 6 then
        --Only tick tools if sool setting isn't "None"
        toolsTick(dt)
    end

    if shared.powerups then
        server.powerup(dt)
    end
end

function server.activateGun(p)
    shared.playerPowerup[p] = GUN
    shared.playerPowerupAmmo[p] = GUN_AMMO
    server.coolDownPowerUp[p] = 0
end
function server.activateCaltrop(p)
    shared.playerPowerup[p] = CALTROP
    shared.playerPowerupAmmo[p] = CALTROP_AMMO
    server.coolDownPowerUp[p] = 0
end
function server.activateBoost(p)
    shared.playerPowerup[p] = BOOST
    shared.playerPowerupAmmo[p] = BOOST_AMMO
    server.coolDownPowerUp[p] = 0
end
function server.activateMine(p)
    shared.playerPowerup[p] = MINE
    shared.playerPowerupAmmo[p] = MINE_AMMO
    server.coolDownPowerUp[p] = 0
end

function server.activateEngineFailure(p)
    shared.playerPowerup[p] = ENGINE_FAILURE
    shared.playerPowerupAmmo[p] = ENGINE_FAILURE_AMMO
    server.coolDownPowerUp[p] = 0
end

function client.puSnd()
    local pos = GetPlayerTransform(GetLocalPlayer()).pos
    PlaySound(powerUpSnd, pos)
end
function client.puSndAlt()
    local pos = GetPlayerTransform(GetLocalPlayer()).pos
    PlaySound(powerUpSndAlt, pos)
end

local function getVehicleFrontAnchor(v)
    local t = GetVehicleTransform(v)
    local rayFrom = TransformToParentPoint(t, Vec(0, 1, -8))
    local rayTo = TransformToParentPoint(t, Vec(0, 1, 0))
    local ray = VecSub(rayTo, rayFrom)
    local rayLen = VecLength(ray)
    if rayLen <= 0 then
        return nil
    end

    local rayDir = VecScale(ray, 1 / rayLen)
    local hit, dist, normal, shape = QueryRaycast(rayFrom, rayDir, rayLen + 2)
    if hit and shape ~= 0 then
        local body = GetShapeBody(shape)
        if body ~= 0 and GetBodyVehicle(body) == v then
            return VecAdd(rayFrom, VecScale(rayDir, dist + 0.1))
        end
    end

    return nil
end

local function getVehicleBackAnchor(v)
    local t = GetVehicleTransform(v)
    local rayFrom = TransformToParentPoint(t, Vec(0, 1, 8))
    local rayTo = TransformToParentPoint(t, Vec(0, 1, 0))
    local ray = VecSub(rayTo, rayFrom)
    local rayLen = VecLength(ray)
    if rayLen <= 0 then
        return nil
    end

    local rayDir = VecScale(ray, 1 / rayLen)
    local hit, dist, normal, shape = QueryRaycast(rayFrom, rayDir, rayLen + 2)
    if hit and shape ~= 0 then
        local body = GetShapeBody(shape)
        if body ~= 0 and GetBodyVehicle(body) == v then
            return VecAdd(rayFrom, VecScale(rayDir, dist + 0.1))
        end
    end

    return nil
end

local function getVehicleDistanceFromGround(v, maxDist)
    if v == 0 or not IsHandleValid(v) then
        return nil
    end

    local vehicleTransform = GetVehicleTransform(v)
    local rayFrom = vehicleTransform.pos
    local rayDir = Vec(0, -1, 0)
    QueryRejectVehicle(v)

    local hit, dist = QueryRaycast(rayFrom, rayDir, maxDist or 30.0)
    if hit then
        return dist
    end

    return maxDist or 30.0
end


function server.updateInputDevice(device, playerId)
    shared.playerInputDevice[playerId] = device
end

function client.updateInputDevice()
    local device = LastInputDevice()
    if device ~= client.lastInputDevice then
        client.lastInputDevice = device
        ServerCall("server.updateInputDevice", device, GetLocalPlayer())
    end
end

function server.powerup(dt)
    for p in Players() do
        local v = GetPlayerVehicle(p)
        if v ~= 0 and IsPlayerVehicleDriver(v,p) then
            
            RemoveTag(v, "CustomVehicleAction")
            RemoveTag(v, "CustomVehicleActionKey")

            if shared.playerPowerup[p] == CALTROP then
                SetTag(v, "CustomVehicleAction", "loc@MRALLY_ACTION_DROP_CALTROP")
            end
            if shared.playerPowerup[p] == MINE then
                SetTag(v, "CustomVehicleAction", "loc@MRALLY_ACTION_DROP_MINE")
            end
            if shared.playerPowerup[p] == ENGINE_FAILURE then
                SetTag(v, "CustomVehicleAction", "loc@MRALLY_ACTION_ENGINE_FAILURE")
            end
            if shared.playerPowerup[p] == GUN then
                SetTag(v, "CustomVehicleAction", "loc@MRALLY_ACTION_SHOOT")
            end
            if shared.playerPowerup[p] == BOOST then
                SetTag(v, "CustomVehicleAction", "loc@MRALLY_ACTION_BOOST")
            end

            local isGamepad = shared.playerInputDevice[p] == UI_DEVICE_GAMEPAD
            if not isGamepad then
                SetTag(v, "CustomVehicleActionKey", "lmb")
            end


            if server.coolDownPowerUp[p] > 0 then
                server.coolDownPowerUp[p] = server.coolDownPowerUp[p] - dt
            else
                local l = GetVehicleVitalTransforms(v)
                --DebugWatch("vital",l)
                local parent = TransformToParentTransform(GetVehicleTransform(v),l[0])
                --DebugWatch("parent",parent)
                --DebugCross(parent.pos)

                local b = GetVehicleBody(v)
                local t = GetVehicleTransform(v)

                local localUp = Vec(0, 3, 0)
                local up = TransformToParentVec(t, localUp)
                up = VecAdd(t.pos ,up)
                --DebugCross(up, 0,0,1)
                --DebugWatch("t.pos", t.pos)
                
                local localBack = Vec(0, 1, 3)
                local back = TransformToParentVec(t, localBack)
                back = VecAdd(t.pos ,back)
                --DebugCross(back, 1,0,0)

                local localFront = Vec(0, 1, -3)
                local front = TransformToParentVec(t, localFront)
                front = VecAdd(t.pos ,front)
                --DebugCross(front, 0,1,0)

                --hit, dist, normal, shape = QueryRaycast(front, Vec(0, 0, 2), 20)

                local direction = VecSub(front,VecAdd(Vec(0,1,0),t.pos))
                
                direction = VecNormalize(direction)

                --caltrop
                if (InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad)) and shared.playerPowerup[p] == CALTROP then
                    server.coolDownPowerUp[p] = 0.2
                    shared.playerPowerupAmmo[p] = shared.playerPowerupAmmo[p] - 1

                    -- Drop a short line of caltrops behind the vehicle in local space.
                    for i = 0, 2 do
                        local dropPos = TransformToParentPoint(t, Vec(-2 + i * 2, 1, 3.5))
                        Spawn("MOD/prefab/powerup/caltrop.xml", Transform(dropPos))
                    end
                end
                --mine
                if (InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad))  and shared.playerPowerup[p] == MINE then
                    server.coolDownPowerUp[p] = 0.2
                    shared.playerPowerupAmmo[p] = shared.playerPowerupAmmo[p] - 1

                    -- Drop a short line of mines behind the vehicle in local space.
                    for i = 0, 2 do
                        local dropPos = TransformToParentPoint(t, Vec(-2 + i * 2, 1, 3.5))
                        local entities = Spawn("MOD/prefab/powerup/mine.xml", Transform(dropPos))
                        local fanOffset = (i - 1) * 0.55
                        local localLaunchDir = VecNormalize(Vec(fanOffset, 0, 1))
                        local backwardFanDir = VecNormalize(TransformToParentVec(t, localLaunchDir))
                        local mineLaunchVel = VecAdd(VecScale(backwardFanDir, 3), Vec(0, 1.2, 0))

                        for j = 1, #entities do
                            if GetEntityType(entities[j]) == "body" then
                                local mineBody = entities[j]
                                local mineVel = GetBodyVelocity(mineBody)
                                SetBodyVelocity(mineBody, VecAdd(mineVel, mineLaunchVel))
                                local angVel = Vec(20,40,10)
	                            SetBodyAngularVelocity(mineBody, angVel)
                            end
                        end
                    end
                end
                --engine failure for others
                if (InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad))  and shared.playerPowerup[p] == ENGINE_FAILURE then
                    server.coolDownPowerUp[p] = 1
                    shared.playerPowerupAmmo[p] = shared.playerPowerupAmmo[p] - 1

                    ClientCall(0,"client.banner","loc@MRALLY_ENGINE_FAILURE", {0.55, 0.05, 0.08, 1.0})

                    for other in Players() do
                        local other_v = GetPlayerVehicle(other)
                        if other_v  ~= 0 and other ~= p and v ~= other_v then
                            SetTag(other_v, "customhealth")
                            SetVehicleHealth(other_v , 0.0)
                            
                            
                            Explosion(TransformToParentTransform(GetVehicleTransform(other_v),GetVehicleVitalTransforms(other_v)[1]).pos, 0.2)
                        end
                    end
                end
                
                --gun
                if (InputDown("usetool",p) or (InputDown("vehicleaction",p) and isGamepad))   and shared.playerPowerup[p] == GUN then
                    server.coolDownPowerUp[p] = 0.1
                    shared.playerPowerupAmmo[p] = shared.playerPowerupAmmo[p] - 1
                    Shoot(front, direction, "bullet", 1, 100, p)
                end
                --speed boost
                if (InputDown("usetool",p) or (InputDown("vehicleaction",p) and isGamepad))   and shared.playerPowerup[p] == BOOST then
                    shared.playerPowerupAmmo[p] = shared.playerPowerupAmmo[p] - (dt * 1.5)
                    local d = TransformToParentVec(t, Vec(0, 0, 1))
                    local vel = GetBodyVelocity(b)
                    vel = VecAdd(vel, VecScale(d, -6 * dt))
                    SetBodyVelocity(b, vel)
                end
            end
        end

        if shared.playerPowerupAmmo[p] <= 0 then
            shared.playerPowerup[p] = NONE
            RemoveTag(v, "CustomVehicleAction")
            RemoveTag(v, "CustomVehicleActionKey")
        end
    end
end
function client.powerup(dt)
    for p in Players() do
        local v = GetPlayerVehicle(p)
        if v ~= 0  and IsPlayerVehicleDriver(v,p) then
            local activePowerup = shared.playerPowerup[p]
            
            
            local isLocalPlayer = IsPlayerLocal(p)
            if isLocalPlayer then
                local sharedPowerup = shared.playerPowerup[p] or NONE
                local sharedAmmo = shared.playerPowerupAmmo[p] or 0

                if client.playerPowerup[p] == nil then
                    client.playerPowerup[p] = sharedPowerup
                    client.playerPowerupAmmo[p] = sharedAmmo
                end

                -- Sync gains/switches immediately, but let local ammo handle depletion
                -- so a server-side NONE cannot suppress the final use's sound/effects.
                if sharedPowerup ~= NONE and sharedPowerup ~= client.lastSharedPowerup[p] then
                    client.playerPowerup[p] = sharedPowerup
                    client.playerPowerupAmmo[p] = sharedAmmo
                elseif sharedPowerup ~= NONE and sharedAmmo > (client.lastSharedPowerupAmmo[p] or -1) then
                    -- A same-type refill must also restore a locally depleted powerup.
                    client.playerPowerup[p] = sharedPowerup
                    client.playerPowerupAmmo[p] = sharedAmmo
                end

                client.lastSharedPowerup[p] = sharedPowerup
                client.lastSharedPowerupAmmo[p] = sharedAmmo
            end

            
            if isLocalPlayer then
                activePowerup = client.playerPowerup[p] or NONE
            end

            if (client.coolDownPowerUp[p] or 0) > 0 then
                client.coolDownPowerUp[p] = client.coolDownPowerUp[p] - dt
            else

                local b = GetVehicleBody(v)
                local t = GetVehicleTransform(v)

                local localUp = Vec(0, 3, 0)
                local up = TransformToParentVec(t, localUp)
                up = VecAdd(t.pos ,up)
                
                local localBack = Vec(0, 1, 3)
                local back = TransformToParentVec(t, localBack)
                back = VecAdd(t.pos ,back)
                local localFront = Vec(0, 1, -3)
                local front = TransformToParentVec(t, localFront)
                front = VecAdd(t.pos ,front)
            
                local direction = VecSub(front,VecAdd(Vec(0,1,0),t.pos))
                
                direction = VecNormalize(direction)

               
                local device = shared.playerInputDevice[p]
                if isLocalPlayer then
                    device = LastInputDevice()
                end
                local isGamepad = device == UI_DEVICE_GAMEPAD

                if (InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad)) and activePowerup == CALTROP then
                    client.coolDownPowerUp[p] = 0.2
                    if isLocalPlayer then
                        client.playerPowerupAmmo[p] = (client.playerPowerupAmmo[p] or 0) - 1
                    end
                    ParticleReset()
                    ParticleType("smoke")
                    ParticleDrag(0)
                    ParticleGravity(-2, -4)
                    ParticleColor(1, 1, 1)
                    ParticleAlpha(0.5, 0.0, "linear", 0.05)
                    ParticleRadius(0.7, 0.02)
                    ParticleCollide(0, 1)
                    SpawnParticle(front, VecScale(direction,0.3), 5)
                    
                    PlaySound(metalHitSnd, back)                
                end
                if(InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad)) and activePowerup == MINE then
                    client.coolDownPowerUp[p] = 0.2
                    if isLocalPlayer then
                        client.playerPowerupAmmo[p] = (client.playerPowerupAmmo[p] or 0) - 1
                    end
                    ParticleReset()
                    ParticleType("smoke")
                    ParticleDrag(0)
                    ParticleGravity(-2, -4)
                    ParticleColor(1, 1, 1)
                    ParticleAlpha(0.5, 0.0, "linear", 0.05)
                    ParticleRadius(0.7, 0.02)
                    ParticleCollide(0, 1)
                    SpawnParticle(front, VecScale(direction,0.3), 5)
                    
                    PlaySound(metalHitSnd, back)                
                end
                
                --engine failure for others
                if (InputPressed("usetool",p) or (InputPressed("vehicleaction",p) and isGamepad)) and activePowerup == ENGINE_FAILURE then
                    client.coolDownPowerUp[p] = 1
                    if isLocalPlayer then
                        client.playerPowerupAmmo[p] = (client.playerPowerupAmmo[p] or 0) - 1
                    end
                    for other in Players() do
                        local other_v = GetPlayerVehicle(other)
                        if other_v  ~= 0 and other ~= p then
                            local other_t = GetVehicleTransform(other_v)                        
                            PlaySound(tractorTurnoffSnd, other_t.pos)
                        end
                    end
                end
                
                if (InputDown("usetool",p) or (InputDown("vehicleaction",p) and isGamepad))  and activePowerup == GUN then
                    client.coolDownPowerUp[p] = 0.1
                    if isLocalPlayer then
                        client.playerPowerupAmmo[p] = (client.playerPowerupAmmo[p] or 0) - 1
                    end
                    PlaySound(shootSnd, front)
                    ParticleReset()
                    ParticleType("smoke")
                    ParticleDrag(0)
                    ParticleGravity(-2, -4)
                    ParticleColor(1, 1, 1)
                    ParticleAlpha(0.5, 0.0, "linear", 0.05)
                    ParticleRadius(0.3, 0.02)
                    ParticleCollide(0, 1)
                    SpawnParticle(front, VecScale(direction,0.3), 5)
                    PointLight(front,1,1,1,math.random()+3)
                end

                if (InputDown("usetool",p) or (InputDown("vehicleaction",p) and isGamepad)) and activePowerup == BOOST then
                    if isLocalPlayer then
                        client.playerPowerupAmmo[p] = (client.playerPowerupAmmo[p] or 0) - (dt * 1.5)
                    end
                    
                    local d = TransformToParentVec(t, Vec(0, 0, 1))
                    local vel = GetBodyVelocity(b)
			        vel = VecAdd(vel, VecScale(d, -6 * dt))

                    --Engaged particle effects
                    local pvel = VecScale(vel, 0.7)
                    local exhausts = GetVehicleExhaustTransforms(v)
                    for i = 1, #exhausts do
                        local exhaust = TransformToParentTransform(t, exhausts[i])
                        local po = exhaust.pos
                        local exhaustDirection = TransformToParentVec(exhaust, Vec(0, 0, 1))

                        local size = 1.0
                        ParticleReset()
                        ParticleType("fire")
                        ParticleDrag(0.001)
                        ParticleGravity(0, 1)
                        ParticleColor(1, 0.9, 0.8, 1, 0.5, 0.4)
                        ParticleAlpha(0.5, 0.0)
                        ParticleRadius(size * 0.1, size)
                        ParticleEmissive(10, 0)
                        SpawnParticle(po, VecAdd(pvel, VecScale(exhaustDirection, 2)), 0.5)

                        size = 1.0
                        ParticleReset()
                        ParticleType("smoke")
                        ParticleDrag(0)
                        ParticleGravity(-2, -4)
                        ParticleColor(1, 1, 1)
                        ParticleAlpha(0.5, 0.0, "linear", 0.05)
                        ParticleRadius(0.5 * size, size)
                        ParticleCollide(0, 1)
                        SpawnParticle(po, VecAdd(pvel, VecScale(exhaustDirection, 5)), 3.0)

                        size = 1.5
                        ParticleReset()
                        ParticleType("darksmoke")
                        ParticleDrag(0.001)
                        ParticleGravity(0, -1)
                        ParticleColor(0, 0, 0)
                        ParticleAlpha(0.5, 0.0, "linear", 0.05)
                        ParticleRadius(0.5 * size, size)
                        ParticleCollide(0, 1)
                        SpawnParticle(po, VecAdd(pvel, VecScale(exhaustDirection, 10)), 1.0)
                    end
                    
                    --Play sound
                    PlayLoop(boostSnd, t.pos, 0.75)
                end

                if isLocalPlayer and activePowerup ~= NONE and (client.playerPowerupAmmo[p] or 0) <= 0 then
                    client.playerPowerupAmmo[p] = 0
                    client.playerPowerup[p] = NONE
                end
            end
        end
    end
end

function client.banner(text, color)
    hudShowBanner(text, color)
end

function server.nextCheckpoint(player)
    
    if shared.individualTrack then
        local cpi = server.nextCheckpointIndex[player] + 1
        if cpi > #server.checkpoints then
            cpi = 1
        end
        server.nextCheckpointIndex[player] = cpi
        ClientCall(player, "client.cpi", cpi)
    else
        local cpi = server.nextCheckpointIndex[teamsGetTeamId(player)] + 1
        if cpi > #server.checkpoints then
            cpi = 1
        end

        server.nextCheckpointIndex[teamsGetTeamId(player)] = cpi

        teamList = teamsGetTeamPlayers(teamsGetTeamId(player))

        for i=1,#teamList do
            ClientCall(teamList[i], "client.cpi", cpi)
        end
    end
end

function drawDebugLinesBetweenTriggers(triggers)
    for i = 1, #triggers - 1 do
        local trigger1 = triggers[i]
        local trigger2 = triggers[i + 1]

        -- Get the positions of the triggers
        local pos1 = GetTriggerTransform(trigger1).pos
        local pos2 = GetTriggerTransform(trigger2).pos

        -- Draw a line between the triggers
        DebugLine(pos1, pos2, 1, 1, 1, 1)
    end
end

client.nextCheckpointIndex = 1
--Set Checkpoint Index
function client.cpi(index)
    silent = silent or false
    local previousCheckpointIndex = client.nextCheckpointIndex
    client.nextCheckpointIndex = index
    client.updateLapTiming(previousCheckpointIndex, index)
    PlaySound(client.scoreSound, GetPlayerPos(), 1)
    checkPointParticles(VecSub(GetPlayerPos(),Vec(0,1,0)))
end
--Set Checkpoint Index silent, without sound effect
function client.cpis(index)
    silent = silent or false
    client.nextCheckpointIndex = index 
end

client.checkpoionts = {}
function client.init()
    flag = LoadSprite("MOD/gfx/flag.png")
    checkpointArrow = LoadSprite("MOD/gfx/groundcompass.png")
    powerupsprite = LoadSprite("MOD/gfx/powerup.png")
    
    shootSnd = LoadSound("tools/gun0.ogg")
    metalHitSnd = LoadSound("metal/hit-l0.ogg")

    powerUpSnd = LoadSound("tool_pickup.ogg")
    powerUpSndAlt = LoadSound("glass/hit-s0.ogg")

    smallExplosionSnd = LoadSound("explosion/s0.ogg")
    tractorTurnoffSnd = LoadSound("vehicle/tractor-turnoff.ogg")

    
	boostSnd = LoadLoop("MOD/data/snd/rocket.ogg")

    client.scoreSound = LoadSound("pickup.ogg")

    client.poweruptriggers = FindTriggers("poweruptrigger",true)

end

function client.initRoute()
    --Find all checkpoints
    client.checkpoints = FindTriggers("checkpoint",true)
    client.resetLapTiming()
end

local settings = {
    {
        title = "",
        items = {
            {
                key    = "savegame.mod.settings.time",
                label  = "loc@MRALLY_TIME",
                info   = "loc@MRALLY_SETTINGS_TIME_INFO",
                min = 1*60,
                max = 30*60,
                step = 60,
                default = 3*60
            },
            {
                key    = "savegame.mod.settings.tools",
                label  = "loc@MRALLY_TOOL_SPAWN",
                info   = "loc@MRALLY_SETTINGS_TOOL_SPAWN_INFO",
                default = 1,
                options = {
                    { label = "loc@MRALLY_TOOLS_DEFAULT", value = 1 },
                    { label = "loc@MRALLY_TOOLS_NONE", value = 6 }
                }
            },
            {
                key    = "savegame.mod.settings.checkpointlogic",
                label  = "loc@MRALLY_MODE",
                info   = "loc@MRALLY_SETTINGS_MODE_INFO",
                default = CHECKPOINT_LOGIC_TEAM,
                options = {
                    { label = "loc@MRALLY_MODE_TEAM", value = CHECKPOINT_LOGIC_TEAM },
                    { label = "loc@MRALLY_MODE_DESIGNATED_DRIVER", value = CHECKPOINT_LOGIC_DESIGNATED_DRIVER },
                    { label = "loc@MRALLY_MODE_WEAKEST_LINK", value = CHECKPOINT_LOGIC_WEAKEST_LINK },
                    { label = "loc@MRALLY_MODE_SOLO", value = CHECKPOINT_LOGIC_SOLO }
                }
            },
            {
                key    = "savegame.mod.settings.powerups",
                label  = "loc@MRALLY_POWERUPS",
                info   = "loc@MRALLY_SETTINGS_POWERUPS_INFO",
                default = 1,
                options = {
                    { label = "loc@MRALLY_OFF", value = 1 },
                    { label = "loc@MRALLY_ON", value = 2 },
                }
            }
        }
    }
}

initial_fov = 90
mid_fov = 100
high_fov = 110
highest_fov = 120

fov = 90
shake = 0

headbob_options = 100 --options.input.headbob


introCamSplineResolution = 28
introOrbitRadius = 35.0
introOrbitHeight = 12.0
introOrbitTargetHeight = 2.0
introOrbitTargetOffset = 10.0
introOrbitTargetMode = "firstCheckpoint" -- "firstCheckpoint" or "nearPlayer"
introOrbitSpeedDeg = 8.0
introOrbitSlowdownAmount = 0.75


local function introCamSmootherStep(t)
    t = clamp(t, 0.0, 1.0)
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
end


local function introCamBSpline(p0, p1, p2, p3, t)
    local t2 = t * t
    local t3 = t2 * t
    local w0 = (1.0 - 3.0 * t + 3.0 * t2 - t3) / 6.0
    local w1 = (4.0 - 6.0 * t2 + 3.0 * t3) / 6.0
    local w2 = (1.0 + 3.0 * t + 3.0 * t2 - 3.0 * t3) / 6.0
    local w3 = t3 / 6.0

    return Vec(
        p0[1] * w0 + p1[1] * w1 + p2[1] * w2 + p3[1] * w3,
        p0[2] * w0 + p1[2] * w1 + p2[2] * w2 + p3[2] * w3,
        p0[3] * w0 + p1[3] * w1 + p2[3] * w2 + p3[3] * w3
    )
end

local function introCamEvalByParam(path, g)
    if not path or path.segCount <= 0 then
        return nil
    end

    local segCount = path.segCount
    local gg = clamp(g, 0.0, segCount)

    local seg = math.floor(gg) + 1
    local u = gg - math.floor(gg)
    if seg > segCount then
        seg = segCount
        u = 1.0
    end

    return introCamBSpline(
        path.points[seg],
        path.points[seg + 1],
        path.points[seg + 2],
        path.points[seg + 3],
        u
    )
end

local function introCamBuildSplinePath(points)
    if #points < 2 then
        return nil
    end

    local pathPoints = {points[1], points[1]}
    for i = 1, #points do
        pathPoints[#pathPoints + 1] = points[i]
    end
    pathPoints[#pathPoints + 1] = points[#points]
    pathPoints[#pathPoints + 1] = points[#points]

    local path = {
        points = pathPoints,
        segCount = #pathPoints - 3,
        samples = {},
        totalLen = 0
    }

    if path.segCount <= 0 then
        return nil
    end

    path.samples[#path.samples + 1] = {dist = 0, g = 0}
    local prevPos = introCamEvalByParam(path, 0)
    local stepsPerSeg = math.max(4, introCamSplineResolution or 12)

    for seg = 1, path.segCount do
        for s = 1, stepsPerSeg do
            local u = s / stepsPerSeg
            local g = (seg - 1) + u
            local pos = introCamEvalByParam(path, g)
            path.totalLen = path.totalLen + VecLength(VecSub(pos, prevPos))
            path.samples[#path.samples + 1] = {dist = path.totalLen, g = g}
            prevPos = pos
        end
    end

    if path.totalLen <= 0 then
        return nil
    end
    return path
end

local function introCamSamplePos(path, distance)
    if not path or path.totalLen <= 0 then
        return nil
    end

    local d = clamp(distance, 0.0, path.totalLen)

    local samples = path.samples
    local a = samples[1]
    local b = samples[#samples]
    for i = 2, #samples do
        if d <= samples[i].dist then
            a = samples[i - 1]
            b = samples[i]
            break
        end
    end

    local span = b.dist - a.dist
    local t = 0
    if span > 0 then
        t = (d - a.dist) / span
    end
    t = clamp(t, 0.0, 1.0)

    local g = a.g + (b.g - a.g) * t
    return introCamEvalByParam(path, g)
end

function client.updateIntroCamera(dt, speedScale)
    speedScale = speedScale or 1.0

    if client._introCam == nil then
        local playerPos = GetPlayerTransform(GetLocalPlayer()).pos
        local checkpointIndex = introOrbitTargetMode == "firstCheckpoint" and 1 or (client.nextCheckpointIndex or 1)
        local checkpoint = client.checkpoints and client.checkpoints[checkpointIndex]
        local referencePos = Vec(0, playerPos[2], 0)
        if checkpoint then
            referencePos = GetTriggerTransform(checkpoint).pos
        end

        local target
        if introOrbitTargetMode == "firstCheckpoint" then
            target = VecCopy(referencePos)
        else
            local toReference = VecSub(referencePos, playerPos)
            toReference[2] = 0
            local referenceDistance = VecLength(toReference)
            target = VecCopy(playerPos)
            if referenceDistance > 0.001 then
                local targetOffset = math.min(introOrbitTargetOffset, referenceDistance * 0.5)
                target = VecAdd(target, VecScale(toReference, targetOffset / referenceDistance))
            end
        end
        target = VecAdd(target, Vec(0, introOrbitTargetHeight, 0))

        client._introCam = {
            time = 0,
            startAngle = math.random() * math.pi * 2.0,
            target = target
        }
    end

    local orbit = client._introCam
    orbit.time = orbit.time + dt * speedScale

    local angle = orbit.startAngle + math.rad(introOrbitSpeedDeg) * orbit.time
    local orbitPos = VecAdd(orbit.target, Vec(
        math.sin(angle) * introOrbitRadius,
        introOrbitHeight,
        math.cos(angle) * introOrbitRadius
    ))
    local orbitRot = QuatLookAt(orbitPos, orbit.target)

    return Transform(orbitPos, orbitRot)
end

function client.updateIntroReturnCamera(dt)
    -- Pitch eases down to pitchPeak, then eases back to zero at pitchEnd.
    local pitchDownDegrees = -25.0
    local pitchPeak = 0.45
    local pitchEnd = 0.9
    local endCorrectionStart = 0.7
    local p1HeightPerMeter = 0.3
    local p2HeightPerMeter = 0.075

    if client._introReturn == nil then
        local startCam = GetCameraTransform()
        local targetDirection = VecSub(GetPlayerTransform(GetLocalPlayer()).pos, startCam.pos)
        local targetDirectionHorizontal = VecNormalize(Vec(targetDirection[1], 0, targetDirection[3]))
        local targetRight = VecNormalize(VecCross(Vec(0, 1, 0), targetDirectionHorizontal))

        local playerCam = GetPlayerCameraTransform(GetLocalPlayer())
        local playerDirection = TransformToParentVec(playerCam, Vec(0, 0, -1))
        local playerDirectionHorizontal = VecNormalize(Vec(playerDirection[1], 0, playerDirection[3]))
        local playerRight = VecNormalize(VecCross(Vec(0, 1, 0), playerDirectionHorizontal))
        local returnDistance = VecLength(VecSub(playerCam.pos, startCam.pos))
        local p1Height = clamp(returnDistance * p1HeightPerMeter, 2.0, 10.0)
        local p2Height = clamp(returnDistance * p2HeightPerMeter, 0.5, 5.0)

        local p0 = startCam.pos
        local p1 = VecAdd(VecAdd(VecAdd(startCam.pos, VecScale(targetDirection, 0.5)), Vec(0, p1Height, 0)), VecScale(targetRight, 10))
        local p2 = VecAdd(VecAdd(playerCam.pos, VecScale(playerRight, 4)), VecScale(playerDirectionHorizontal, 2))
        p2 = VecAdd(p2, Vec(0, p2Height, 0))

        local points = {
            p0,
            p1,
            p2,
            playerCam.pos
        }

        client._introReturn = {
            total = math.max(shared.introReturnTime or shared.introReturnTotal or 2, 0.001),
            elapsed = 0,
            startCam = startCam,
            endCam = playerCam,
            path = introCamBuildSplinePath(points),
            pitchDownDegrees = pitchDownDegrees,
            pitchPeak = pitchPeak,
            pitchEnd = pitchEnd,
            endCorrectionStart = endCorrectionStart
        }
    else
        client._introReturn.elapsed = client._introReturn.elapsed + dt
    end

    local introReturn = client._introReturn
    local playerCam = GetPlayerCameraTransform(GetLocalPlayer())

    local progress = clamp(introReturn.elapsed / introReturn.total, 0.0, 1.0)
    local t = introCamSmootherStep(progress)

    local camPos = nil
    if introReturn.path then
        camPos = introCamSamplePos(introReturn.path, introReturn.path.totalLen * t)
    else
        camPos = VecLerp(introReturn.startCam.pos, playerCam.pos, t)
    end

    -- Translate the existing curve to compensate for player-camera drift.
    local correctionDuration = math.max(1.0 - introReturn.endCorrectionStart, 0.001)
    local correctionT = introCamSmootherStep((progress - introReturn.endCorrectionStart) / correctionDuration)
    local endOffset = VecSub(playerCam.pos, introReturn.endCam.pos)
    camPos = VecAdd(camPos, VecScale(endOffset, correctionT))

    local baseRot = QuatSlerp(introReturn.startCam.rot, playerCam.rot, t)
    local pitchWeight
    if progress <= introReturn.pitchPeak then
        pitchWeight = introCamSmootherStep(progress / math.max(introReturn.pitchPeak, 0.001))
    else
        local pitchOutDuration = math.max(introReturn.pitchEnd - introReturn.pitchPeak, 0.001)
        local pitchOut = introCamSmootherStep((progress - introReturn.pitchPeak) / pitchOutDuration)
        pitchWeight = 1.0 - pitchOut
    end
    local pitchRot = QuatEuler(introReturn.pitchDownDegrees * pitchWeight, 0, 0)
    local camRot = QuatRotateQuat(baseRot, pitchRot)

    return Transform(camPos, camRot)
end

function client.updateIntroCameraSlowdown(dt)
    local slowdownDuration = shared.introSlowdownTotal or 2.0
    -- Late clients must not restart the orbit blend within the remaining return time.
    client._introSlowdown = client._introSlowdown or {
        elapsed = math.max(0, (shared.introReturnTotal or slowdownDuration)
            - (shared.introReturnTime or shared.introReturnTotal or slowdownDuration))
    }

    local slowdown = client._introSlowdown
    if slowdown.elapsed >= slowdownDuration then
        return client.updateIntroReturnCamera(dt)
    end

    local slowdownT = introCamSmootherStep(slowdown.elapsed / slowdownDuration)
    local orbitSpeedScale = 1.0 - slowdownT * introOrbitSlowdownAmount
    local introTransform = client.updateIntroCamera(dt, orbitSpeedScale)
    local returnTransform = client.updateIntroReturnCamera(dt)
    slowdown.elapsed = slowdown.elapsed + dt

    return Transform(
        VecLerp(introTransform.pos, returnTransform.pos, slowdownT),
        QuatSlerp(introTransform.rot, returnTransform.rot, slowdownT)
    )
end

function client.tick(dt)
    for p in PlayersRemoved() do
        client.coolDownPowerUp[p] = nil
    end
    client.updateInputDevice()
    client.updateSettingsDescription()
    hudTick(dt)
    client.tickLapTimerHUD()

    if client.checkpoints == nil then return end

    if not shared.raceStarted then
        local introCameraActive = not shared.introReturnActive and not shared.countdownActive
        local cameraTransform

        if introCameraActive then
            cameraTransform = client.updateIntroCamera(dt)
        elseif shared.introReturnActive then
            cameraTransform = client.updateIntroCameraSlowdown(dt)
        elseif shared.countdownActive then
            cameraTransform = GetPlayerCameraTransform(GetLocalPlayer())
        end

        if not shared.introReturnActive then
            client._introReturn = nil
            client._introSlowdown = nil
        end

        if cameraTransform then
            SetCameraTransform(cameraTransform)
        end
        return
    end

    client._introCam = nil
    client._introReturn = nil
    client._introSlowdown = nil

    initial_fov = GetInt("options.gfx.fov")
    local v = GetPlayerVehicle(0)

    local targetMusicLowPass = 0
    if v ~= 0 and not HasTag(v, "boat") then
        local distanceFromGround = getVehicleDistanceFromGround(v, 30.0)
        local isAirborne = distanceFromGround ~= nil and distanceFromGround >= 2.0
        if isAirborne then
            targetMusicLowPass = math.min(distanceFromGround/5, .95)
        end
    end
    
    SetValue("musicLowPass", targetMusicLowPass, "easeout", 0.66)
    SetMusicLowPass(musicLowPass or 0)

    if v ~= 0 and not shared.raceDone then
        headbob_options = GetInt("options.input.headbob")
                

        mid_fov =  math.min(120, initial_fov + (10/100) * (headbob_options))
        high_fov =  math.min(120, initial_fov + (20/100) * (headbob_options))
        highest_fov = math.min(120, initial_fov + (30/100) * (headbob_options))

        local b = GetVehicleBody(v)
		local t = GetVehicleTransform(v)
		local vel = TransformToLocalVec(t, GetBodyVelocity(b))
		local speed = -vel[3]
		--Speed is in meter per second, convert to km/h
		currentKmh = speed * 3.6
        
        if currentKmh >= 45 then
            SetValue("fov", mid_fov, "easein", 0.3)
            --SetValue("shake", 0.1, "easein", 0.2)
            SetCameraFov(fov)

            --local bobshake = (shake/100) * (headbob_options)
            --ShakeCamera(bobshake)
        end
        if currentKmh >= 75 then
            SetValue("fov", high_fov, "easein", 0.3)
            SetValue("shake", 0.1, "easein", 0.2)
            SetCameraFov(fov)

            local bobshake = (shake/100) * (headbob_options)
            ShakeCamera(bobshake)
        end
        if currentKmh >= 90 then
            SetValue("fov", highest_fov, "easein", 0.3)
            SetValue("shake", 0.5, "easein", 0.5)
            SetCameraFov(fov)

            local bobshake = (shake/100) * (headbob_options)
            ShakeCamera(bobshake)
        end
        if currentKmh < 45 then
            SetValue("fov", initial_fov, "easein", 0.6)
            SetValue("shake", 0, "easein", 0.2)
            SetCameraFov(fov)

            local bobshake = (shake/100) * (headbob_options)
            ShakeCamera(bobshake)
        end
    else        
        SetValue("fov", initial_fov, "linear", 0.2)
        SetCameraFov(fov)
    end

    for p in Players() do
		if rallyHasTeamState() and not IsPlayerLocal(p) and shared.playersReady then
			local characterId = GetPlayerCharacter(p)
			local imagePath = GetString("characters."..characterId..".preview")
            local teamId = teamsGetTeamId(p)
			AddMapMarker(p, "player", GetPlayerName(p), "loc@MRALLY_MAP_RACERS", true, rallyGetTeamDisplayName(teamId), GetPlayerTransform(p).pos, rallyGetUiColor(teamId), imagePath, "hud/party-member_map-marker.png")
		end
	end
	
	for i = 1,#client.checkpoints do
        local pos = GetTriggerTransform(client.checkpoints[i]).pos
		if i ~= client.nextCheckpointIndex then
            --draw all checkpoints but the current one
            AddMapMarker(i, "cp", GetTranslatedStringByKey("MRALLY_CHECKPOINT,"..i), "loc@MRALLY_MAP_CHECKPOINTS", true, GetTranslatedStringByKey("MRALLY_CHECKPOINT,"..i), pos, {1,1,1}, nil, "MOD/gfx/flag-marker.png")
        else
            --draw current checkpoint
            AddMapMarker(i, "cp", "loc@MRALLY_ACTIVE_CHECKPOINT", "loc@MRALLY_MAP_CHECKPOINTS", true, GetTranslatedStringByKey("MRALLY_CHECKPOINT,"..i), pos, {1, 1, .5}, nil, "MOD/gfx/flag-marker.png")
        end
	end

    if not shared.playersReady then return end

	if not GetBool("game.map.enabled") and shared.time > 0 then
        if shared.powerups then
            for i=1,#client.poweruptriggers do
                if shared.activePowerupTriggers[i] then
                    local powertransform = GetTriggerTransform(client.poweruptriggers[i])
                    powertransform.rot = QuatLookAt(GetCameraTransform().pos, powertransform.pos)
                    local offset = 1 + math.sin(4.0*GetTime())*0.5
                    powertransform.pos[2] = powertransform.pos[2] + offset

                    DrawSprite(powerupsprite, powertransform, 2, 2, .3, .3, .3, 3, false, true)
                    DrawSprite(powerupsprite, powertransform, 2, 2, 1, 1, 1, 1, true, true)
                end
            end
        end

        if rallyHasTeamState() and shared.designatedDriver then
            if shared.designatedDriverTeam[teamsGetTeamId(GetLocalPlayer())] == GetLocalPlayer() then
                --lineToCheckpoint()
            end
        else
            --lineToCheckpoint()
        end
	end

    --drawDebugLinesBetweenTriggers(client.checkpoints)
    if shared.powerups then
        client.powerup(dt)
    end
end



function lineToCheckpoint()
    if not rallyHasTeamState() then return end

    local pt = GetPlayerTransform()
    local cpt = GetTriggerTransform(client.checkpoints[client.nextCheckpointIndex])
    local playerPos = pt.pos
    local cpPos = cpt.pos

    -- Keep the indicator on the ground plane and rotate only around world Y.
    local toCheckpoint = VecSub(cpPos, playerPos)
    toCheckpoint[2] = 0
    local len = VecLength(toCheckpoint)
    if len < 0.001 then
        return
    end

    toCheckpoint = VecScale(toCheckpoint, 1.0 / len)

    local drawTransform = Transform(VecAdd(playerPos, Vec(0, 0.35, 0)))
    local yaw = math.deg(math.atan2(toCheckpoint[1], toCheckpoint[3]))

    -- Smooth yaw changes and always rotate via the shortest angular path.
    local yawVar = "checkpointArrowYaw"
    if _G[yawVar] == nil then
        _G[yawVar] = yaw
    end
    local currentYaw = _G[yawVar]
    local shortestDelta = ((yaw - currentYaw + 540) % 360) - 180
    local targetYaw = currentYaw + shortestDelta
    SetValue(yawVar, targetYaw, "easeout", 0.12)
    local smoothYaw = _G[yawVar] or targetYaw

    local vehicle = GetPlayerVehicle(p) or 0
    
    local spriteYawOffset = 180
    drawTransform.rot = QuatEuler(-90, smoothYaw + spriteYawOffset, 0)

    local teamColor = rallyGetUiColor(teamsGetTeamId(GetLocalPlayer()))
    DrawSprite(checkpointArrow, drawTransform, 4.5, 4.5, teamColor[1], teamColor[2], teamColor[3], 1, vehicle == 0)
end

function drawTopCompassBar()
    if client.checkpoints == nil or client.nextCheckpointIndex == nil then
        return
    end

    local cp = client.checkpoints[client.nextCheckpointIndex]
    if cp == nil then
        return
    end

    local localPlayer = GetLocalPlayer()
    local playerTransform = GetPlayerTransform(localPlayer)
    local vehicle = GetPlayerVehicle(localPlayer)
    if vehicle ~= 0 then
        playerTransform = GetVehicleTransform(vehicle)
    end

    local toCheckpoint = VecSub(GetTriggerTransform(cp).pos, playerTransform.pos)
    toCheckpoint[2] = 0
    local toLen = VecLength(toCheckpoint)
    if toLen < 0.001 then
        return
    end
    toCheckpoint = VecScale(toCheckpoint, 1.0 / toLen)

    local camTransform = GetCameraTransform()
    local forward = TransformToParentVec(camTransform, Vec(0, 0, -1))
    forward[2] = 0
    local fLen = VecLength(forward)
    if fLen < 0.001 then
        forward = Vec(0, 0, -1)
    else
        forward = VecScale(forward, 1.0 / fLen)
    end

    local dot = clamp(forward[1] * toCheckpoint[1] + forward[3] * toCheckpoint[3], -1, 1)
    local crossY = forward[1] * toCheckpoint[3] - forward[3] * toCheckpoint[1]
    local delta = math.deg(math.atan2(crossY, dot))

    local deltaVar = "checkpointCompassDelta"
    if _G[deltaVar] == nil then
        _G[deltaVar] = delta
    end
    local current = _G[deltaVar]
    local shortestDelta = ((delta - current + 540) % 360) - 180
    local target = current + shortestDelta
    SetValue(deltaVar, target, "easeout", 0.10)
    local smoothDelta = _G[deltaVar] or target
    local smoothDeltaNorm = ((smoothDelta + 180) % 360) - 180

    local barW = 520
    local barH = 18
    local barY = RALLY_COMPASS_TOP
    local halfW = barW * 0.5
    local rangeDeg = 90
    local iconPad = 16
    local edgeX = halfW - iconPad
    local absDelta = math.abs(smoothDeltaNorm)
    local iconX = 0
    local isStuckToEdge = absDelta > rangeDeg
    local stuckToLeftEdge = smoothDeltaNorm < 0
    if absDelta <= rangeDeg then
        iconX = (smoothDeltaNorm / rangeDeg) * edgeX
    else
        iconX = (smoothDeltaNorm < 0) and -edgeX or edgeX
    end

    local leftArrowAlphaVar = "checkpointCompassEdgeArrowAlphaLeft"
    local rightArrowAlphaVar = "checkpointCompassEdgeArrowAlphaRight"
    if _G[leftArrowAlphaVar] == nil then _G[leftArrowAlphaVar] = 0 end
    if _G[rightArrowAlphaVar] == nil then _G[rightArrowAlphaVar] = 0 end

    local leftArrowTargetAlpha = (isStuckToEdge and stuckToLeftEdge) and 1 or 0
    local rightArrowTargetAlpha = (isStuckToEdge and not stuckToLeftEdge) and 1 or 0
    SetValue(leftArrowAlphaVar, leftArrowTargetAlpha, "easeout", 0.2)
    SetValue(rightArrowAlphaVar, rightArrowTargetAlpha, "easeout", 0.2)
    local leftArrowAlpha = _G[leftArrowAlphaVar] or leftArrowTargetAlpha
    local rightArrowAlpha = _G[rightArrowAlphaVar] or rightArrowTargetAlpha

    UiPush()
        UiAlign("center top")
        UiTranslate(UiCenter(), barY)

        UiPush()
            UiColor(COLOR_BLACK_TRNSP)
            UiImageBox("ui/common/box-solid-6.png", barW, barH, 4, 4)
        UiPop()

        UiPush()
            UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], 0.18)
            for i = -5, 5 do
                local tx = (i / 6) * halfW
                UiPush()
                    UiTranslate(tx, barH * 0.5 - 3)
                    --local tickH = (i % 2 == 0) and 6 or 3
                    UiImageBox("ui/common/box-solid-6.png", 6, 6, 0, 0)
                UiPop()
            end
        UiPop()

        UiPush()
            UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], 0.18)
            UiTranslate(0, barH * 0.5 - 4)
            UiImageBox("ui/common/box-solid-6.png", 6, 8, 0, 0)
        UiPop()

        if UiHasImage("MOD/gfx/edge_arrow.png") then
            UiPush()
                local arrowY = barH * 0.5 + 2
                local aw, ah = UiGetImageSize("MOD/gfx/edge_arrow.png")
                local arrowSize = 20
                local arrowScale = arrowSize / math.max(aw, ah)

                if leftArrowAlpha > 0.01 then
                    UiPush()
                        UiTranslate(-halfW - 16, arrowY - 2)
                        UiAlign("center middle")
                        UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], 0.95 * leftArrowAlpha)
                        UiRotate(90)
                        UiScale(arrowScale, arrowScale)
                        UiImage("MOD/gfx/edge_arrow.png")
                    UiPop()
                end

                if rightArrowAlpha > 0.01 then
                    UiPush()
                        UiTranslate(halfW + 16, arrowY - 2)
                        UiAlign("center middle")
                        UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], 0.95 * rightArrowAlpha)
                        UiRotate(-90)
                        UiScale(arrowScale, arrowScale)
                        UiImage("MOD/gfx/edge_arrow.png")
                    UiPop()
                end
            UiPop()
        end

        UiPush()
            UiTranslate(iconX, 24)
            UiAlign("center bottom")
            local teamColor = rallyGetUiColor(teamsGetTeamId(GetLocalPlayer()))
            UiColor(teamColor[1], teamColor[2], teamColor[3], teamColor[4] or 1)

            local iw, ih = UiGetImageSize("MOD/gfx/flag-marker.png")
            local iconSize = 30
            local scale = iconSize / math.max(iw, ih)
            UiScale(scale, scale)
            UiImage("MOD/gfx/flag-marker.png")
            
        UiPop()
    UiPop()
end

function server.hudReady()
    server.hudPlayPressed()
end
function server.setSettings(time, tools, checkpointslogic, powerups) 
    SetBool("mod.rally.settingsApplied", true)
    shared.settings = {
        time = time,
        tools = tools,
        checkpointLogic = checkpointslogic,
        powerups = powerups
    }
    server.setTime(time)
    server.setTools(tools)
    server.setCheckpointLogic(checkpointslogic)
    server.setPowerUps(powerups)

end

client.description_set = false
local RULES_INFO_FADE_DURATION = 0.25
local rulesInfoFadeTime = 0
client.description_checkpointlogic = ""
client.description_tools = ""
client.description_powerups = ""
client.description_time = ""
client.description_checkpointlogic_mode = CHECKPOINT_LOGIC_TEAM
function client.updateSettingsDescription()
    if client.description_set then return end

    local settings = shared.settings
    if settings == nil or settings.time == nil or settings.tools == nil or
        settings.checkpointLogic == nil or settings.powerups == nil then
        return
    end

    local time = settings.time
    local tools = settings.tools
    local checkpointslogic = settings.checkpointLogic
    local powerups = settings.powerups

    client.description_set = true
    client.description_checkpointlogic_mode = checkpointslogic
    teamCount = rallyGetModeTeamCount()

    if checkpointslogic == CHECKPOINT_LOGIC_TEAM then
        --Team
        client.description_checkpointlogic = "loc@MRALLY_MODE_TEAM_SCORING"
    end
    if checkpointslogic == CHECKPOINT_LOGIC_DESIGNATED_DRIVER then
        --Designated driver
        client.description_checkpointlogic = "loc@MRALLY_MODE_DESIGNATED_DRIVER"
    end
    if checkpointslogic == CHECKPOINT_LOGIC_WEAKEST_LINK then
        --Weakest link
        client.description_checkpointlogic = "loc@MRALLY_MODE_WEAKEST_LINK"
    end
    if checkpointslogic == CHECKPOINT_LOGIC_SOLO then
        --Solo
        client.description_checkpointlogic = "loc@MRALLY_MODE_SOLO"
    end

    client.description_tools = tools == 6 and "loc@MRALLY_OFF" or "loc@MRALLY_ON"

    --power ups off
    if powerups == 1 then
        client.description_powerups = "loc@MRALLY_OFF"
    end
    --power ups on
    if powerups == 2 then
        client.description_powerups = "loc@MRALLY_ON"
    end

    client.description_time = "loc@MRALLY_MINUTES,"..(time/60)
end

function server.setTime(time)
	shared.time = time
end

function server.setCheckpointLogic(checkpointslogic)
    shared.designatedDriver = false
    shared.individualTrack = false
    shared.checkpointLogic = checkpointslogic
    shared.soloMode = checkpointslogic == CHECKPOINT_LOGIC_SOLO
    teamCount = rallyGetModeTeamCount()
    teamsInit(teamCount)
    teamsSetNames(rallyGetModeTeamNames())
    teamsSetColors(rallyGetModeTeamColors())
    server.resetTeamLapTiming()
    server.resetIndividualLapTiming()

	if checkpointslogic == CHECKPOINT_LOGIC_TEAM then
        --Team
    end
    if checkpointslogic == CHECKPOINT_LOGIC_DESIGNATED_DRIVER then
        --Designated driver
        shared.designatedDriver = true
    end
    if checkpointslogic == CHECKPOINT_LOGIC_WEAKEST_LINK then
        --Weakest link
        shared.individualTrack = true
    end
end
function server.setTools(tools)

    -- "Default", value = 1
	if tools == 1 then
        lootTableLo = {
            {name = "plank", weight = .1},
            {name = "wire", weight = .1},    
            {name = "shotgun", weight = .05},
            {name = "gun", weight = .05},
            {name = "booster", weight = .8},
            {name = "turbo", weight = 1},
            {name = "steroid", weight = .2}
        }

        lootTableMd = {
            {name = "gun", weight = 1.0}, 
            {name = "shotgun", weight = 1.0},
            {name = "explosive", weight = 0.5}
        }

        lootTableHi = {
            {name = "shotgun", weight = .1},
            {name = "gun", weight = .1},
            {name = "rifle", weight = 0.4},
            {name = "rocket", weight = .7},
            {name = "explosive", weight = 1},
        }
    end
    -- "Peaceful", value = 2
    if tools == 2 then
        lootTableLo = {
            {name = "booster", weight = .2},
            {name = "turbo", weight = .5},
            {name = "steroid", weight = .2}
        }

        lootTableMd = {
            {name = "plank", weight = .5},
            {name = "wire", weight = .5},
            {name = "booster", weight = .2},
            {name = "turbo", weight = .5},
            {name = "steroid", weight = .2}
        }

        lootTableHi = {
            {name = "turbo", weight = 1},
            {name = "steroid", weight = .6}
        }
    end
    -- "Ranged", value = 3
    if tools == 3 then
        lootTableLo = { 
            {name = "shotgun", weight = .5},
            {name = "gun", weight = .5}
        }

        lootTableMd = {
            {name = "gun", weight = 1.0}, 
            {name = "shotgun", weight = 1.0},
            {name = "rifle", weight = 0.5},
        }

        lootTableHi = {
            {name = "shotgun", weight = .2},
            {name = "gun", weight = .2},
            {name = "rifle", weight = 1},
            {name = "rocket", weight = .7}
        }        
    end
    -- "Explosives", value = 4
    if tools == 4 then
        lootTableLo = {
            {name = "pipebomb", weight = .1},     
            {name = "bomb", weight = .1},
        }

        lootTableMd = {
            {name = "pipebomb", weight = .2},     
            {name = "bomb", weight = .2},
            {name = "explosive", weight = 0.5}
        }

        lootTableHi = {
            {name = "pipebomb", weight = .3},     
            {name = "bomb", weight = .3},          
            {name = "explosive", weight = 0.7},
            {name = "rocket", weight = .3},
        }
        
    end    
    -- "Everything everywhere", value = 5
    if tools == 5 then
        lootTableLo = {
            {name = "blowtorch", weight = 1},   
            {name = "bomb", weight = 1},
            {name = "booster", weight = 1},
            {name = "explosive", weight = 1},
            {name = "gun", weight = 1},
            {name = "leafblower", weight = 1},        
            {name = "pipebomb", weight = 1},
            {name = "plank", weight = 1}, 
            {name = "rifle", weight = 1},   
            {name = "rocket", weight = 1}, 
            {name = "shotgun", weight = 1},
            {name = "steroid", weight = 1},  
            {name = "turbo", weight = 1},
            {name = "wire", weight = 1},
        }

        lootTableMd = {
            {name = "blowtorch", weight = 1},   
            {name = "bomb", weight = 1},
            {name = "booster", weight = 1},
            {name = "explosive", weight = 1},
            {name = "gun", weight = 1},
            {name = "leafblower", weight = 1},        
            {name = "pipebomb", weight = 1},
            {name = "plank", weight = 1}, 
            {name = "rifle", weight = 1},   
            {name = "rocket", weight = 1}, 
            {name = "shotgun", weight = 1},
            {name = "steroid", weight = 1},  
            {name = "turbo", weight = 1},
            {name = "wire", weight = 1},
        }

        lootTableHi = {
            {name = "blowtorch", weight = 1},   
            {name = "bomb", weight = 1},
            {name = "booster", weight = 1},
            {name = "explosive", weight = 1},
            {name = "gun", weight = 1},
            {name = "leafblower", weight = 1},        
            {name = "pipebomb", weight = 1},
            {name = "plank", weight = 1}, 
            {name = "rifle", weight = 1},   
            {name = "rocket", weight = 1}, 
            {name = "shotgun", weight = 1},
            {name = "steroid", weight = 1},  
            {name = "turbo", weight = 1},
            {name = "wire", weight = 1}, 
        }
    end
    
    toolsCleanup()

    -- "None", value = 6
    if tools == 6 then
        lootTableLo = {}
        lootTableMd = {}
        lootTableHi = {}
    else
        toolsInit()
	    toolsSetRespawnTime(10.0)

        toolsAddModToolsToLootTable(lootTableMd)
        toolsAddModToolsToLootTable(lootTableHi)
        
        toolsAddLootTier(toolSpawns[1], lootTableLo)
        toolsAddLootTier(toolSpawns[2], lootTableMd)
        toolsAddLootTier(toolSpawns[3], lootTableHi) 
    end
end
function server.setPowerUps(powerups)
    if powerups == 1 then
        shared.powerups = false
    end
    if powerups == 2 then
        shared.powerups = true
    end
end

function server.beginRacing()
    if shared.raceStarted then return end
    shared.countdownTime = 0
    shared.countdownActive = false
    shared.introReturnTime = 0
    shared.introReturnActive = false
    shared.raceStarted = true
    for p in Players() do
        server.disableModdedTools(p)
    end
    server.startTeamLapTimingForActiveTeams()
    server.startIndividualLapTimingForActivePlayers()
    SetBool("mod.racestarted", true)
    PlayMusic(musicMain)
end

function server.startCountdown()
    if shared.countdownActive or shared.raceStarted then return end

    shared.introReturnTime = 0
    shared.introReturnActive = false
    shared.countdownTotal = 3
    shared.countdownTime = 3
    shared.countdownActive = true

    PlayMusic(musicCountdown)
end

function server.startRace()
    if shared.introReturnActive or shared.countdownActive or shared.raceStarted then return end

    server.resetRaceScores()
    shared.introReturnTotal = shared.introSlowdownTotal + shared.introReturnDuration
    shared.introReturnTime = shared.introReturnTotal
    shared.introReturnActive = true
end

function client.draw(dt)
    if shared.playersReady and not shared.raceStarted then
        SetBool("game.disablemap", true)
    end

    teamCount = rallyGetModeTeamCount()
    if client.drawDebugRaceResults() then return end

     if rallyHasTeamState() and shared.designatedDriver and shared.raceStarted and not shared.raceDone then
        if rallyHasTeamState() and shared.designatedDriver then
            local localPlayer = GetLocalPlayer()
            local localTeamId = teamsGetTeamId(localPlayer)
            local driver = shared.designatedDriverTeam and shared.designatedDriverTeam[localTeamId] or nil
            if not driver and not GetBool("game.map.enabled") then
                gameModeInfo("loc@MRALLY_ENTER_CAR_DRIVER", "MOD/gfx/driver_ico.png")
            elseif shared.designatedDriverTeam[localTeamId] == localPlayer then
                gameModeInfo("loc@MRALLY_YOU_ARE_DRIVER", "MOD/gfx/driver_ico.png")
            end
        end
    end
    if shared.individualTrack and shared.raceStarted and not shared.raceDone then
        if weakestLinkByPlayer then
            if weakestLinkByPlayer[GetLocalPlayer()] and not GetBool("game.map.enabled") then
                
                gameModeInfo("loc@MRALLY_YOU_ARE_WEAKEST", "MOD/gfx/weaklink_ico.png")
            end
        end
    end

    if not hudGameIsSetup() then
        if shared.tournament then            
            if not shared.hudSetupDone then
                if rallyDrawGameSetup(settings, dt) then
                    SetBool("savegame.mod.tournament.hudSetup",true)
                    ServerCall("server.setSettings", GetFloat("savegame.mod.settings.time"), GetFloat("savegame.mod.settings.tools"), GetFloat("savegame.mod.settings.checkpointlogic"), GetFloat("savegame.mod.settings.powerups"))
                end
            else   
                --We are in  a tournament and should skip the hud setup
                if IsPlayerHost(GetLocalPlayer()) then
                    ServerCall("server.setSettings",
                        GetFloat("savegame.mod.settings.time"),
                        GetFloat("savegame.mod.settings.tools"),
                        GetFloat("savegame.mod.settings.checkpointlogic"),
                        GetFloat("savegame.mod.settings.powerups"))
                    ServerCall("server.hudReady")
                end
            end
        else
            if rallyDrawGameSetup(settings, dt) then
                ServerCall("server.setSettings", GetFloat("savegame.mod.settings.time"), GetFloat("savegame.mod.settings.tools"), GetFloat("savegame.mod.settings.checkpointlogic"), GetFloat("savegame.mod.settings.powerups"))
            end
        end
    end
    
    -- Setup runs first; its host markers are suppressed. Draw beneath other overlays.
    client.drawWorldMarkers()

    if client.description_set and not shared.raceStarted and not GetBool("game.player.usescreen") then
        rulesInfoFadeTime = math.min(RULES_INFO_FADE_DURATION, rulesInfoFadeTime + dt)
        local t = rulesInfoFadeTime / RULES_INFO_FADE_DURATION
        UiPush()
            UiColorFilter(1, 1, 1, t * t * (3 - 2 * t))
            client.drawRulesPanels()
        UiPop()
    else
        rulesInfoFadeTime = 0
    end
    
     -- Countdown overlay (with GO!)
    if shared.playersReady and not shared.raceStarted and shared.countdownActive then
        UiPush()
            local t = shared.countdownTime or 0
            hudDrawCountDown(shared.countdownTime)
        UiPop()
    end

    UiPush()
        local playerColors
        if not rallyIsSoloMode() and rallyHasTeamState() then
            playerColors = {}
            for p in Players() do
                local teamId = teamsGetTeamId(p)
                if teamId > 0 then
                    playerColors[p] = teamsGetColor(teamId)
                end
            end
        end
        eventlogDraw(dt, playerColors)
    UiPop()
    
    if not shared.raceStarted and shared.playersReady then
        hudDrawTitle(dt, client.trackName, not shared.countdownActive)
        client.drawTournamentIntroStandings()
        return
    end

    if shared.playersReady and shared.time > 0 then
        UiPush()
            hudDrawTimer(shared.time)
            client.drawLapTimerHUD()
            if rallyHasTeamState() and shared.designatedDriver then
                if shared.designatedDriverTeam[teamsGetTeamId(GetLocalPlayer())] == GetLocalPlayer() then
                    drawTopCompassBar()
                end
            else
                drawTopCompassBar()
            end
        UiPop()
    end

    if shared.powerups and hudGameIsSetup() and rallyHasTeamState() and teamsIsSetup() and shared.time > 0 then
        local p = GetLocalPlayer()
        local v = GetPlayerVehicle(p)
        if v ~= 0 and IsPlayerVehicleDriver(v,p) then
            if shared.playerPowerup[p] ~= NONE then
                local powerupName = ""
                local ammoString = tostring(shared.playerPowerupAmmo[p])
                if shared.playerPowerup[p] == GUN then
                    powerupName = GetTranslatedStringByKey("MRALLY_POWERUP_GUN")
                end
                if shared.playerPowerup[p] == CALTROP then
                    powerupName = GetTranslatedStringByKey("MRALLY_POWERUP_CALTROP")
                end
                if shared.playerPowerup[p] == BOOST then
                    powerupName = GetTranslatedStringByKey("MRALLY_POWERUP_SPEED_BOOST")
                    ammoString = string.format("%.2f", shared.playerPowerupAmmo[p])
                end
                if shared.playerPowerup[p] == MINE then
                    powerupName = GetTranslatedStringByKey("MRALLY_POWERUP_MINES")
                end
                if shared.playerPowerup[p] == ENGINE_FAILURE then
                    powerupName = GetTranslatedStringByKey("MRALLY_POWERUP_ENGINE_FAILURE")
                end
                UiPush()
                    UiFont(FONT_BOLD, FONT_SIZE_36)
                    powerupName = powerupName.." "..ammoString
                    --DebugPrint(powerupName)
                    local w,h = UiGetTextSize(powerupName)
                    UiTranslate(UiCenter()-w/2, UiHeight()-90)
                    UiAlign("left middle")
                    UiColor(COLOR_WHITE)
                    UiText(powerupName)
                UiPop()
            end
        end
    end

    -- setup and draw scoreboard
    if shared.raceStarted then
        local activeTeamCount = 0
        local activeTeamIds = {}
        for i=1, teamCount do
            local t = teamsGetTeamPlayers(i) 
            if t then
                if #t>0 then
                    activeTeamCount = activeTeamCount + 1
                    activeTeamIds[#activeTeamIds + 1] = i
                end                
            end
        end

        table.sort(activeTeamIds, rallyCompareTeamPosition)
        local teamPlaces = rallyGetTeamPlaces(activeTeamIds)
        local groups = {}
        
        for i=1,#activeTeamIds do
            local teamMembers = teamsGetTeamPlayers(activeTeamIds[i])
            table.sort(teamMembers, rallyCompareIndividualPosition)
            
            local rows = {} 
            local totalKills, totalDeaths = 0, 0
            local teamBestLapTime = nil
            local teamBestLapText = "--"
            for j=1,#teamMembers do
                local teamId = teamsGetTeamId(teamMembers[j])
                local bestLapTime = client.getResultBestLapTime(teamMembers[j], teamId)
                local bestLapText = client.getResultBestLapText(teamMembers[j], teamId)
                local bestLapIconColor = rallyGetUiColor(teamId)
                local kills, deaths = statsGetKills(teamMembers[j]), statsGetDeaths(teamMembers[j])
                totalKills, totalDeaths = totalKills + kills, totalDeaths + deaths
                if bestLapTime ~= nil and (teamBestLapTime == nil or bestLapTime < teamBestLapTime) then
                    teamBestLapTime = bestLapTime
                    teamBestLapText = bestLapText
                end
                local solo = rallyIsSoloMode()
                rows[#rows+1] = { player=teamMembers[j], place=teamPlaces[teamId], bestLapTime=solo and bestLapTime or nil, bestLapIconColor=bestLapIconColor, columns = {shared.individualscore[teamMembers[j]], solo and bestLapText or "", kills, deaths}}
            end
            local teamScore = shared.score[activeTeamIds[i]]
            groups[#groups+1] = {teamId=activeTeamIds[i], place=teamPlaces[activeTeamIds[i]], name=rallyGetTeamDisplayName(activeTeamIds[i]), color=rallyGetUiColor(activeTeamIds[i]), outline=(shared.time <= 0), score=teamScore, columns={teamScore, teamBestLapText, totalKills, totalDeaths}, rows = rows}
        end
		
        if shared.time <= 0 then
            local winnerName = groups[1].name
            local winnerDisplayName = rallyTranslateDisplayText(winnerName)
            local rgb = groups[1].color
            local bannerText = GetTranslatedStringByKey("MRALLY_RESULT_WINS,"..winnerDisplayName)
            local winText = GetTranslatedStringByKey("MRALLY_RESULT_WINS_RACE,"..winnerDisplayName)

            if shared.tournament then
                for i = 1, #groups do
                    local group = groups[i]
                    local points = shared.tournamentRaceScore[group.teamId]
                    local pointsText = points ~= nil and ("+"..tostring(points)) or "--"
                    table.insert(group.columns, 1, pointsText)
                    for j = 1, #group.rows do
                        table.insert(group.rows[j].columns, 1, rallyIsSoloMode() and pointsText or "")
                    end
                end
            end
            local resultGroups = rallyGetResultDisplayGroups(groups)

            local scoreColumnWidth = 68
            local bestLapColumnWidth = 118
            local killsColumnWidth = 64
            local deathsColumnWidth = 82
            local tournamentColumns = {
                {name="loc@MRALLY_INFO_POINTS", width=76, align="center"},
                {name="loc@UI_TEXT_SCORE", width=scoreColumnWidth, align="center"},
                {name="loc@MRALLY_COLUMN_BEST", width=bestLapColumnWidth, align="center"},
                {name="loc@UI_TEXT_KILLS", width=killsColumnWidth, align="center"},
                {name="loc@UI_TEXT_DEATHS", width=deathsColumnWidth, align="center"}
            }
            local raceColumns = {
                {name="loc@UI_TEXT_SCORE", width=scoreColumnWidth, align="center"},
                {name="loc@MRALLY_COLUMN_BEST", width=bestLapColumnWidth, align="center"},
                {name="loc@UI_TEXT_KILLS", width=killsColumnWidth, align="center"},
                {name="loc@UI_TEXT_DEATHS", width=deathsColumnWidth, align="center"}
            }

            --Check for a tie
            if activeTeamCount > 1 then
                if groups[1].score > groups[2].score then
                    --One winner team    
                    if shared.tournament then
                        client.drawRaceResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, winText, tournamentColumns, resultGroups, client.continueButton, "loc@UI_BUTTON_CONTINUE")
                    else
                        client.drawRaceResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, winText, raceColumns, resultGroups, client.continueButton)
                    end
                else
                    --It's a tie!
                    local tieText = "loc@MRALLY_RESULT_TIE"
                    local tiecolors = {}
                    local leadingScore = groups[1].score
                    for i = 1, #groups do
                        if groups[i].score ~= leadingScore then break end
                        tiecolors[#tiecolors+1] = groups[i].color
                    end

                    local tieCount = #tiecolors
                    if rallyIsSoloMode() then
                        tieText = GetTranslatedStringByKey("MRALLY_RESULT_PLAYER_TIE,"..tieCount)
                    else
                        local teamTieKeys = {
                            [3] = "loc@MRALLY_RESULT_THREE_TEAM_TIE",
                            [4] = "loc@MRALLY_RESULT_FOUR_TEAM_TIE",
                            [5] = "loc@MRALLY_RESULT_FIVE_TEAM_TIE",
                            [6] = "loc@MRALLY_RESULT_SIX_TEAM_TIE"
                        }
                        tieText = teamTieKeys[tieCount] or tieText
                    end

                    -- Mix all the tie teams colors
                    local tiergb = {0,0,0}
                    for i=1, #tiecolors do
                        tiergb[1] = tiergb[1] + tiecolors[i][1] * (1/#tiecolors)
                        tiergb[2] = tiergb[2] + tiecolors[i][2] * (1/#tiecolors)
                        tiergb[3] = tiergb[3] + tiecolors[i][3] * (1/#tiecolors)
                    end
                    
                    if shared.tournament then
                        client.drawRaceResults(tieText, {tiergb[1], tiergb[2], tiergb[3], 0.75}, tieText, tournamentColumns, resultGroups, client.continueButton, "loc@UI_BUTTON_CONTINUE")
                    else
                        client.drawRaceResults(tieText, {tiergb[1], tiergb[2], tiergb[3], 0.75}, tieText, raceColumns, resultGroups, client.continueButton, "loc@UI_BUTTON_CONTINUE")
                    end
                end
            else
                --One winner team, the only team   
                if rallyIsSoloMode() then
                    bannerText = GetTranslatedStringByKey("MRALLY_RESULT_ONLY_PLAYER_WINS,"..winnerDisplayName)
                else
                    bannerText = GetTranslatedStringByKey("MRALLY_RESULT_ONLY_TEAM_WINS,"..winnerDisplayName)
                end
                
                if shared.tournament then
                    client.drawRaceResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, winText, tournamentColumns, resultGroups, client.continueButton, "loc@UI_BUTTON_CONTINUE")
                else
                    client.drawRaceResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, winText, raceColumns, resultGroups, client.continueButton, "loc@UI_BUTTON_CONTINUE")
                end
            end

            

            PlayMusic("MOD/music/win.ogg")
			UiMakeInteractive()
        end

        
        client.drawLeaderBoardHUD(dt)
    end

    
    hudDrawBanner(dt)
end



function server.awardTournamentScore()
    -- Only active teams
    local activeTeamIds = {}
    for teamId = 1, teamCount do
        local players = teamsGetTeamPlayers(teamId)
        if players and #players > 0 then
            activeTeamIds[#activeTeamIds + 1] = teamId
        end
    end

    table.sort(activeTeamIds, rallyCompareTeamPosition)
    local teamPlaces = rallyGetTeamPlaces(activeTeamIds)

    for i = 1, #activeTeamIds do
        local teamId = activeTeamIds[i]
        local rank = teamPlaces[teamId]

        local tournamentScore
        if rank == 1 then
            tournamentScore = 15
        elseif rank == 2 then
            tournamentScore = 12
        elseif rank == 3 then
            tournamentScore = 10
        else
            tournamentScore = 13 - rank  -- 4->9, 5->8, ...
            if tournamentScore < 0 then tournamentScore = 0 end
        end

        local key = rallyGetTournamentScoreKey(teamId)
        local score = GetInt(key)

        score = score + tournamentScore
        
        SetInt(key, score)

        shared.tournamentRaceScore[teamId] = tournamentScore
        shared.tournamentScore[teamId] = score
        local round = shared.tournamentRound
        if round >= 1 and round <= TOURNAMENT_RACE_COUNT then
            SetInt(rallyGetTournamentRoundScoreKey(teamId, round), tournamentScore)
            shared.tournamentRoundScore[round][teamId] = tournamentScore
        end
    end
end

local RALLY_MARKER_RIVAL_RANGE = 100.0
local RALLY_MARKER_TEAM_RANGE = 9999.0

local function rallyMarkerPlayerIsValid(p)
    return not IsPlayerLocal(p) and IsPlayerValid(p)
        and not IsPlayerDisabled(p) and GetPlayerHealth(p) > 0
end

local function rallyGetPlayerMarkerRange(p)
    if not shared.raceStarted then return RALLY_MARKER_RIVAL_RANGE end
    local localTeamId = teamsGetTeamId(GetLocalPlayer())
    if not rallyIsSoloMode() and localTeamId > 0 and teamsGetTeamId(p) == localTeamId then
        return RALLY_MARKER_TEAM_RANGE
    end
    return RALLY_MARKER_RIVAL_RANGE
end

function client.drawWorldMarkers()
    if not rallyHasTeamState() then return end
    -- Only the host sees setup; guests keep markers while waiting.
    local gameIsSetup = hudGameIsSetup()
    if not gameIsSetup and IsPlayerHost(GetLocalPlayer()) then return end
    -- Team selection ends when playersReady is set; hide through intro and countdown.
    if shared.playersReady and not shared.raceStarted then return end

    local markers = {}

    local maxScore = 0
    for p in Players() do
        maxScore = math.max(maxScore, shared.score[teamsGetTeamId(p)] or 0)
    end

    if not shared.raceDone then
        for p in Players() do
            if rallyMarkerPlayerIsValid(p) then
                local teamId = teamsGetTeamId(p)
                local color = rallyGetUiColor(teamId)
                local pos = GetPlayerTransform(p).pos
                local maxRange = rallyGetPlayerMarkerRange(p)
                local isLeader = maxScore > 0 and shared.score[teamId] == maxScore
                local isDriver = shared.raceStarted and shared.designatedDriver
                    and shared.designatedDriverTeam[teamId] == p
                local isWeakest = shared.raceStarted and shared.individualTrack
                    and (shared.individualscore[p] or 0) == (shared.score[teamId] or 0)

                markers[#markers + 1] = {
                    player = p,
                    pos = pos,
                    offset = Vec(0, 2.0, 0),
                    color = color,
                    label = GetPlayerName(p),
                    lineOfSightRequired = false,
                    maxRange = maxRange,
                    icon = "ui/hud/team-direction.png",
                    drawIconInView = false,
                    drawIconOffScreen = not (isLeader or isDriver or isWeakest),
                }

                -- Match the nameplate's vehicle offset without drawing extra health bars.
                local badgeOffset = Vec(0, 2.0, 0)
                if GetPlayerVehicle(p) > 0 then
                    badgeOffset = VecSub(badgeOffset, GetPlayerUp())
                end
                local function addBadge(icon, xOffset, drawOffScreen)
                    markers[#markers + 1] = {
                        pos = pos,
                        offset = badgeOffset,
                        uiOffset = Vec(xOffset, -32.0, 0),
                        color = color,
                        lineOfSightRequired = false,
                        maxRange = maxRange,
                        icon = icon,
                        iconColor = color,
                        drawIconInView = true,
                        drawIconOffScreen = drawOffScreen,
                    }
                end

                if isLeader then
                    addBadge("MOD/gfx/lead_ico.png", (isDriver or isWeakest) and -25 or 0,
                        not (isDriver or isWeakest))
                end
                if isDriver then
                    addBadge("MOD/gfx/driver_ico.png", isLeader and 25 or 0, true)
                end
                if isWeakest then
                    addBadge("MOD/gfx/weaklink_ico.png", isLeader and 25 or 0, not isDriver)
                end
            end
        end
    end

    if shared.playersReady and shared.raceStarted and shared.time > 0 and client.checkpoints ~= nil and client.nextCheckpointIndex ~= nil then
        local checkpoint = client.checkpoints[client.nextCheckpointIndex]
        if checkpoint ~= nil then
            local checkpointPos = GetTriggerTransform(checkpoint).pos
            local playerPos = GetPlayerTransform(GetLocalPlayer()).pos
            local teamColor = rallyGetUiColor(teamsGetTeamId(GetLocalPlayer()))

            markers[1 + #markers] = {
                pos = checkpointPos,
                offset = Vec(0, 3.0, 0),
                color = COLOR_WHITE,
                label = "loc@MRALLY_DISTANCE_METERS,"..math.floor(VecLength(VecSub(playerPos, checkpointPos)) + 0.5),
                lineOfSightRequired = false,
                maxRange = 9999.0,
                icon = "MOD/gfx/flag-marker.png",
                iconColor = teamColor,
                drawIconInView = true
            }
        end
    end
    
    hudDrawWorldMarkers(markers)
end


function client.drawLeaderBoardHUD()
    if not rallyHasTeamState() then return end

    UiPush()

        -- Only show during the match (players ready, race running, time left)
        if not shared.playersReady or not shared.raceStarted or shared.time <= 0 then
            UiPop()
            return
        end

        -- Persistent animation state (stored on client + globals via SetValue)
        client._lbAnim = client._lbAnim or { varPrefix = "lbY_" }

        local localPlayer = GetLocalPlayer()

        -- Gather active teams
        local activeTeamIds = {}
        for teamId = 1, teamCount do
            local t = teamsGetTeamPlayers(teamId)
            if t and #t > 0 then
                activeTeamIds[#activeTeamIds+1] = teamId
            end
        end
        if #activeTeamIds == 0 then
            UiPop()
            return
        end

        -- Sort teams by score, then by who reached that score first.
        table.sort(activeTeamIds, rallyCompareTeamPosition)
        local teamPlaces = rallyGetTeamPlaces(activeTeamIds)

        -- Weakest link tagging (individualTrack):
        -- Mark the player(s) with the lowest individual score *within each team*.

        if shared.individualTrack then
            client.prevWeakestLinkByPlayer = client.prevWeakestLinkByPlayer or {}
            weakestLinkByPlayer = {}
            -- Build current weakest set
            for i = 1, #activeTeamIds do
                local tid = activeTeamIds[i]
                local members = teamsGetTeamPlayers(tid) or {}

                if #members > 0 then
                    local lowestIndiv = nil

                    for j = 1, #members do
                        local p = members[j]
                        local ps = (shared.individualscore and shared.individualscore[p]) or 0
                        if lowestIndiv == nil or ps < lowestIndiv then
                            lowestIndiv = ps
                        end
                    end

                    if lowestIndiv ~= nil then
                        for j = 1, #members do
                            local p = members[j]
                            local ps = (shared.individualscore and shared.individualscore[p]) or 0

                            if ps == lowestIndiv then
                                weakestLinkByPlayer[p] = true

                                local justBecameWeakest = not client.prevWeakestLinkByPlayer[p]
                                --if justBecameWeakest and p == GetLocalPlayer() then
                                --    client.banner("You are the weakest link!", {0.85, 0.20, 0.20, 1.0})
                                --end
                            end
                        end
                    end
                end
            end

            -- Detect players who stopped being weakest (present last frame, missing now)
            --for p, wasWeakest in pairs(client.prevWeakestLinkByPlayer) do
            --    if wasWeakest and not weakestLinkByPlayer[p] and p == GetLocalPlayer() then
            --        client.banner("You are NOT the weakest link!", {0.45, 0.75, 0.95, 1.0})
            --    end
            --end

            -- Store snapshot for next frame
            client.prevWeakestLinkByPlayer = {}
            for p, isWeakest in pairs(weakestLinkByPlayer) do
                if isWeakest then client.prevWeakestLinkByPlayer[p] = true end
            end
        end

        -- Layout (bigger fonts + plates)
        local pad = 14
        local rowContentPad = 10
        local rowH = 32
        local headerH = 30
        local groupGap = 2

        local fontSize = 24
        local headerFontSize = 26

        local maxTeamsToShow = rallyIsSoloMode() and SOLO_TEAM_COUNT or NORMAL_TEAM_COUNT
        local maxPlayersPerTeam = 12

        -- Build ordered entries (teams top->bottom, players within team top->bottom)
        local entries = {}
        local yCursor = 0

        if rallyIsSoloMode() then
            for i = 1, math.min(#activeTeamIds, maxTeamsToShow) do
                local teamId = activeTeamIds[i]
                local members = teamsGetTeamPlayers(teamId) or {}
                local p = members[1]
                if p then
                    entries[#entries+1] = {
                        key = "p"..tostring(p),
                        kind = "player",
                        teamId = teamId,
                        player = p,
                        place = teamPlaces[teamId],
                        targetY = yCursor
                    }
                    yCursor = yCursor + rowH
                end
            end
        else
            for i = 1, math.min(#activeTeamIds, maxTeamsToShow) do
                local teamId = activeTeamIds[i]
                local members = teamsGetTeamPlayers(teamId) or {}

                -- Sort members by score, then by who reached that score first.
                table.sort(members, rallyCompareIndividualPosition)

                -- Team header entry
                entries[#entries+1] = {
                    key = "t"..teamId,
                    kind = "team",
                    teamId = teamId,
                    place = teamPlaces[teamId],
                    targetY = yCursor
                }
                yCursor = yCursor + rowH

                -- Player rows
                for j = 1, math.min(#members, maxPlayersPerTeam) do
                    local p = members[j]
                    entries[#entries+1] = {
                        key = "p"..tostring(p),
                        kind = "player",
                        teamId = teamId,
                        player = p,
                        targetY = yCursor
                    }
                    yCursor = yCursor + rowH
                end

                if i < math.min(#activeTeamIds, maxTeamsToShow) then
                    yCursor = yCursor + groupGap
                end
            end
        end

        local boardH = pad*2 + yCursor
        local boardW = 380

        -- Position: right side, vertically centered-ish
        local x = UiWidth() - boardW - 20
        local y = UiMiddle() - boardH*0.9 + 75
        UiTranslate(x, y)

        -- Background
        UiPush()
            UiColor(COLOR_BLACK_TRNSP)
            UiImageBox("ui/common/box-solid-10.png", boardW, boardH, 12, 12)
        UiPop()

        -- Content origin
        UiTranslate(pad, pad)

        -- Draw helpers
        local function drawTeamHeader(teamId, place)
            local teamName = rallyGetTeamDisplayName(teamId) or ("loc@MRALLY_TEAM_NUMBER,"..teamId)
            local name = tostring(place)..". "..rallyTranslateDisplayText(teamName)
            local s = (shared.score and shared.score[teamId]) or 0
            local c = rallyGetUiColor(teamId)
            local scoreText = tostring(s)
            local rowWidth = boardW - pad*2
            local scoreX = rowWidth - rowContentPad

            UiPush()
                UiColor(c[1], c[2], c[3], 0.95)
                UiImageBox("ui/common/box-solid-6.png", rowWidth, headerH, 8, 8)

                UiPush()
                    UiTranslate(rowContentPad, headerH*0.5)
                    UiAlign("left middle")
                    UiFont(FONT_BOLD, headerFontSize)
                    UiColor(COLOR_WHITE)
                    UiText(name)
                UiPop()

                UiPush()
                    UiTranslate(scoreX, headerH*0.5)
                    UiAlign("right middle")
                    UiFont(FONT_BOLD, headerFontSize)
                    UiColor(COLOR_WHITE)
                    UiText(scoreText)
                UiPop()

                if teamPlaces[teamId] == 1 and UiHasImage("MOD/gfx/lead_ico.png") then
                    UiPush()
                        UiFont(FONT_BOLD, headerFontSize)
                        local scoreW = UiGetTextSize(scoreText)
                        local iconSize = headerH - 1
                        local iw, ih = UiGetImageSize("MOD/gfx/lead_ico.png")
                        local iconScale = iconSize / math.max(iw, ih)
                        UiTranslate(scoreX - 62 - iconSize*0.5, headerH*0.5)
                        UiAlign("center middle")
                        UiColor(COLOR_WHITE)
                        UiScale(iconScale, iconScale)
                        UiImage("MOD/gfx/lead_ico.png")
                    UiPop()
                end
            UiPop()
        end

        local function drawPlayerRow(teamId, p, place)
            local c = rallyGetUiColor(teamId)
            local pname = GetPlayerName(p) or GetTranslatedStringByKey("MRALLY_PLAYER")
            if rallyIsSoloMode() then
                pname = tostring(place)..". "..pname
            end
            local score = (shared.individualscore and shared.individualscore[p]) or 0
            if rallyIsSoloMode() then
                score = (shared.score and shared.score[teamId]) or score
            end
            local scoreText = tostring(score)
            local rowHeight = rowH - 2
            local rowWidth = boardW - pad*2
            local scoreX = rowWidth - rowContentPad
            local avatarSize = rowHeight - 2
            local avatarX = rowContentPad
            local nameX = avatarX + avatarSize + 8
            local isLocal = (p == localPlayer)

            

            UiFont(FONT_BOLD, fontSize)
            local scoreW = UiGetTextSize(scoreText)
            local maxNameW = math.max(40, scoreX - 90 - nameX)
            local _, displayedName = uiTextConstrained(pname, FONT_BOLD, fontSize, maxNameW)

            UiPush()
                UiColor(rallyIsSoloMode() and hudGetSoloPanelColor() or {c[1], c[2], c[3], 0.60})
                UiImageBox("ui/common/box-solid-6.png", rowWidth, rowHeight, 8, 8)

                UiPush()
                    UiTranslate(avatarX, (rowHeight - avatarSize) * 0.5)
                    uiDrawPlayerImage(p, avatarSize, avatarSize, 4, {c[1], c[2], c[3], 1}, 2)
                UiPop()

                UiPush()
                    UiTranslate(nameX, rowHeight*0.5)
                    UiAlign("left middle")
                    UiFont(FONT_BOLD, fontSize)
                    if isLocal then 
                        UiColor(COLOR_YELLOW)
                    else
                        UiColor(COLOR_WHITE)
                    end
                    UiText(displayedName)
                UiPop()

                UiPush()
                    UiTranslate(scoreX, rowHeight*0.5)
                    UiAlign("right middle")
                    UiFont(FONT_BOLD, fontSize)
                    if isLocal then 
                        UiColor(COLOR_YELLOW)
                    else
                        UiColor(COLOR_WHITE)
                    end
                    UiText(scoreText)
                UiPop()

                if rallyIsSoloMode() and teamPlaces[teamId] == 1 and UiHasImage("MOD/gfx/lead_ico.png") then
                    UiPush()
                        UiFont(FONT_BOLD, headerFontSize)
                        local iconSize = headerH - 1
                        local iw, ih = UiGetImageSize("MOD/gfx/lead_ico.png")
                        local iconScale = iconSize / math.max(iw, ih)
                        UiTranslate(scoreX - 62 - iconSize*0.5, headerH*0.5)
                        UiAlign("center middle")
                        UiColor(COLOR_WHITE)
                        UiScale(iconScale, iconScale)
                        UiImage("MOD/gfx/lead_ico.png")
                    UiPop()
                end

                if shared.designatedDriver then
                    local driver = shared.designatedDriverTeam and shared.designatedDriverTeam[teamId] or nil
                    if driver == p then
                        UiPush()
                            UiFont(FONT_BOLD, headerFontSize)
                            local scoreW = UiGetTextSize(scoreText)
                            local iconSize = headerH - 1
                            local iw, ih = UiGetImageSize("MOD/gfx/driver_ico.png")
                            local iconScale = iconSize / math.max(iw, ih)
                            UiTranslate(scoreX - 62 - iconSize*0.5, headerH*0.5)
                            UiAlign("center middle")
                            UiColor(COLOR_WHITE)
                            UiScale(iconScale, iconScale)
                            UiImage("MOD/gfx/driver_ico.png")
                        UiPop()
                    end
                end

                if shared.individualTrack and weakestLinkByPlayer[p] then
                    UiPush()
                        UiFont(FONT_BOLD, headerFontSize)
                        local scoreW = UiGetTextSize(scoreText)
                        local iconSize = headerH - 1
                        local iw, ih = UiGetImageSize("MOD/gfx/weaklink_ico.png")
                        local iconScale = iconSize / math.max(iw, ih)
                        UiTranslate(scoreX - 62 - iconSize*0.5, headerH*0.5)
                        UiAlign("center middle")
                        UiColor(COLOR_WHITE)
                        UiScale(iconScale, iconScale)
                        UiImage("MOD/gfx/weaklink_ico.png")
                    UiPop()
                end
            UiPop()
        end

        -- Animate + draw entries (y position animates when ranks change)
        for i = 1, #entries do
            local e = entries[i]
            local varName = client._lbAnim.varPrefix .. e.key

            if _G[varName] == nil then
                _G[varName] = e.targetY
            end

            SetValue(varName, e.targetY, "easeout", 0.18)
            local yAnim = _G[varName] or e.targetY

            UiPush()
                UiTranslate(0, yAnim)
                if e.kind == "team" then
                    drawTeamHeader(e.teamId, e.place)
                else
                    drawPlayerRow(e.teamId, e.player, e.place)
                end
            UiPop()
        end

    UiPop()
end





function client.continueButton()
    ServerCall("server.continueButtonServer")
end
function server.continueButtonServer()
    -- Ignore duplicate requests while the next level is being loaded.
    if server.continueRequested then return end
    server.continueRequested = true

    if shared.tournament then 
        nextTorunamentTrack()
    else
        StartLevel("main_rally","MOD/main.xml","rally")
    end
end


function nextTorunamentTrack()
    saveTeams()
    
    local tournamentId = GetInt("savegame.mod.tournament.id")
    local trackIndex = GetInt("savegame.mod.tournament.trackIndex")
    trackIndex = trackIndex + 1
    SetInt("savegame.mod.tournament.trackIndex", trackIndex)


    --If we are running a quick tournament
    local csv = GetString("savegame.mod.tournament.quicktournament")

    local ids = {}
    for id in csv:gmatch("([^,]+)") do
        ids[#ids+1] = id:match("^%s*(.-)%s*$")
    end

    local tournamentLength = 1

    if csv ~= "" then
        tournamentLength = #ids

        if trackIndex <= tournamentLength then        
            SetString("savegame.mod.trackName",levelData[ids[trackIndex]].name)        
            StartLevel(ids[trackIndex] .. "_rally",levelData[ids[trackIndex]].file, "rally")
            return
        end
    else
        tournamentLength = #tournamentData[tournamentId]

        if trackIndex <= tournamentLength then        
            SetString("savegame.mod.trackName",levelData[tournamentData[tournamentId][trackIndex]].name)        
            StartLevel(tournamentData[tournamentId][trackIndex] .. "_rally",levelData[tournamentData[tournamentId][trackIndex]].file, "rally")
            return
        end
    end

    StartLevel("main_podiumlogic","MOD/main.xml","podiumlogic")
end

-- Save current team layout as a string
function saveTeams()
    local pt = teamsGetPlayerTeamsList() or {}   -- { [playerId] = teamId }
    local byTeam = {}
    local maxTeamId = 0

    for pid, tid in pairs(pt) do
        if type(tid) == "number" and tid >= 1 then
            if tid > maxTeamId then maxTeamId = tid end
            byTeam[tid] = byTeam[tid] or {}
            byTeam[tid][#byTeam[tid] + 1] = pid
        end
    end

    -- Serialize to dense 1..maxTeamId, preserving empties
    local chunks = {}
    for i = 1, maxTeamId do
        local players = byTeam[i] or {}
        chunks[i] = table.concat(players, ",")   -- empty team -> ""
    end

    local s = table.concat(chunks, "|")
    SetString("savegame.mod.tournament.savedTeams", s)
end

function checkPointParticles(pos)
	intensity = 4.0
	dir = Vec(0, -1, 0)

	local count = math.floor(10 * intensity)
	local speed = 7

	ParticleReset()
	ParticleType("plain")
	ParticleTile(4)
	ParticleColor(1.0, 0.6, 0.4,   1.0, 0.3, 0.2)
	ParticleRadius(0.008, 0.0)
	ParticleAlpha(1.0, 0.0, "easeout")
	ParticleEmissive(8.0, 0.0, "easeout")
	ParticleGravity(-8, -16, "linear")
	ParticleDrag(0.05, 0.01, "linear")
	ParticleStretch(1.0)
	ParticleCollide(0.0, 1.0, "linear")
	ParticleSticky(0)

	for i = 1, count do
		local coneDir = randInCone(dir, 0.6)

		-- Slight upward bias helps give them airtime before the first impact
		local vel = VecScale(coneDir, randf(speed * 0.7, speed * 1.2))
		vel = VecAdd(vel, Vec(randf(-1.2, 1.2), randf(0.6, 2.0), randf(-1.2, 1.2)))

		-- Long lifetime so they can travel + bounce a couple times
		local lifetime = randf(1.8, 3.8) + 0.2 * intensity

		local p = VecAdd(pos, Vec(randf(-0.06, 0.06), randf(-0.06, 0.06), randf(-0.06, 0.06)))
		SpawnParticle(p, vel, lifetime)
	end
end

function clamp(x, a, b) return math.max(a, math.min(b, x)) end
function randf(a, b) return a + (b - a) * math.random() end

function randUnit()
	local z = randf(-1, 1)
	local t = randf(0, math.pi * 2)
	local r = math.sqrt(math.max(0, 1 - z*z))
	return Vec(r * math.cos(t), z, r * math.sin(t))
end

function randInCone(dir, spread)
	local d = VecNormalize(dir)
	local v = randUnit()
	local mix = clamp(spread, 0, 1)
	return VecNormalize(VecAdd(VecScale(d, 1.0 - mix), VecScale(v, mix)))
end

local rulesPanelStyle = {
    width = 300,
    padding = 20,
    rightMargin = 40,
    yOffset = 150,
    gap = 20,
    radius = 8,
    headingFontSize = 26 * FONT_SCALE,
    bodyFontSize = 26,
}

function client.drawRulesInfo(measureOnly, panelWidth)
    UiPush()
        UiAlign("left top")
        UiTextAlignment("left")
        local padding = rulesPanelStyle.padding
		local width = panelWidth or rulesPanelStyle.width
		local rowGap = 10
		local header = "loc@MRALLY_RULES"
		local contentWidth = width - (padding * 2)
		local valueGap = 24
		UiWordWrap(1000000)
		local rowFontSize = rulesPanelStyle.bodyFontSize
		local toolsValue = client.description_tools or ""
		local powerupsValue = client.description_powerups or ""
		local timeValue = client.description_time or ""
		local rows = {
			{"loc@MRALLY_MODE_COLON", client.description_checkpointlogic or ""},
			{"loc@MRALLY_TOOL_SPAWN_COLON", toolsValue},
			{"loc@MRALLY_POWERUPS_COLON", powerupsValue},
			{"loc@MRALLY_TIME_COLON", timeValue}
		}
		UiFont(FONT_BOLD, rulesPanelStyle.headingFontSize)
		local requiredWidth, headerHeight = UiGetTextSize(header)
		local height = padding * 2 + headerHeight + 20
		for i, row in ipairs(rows) do
			UiFont(FONT_BOLD, rowFontSize)
			local labelWidth, labelHeight = UiGetTextSize(row[1])
			UiFont("regular.ttf", rowFontSize)
			local valueWidth, valueHeight = UiGetTextSize(row[2])
			requiredWidth = math.max(requiredWidth, labelWidth + valueGap + valueWidth)
			row.height = math.max(labelHeight, valueHeight)
			height = height + row.height + (i < #rows and rowGap or 0)
		end
		width = panelWidth or math.ceil(math.max(rulesPanelStyle.width, requiredWidth + padding * 2))
		contentWidth = width - padding * 2
		if measureOnly then
			UiPop()
			return height, width
		end

		uiDrawPanel(width, height, rulesPanelStyle.radius)

		UiTranslate(padding, padding)
		UiAlign("top left")

		UiFont(FONT_BOLD, rulesPanelStyle.headingFontSize)
		UiColor(COLOR_YELLOW)
		UiText(header)
		UiTranslate(0, headerHeight + 20)

		for i = 1, #rows do
			local row = rows[i]

			UiPush()
				UiAlign("top left")
				UiFont(FONT_BOLD, rowFontSize)
				UiColor(COLOR_WHITE)
				UiText(row[1])
			UiPop()

			UiPush()
				UiAlign("top right")
				UiTranslate(contentWidth, 0)
				UiFont("regular.ttf", rowFontSize)
				UiTextAlignment("right")
				UiColor(COLOR_WHITE)
				UiText(row[2])
			UiPop()

			UiTranslate(0, row.height + rowGap)
		end
    UiPop()
end
function client.scoringModeInfo(measureOnly, panelWidth)
    local checkpointLogic = client.description_checkpointlogic_mode
    local heading = ""
    local lines = {}

    if checkpointLogic == CHECKPOINT_LOGIC_TEAM then
        heading = "loc@MRALLY_MODE_TEAM_SCORING"
        lines = {
            "loc@MRALLY_MODE_TEAM_LINE_1",
            "loc@MRALLY_MODE_TEAM_LINE_2",
        }
    elseif checkpointLogic == CHECKPOINT_LOGIC_DESIGNATED_DRIVER then
        heading = "loc@MRALLY_MODE_DESIGNATED_DRIVER"
        lines = {
            "loc@MRALLY_MODE_DRIVER_LINE_1",
            "loc@MRALLY_MODE_DRIVER_LINE_2",
            "loc@MRALLY_MODE_DRIVER_LINE_3"
        }
    elseif checkpointLogic == CHECKPOINT_LOGIC_WEAKEST_LINK then
        heading = "loc@MRALLY_MODE_WEAKEST_LINK"
        lines = {
            "loc@MRALLY_MODE_WEAKEST_LINE_1",
            "loc@MRALLY_MODE_WEAKEST_LINE_2",
            "loc@MRALLY_MODE_WEAKEST_LINE_3"
        }
    elseif checkpointLogic == CHECKPOINT_LOGIC_SOLO then
        heading = "loc@MRALLY_MODE_SOLO"
        lines = {
            "loc@MRALLY_MODE_SOLO_LINE_1",
            "loc@MRALLY_MODE_SOLO_LINE_2",
        }
    else
        return 0, 0
    end

    local padding = rulesPanelStyle.padding
    local width = panelWidth or rulesPanelStyle.width
    local contentWidth = width - padding * 2
    local lineGap = 10

    UiPush()
        UiAlign("left top")
        UiTextAlignment("left")
        UiWordWrap(contentWidth)
        UiFont(FONT_BOLD, rulesPanelStyle.headingFontSize)
        local _, headingHeight = UiGetTextSize(heading)

        UiFont("regular.ttf", rulesPanelStyle.bodyFontSize)
        local lineHeights = {}
        local contentHeight = headingHeight + 20
        for i = 1, #lines do
            local _, height = UiGetTextSize(lines[i])
            lineHeights[i] = height
            contentHeight = contentHeight + height
            if i < #lines then contentHeight = contentHeight + lineGap end
        end
        local panelHeight = contentHeight + padding * 2
        if measureOnly then
            UiPop()
            return panelHeight, width
        end
        uiDrawPanel(width, panelHeight, rulesPanelStyle.radius)

        UiTranslate(padding, padding)
        UiFont(FONT_BOLD, rulesPanelStyle.headingFontSize)
        UiColor(COLOR_YELLOW)
        UiText(heading)
        UiTranslate(0, headingHeight + 20)

        UiFont("regular.ttf", rulesPanelStyle.bodyFontSize)
        UiColor(COLOR_WHITE)
        for i = 1, #lines do
            UiText(lines[i])
            UiTranslate(0, lineHeights[i] + lineGap)
        end
    UiPop()
end

function client.drawRulesPanels()
    local rulesHeight, width = client.drawRulesInfo(true)
    local scoringHeight = client.scoringModeInfo(true, width)
    local gap = scoringHeight > 0 and rulesPanelStyle.gap or 0
    local totalHeight = scoringHeight + gap + rulesHeight
    local margin = rulesPanelStyle.rightMargin
    local scale = math.min(1, math.max(1, UiHeight() - margin * 2) / totalHeight,
        math.max(1, UiWidth() - margin * 2) / width)
    local preferredTop = UiMiddle() + rulesPanelStyle.yOffset - (scoringHeight + gap) * scale
    local top = math.max(margin, math.min(preferredTop, UiHeight() - margin - totalHeight * scale))

    UiPush()
        UiTranslate(UiWidth() - margin - width * scale, top)
        UiScale(scale)
        client.scoringModeInfo(false, width)
        UiTranslate(0, scoringHeight + gap)
        client.drawRulesInfo(false, width)
    UiPop()
end

function gameModeInfo(text,icon)
    if text == nil then
        return
    end

    local infoText = rallyTranslateDisplayText(tostring(text))

    UiPush()
        UiAlign("center top")
        UiTranslate(UiCenter(), 142)
        UiFont(FONT_BOLD, 28)

        local paddingX = 10
        local paddingY = 10
        local iconGap = 8
        local textW, textH = UiGetTextSize(infoText)
        local iconSize = 32
        local contentW = textW
        local contentH = textH
        if icon ~= nil then
            contentW = contentW + iconGap + iconSize
            if iconSize > contentH then
                contentH = iconSize
            end
        end
        local boxW = contentW + paddingX * 2
        local boxH = 22 + paddingY * 2
        UiColor(0.8, 0.251, 0.2, .9)
        UiImageBox("ui/common/box-solid-6.png", boxW, boxH, 6, 6)

        UiColor(COLOR_WHITE)
        UiPush()
            UiAlign("left top")
            UiTranslate(-contentW * 0.5, paddingY + (22 - textH) * 0.5)
            UiTextShadow(0, 0, 0, 0.5, 2.0)
            UiText(infoText)
            if icon ~= nil then
                UiTranslate(textW + iconGap, (textH - iconSize) * 0.5)
                UiImageBox(icon, iconSize, iconSize, 0, 0)
            end
        UiPop()
    UiPop()
end
