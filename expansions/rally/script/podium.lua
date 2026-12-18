#version 2
#include "script/mp/lib/mp.lua"
#include "rally_hud.lua"

server.teamSetupDone = false
server.countDown = 3
client.countDown = 8

spawns1 = nil
spawns2 = nil
spawns3 = nil
spawnsRest = nil


shared.tournamentScore = {}
shared.tournamentRoundScore = {}

server.placedOnPodium = {}
server.winnerAwarded = {}
server.tournamentTracking = {}

CHARACTER_UNLOCK = 5
CHECKPOINT_LOGIC_SOLO = 4
NORMAL_TEAM_COUNT = 6
SOLO_TEAM_COUNT = 12
TOURNAMENT_RACE_COUNT = 4
teamCount = NORMAL_TEAM_COUNT
shared.soloMode = false

local function podiumTranslateDisplayText(text)
    if type(text) == "string" and string.sub(text, 1, 4) == "loc@" then
        return GetTranslatedStringByKey(text)
    end
    return text
end

local TOURNAMENT_SCORE_TEAM_NAMES = {
    "Team Red", "Team Blue", "Team Green", "Team Yellow", "Team Purple", "Team Orange"
}

local function podiumGetTournamentScoreKey(teamId)
    local teamName = TOURNAMENT_SCORE_TEAM_NAMES[teamId] or ("Solo "..tostring(teamId))
    return "savegame.mod.tournament.score."..teamName
end

function podiumIsSoloMode()
    return shared.soloMode == true or (GetFloat("savegame.mod.settings.checkpointlogic") == CHECKPOINT_LOGIC_SOLO and IsPlayerHost())
end

function podiumGetModeTeamCount()
    if podiumIsSoloMode() then
        return SOLO_TEAM_COUNT
    end
    return NORMAL_TEAM_COUNT
end

function podiumGetSoloUiColor()
    return hudGetSoloUiColor()
end

function podiumGetUiColor(teamId)
    if podiumIsSoloMode() then
        return podiumGetSoloUiColor()
    end
    return teamsGetColor(teamId) or COLOR_WHITE
end

function podiumGetTeamDisplayName(teamId)
    if podiumIsSoloMode() then
        local players = teamsGetTeamPlayers(teamId) or {}
        if #players > 0 then
            return GetPlayerName(players[1]) or "loc@MRALLY_PLAYER"
        end
    end
    return teamsGetName(teamId)
end

function podiumGetResultDisplayGroups(groups)
    if not podiumIsSoloMode() then return groups end
    if #groups == 0 then return groups end

    local rows = {}
    for i=1,#groups do
        if groups[i].rows and groups[i].rows[1] then
            rows[#rows+1] = groups[i].rows[1]
        end
    end

    return {{
        name = "",
        color = groups[1].color,
        outline = groups[1].outline,
        rows = rows
    }}
end

function podiumGetModeTeamColors()
    local colors = { team1Color, team2Color, team3Color, team4Color, team5Color, team6Color }

    if podiumIsSoloMode() then
        colors = {}
        for i = 1, SOLO_TEAM_COUNT do
            colors[i] = COLOR_WHITE
        end
    end

    return colors
end

function podiumGetModeTeamNames()
    local names = {team1Name, team2Name, team3Name, team4Name, team5Name, team6Name}

    if podiumIsSoloMode() then
        names = {}
        for i = 1, SOLO_TEAM_COUNT do
            names[i] = "loc@MRALLY_SOLO_"..i
        end
    end

    return names
end

function podiumTeamsTick(dt)
    if podiumIsSoloMode() then return false end
    return teamsTick(dt)
end

function server.init()
    shared.soloMode = GetFloat("savegame.mod.settings.checkpointlogic") == CHECKPOINT_LOGIC_SOLO
    teamCount = podiumGetModeTeamCount()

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


    spawns1 = FindLocations("spawn1",true)
    spawns2 = FindLocations("spawn2",true)
    spawns3 = FindLocations("spawn3",true)
    spawnsRest = FindLocations("spawn",true)
    teamsInit(teamCount)
	teamsSetNames(podiumGetModeTeamNames())
    teamsSetColors(podiumGetModeTeamColors())

    for round = 1, TOURNAMENT_RACE_COUNT do shared.tournamentRoundScore[round] = {} end
    for i = 1, teamCount do
        shared.tournamentScore[i] = GetInt(podiumGetTournamentScoreKey(i))
        for round = 1, TOURNAMENT_RACE_COUNT do
            local key = podiumGetTournamentScoreKey(i)..".round."..tostring(round)
            if HasKey(key) then shared.tournamentRoundScore[round][i] = GetInt(key) end
        end
    end
    
    
	
end

function server.tick(dt)
    podiumTeamsTick(dt)
    server.countDown = server.countDown - dt

    PlayMusic("MOD/music/podium.ogg")

    if server.countDown > 0 then
        for p in Players() do
            DisablePlayerInput(p)
        end
    end 

    if teamsIsSetup() then
        for p in PlayersAdded() do 
            local spawnTransforms = {spawns1,spawns2,spawns3,spawnsRest}

            server.placedOnPodium[p] = false
                
            local playerIds = GetAllPlayers()
            local buckets, scores = buildBucketsByTeamScore(playerIds)
            for i=1,#buckets do
                for j=1,#buckets[i] do
                    local index = i
                    if index > 4 then
                        index = 4
                    end
                    local spawns = spawnTransforms[index]
                    local t = GetLocationTransform(spawns[math.random(#spawns)])
                    if not server.placedOnPodium[buckets[i][j]] then
                        --DebugPrint("Set player "..buckets[i][j])
                        server.placedOnPodium[buckets[i][j]] = true
                        SetPlayerTransform(t,buckets[i][j])

                        
                        if not server.tournamentTracking[buckets[i][j]] then
                            server.tournamentTracking[buckets[i][j]] = true
                            ClientCall(buckets[i][j], "client.increaseNumTournaments")
                        end
                        if i == 1 and not server.winnerAwarded[buckets[i][j]] then
                            server.winnerAwarded[buckets[i][j]] = true
                            ClientCall(buckets[i][j], "client.increaseGoldTournaments")
                        end
                        if i == 2 and not server.winnerAwarded[buckets[i][j]] then
                            server.winnerAwarded[buckets[i][j]] = true
                            ClientCall(buckets[i][j], "client.increaseSilverTournaments")
                        end
                        if i == 3 and not server.winnerAwarded[buckets[i][j]] then
                            server.winnerAwarded[buckets[i][j]] = true
                            ClientCall(buckets[i][j], "client.increaseBronzeTournaments")
                        end
                    end
                end
            end
        end

        
    end

    if not server.teamSetupDone then
        server.teamSetupDone = true
        
        local str = GetString("savegame.mod.tournament.savedTeams")
        if str and str ~= "" then
            local s = GetString("savegame.mod.tournament.savedTeams") or ""
            if s == "" then
                --DebugPrint("[loadTeams] No saved teams found")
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
            teamsSetTeams(teams)
            teamsStart(true)
        end
    end
    
end


function getTeamScore(teamId)
    if not teamId then return 0 end
    return GetInt(podiumGetTournamentScoreKey(teamId)) or 0
end

--- Groups playerIds into buckets by team score, then returns buckets sorted by score desc.
-- @param playerIds  array-like table of player ids (e.g. {101, 102, 103, ...})
-- @return buckets   array where buckets[1] has highest-score players, buckets[2] next, ...
-- @return scores    array of the corresponding scores for each bucket (optional but handy)
function buildBucketsByTeamScore(playerIds)
    -- 1) Bucket players by numeric score
    local bucketsByScore = {}      -- [score] = {playerId, ...}
    local seenScores = {}          -- array of distinct scores to sort later
    local scoreSeenMap = {}        -- set-like table to track distinct scores
    local teamScoreCache = {}      -- cache teamId -> score (avoid repeated GetInt)

    for i = 1, #shared.tournamentScore do
        if not scoreSeenMap[shared.tournamentScore[i]] then
            scoreSeenMap[shared.tournamentScore[i]] = true
            table.insert(seenScores, shared.tournamentScore[i])
        end
    end

    for _, pid in ipairs(playerIds) do
        local teamId = teamsGetTeamId(pid)
        local score = teamScoreCache[teamId]
        if score == nil then
            score = getTeamScore(teamId)
            teamScoreCache[teamId] = score
        end

        if bucketsByScore[score] == nil then
            bucketsByScore[score] = {}
            if not scoreSeenMap[score] then
                scoreSeenMap[score] = true
                table.insert(seenScores, score)
            end
        end
        table.insert(bucketsByScore[score], pid)
    end

    -- 2) Sort the distinct scores descending
    table.sort(seenScores, function(a, b) return a > b end)

    -- 3) Build the ordered list-of-lists
    local orderedBuckets = {}
    for i, score in ipairs(seenScores) do
        orderedBuckets[i] = bucketsByScore[score] or {}
    end

    return orderedBuckets, seenScores
end

cameraTransform = nil
function client.init()
    local c = FindLocation("camera",true)
    cameraTransform = GetLocationTransform(c)
end
function client.tick(dt)
    client.countDown = client.countDown - dt
    if client.countDown > 0 then
        SetCameraTransform(cameraTransform)        
    end
end

function client.drawPodiumTournamentResults(bannerLabel, bannerColor, groups)
    local panel = {names = {}, places = {}, players = podiumIsSoloMode() and {} or nil, localRows = {}, colors = {}, scores = {}, totals = {}}
    for round = 1, TOURNAMENT_RACE_COUNT do panel.scores[round] = {} end
    local previousScore, place = nil, 0
    for i = 1, #groups do
        local group = groups[i]
        local score = shared.tournamentScore[group.teamId] or 0
        if score ~= previousScore then place, previousScore = i, score end
        panel.names[i] = podiumTranslateDisplayText(group.name)
        panel.places[i] = place
        panel.localRows[i] = group.teamId == teamsGetTeamId(GetLocalPlayer())
        if panel.players then panel.players[i] = group.rows[1].player end
        panel.colors[i] = panel.players and hudGetSoloPanelColor() or {group.color[1], group.color[2], group.color[3]}
        panel.totals[i] = score
        for round = 1, TOURNAMENT_RACE_COUNT do
            panel.scores[round][i] = shared.tournamentRoundScore[round][group.teamId]
        end
    end
    hudDrawResults(bannerLabel, bannerColor, "", {}, {}, client.continueButton, nil, nil, panel)
end

function client.draw(dt)
    if not teamsIsSetup() then return end
    teamCount = podiumGetModeTeamCount()
    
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

    local groups = {}
    
    for i=1,#activeTeamIds do
        local teamMembers = teamsGetTeamPlayers(activeTeamIds[i])
        
        local rows = {} 
        for j=1,#teamMembers do
            rows[#rows+1] = { player=teamMembers[j], columns = { shared.tournamentScore[teamsGetTeamId(teamMembers[j])]}}
        end
        groups[#groups+1] = {teamId=activeTeamIds[i], name=podiumGetTeamDisplayName(activeTeamIds[i]), color=podiumGetUiColor(activeTeamIds[i]), outline= true, rows = rows}
    end
    
    -- Sort on score
    table.sort(groups, function(a, b)
        if a.rows[1].columns[1] ~= b.rows[1].columns[1] then return a.rows[1].columns[1] > b.rows[1].columns[1] end
        return a.teamId < b.teamId
    end)
    if #groups == 0 then return end
    
    local winnerName = groups[1].name
    local winnerDisplayName = podiumTranslateDisplayText(winnerName)
    local rgb = groups[1].color

    local bannerText = GetTranslatedStringByKey("MRALLY_RESULT_WINS,"..winnerDisplayName)

    --Check for a tie
    if activeTeamCount > 1 then
        if groups[1].rows[1].columns[1] > groups[2].rows[1].columns[1] then
            --One winner team    
            client.drawPodiumTournamentResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, groups)
            
        else
            --It's a tie!
            local tieText = "loc@MRALLY_RESULT_TIE"
            local tiecolors = {}
            tiecolors[#tiecolors+1] = groups[1].color
            tiecolors[#tiecolors+1] = groups[2].color
            
            if activeTeamCount > 2 then
                if groups[1].rows[1].columns[1] == groups[3].rows[1].columns[1] then
                    tieText = podiumIsSoloMode() and "loc@MRALLY_RESULT_THREE_PLAYER_TIE" or "loc@MRALLY_RESULT_THREE_TEAM_TIE"
                    tiecolors[#tiecolors+1] = groups[3].color
                end
            end
            if activeTeamCount > 3 then
                if groups[1].rows[1].columns[1] == groups[4].rows[1].columns[1] then
                    tieText = podiumIsSoloMode() and "loc@MRALLY_RESULT_FOUR_PLAYER_TIE" or "loc@MRALLY_RESULT_FOUR_TEAM_TIE"
                    tiecolors[#tiecolors+1] = groups[4].color
                end
            end
            if activeTeamCount > 4 then
                if groups[1].rows[1].columns[1] == groups[5].rows[1].columns[1] then
                    tieText = podiumIsSoloMode() and "loc@MRALLY_RESULT_FIVE_PLAYER_TIE" or "loc@MRALLY_RESULT_FIVE_TEAM_TIE"
                    tiecolors[#tiecolors+1] = groups[5].color
                end
            end                
            if activeTeamCount > 5 then
                if groups[1].rows[1].columns[1] == groups[6].rows[1].columns[1] then
                    tieText = podiumIsSoloMode() and "loc@MRALLY_RESULT_SIX_PLAYER_TIE" or "loc@MRALLY_RESULT_SIX_TEAM_TIE"
                    tiecolors[#tiecolors+1] = groups[6].color
                end
            end

            -- Mix all the tie teams colors
            local tiergb = {0,0,0}
            for i=1, #tiecolors do
                tiergb[1] = tiergb[1] + tiecolors[i][1] * (1/#tiecolors)
                tiergb[2] = tiergb[2] + tiecolors[i][2] * (1/#tiecolors)
                tiergb[3] = tiergb[3] + tiecolors[i][3] * (1/#tiecolors)
            end
            
            client.drawPodiumTournamentResults(tieText, {tiergb[1], tiergb[2], tiergb[3], 0.75}, groups)
        end
    else
        --One winner team, the only team   
        if podiumIsSoloMode() then
            bannerText = GetTranslatedStringByKey("MRALLY_RESULT_ONLY_PLAYER_WINS,"..winnerDisplayName)
        else
            bannerText = GetTranslatedStringByKey("MRALLY_RESULT_ONLY_TEAM_WINS,"..winnerDisplayName)
        end
        
        
        client.drawPodiumTournamentResults(bannerText, {rgb[1], rgb[2], rgb[3], 0.75}, groups)
        
    end
end

function client.continueButton()
    ServerCall("server.continueButtonServer")
end
function server.continueButtonServer()
    ClearKey("savegame.mod.tournament")
    StartLevel("main_rally","MOD/main.xml","rally")
end

function client.increaseNumTournaments()
    local totalTournaments = GetInt("savegame.mod.playerstats.total")
    totalTournaments = totalTournaments + 1
    SetInt("savegame.mod.playerstats.total", totalTournaments)
end
function client.increaseBronzeTournaments()
    local bronzeTournaments = GetInt("savegame.mod.playerstats.bronze")
    bronzeTournaments = bronzeTournaments + 1
    SetInt("savegame.mod.playerstats.bronze", bronzeTournaments)
end
function client.increaseSilverTournaments()
    local silverTournaments = GetInt("savegame.mod.playerstats.silver")
    silverTournaments = silverTournaments + 1
    SetInt("savegame.mod.playerstats.silver", silverTournaments)
end
function client.increaseGoldTournaments()
    local goldTournaments = GetInt("savegame.mod.playerstats.gold")
    goldTournaments = goldTournaments + 1
    SetInt("savegame.mod.playerstats.gold", goldTournaments)

    if goldTournaments >= CHARACTER_UNLOCK then
        --Unlock character
        SetBool("savegame.mod.character_unlocked", true)
    end
end
