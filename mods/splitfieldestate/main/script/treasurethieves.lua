#version 2
--Original Owner: Kabi
--Current Owner: Kabi

#include "script/include/common.lua"

#include "../../mplib/mp.lua"
#include "script/include/player.lua"

#include "script/toolanimation.lua"

RESPAWN_TIME = 25.0

server.treasures = {} --all treasure bodies
shared.carriedTreasure = {} --index in array = playerID, array element = index of treasure
server.yellowTriggers = {} --vault triggers
server.blueTriggers = {} --vault triggers
server.initialized = false
server.toolBeforeTreasure = {}
server.treasureTools = {}
server.spawnedTeamMembers = {0, 0}

server.playerCash = {}

shared.round = 0
shared.maxRound = 6

shared.blueScore = 0
shared.yellowScore = 0

shared.gameOver = false

shared.roundStarted = false
shared.maxTime = 4*60
shared.roundTime = shared.maxTime
shared.roundScores = {}

defaultLoadout = {{"sledge", 0}, {"extinguisher", 0}, {"spraycan", 0}, {"plank", 15}}

function server.init()
	SetBool("level.sandbox.disabled", true, true)
	--get all the treasures in the level
	server.treasures = FindBodies("treasure", true)
	RegisterTool("treasure", "loc@TOOL_NAME_TREASURE", "LEVEL/prefab/treasure_tool.xml", 6)

	team1Color = {0.239, 0.365, 0.698}
	team2Color = {0.78, 0.608, 0.18}
	team1Name = "loc@TT_TEAM_NAME_BLUE"
	team2Name = "loc@TT_TEAM_NAME_YELLOW"

    local locs = FindLocations("teamspawn", true)
	local teamSpawnTransforms = {}
	teamSpawnTransforms[1] = {}
	teamSpawnTransforms[2] = {}

	for i=1, #locs do
		local team = tonumber(GetTagValue(locs[i], "teamspawn"))
		teamSpawnTransforms[team][1 + #teamSpawnTransforms[team]] = GetLocationTransform(locs[i])
    end

    teamsInit(2)
	teamsSetNames({team1Name, team2Name})
	teamsSetColors({ team1Color, team2Color })
	
	toolsInit()
	toolsSetDropToolsOnDeath(true)
	toolsPreventToolDrop("treasure")

    statsInit()
	hudInit(false)
	
	spawnInit()
	spawnSetRespawnTime(RESPAWN_TIME)
	spawnSetDefaultLoadout(defaultLoadout)
	spawnSetSpawnTransforms(teamSpawnTransforms[1], 1)
	spawnSetSpawnTransforms(teamSpawnTransforms[2], 2)

	--get each team's vault triggers
	server.yellowTriggers = FindTriggers("yellowtrigger",true)
	server.blueTriggers = FindTriggers("bluetrigger",true)
	for i=1,shared.maxRound do
		shared.roundScores[i] = {nil, nil} --round scores for each team
	end
end

--trim aboumt of treasures based on player count.
--if player count is 3, there will be 3 treasures per team.
function ScaleTreasureAmount()
	local treasureAmount = GetPlayerCount()

	local blueTreasures = 1
	local yellowTreasures = 1
	--loop through all treasures
	for i=1, #server.treasures do
		--loop through each team's vault and remove treasures.
		for j=1, #server.blueTriggers do
			if IsBodyInTrigger(server.blueTriggers[j], server.treasures[i]) then
				--if we have looped through more treasures than we want to keep, remove the rest.
				if blueTreasures > treasureAmount then
					Delete(server.treasures[i])
				else
					blueTreasures = blueTreasures + 1
				end
			end			
		end
		for j=1, #server.yellowTriggers do
			if IsBodyInTrigger(server.yellowTriggers[j], server.treasures[i]) then
				if yellowTreasures > treasureAmount then
					Delete(server.treasures[i])
				else
					yellowTreasures = yellowTreasures + 1
				end
			end
		end
	end
	
	--update treasure list
	server.treasures = {}
	server.treasures = FindBodies("treasure", true)
end

function isPlayerDefending(playerId) 
	return ((shared.round % 2) + 1 == teamsGetTeamId(playerId)) 
end

function isPlayerOnOpponentSide(playerId)
	teamId = teamsGetTeamId(playerId)
	local playerTransform = GetPlayerTransform(playerId)
	local sign = (teamId == 1 and 1 or -1)
	return playerTransform.pos[1] * sign > 0
end
--NOTE: HACKY and bad, should probably be combined with isPlayerOnOpponentSide()
function isPlayerOnWrongSide(playerId)
	local isOnWrongSide = false
	teamId = teamsGetTeamId(playerId)
	local playerTransform = GetPlayerTransform(playerId)
	if shared.round % 2 == 0 then --if this is an even number of rounds
		if teamId == 2 and playerTransform.pos[1] < 0 then --on team 2 and play as thieves and are on the defender's side
			isOnWrongSide = true
		elseif teamId == 1 and playerTransform.pos[1] > 0 then --on team 1 and play as defender and are on the thieves side
			isOnWrongSide = true
		end
	else
		if teamId == 1 and playerTransform.pos[1] > 0 then --on team 1 and play as thief and are on the defender's side
			isOnWrongSide = true
		elseif teamId == 2 and playerTransform.pos[1] < 0 then --on team 2 and play as defender and are on the thieves side
			isOnWrongSide = true
		end
	end
	return isOnWrongSide
end

function server.tick(dt)

    local tools = ListKeys("game.tool")
    for i = 1, #tools do
        local toolId = tools[i]

        local toolKey = "game.tool."..toolId
		if toolId ~= "treasure" and GetBool(toolKey..".custom") then
			for p in Players() do
				if IsToolEnabled(toolId, p) then
					SetToolEnabled(toolId, false, p)
				end
			end
		end
	end

	if not server.initialized then
		server.initialized = true
		-- Initialize the ready room with team colors & team names
		PostEvent("InitReadyRoom", team1Color, team2Color, team1Name, team2Name)
	end
	
	if teamsTick(dt) then
		--scale how many treasures are used based on player count
		ScaleTreasureAmount()
		shared.roundStarted = true
		server.nextRound()
		PostEvent("cashupdated", server.playerCash)
	end

	local c = GetEventCount("updateplayercash")
	for i=1,c do
		local newCashTotal, playerId = GetEvent("updateplayercash", i)
		server.playerCash[playerId] = newCashTotal
		PostEvent("cashupdated", server.playerCash)
	end
	
	if not teamsIsSetup() then
		-- lock in teams when the ready room is completed.
		c = GetEventCount("ReadyRoomCompleted")
		for i=1,c do
			local teams = GetEvent("ReadyRoomCompleted", i)
			teamsSetTeams(teams)
			teamsStart(true)
		end

		-- update teams while in ready room so that nameplates can show correct color
		c = GetEventCount("ReadyRoomUpdated")
		for i=1,c do
			local teams = GetEvent("ReadyRoomUpdated", i)
			teamsSetTeams(teams)
		end

		return
	end

	for p in PlayersAdded() do
		server.spawnPlayer(p, true)
	end

	shared.roundTime = shared.roundTime - dt
	shared.roundScores[shared.round] = {shared.blueScore, shared.yellowScore}
	
	--the event log is the death info in the top right corner of the screen.
	eventlogTick(dt)
    statsTick()
    spawnTick(dt, teamsGetPlayerTeamsList())
	toolsTick(dt)

	for p in Players() do
		SetPlayerHurtSpeedScale(0.6, p)
	end
	
	if shared.gameOver or shared.roundTime <= 0 then
		--disable all players
		for p in Players() do
			DisablePlayerInput(p)
		end
	end
	
	--round finished check
	if shared.roundTime <= 0 then
		--format: event name, if round is active, what round we're on
		PostEvent("roundactive", false, shared.round)
		
		--if the round is over and a player is carrying a treasure, throw it
		for p in Players() do
			if shared.carriedTreasure[p] ~= nil then
				throwOutTreasure(p)
			end
		end
		--don't go further in this script if the round has finished
		if shared.round >= shared.maxRound then
			shared.gameOver = true
		end
		
		return
	end
	
	-----TREASURE INTERACTION-----
	
	--if a player has interacted with a treasure

	for i = #server.treasureTools, 1, -1 do
		local p = server.treasureTools[i]
		if shared.carriedTreasure[p] == nil and (GetPlayerTool(p) ~= "treasure" or not InputDown("usetool", p)) then
			if GetPlayerTool(p) == "treasure" then
				SetPlayerTool(server.toolBeforeTreasure[p], p)
			end
			SetToolEnabled("treasure", false, p)
			table.remove(server.treasureTools, i)
		end
	end

	for p in Players() do
		if InputPressed("interact", p) then
			for i = 1, #server.treasures do
				if GetPlayerInteractBody(p) == server.treasures[i] then
					pickUpTreasure(i, p)
					break
				end
			end
		end

		if shared.carriedTreasure[p] ~= nil and GetPlayerTool(p) == "treasure" then
			--if a player presses shoot, throw out the treasure
			if GetPlayerCanUseTool(p) and InputDown("usetool", p) then
				throwOutTreasure(p)
			end
		end
	end

	-----DEFENDERS OVER MIDDLE LINE CHECK-----

	local minHealth = 0.6 --how low the barrier can take your health 0-1 range
	local healthReduction = 0.2 * dt --how much health is lost per server tick
	--keep defending team on their side of the level
	local moveSpeedScale = .3
	
	-- defending players should be punished by crossing the middle line
	for p in Players() do
		if isPlayerDefending(p) and isPlayerOnOpponentSide(p) then
			SetPlayerWalkingSpeed(moveSpeedScale * 7.0, p)
			if GetPlayerHealth(p) >= minHealth then --don't kill a player, just reduce their health to slow them down.
				ApplyPlayerDamage(p, healthReduction, "loc@DAMAGE_CAUSE_WRONG_SIDE") --apply damage to defenders who cross the middle line
			end
		end
	end
	-- anyone over middle line
	for p in Players() do
		if isPlayerOnWrongSide(p) then
			SetBool("mod.player"..p.."OnWrongSide", true, true) --keep track of if the player is on the wrong side, so the store UI knows what store should be used.
		else
			SetBool("mod.player"..p.."OnWrongSide", false, true) --keep track of if the player is on the wrong side, so the store UI knows what store should be used.
		end
	end


	-----PLAYER DEATH CHECK-----

	--check if player is dead after getting hurt
	local c = GetEventCount("playerhurt")
	for i=1,c do
		local victim, before, after, attacker, _point, _impulse = GetEvent("playerhurt", i)
		--player died
		if after <= 0 then
			--if they are carrying a treasure, throw it out
			if shared.carriedTreasure[victim] ~= nil then
				throwOutTreasure(victim)
			end
		end
	end
	
	-----TEAM SCORE CHECK-----

	--check how many treasures are in the vault
	local blueScore = 0
	local yellowScore = 0
	for i=1, #server.treasures do
		if server.treasures[i] ~= -1 then
			for j=1, #server.blueTriggers do
				if IsBodyInTrigger(server.blueTriggers[j], server.treasures[i]) then
					blueScore = blueScore + 1
					break
				end
			end
			for j=1, #server.yellowTriggers do
				if IsBodyInTrigger(server.yellowTriggers[j], server.treasures[i]) then
					yellowScore = yellowScore + 1
					break
				end
			end
		end
	end
	for p in Players() do
		if shared.carriedTreasure[p] ~= nil then
			local point = VecAdd(GetPlayerTransform(p).pos, Vec(0,1,0))
			for j=1, #server.yellowTriggers do
				if IsPointInTrigger(server.yellowTriggers[j], point) then
					yellowScore = yellowScore + 1
					break
				end
			end
			for j=1, #server.blueTriggers do
				if IsPointInTrigger(server.blueTriggers[j], point) then
					blueScore = blueScore + 1
					break
				end
			end
		end
	end

	--if the blue team has higher score than last frame, they just gained a point
	if shared.blueScore < blueScore then
		--play scoreSound
		for p in Players() do
			if teamsGetTeamId(p) == 1 then
				--play scoreSound on all blue team players
				ClientCall(p, "client.teamScored")
			end
		end
	elseif shared.blueScore > blueScore then --else they lost a point
		--play scoreSound
		for p in Players() do
			if teamsGetTeamId(p) == 1 then
				--play scoreSound on all blue team players
				ClientCall(p, "client.teamLostScore")
			end
		end
	end
	--update the blue team's score
	shared.blueScore = blueScore

	--if the yellow team has higher score than last frame, they just gained a point
	if shared.yellowScore < yellowScore then
		for p in Players() do
			if teamsGetTeamId(p) == 2 then
				--play scoreSound on all yellow team players
				ClientCall(p, "client.teamScored")
			end
		end
	elseif shared.yellowScore > yellowScore then --else they lost a point
		--play scoreLostSound
		for p in Players() do
			if teamsGetTeamId(p) == 2 then
				--play scoreSound on all blue team players
				ClientCall(p, "client.teamLostScore")
			end
		end
	end
	--update the yellow team's score
	shared.yellowScore = yellowScore
	
	-----ROUND OVER CONDITION-----

	--If a team has all of the treasures, that team wins the game.
	if blueScore >= #server.treasures or yellowScore >= #server.treasures then
		--set it to be the last round for the end screen so it doesn't just move on to the next round
		shared.gameOver = true
		shared.roundTime = 0.0
		PostEvent("roundactive", false, shared.round)
	end

	for p in PlayersRemoved() do
		throwOutTreasure(p)
	end
	for p in Players() do
		local currentTool = GetPlayerTool(p)
		if currentTool ~= "treasure" then
			server.toolBeforeTreasure[p] = currentTool
		end

		if shared.carriedTreasure[p] ~= nil and not IsToolEnabled("treasure", p) then
			throwOutTreasure(p)
		end
	end
end

function pickUpTreasure(index, clientId)
	if shared.carriedTreasure[clientId] ~= nil then return end

	shared.carriedTreasure[clientId] = index
	Delete(server.treasures[index])
	server.treasures[index] = -1

	SetToolEnabled("treasure", true, clientId)
	SetPlayerTool("treasure", clientId)
	SetToolAmmo("treasure", 1, clientId)

	server.treasureTools[#server.treasureTools+1] = clientId
end

function throwOutTreasure(playerId)
	if shared.carriedTreasure[playerId] == nil then return end

    local playerTransform = GetPlayerTransform(playerId)
    local offset = QuatRotateVec(playerTransform.rot, Vec(0, 1, -0.5)) -- in front
    local treasurePosition = VecAdd(playerTransform.pos, offset)

	local _, startPos, endPos, direction = GetPlayerAimInfo(treasurePosition, 10, playerId)
    local treasureTransform = Transform(startPos, playerTransform.rot)
	
	local entities = Spawn("LEVEL/prefab/treasure.xml", treasureTransform)
	for i = 1, #entities do
		if GetEntityType(entities[i]) == "body" then
			server.treasures[shared.carriedTreasure[playerId]] = entities[i]
		end
	end

	local speed = GetPlayerWalkingSpeed(playerId)

	local body = server.treasures[shared.carriedTreasure[playerId]]
	SetBodyVelocity(body, VecScale(direction, speed + 3))
	local axis = VecNormalize(Vec(0, GetRandomFloat(-1.0, 1.0), GetRandomFloat(0.2, 1.0)))
	SetBodyAngularVelocity(body, VecScale(axis, GetRandomFloat(3, 5)))

	shared.carriedTreasure[playerId] = nil
	SetToolAmmo("treasure", 0, playerId)
end

--called from the Next Round button at the end screen of each around
function server.nextRound()
	shared.roundTime = shared.maxTime
	shared.round = shared.round + 1
	PostEvent("roundactive", true, shared.round)
	
	server.spawnedTeamMembers = {0, 0}
	for p in Players() do
		server.spawnPlayer(p, false)
	end
end

function server.spawnPlayer(p, newPlayer)
	local spawnTransforms = spawnGetSpawnTransformGroups()
	local teamId = teamsGetTeamId(p)
	local spawns = spawnTransforms[teamId]
	
	server.spawnedTeamMembers[teamId] = server.spawnedTeamMembers[teamId] + 1
	local spawnIndex = 1 + server.spawnedTeamMembers[teamId] % #server.spawnedTeamMembers
	
	local resetLoadout = GetPlayerHealth(p) <= 0 or shared.round == 1 or newPlayer
	spawnSpawnPlayer(spawns[spawnIndex], resetLoadout and defaultLoadout or nil, p)
	
	if not server.playerCash[p] then
		server.playerCash[p] = 40 -- initial cash on first round
	else
		server.playerCash[p] = server.playerCash[p] + 40
	end
	PostEvent("cashupdated", server.playerCash)
end

-------------------- CLIENT --------------------

client.teamInfoAlpha = 0
client.roundPrevious = 0
client.toolAnimators = {}
client.carryTime = 0.0

function client.init()
	scoreSound = LoadSound("new-rank.ogg")
	scoreLostSound = LoadSound("alarm1.ogg")
end

function client.teamScored()
	PlaySound(scoreSound)
end

function client.teamLostScore()
	PlaySound(scoreLostSound)
end

function client.tickTool(player, dt)
	if client.toolAnimators[player] == nil then
		local ta = ToolAnimator()
		client.toolAnimators[player] = ta
	end
	tickToolAnimator(client.toolAnimators[player], dt, nil, player)
end

function client.tick(dt)
	--don't go futher if the round hasn't started
	if not shared.roundStarted then return end
	--don't go further if the round has finished
	if shared.roundTime <= 0.0 then return end
	--is a new round
	if client.roundPrevious ~= shared.round then
		client.teamInfoAlpha = 1 --set info text to be visible
		client.roundPrevious = shared.round --update what round we're on
	end
	
	hudTick(dt)

	--update info alpha
	if client.teamInfoAlpha >= 0 then
		client.teamInfoAlpha = client.teamInfoAlpha - (dt * 0.15)
	end
	for p in Players() do
		local toolId = GetPlayerTool(p)
		if toolId == "treasure" then

			if IsPlayerLocal(p) then
				SetString("game.tool.treasure.ammo.display", "")
			end

			client.tickTool(p, dt)

			local visible = GetToolAmmo(toolId, p) > 0
			local body = GetToolBody(p)
			local shapes = GetBodyShapes(body)

			if visible then
				for i = 1, #shapes do
					RemoveTag(shapes[i], "invisible")
				end
			else
				for i = 1, #shapes do
					SetTag(shapes[i], "invisible")
				end
			end
		end
	end

	local treasures = FindBodies("treasure", true)
	local myTeamId = teamsGetTeamId(GetLocalPlayer())

	for p in Players() do
		if teamsGetTeamId(p) == myTeamId and not IsPlayerLocal(p) then
			local characterId = GetPlayerCharacter(p)
			local imagePath = GetString("characters."..characterId..".preview")
			AddMapMarker(p, "member", GetPlayerName(p), "loc@UI_TEXT_TEAM", true, "loc@UI_TEXT_TEAM_MEMBER", GetPlayerTransform(p).pos, teamsGetColor(myTeamId), imagePath, "hud/party-member_map-marker.png")
		end
	end
	
	for treasureI = 1,#treasures do
		local pos = GetBodyTransform(treasures[treasureI]).pos
		local treasureTeamId = pos[1] > 0 and 2 or 1
		if myTeamId == treasureTeamId then
			AddMapMarker(treasureI, "tr", "loc@OBJECTIVE_TREASURE_NAME", "loc@OBJECTIVE_TREASURE_CATEGORY", false, "", pos, teamsGetColor(treasureTeamId), nil, "LEVEL/gfx/chest.png")
		end
	end

	for key, value in pairs(shared.carriedTreasure) do
		local teamId = teamsGetTeamId(key)
		if value and teamId == myTeamId  then
			AddMapMarker(key, "tr", "loc@OBJECTIVE_TREASURE_NAME", "loc@OBJECTIVE_TREASURE_CATEGORY", false, "", GetPlayerTransform(key).pos, teamsGetColor(teamId), nil, "LEVEL/gfx/chest.png")
		end
	end

	SetLowHealthBlurThreshold(0.25)
	spectateTick(teamsGetLocalTeam())
	teamsSetTags()
end

function client.render(dt)
	spectateRender(dt)
end

function client.draw(dt)	
	
	-- setup and draw nameplates
    local myTeamId = teamsGetTeamId(GetLocalPlayer())
    local otherTeamId = 1 + (myTeamId % 2)
    
	if not shared.gameOver then
		if isPlayerDefending(GetLocalPlayer()) and isPlayerOnWrongSide(GetLocalPlayer()) then
			UiSoundLoop("MOD/main/snd/tt-warning-loop_4.ogg")
		end

		local markers = {}
		for p in Players() do
			teamId = teamsGetTeamId(p)
			if not IsPlayerLocal(p) and GetPlayerHealth(p) > 0 then
				local isTeamMate = myTeamId == teamId or teamId == 0
				markers[1 + #markers] = { 
					pos=VecAdd(GetPlayerTransform(p).pos, Vec(0, 1.0, 0)), 
					offset = Vec(0, 1.1, 0), -- label above chararacter head
					color= teamsGetColor(teamId),
					label=GetPlayerName(p),
					lineOfSightRequired = not isTeamMate,
					maxRange = isTeamMate and 9999.0 or 40.0,
					player=p,
				}
				if shared.carriedTreasure[p] ~= nil then
					markers[#markers].icon = "LEVEL/gfx/chest.png"
					markers[#markers].drawIconInView = true
				elseif isTeamMate then
					markers[#markers].icon = "ui/hud/team-direction.png"
					markers[#markers].drawIconInView = false
				end
			end
		end

		hudDrawWorldMarkers(markers)
	end

	if not teamsIsSetup() then
		return
    end

    eventlogDraw(dt, teamsGetPlayerColorsList())
	--hudDrawDamageIndicators(dt)

	--keep defending team on their side of the level
	local showHelpText = (shared.roundTime + 8 > shared.maxTime and not shared.gameOver) or (InputDown("scoreboard") and shared.roundTime > 0)
	if isPlayerDefending(GetLocalPlayer()) then
		if showHelpText then
			hudDrawGameModeHelpText("loc@TT_HELP_TITLE_DEFENDERS", "loc@TT_HELP_DESCRIPTION_DEFENDERS")
		elseif isPlayerOnOpponentSide(GetLocalPlayer()) then
			hudDrawGameModeHelpText("loc@TT_HELP_TITLE_DEFENDERS_WRONG_SIDE", "loc@TT_HELP_DESCRIPTION_DEFENDERS_WRONG_SIDE", Vec(0.9, 0.3, 0.3))
		end
	else
		if showHelpText then
			hudDrawGameModeHelpText("loc@TT_HELP_TITLE_THIEF", "loc@TT_HELP_DESCRIPTION_THIEF")
		end
	end

	--if carrying a treasure
	if shared.carriedTreasure[GetLocalPlayer()] ~= nil and not GetBool("game.map.enabled") and not hudIsScoreboardVisible()  then

		client.carryTime = client.carryTime + dt

		local easeTime = 0.5
		local switchTime = 5.0

		local a1 = math.min(math.max((client.carryTime - switchTime) / easeTime, 0.0), 1.0)
		local a2 = math.min(math.max(client.carryTime / 1.0, 0.0), 1.0)
		local a3 = 1.0 - math.min(math.max((client.carryTime - (switchTime - easeTime)) / easeTime, 0.0), 1.0)
		
		UiPush()
		UiTranslate(UiCenter(), 92 + 10 + 40 + 10)

		local messageA = ""
		local messageB = ""
		if isPlayerDefending(GetLocalPlayer()) then
			messageA = "loc@TT_MESSAGE_A_DEFENDER"
			messageB = "loc@TT_MESSAGE_B_DEFENDER"
		else
			messageA = "loc@TT_MESSAGE_A_THIEF"
			messageB = "loc@TT_MESSAGE_B_THIEF"
		end

		uiDrawTextAndImagePanel(messageB, {path = "LEVEL/gfx/chest.png", color = teamsGetColor(myTeamId)}, a1)
		uiDrawTextPanel(messageA, math.min(a2, a3))
		UiPop()
	else
		client.carryTime = 0.0
	end

	local teamTotals = {shared.blueScore, shared.yellowScore}

	-- setup and draw scoreboard
	local groups =
	{
		{name=teamsGetName(1), color=teamsGetColor(1), outline=shared.gameOver, rows={}},
		{name=teamsGetName(2), color=teamsGetColor(2), outline=shared.gameOver, rows={}}
	}
	for p in Players() do
		local teamId = teamsGetTeamId(p)
		if teamId > 0 then
			local rows = groups[teamId].rows
			rows[#rows+1] = { player=p, columns = {statsGetKills(p), statsGetDeaths(p)}}
		end
	end
	table.sort(groups[1].rows, function (a, b) return a.columns[1] > b.columns[1] end)
	table.sort(groups[2].rows, function (a, b) return a.columns[1] > b.columns[1] end)
	
	if teamTotals[1] < teamTotals[2] then
		local tmp = groups[1]
		groups[1] = groups[2]
		groups[2] = tmp
	end

	local title = nil
	if shared.round < shared.maxRound and not shared.gameOver then
		title = GetTranslatedStringByKey("TT_SCORE_TITLE_LEAD,"..groups[1].name)
	else
		title = GetTranslatedStringByKey("UI_TEXT_WINS,"..groups[1].name)
	end

	if teamTotals[1] == teamTotals[2] then
		title = ""
	end

	local displayDefaultScoreboard = false
	local displayScoreBreakdown = false
	local displayScoreBreakdownTitle = false
	local displayTeamScores = not shared.gameOver
	local scoreBreakDownYOffset = 92 + 10 + 40 + 10
	local scoreBreakDownMinWidth = nil
	local displayRounds = true

	if not scoreBreakDownHeight then
		scoreBreakDownHeight = 0
	end

	if not scoreBreakDownAlpha then
		scoreBreakDownAlpha = 1.0
	end

	if shared.gameOver then
		SetBool("game.disablemap", true)
		displayRounds = false
		displayScoreBreakdown = true
		displayScoreBreakdownTitle = true
		groups[1].name = GetTranslatedStringByKey("UI_TEXT_WINS,"..groups[1].name)
		groups[2].name = groups[2].name
		local rgb = groups[1].color

		UiPush()
			if scoreBreakDownAlpha > 0.0 then
				UiTranslate(0, scoreBreakDownHeight * 0.5)
			end
			scoreBreakDownMinWidth, height, scoreBreakDownAlpha = hudDrawResults(groups[1].name, {rgb[1], rgb[2], rgb[3], 0.75}, "", {{name="loc@UI_TEXT_KILLS", width=114, align="center"} , {name="loc@UI_TEXT_DEATHS", width=114, align="center"}}, groups)
		UiPop()
		scoreBreakDownYOffset = UiMiddle() - (height * 0.5) - 220
	elseif shared.roundTime <= 0.0 then
		SetBool("game.disablemap", true)
		displayRounds = false
		displayScoreBreakdown = true
		displayScoreBreakdownTitle = true
		scoreBreakDownYOffset = UiMiddle() - 100
	else
		local requested = hudIsScoreboardRequested()
		displayDefaultScoreboard = requested
		displayScoreBreakdown = requested
		displayScoreBreakdownTitle = false
	end

	hudDrawScoreboard(displayDefaultScoreboard, title, {{name="loc@UI_TEXT_KILLS",  align="center"}, {name="loc@UI_TEXT_DEATHS",  align="center"}}, {groups[myTeamId], groups[otherTeamId]})
	
	if displayTeamScores then
		hudDrawScore2Teams(
			teamsGetColor(myTeamId),    teamTotals[myTeamId],
			teamsGetColor(otherTeamId), teamTotals[otherTeamId])
		hudDrawTimer(shared.roundTime)
	end

	if displayRounds then
		hudDrawRounds(shared.round, shared.maxRound, 115)
	end

	if displayScoreBreakdown then
		local roundScores = {}
		for i=1,shared.maxRound do
			roundScores[i] = { shared.roundScores[i][myTeamId], shared.roundScores[i][otherTeamId] }
		end

		UiPush()
			UiColorFilter(1, 1, 1, scoreBreakDownAlpha)
			UiTranslate(UiCenter(), scoreBreakDownYOffset)
			local title = nil 
			if displayScoreBreakdownTitle then
				title = shared.gameOver and "loc@TT_RESULTS_TITLE" or GetTranslatedStringByKey("TT_ROUND_TITLE,".. shared.round.."/"..shared.maxRound)
			end
			_, scoreBreakDownHeight = hudDrawRoundScroreBreakdown(title, { teamsGetName(myTeamId), teamsGetName(otherTeamId) }, { teamsGetColor(myTeamId), teamsGetColor(otherTeamId) }, roundScores, false, shared.round, scoreBreakDownMinWidth)
		UiPop()
	end

	if IsPlayerHost() then
		if shared.roundTime <= 0.0 then
			if LastInputDevice() == UI_DEVICE_GAMEPAD then
				UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
			end
			UiMakeInteractive()
			
			UiPush()				
				local panelHeight = 78
				UiTranslate(UiCenter(), scoreBreakDownYOffset + scoreBreakDownHeight + 20)

				if shared.round < shared.maxRound and not shared.gameOver then
					UiAlign("center top")					
					uiDrawPanel(258, panelHeight, 12)
					UiTranslate(0, (panelHeight-40) * 0.5)
					if uiDrawPrimaryButton("loc@TT_BUTTON_NEXT_ROUND", 218) then
						ServerCall("server.nextRound")
					end
				end
			UiPop()
		end
	else
		if shared.roundTime <= 0.0 and shared.round < shared.maxRound and not shared.gameOver then

			UiPush()
			UiTranslate(UiCenter(), scoreBreakDownYOffset + scoreBreakDownHeight + 20)
			uiDrawTextPanel("loc@UI_TEXT_WAITING_FOR_HOST")
			UiPop()
		end
	end
	
	if shared.roundTime > 0.0 and not shared.gameOver then
		spectateDraw()

		if not hudIsScoreboardVisible() then
			hudDrawRespawnTimer(spawnGetPlayerRespawnTimeLeft(GetLocalPlayer()))
		end
	end
	local actions = inputActionsCreate()
	spectateAppendInputActions(actions)
	hudDrawInputActions(actions)

	hudDrawFade(dt) -- full screen fades
end
