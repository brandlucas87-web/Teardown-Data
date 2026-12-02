#version 2

#include "script/common.lua"

REQUIRED = 2
OPTIONAL = 2
NOTIFICATION_DELAY = 2

function server.init()
	done = false
	doneTimer = 0
end

function server.tick(dt)
	if done then
		if doneTimer < NOTIFICATION_DELAY then
			doneTimer = doneTimer + dt
			if doneTimer >= NOTIFICATION_DELAY then
				SetString("hud.notification", "loc@UI_HUD_NOTE_ALARM_DISABLED")
			end
		end
		return
	end

	local hackedBodies = FindBodies("hacked", true)
	local requiredHacked = 0
	for i=1,#hackedBodies do
		if not HasTag(hackedBodies[i],"optional") then
			requiredHacked = requiredHacked + 1
		end
	end
	
	--Check if required number of panels are hacked
	local hacked = #hackedBodies
	if hacked > 0 then
		if hacked >= REQUIRED+OPTIONAL and requiredHacked >= REQUIRED then
			SetBool("level.alarm", false, true)
			SetBool("level.alarmdisabled", true, true)
			done = true
		else
			SetBool("level.alarm", true, true)
		end
	end
end

