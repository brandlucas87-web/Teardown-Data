#version 2

#include "script/common.lua"
#include "script/include/player.lua"

pMessage = "loc@PMESSAGE_HACKING"
pDuration = 2

closeDoor = nil
motor = nil
soundsource = nil
motorSound = nil
motorStart = nil
motorStop = nil
doortrigger = nil
hackShape = nil
doorHeight = nil
target = nil
progress = nil
hacked = nil
hackSnd = nil
motorOn = nil
ledTimer = nil

function server.init()
	closeDoor = false
	motor = FindJoint("motor")
	soundsource=FindLocation("soundsource")
	motorSound = LoadLoop("firewall-door-loop.ogg")
	motorStart = LoadSound("firewall-door-start.ogg")
	motorStop = LoadSound("firewall-door-stop.ogg")
	doortrigger = FindTrigger("doortrigger")
	hackShape = FindShape("hack")
	doorHeight = GetFloatParam("doorheight",3.3)
	target = doorHeight
	
	progress = 0
	hacked = false
	hackSnd = LoadLoop("transmission.ogg")
	motorOn = false
	
	ledTimer = 0
end

function server.tick(dt)

	if not hacked then

		local beingHacked = false

		for p in Players() do
			if GetPlayerInteractShape(p) == hackShape and InputDown("interact", p) then
				beingHacked = true
			end
		end

		if beingHacked then
			progress = progress + dt
			local t = clamp(progress / 2, 0, 1)
			if t == 1 then
				RemoveTag(hackShape, "interact")
				PlaySound(motorStart,GetLocationTransform(soundsource).pos)
				hacked = true
			else
				SetInt("level.hacking", GetLocalPlayer(), true)
				PlayLoop(hackSnd, GetShapeWorldTransform(hackShape).pos)
			end
		else
			progress = 0
		end
		ledTimer = ledTimer+dt*8
	end

	local anyPlayerInTrigger = false
	for p in Players() do
		if IsPointInTrigger(doortrigger, GetPlayerPos(p)) then
			anyPlayerInTrigger = true
		end
	end

	if GetBool("level.espionagealarm") and anyPlayerInTrigger then
		if not closeDoor then
			closeDoor=true
			PlaySound(motorStart,GetLocationTransform(soundsource).pos)
		end
	end
	
	if not hacked or closeDoor then
		target = doorHeight
	else
		target = 0
	end
	
	SetJointMotorTarget(motor, target, 0.5, 3000)
	
	if hacked and (GetJointMovement(motor) < doorHeight-0.05 and GetJointMovement(motor) > 0.05) then
		PlayLoop(motorSound,GetLocationTransform(soundsource).pos)
		motorOn = true
	else
		if motorOn then
			PlaySound(motorStop,GetLocationTransform(soundsource).pos)
			motorOn = false
		end
	end
end

function client.init()
	hacked = false
	progress = 0
	ledTimer = 0
	hackShape = FindShape("hack")
end

function client.setHacked()
	hacked = true
end

function client.render(dt)
	if not hacked then
		if GetPlayerInteractShape() == hackShape and InputDown("interact") then
			progress = progress + dt
			local t = clamp(progress / 2, 0, 1)
			if t == 1 then
				SetShapeEmissiveScale(hackShape, 0)
			else
				SetShapeEmissiveScale(hackShape, math.sin(ledTimer) > 0.5 and 1 or 0)
			end
		else
			progress = 0
			SetShapeEmissiveScale(hackShape, math.sin(ledTimer) > 0.5 and 1 or 0)
		end
		ledTimer = ledTimer+dt*8
	end
end

function client.draw()
	if not hacked and progress > 0 then
		UiPush()
			UiTranslate(UiCenter()-100, UiHeight()-220)
			progressBar(200, 20, progress/2)
			UiTranslate(100, -10)
			UiAlign("center")
			UiFont("bold.ttf", 24)
			UiText(pMessage)
		UiPop()
	end
end
