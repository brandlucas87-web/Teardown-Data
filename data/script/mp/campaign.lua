#version 2

#include "script/mp/lib/mp.lua"

dieFade = 0
respawnFadeInTime = 4
server.timerDuration = nil
server.alarmStarted = false

pRespawn = GetBoolParam("respawn", false)

function server.init()


	if pRespawn then
		spawnInit()
		spawnSetRespawnTime(respawnFadeInTime)
	end

	hudInit(true)

	SetBool("level.sandbox", false, true)
	SetBool("level.campaign", true, true)
end

function server.tick(dt)
	if IsMultiplayer() then
		for p in PlayersAdded() do
			eventlogPostMessage({p, "loc@EVENT_JOINED_THE_GAME"})
		end
		for p in PlayersRemoved() do
			eventlogPostMessage({p, "loc@EVENT_LEFT_THE_GAME"})
		end

		local prevTimerDuration = server.timerDuration
		if not GetBool("level.alarm") and not server.alarmStarted then
			server.timerDuration = GetFloat("level.alarmtimer")
		else
			server.alarmStarted = true
		end

		if prevTimerDuration ~= nil and server.timerDuration ~= nil then
			if server.timerDuration ~= prevTimerDuration then
				eventlogPostMessage({("loc@UI_SECURITY_TIMER_ADJUSTED,"..server.timerDuration)})
			end
		end
	end

	if pRespawn then
		spawnTick(dt)
	end
	
	if IsMultiplayer() then
    	eventlogTick(dt)
	end

	-- Handle game options
	SetBool("level.spawn", GetBool("options.game.spawn"), true)
	SetBool("level.creative", GetBool("options.game.spawn"), true)
	SetBool("game.missionskipping", GetBool("options.game.missionskipping"), true)
	SetFloat("level.health", GetInt("options.game.campaign.health"), true)
end

function client.tick(dt)
	
	hudTick(dt)

	for p in Players() do
		if not IsPlayerLocal(p) then
			local characterId = GetPlayerCharacter(p)
			local imagePath = GetString("characters."..characterId..".preview")
			AddMapMarker(p, "player", GetPlayerName(p), "loc@UI_TEXT_PARTY_MEMBERS", true, "loc@UI_TEXT_PARTY_MEMBER", GetPlayerTransform(p).pos, COLOR_WHITE, imagePath, "hud/party-member_map-marker.png")
		end
	end
		
	if IsMultiplayer() then
		local selectedPlayer, tag = SelectedMapMarker()

		if tag == "player" then
			lastSelectedPlayer = selectedPlayer
		elseif selectedPlayer ~= 0 then
			lastSelectedPlayer = 0
		end
	end

	local id = GetString("game.levelid")
	local isHub = string.sub(id, 1, 3) == "hub"

    if not isHub then
        return
    end

    if GetPlayerHealth() == 0 then
		if dieFade == 0 then
			SetValue("dieFade", 1, "linear", respawnFadeInTime)
		end
	else
		if dieFade == 1 then
			SetValue("dieFade", 0, "linear", 1)
		end
	end

	for p in Players() do
		local animator = GetPlayerAnimator(p)
		if animator ~= 0 then
			SetTag(animator, "noaimassist")
		end
	end
end

function client.draw(dt)
	if IsMultiplayer() then
    	eventlogDraw(dt)
	end

	if GetString("level.state") == "" then
		hudDrawPlayerWorldMarkers(GetAllPlayers(), false, 9999.0, COLOR_WHITE)
		hudDrawDamageIndicators(dt)
	end
		
    if dieFade > 0 then
		UiColor(0,0,0, dieFade)
		UiRect(UiWidth(), UiHeight())
	end
end
