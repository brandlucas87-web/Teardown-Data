#version 2

#include "script/include/player.lua"
#include "script/common.lua"

HACK_TIME = 1.5

JOINTED_STATIC = 1
JOINTED_DYNAMIC = 2

function server.init()
	target = FindBody()
	shape = FindShape()
	joint = FindJoint()
	snd = LoadLoop("transmission.ogg")

	local s = GetJointOtherShape(joint, shape)
	if IsBodyDynamic(GetShapeBody(s)) then
		bodyType = JOINTED_DYNAMIC
		initialMass = GetBodyMass(GetShapeBody(s))
	else
		bodyType = JOINTED_STATIC
	end

	shared.hackTime = 0
	shared.done = false
	shared.currUser = -1
	alreadyTriggered = false
end

function server.tick(dt)
	if GetBool("level.alarmdisabled") then
		RemoveTag(target, "interact")
		SetTag(target, "target", "disabled")
		SetShapeEmissiveScale(shape, 0)
		shared.done = true
	end

	if not shared.done then
		local beingHacked = false
		for p in Players() do
			if GetPlayerInteractBody(p) == target and InputDown("interact", p) then
				beingHacked = true
				shared.currUser = p
				shared.hackTime = math.min(HACK_TIME, shared.hackTime + dt)
				PlayLoop(snd, GetBodyTransform(target).pos)
				if shared.hackTime == HACK_TIME then
					SetTag(target, "hacked")
					SetTag(target, "target", "cleared")
					RemoveTag(target, "interact")
					SetShapeEmissiveScale(shape, 0)
					shared.done = true
				end
				break
			end
		end

		if not beingHacked  then
			shared.currUser = -1
			shared.hackTime = 0
		end

		local triggerAlarm = false
		if bodyType == JOINTED_STATIC then
			if IsJointBroken(joint) then
				triggerAlarm = true
			else
				local s = GetJointOtherShape(joint, shape)
				if IsBodyDynamic(GetShapeBody(s)) then
					triggerAlarm = true
				end
			end
		else
			if IsJointBroken(joint) then
				triggerAlarm = true
			else
				local s = GetJointOtherShape(joint, shape)
				local currentMass = GetBodyMass(GetShapeBody(s))
				if currentMass < 0.5 * initialMass then
					triggerAlarm = true
				end
			end
		end
		if triggerAlarm and not alreadyTriggered then
			SetBool("level.alarm", true, true)
			alreadyTriggered = true
		end
	end
end

function client.draw()
	if not shared.done and shared.hackTime > 0 and shared.currUser == GetLocalPlayer() then
		UiPush()
			UiTranslate(UiCenter()-100, UiHeight()-220)
			progressBar(200, 20, shared.hackTime/HACK_TIME)
			UiTranslate(100, -10)
			UiAlign("center")
			UiFont("bold.ttf", 24)
			UiText("loc@UI_TEXT_HACKING")
		UiPop()
	end
end
