#version 2

#include "script/include/player.lua"

pFadeTime = GetFloatParam("fadetime", 6)

fadeTrigger = nil
activateTrigger = nil
wakeUpTrigger = nil
lastRobot = nil
alarmTimer = nil
fading = nil
t = nil

function server.init()
	activateTrigger = FindTrigger("activate")
	wakeUpTrigger = FindTrigger("wakeup")
	lastRobot = FindBody("lastrobot", true)
	alarmTimer = 0
	SetBool("level.espionagealarm", false, true)
end

function isAnyPlayerInTrigger(trigger)
	for p in Players() do
		if IsPointInTrigger(trigger, GetPlayerEyeTransform(p).pos) then
			return true
		end
	end
	return false
end

function server.tick(dt)
	if GetBool("level.espionagealarm") then
		PlayMusic("factory-hunted.ogg")
	else
		PlayMusic("factory-noheist.ogg")

		--Wake up taking a picture close to robot
		if GetBool("level.cameraclick") then
			if isAnyPlayerInTrigger(activateTrigger) then
				RemoveTag(lastRobot, "sleeping")
			end
		end

		--Wake up if player in front of robot
		if isAnyPlayerInTrigger(wakeUpTrigger) then
			RemoveTag(lastRobot, "sleeping")
		end

		if not HasTag(lastRobot, "sleeping") then
			alarmTimer = alarmTimer + dt
		end
		if alarmTimer > 1.5 then
			SetBool("level.espionagealarm", true, true)
		end
	end

	SetBool("level.cameraclick", false)
end

function client.init()
	gBridgeVol = 0
	t = 0
	fading = false
	fadeTrigger = FindTrigger("musicfade")
end

function client.tick(dt)
	if GetBool("level.espionagealarm") then
		SetValue("gBridgeVol", 0)
	else
		if not fading and isAnyPlayerInTrigger(fadeTrigger) then
			fading = true
		end

		if fading then
			t = t + dt
			if t > pFadeTime then t = pFadeTime end
		end
		local vol = 1.0 - t / pFadeTime
		if vol < 1.0 then
			SetFloat("game.music.volume", vol)
			if vol < 0.5 and gBridgeVol == 0 then
				SetValue("gBridgeVol", 1, "linear", 3)
			end
		end
	end
end

function client.draw()
	if gBridgeVol > 0 then
		UiSoundLoop("bridge.ogg", gBridgeVol * (GetFloat("options.audio.musicvolume")/100.0))
	end
end

