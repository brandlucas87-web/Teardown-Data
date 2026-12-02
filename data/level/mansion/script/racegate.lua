#version 2

#include "script/include/player.lua"

pId = GetIntParam("id", 1)

gate = nil
shape = nil
light = nil
trigger = nil
broken = nil

function server.init()
	gate = FindBody("gate")
	shape = FindShape("gate")
	light = FindShape("light")

	trigger = FindTrigger("trigger")

	broken = false
end

function server.tick(dt)
	local gatePos = GetBodyTransform(gate).pos
	local triggerTransform = GetTriggerTransform(trigger)
	triggerTransform.pos[1] = gatePos[1]
	triggerTransform.pos[3] = gatePos[3]
	SetTriggerTransform(trigger, triggerTransform)

	local reg = "level.track.gate."..pId
	
	local active = IsBodyJointedToStatic(gate)
	if not active then
		if not broken then
			SetString("hud.notification", "loc@UI_HUD_NOTE_GATE_BROKEN")
		end
		broken = true
		SetBool("level.track.gatebroken", broken)
	end
	local anyInTrigger = false
	for i in Players() do
		local vehicle = GetPlayerVehicle(i)
		if vehicle ~= 0 and IsVehicleInTrigger(trigger, vehicle) then
			anyInTrigger = true
		end
	end
	SetBool(reg, not broken and anyInTrigger, true)
end

function client.init()
	gate = FindBody("gate")
	shape = FindShape("gate")
	light = FindShape("light")
end

function client.render(dt)
	local reg = "level.track.gate."..pId

	local active = IsBodyJointedToStatic(gate)
	if active then
		SetShapeEmissiveScale(shape, 1.0)
	else
		SetShapeEmissiveScale(shape, 0.0)
	end

	local emissive = 0.0
	if GetBool(reg) then
		emissive = 1.0
	end
	
	SetShapeEmissiveScale(light, emissive)
end
