#version 2

#include "script/common.lua"
#include "script/include/player.lua"

shared.players = {}
server.timeLimit = 30

function server.init()
	startTrigger = FindTrigger("start")
	goalTrigger = FindTrigger("goal")
	boundsTrigger = FindTrigger("track_bounds")
	powerups = FindTriggers("powerup")
	icons = FindBodies("powerup")
	confettiSpawners = FindLocations("confettispawner")
	car = FindVehicle("theCar")

	startSound = LoadSound("MOD/sound/start.ogg")
	goalSound = LoadSound("MOD/sound/goal.ogg")
	pickupSound = LoadSound("MOD/sound/pickup.ogg")
	failSound = LoadSound("MOD/sound/fail.ogg")

	for p in Players() do
		shared.players[p] = {}
		shared.players[p].raceOn = false
		shared.players[p].tMess = {}
		shared.players[p].timer = 0
	end
end

function server.tick(dt)
	for p in PlayersAdded() do
		shared.players[p] = {}
		shared.players[p].raceOn = false
		shared.players[p].tMess = {}
		shared.players[p].timer = 0
	end

	for p in Players() do
		local playerVehicle = GetPlayerVehicle(p)
		if playerVehicle ~= 0 then
			local playerVehiclePos = GetVehicleTransform(playerVehicle).pos

			-- ################################################
			-- Check if the player vehicle is below the 
			-- lowest track section (off the track)
			-- ################################################
			local isPlayerVehicleOutOfTrack = playerVehiclePos[2] < 3
			if shared.players[p].raceOn then
				if isPlayerVehicleOutOfTrack then
					PlaySound(failSound)
					shared.players[p].raceOn = false
					shared.players[p].tMess[#shared.players[p].tMess+1] = {
						6.0,
						"loc@MOTORPARK_FAILURE_FELL_OFF",
						"red"
					}
					resetPowerups()
				end
			end

			if not isPlayerVehicleOutOfTrack and IsPointInTrigger(startTrigger,playerVehiclePos) then
				if not shared.players[p].raceOn then
					PlaySound(startSound)
					shared.players[p].raceOn = true
					shared.players[p].tMess[#shared.players[p].tMess+1] = {
						3.0,
						"loc@MOTORPARK_START",
						"red"
					}
					SetBool("level.disablequicksave", true)
					shared.players[p].timer = server.timeLimit
				end
			end
			if IsPointInTrigger(goalTrigger,playerVehiclePos) then
				if shared.players[p].raceOn then
					PlaySound(goalSound)
					emitParticles()
					shared.players[p].raceOn = false
					shared.players[p].tMess[#shared.players[p].tMess+1] = {
						6.0,
						"loc@MOTORPARK_TRACK_CLEAR," .. string.format("%.2f",shared.players[p].timer),
						"blue"
					}
					resetPowerups()
				end
			end
			if not IsPointInTrigger(boundsTrigger,playerVehiclePos) then
				if shared.players[p].raceOn then
					PlaySound(failSound)
					shared.players[p].raceOn = false
					shared.players[p].tMess[#shared.players[p].tMess+1] = {
						6.0,
						"loc@MOTORPARK_FAILURE_FELL_OFF",
						"red"
					}
					resetPowerups()
				end
			end
			
			-- ################################################
			-- Check if players vehicle is in a powerup trigger
			-- ################################################
			if shared.players[p].raceOn then
				for i=1,#powerups do 	-- Go through all powerup triggers
					if IsPointInTrigger(powerups[i],playerVehiclePos) then	-- Is the players vehicle in the pickup trigger
						if not HasTag(powerups[i],"taken") then	-- Check that pickup trigger hasn't already been taken by cheking if it has the "taken" tag
							PlaySound(pickupSound)	
							shared.players[p].tMess[#shared.players[p].tMess+1] = {
								3.0,
								"loc@MOTORPARK_BONUS_TIME," .. GetTagValue(powerups[i],"powerup"),
								"green"
							}
							shared.players[p].timer = shared.players[p].timer + GetTagValue(powerups[i],"powerup")	-- Add powerups tag value to the race timer
							SetTag(powerups[i],"taken")	-- Mark as "taken"
							for j = 1,#icons do 	-- Check all the pickup bodies
								if not HasTag(icons[j], "invisible") then	-- If the handle is still valid it hasn't been deleted yet
									if IsBodyInTrigger(powerups[i], icons[j]) then	-- If the body is in the currently visited trigger
										SetTag(icons[j], "invisible")
										local shapes = GetBodyShapes(icons[j])
										for i=1,#shapes do
											local shape = shapes[i]
											SetTag(shape, "invisible")
										end
									end
								end
							end
						end
					end
				end
			end
		end

		-- ################################################
		-- Check if time is out
		-- ################################################
		if shared.players[p].raceOn and shared.players[p].timer <= 0 then
			PlaySound(failSound)
			shared.players[p].raceOn = false
			shared.players[p].tMess[#shared.players[p].tMess+1] = {
				6.0,
				"loc@MOTORPARK_FAILURE_TIME_OUT",
				"red"
			}
			resetPowerups()
		end

		if shared.players[p].raceOn and shared.players[p].timer > 0 then
			shared.players[p].timer = shared.players[p].timer - dt 	-- Decrease race timer while race is on
		end
		
		-- disable quicksave if we are racing
		--SetBool("level.disablequicksave", raceOn); -- TODO: Fix this when you've added a global raceOn to track if any race is ongoing

		-- ################################################
		-- Rotate the powerups
		-- ################################################
		for i = 1,#icons do
			if IsHandleValid(i) then 	-- Chek that the powerup hasn't been deleted
				local pt = GetBodyTransform(icons[i])
				pt.rot = QuatRotateQuat(pt.rot, QuatEuler(0,180 * dt,0))
				SetBodyTransform(icons[i],pt)
			end
		end

		for i = 1,#shared.players[p].tMess do
			if shared.players[p].tMess[i][1] > 0 then
				shared.players[p].tMess[i][1] = shared.players[p].tMess[i][1] - dt
			end
		end

		-- ################################################
		-- Cleanup timed messages
		-- ################################################
		local tMessCleanup = {}
		for i = 1,#shared.players[p].tMess do
			if shared.players[p].tMess[i][1] <= 0 then
				tMessCleanup[#tMessCleanup+1] = i
			end
		end
		for i = 1,#tMessCleanup do
			table.remove(shared.players[p].tMess,i)
		end
	end
end

function resetPowerups()
	local racers = 0
	for p in Players() do
		if shared.players[p].raceOn then
			racers = racers + 1
		end
	end
	if racers == 0 then
		for i=1,#powerups do -- Reset all powerups
			if HasTag(powerups[i], "taken") then
				RemoveTag(powerups[i],"taken")
			end
		end

		for j = 1,#icons do -- Reset all icons
			if HasTag(icons[j], "invisible") then
				RemoveTag(icons[j], "invisible")
				local shapes = GetBodyShapes(icons[j])
				for i=1,#shapes do
					local shape = shapes[i]
					RemoveTag(shape, "invisible")
				end
			end
		end

		SetBool("level.disablequicksave", false)
	end
end

function emitParticles()	
		ParticleReset()
		ParticleType("plain")
		ParticleAlpha(1.0, 0.0)
		ParticleGravity(-3.0)
		ParticleEmissive(2.5, 0.0)
		ParticleCollide(0)
		ParticleTile(5)
		local pos = GetTriggerTransform(goalTrigger).pos
		for i=0,64 do
			ParticleColor(1,0.3,0.01, 0.5 + 0.5 * math.random(), 0.25)
			local a = i * 0.1

			local step = 4
			local x = step
			local y = step

			if math.random(1,2) == 1 then
				x = -step
			end

			if math.random(1,2) == 1 then
				y = -step
			end

			SpawnParticle(Vec(pos[1] + x, pos[2] - 4, pos[3] + y), Vec(0.3 * math.sin(a), 2.5 + 3.5 * math.random(), 0.3 * math.cos(a)), 2.0)
		end
end

function client.draw(dt)
	local p = GetLocalPlayer()
	if shared.players[p] == nil then return end
	if shared.players[p].raceOn then
		UiPush()
			UiTranslate(UiWidth()/2,100)
			UiFont("bold.ttf",24)
			UiTextShadow(0.0, 0.0, 0.0, 0.75, 1, 0.3)
			UiScale(3)
			local time = string.format("%.2f",shared.players[p].timer)
			local strInt = math.floor(time)
			local strFrac = math.floor((time - strInt)*100)
			--local w, h = UiGetTextSize(text)
			UiTranslate(-1,0)
			UiAlign("right top")
			UiText(strInt)
			UiTranslate(1,10)
			UiAlign("center top")
			UiText(".")
			UiTranslate(1,-10)
			UiAlign("left top")
			UiText(strFrac)
		UiPop()
	end
	timedMessage(dt,p)
end

function timedMessage(dt,p)
	local offset = 0
	for i = 1,#shared.players[p].tMess do
		if shared.players[p].tMess[i][1] > 0 then
			local c = shared.players[p].tMess[i][3]
			UiPush()
				UiTranslate(UiWidth()/2,UiHeight()/6)
				UiAlign("center middle")
				UiFont("bold.ttf",24)
				local alpha
				if shared.players[p].tMess[i][1] < 0.5 then
					alpha = shared.players[p].tMess[i][1] * 2
				else
					alpha = 1 
				end
				UiTextShadow(0.0, 0.0, 0.0, 0.75*alpha, 1, 0.1)
				if c == "red" then
					UiColor(0.85,0.25,0.15,alpha)
				end
				if c == "green" then
					UiColor(0.1,0.8,0.9,alpha)
				end
				if c == "blue" then
					UiColor(0.35,0.85,0.35,alpha)
				end
				UiScale(3)
				local _,y = UiGetTextSize(shared.players[p].tMess[i][2])
				y = y * 1.33
				offset = offset + alpha*y
				local myOffset = y + offset
				UiTranslate(0,myOffset)
				UiText(shared.players[p].tMess[i][2])
			UiPop()
		end
	end
end
