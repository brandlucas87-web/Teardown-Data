#version 2

#include "common.lua"

rndSpark = nil

function server.init()
	alarmed = GetIntParam("alarmed",0)
	teslacube = FindShape("teslacube")
	teslacubeBody = FindBody("teslacube")
	sparks = FindBodies("spark")
	sparkOffsetTransforms = {}
	otherShapes = {}
	for i = 1,#sparks do
		local offset = GetBodyTransform(sparks[i])
		offset.pos[1] = 0
		offset.pos[2] = 10000
		offset.pos[3] = 0
		sparkOffsetTransforms[i] = offset

		SetBodyTransform(sparks[i], sparkOffsetTransforms[i])
		SetShapeEmissiveScale(sparks[i], 0)
	end

	local joints = GetShapeJoints(teslacube)
	wires = {}
	for i=1,#joints do
		if GetJointType(joints[i]) == "rope" then
			wires[#wires+1] = joints[i]
			otherShapes[#wires] = GetJointOtherShape(joints[i],teslacube)
		end
	end
end

function server.tick(dt)
	local triggerAlarm = false
	for i=1,#wires do
		if IsJointBroken(wires[i]) then
			triggerAlarm = true
		end

		local currentOtherShape = GetJointOtherShape(wires[i],teslacube)
		if currentOtherShape ~= otherShapes[i] then
			triggerAlarm = true
		end
	end

	if IsShapeBroken(teslacube) or triggerAlarm then
		if alarmed == 1 then
			SetBool("level.alarm", true, true)
		end
	end
end

function client.init()
	teslacube = FindShape("teslacube")
	teslacubeBody = FindBody("teslacube")
	sparks = FindBodies("spark")
	sparkOffsetTransforms = {}
	otherShapes = {}
	for i = 1,#sparks do
		local offset = GetBodyTransform(sparks[i])
		offset.pos[1] = 0
		offset.pos[2] = 10000
		offset.pos[3] = 0
		sparkOffsetTransforms[i] = offset
	end

	local joints = GetShapeJoints(teslacube)
	wires = {}
	for i=1,#joints do
		if GetJointType(joints[i]) == "rope" then
			wires[#wires+1] = joints[i]
			otherShapes[#wires] = GetJointOtherShape(joints[i],teslacube)
		end
	end

	sparkSounds = LoadSound("spark0.ogg", 5.0)
	random = (math.random(2)-1)*0.5
	justSparked = false
	sparkTimer = 0
	rndSpark = math.random(#sparks)
end

function client.render(dt)
	local triggerAlarm = false
	for i=1,#wires do
		if IsJointBroken(wires[i]) then
			triggerAlarm = true
		end

		local currentOtherShape = GetJointOtherShape(wires[i],teslacube)
		if currentOtherShape ~= otherShapes[i] then
			triggerAlarm = true
		end
	end

	if not (IsShapeBroken(teslacube) or triggerAlarm) then
		if justSparked then
			if sparkTimer < 0 then
				random = (math.random(2)-1)*0.5
				justSparked = false
			end
		end
		if random < 0 and not justSparked then
			rndSpark = math.random(#sparks)
			justSparked = true
			sparkTimer = 0.1
			PlaySound(sparkSounds,GetBodyTransform(sparks[rndSpark]).pos, 0.5)
		end
		
		if sparkTimer >= 0 then
			SetBodyTransform(sparks[rndSpark], GetBodyTransform(teslacubeBody))
			SetShapeEmissiveScale(sparks[rndSpark], 1)
		end
	end

	random = random - dt
	sparkTimer = sparkTimer - dt
end
