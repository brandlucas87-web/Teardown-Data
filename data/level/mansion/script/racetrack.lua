#version 2

#include "script/include/player.lua"

STATE_NONE = ""
STATE_READY = "ready"
STATE_START = "start"
STATE_RACE = "race"
STATE_FINISH = "finish"
STATE_BROKEN = "broken"

state = nil
startTrigger = nil
finishTrigger = nil
timer = nil
startFrame = nil
finishFrame = nil
readySnd = nil
startSnd = nil
failSnd = nil
cp1 = nil
cp2 = nil
cp3 = nil
cpSnd = nil
finishSnd = nil
readyPos = nil
bestTime = nil
lastTime = nil
timeNotInCar = nil
readyFrame = nil
gRaceFinishNotification = nil
inRaceTrigger = nil
leftStartTrigger = nil

shared.state = ""

function server.init()
	state = ""
	startTrigger = FindTrigger("start")
	finishTrigger = FindTrigger("finish")
	timer = 0
	startFrame = 0
	finishFrame = 0
	readySnd = LoadSound("LEVEL/script/racetrack/ready.ogg")
	startSnd = LoadSound("LEVEL/script/racetrack/start.ogg")
	failSnd = LoadSound("LEVEL/script/racetrack/fail.ogg")
	cp1 = false
	cp2 = false
	cp3 = false
	cpSnd = LoadSound("LEVEL/script/racetrack/checkpoint.ogg")
	finishSnd = LoadSound("LEVEL/script/racetrack/finish.ogg")
	readyPos = Vec()
	bestTime = 30.32
	lastTime = 0
	timeNotInCar = 0
	readyFrame = 0
	gRaceFinishNotification = nil
end

function anyVehicleInTrigger(trigger)
	for i in Players() do
		local v = GetPlayerVehicle(i)
		if v~=0 and IsVehicleInTrigger(trigger, v) then
			return true
		end
	end
	return false
end

function server.update(dt)
	local driving = false
	for i in Players() do
		local v = GetPlayerVehicle(i)
		if v~=0 then
			driving = true
		end
	end
	if driving then
		if state == STATE_NONE then
			if anyVehicleInTrigger(startTrigger) then
				state = STATE_READY
				readyFrame = 0
			end
		end
		if state == STATE_READY then
			local allStationary = true
			for i in Players() do
				local v = GetPlayerVehicle(i)
				if v~=0 and IsVehicleInTrigger(startTrigger, v) then
					local vl = VecLength(GetBodyVelocity(GetVehicleBody(v)))
					if vl > 0.5 then
						allStationary = false
					end
				end
			end
			if anyVehicleInTrigger(startTrigger) then
				if allStationary then
					readyFrame = readyFrame + 1
					if readyFrame == 90 then
						state = STATE_START
						startFrame = 0
					end
				else
					readyFrame = 0
				end
			else
				state = STATE_NONE
			end
		end
		if state == STATE_START then
			if anyVehicleInTrigger(startTrigger) then
				if startFrame == 0 then
					PlaySound(readySnd)
				end
				if startFrame == 60 then
					PlaySound(readySnd)
				end
				if startFrame == 120 then
					PlaySound(readySnd)
				end
				if startFrame == 180 then
					PlaySound(startSnd)
					state = STATE_RACE
					leftStartTrigger = false
					timer = 0
					cp1 = false
					cp2 = false
					cp3 = false
					SetBool("level.track.gate.1", false, true)
					SetBool("level.track.gate.2", false, true)
					SetBool("level.track.gate.3", false, true)
				end
				startFrame = startFrame + 1
			else
				state = STATE_NONE
				PlaySound(failSnd)			
			end
		end
		if state == STATE_RACE then
			if not anyVehicleInTrigger(startTrigger) then
				leftStartTrigger = true
			end
			if not cp1 then
				if GetBool("level.track.gate.1") then 
					cp1 = true
					PlaySound(cpSnd)
				end
			end
			if not cp2 and cp1 then
				if GetBool("level.track.gate.2") then 
					cp2 = true
					PlaySound(cpSnd)
				end
			end
			if not cp3 and cp1 and cp2 then
				if GetBool("level.track.gate.3") then 
					cp3 = true
					PlaySound(cpSnd)
				end
			end
			if cp1 and cp2 and cp3 then
				if anyVehicleInTrigger(finishTrigger) then
					state = STATE_FINISH
					PlaySound(finishSnd)
					finishFrame = 0
					lastTime = timer
					if timer < bestTime then 
						bestTime = timer
					end
				end
			else
				if leftStartTrigger and anyVehicleInTrigger(startTrigger) then
					PlaySound(failSnd)
					state = STATE_NONE
				end
			end
		end
		if state == STATE_FINISH then
			finishFrame = finishFrame + 1
			if finishFrame > 120 then
				state = STATE_NONE
			end
		end
	else
		--If not driving and not in race, reset state
		if state ~= STATE_RACE then
			state = STATE_NONE
		end
	end

	--Abort race if player exit vehicle for ten seconds
	if driving then
		timeNotInCar = 0
	else
		timeNotInCar = timeNotInCar + dt
	end
	if timeNotInCar > 10 and state == STATE_RACE then
		state = STATE_NONE
	end

	if state == STATE_RACE then
		timer = timer + dt
		SetFloat("level.track.timer", timer, true)
	end
		
	if GetBool("level.track.gatebroken") then
		state = STATE_BROKEN
	end
	SetString("level.track.state", state, true)

	if state == STATE_START then
		SetString("level.track.start", tostring(3-math.floor(startFrame/60)), true)
	else
		SetFloat("level.track.best", bestTime, true)
		SetFloat("level.track.last", lastTime, true)
	end

	shared.state = GetString("level.track.state")
	shared.bestTime = math.floor(GetFloat("level.track.best") * 100) / 100
	shared.lastTime = math.floor(GetFloat("level.track.last") * 100) / 100
	shared.timer = math.floor(GetFloat("level.track.timer") * 100) / 100
end

function client.init()
	inRaceTrigger = FindTrigger("in_race", true)
end

function client.draw()
	if not GetBool("game.map.enabled") then
		if shared.state == "race" then
			gRaceFinishNotification = nil
			if GetPlayerVehicle() ~= 0 and IsPointInTrigger(inRaceTrigger, GetPlayerTransform().pos) then
				UiPush()
					UiTranslate(UiCenter()-40, UiHeight()-80)
					UiFont("bold.ttf", 32)
					UiText(tostring(shared.timer))
				UiPop()
			end
		end
		if shared.state == "finish" and not gRaceFinishNotification then
			gRaceFinishNotification = true
			if shared.bestTime == shared.lastTime then
				SetString("hud.notification", GetTranslatedStringByKey("UI_HUD_NOTE_NEW_RECORD").." "..shared.bestTime)
			else
				SetString("hud.notification", GetTranslatedStringByKey("UI_HUD_NOTE_LAP_TIME").." "..shared.lastTime)
			end
		end
	end
end

