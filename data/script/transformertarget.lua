#version 2

#include "common.lua"

function server.init()
	teslacube = FindShape("teslacube")
	sparks = FindBodies("spark")
	for i = 1,#sparks do
		local trn = GetBodyTransform(sparks[i])
		trn.pos = VecAdd(Vec(0,-8192,0), trn.pos)
		SetBodyTransform(sparks[i], trn)
		SetShapeEmissiveScale(sparks[i], 0)
	end
	unbroken = true
	isdone = false
	rndSpark = math.random(#sparks)	
end

function server.tick(dt)
	if IsShapeBroken(teslacube) and unbroken then
		SetBool("level.alarm", true, true)
		unbroken = false
	end
end

function client.init()
	teslacube = FindShape("teslacube")
	teslacubeBody = FindBody("teslacube")
	sparks = FindBodies("spark")
	sparkTransforms = {}
	for i = 1,#sparks do
		sparkTransforms[i] = GetBodyTransform(sparks[i])
		sparkTransforms[i].pos = VecAdd(Vec(0,8192,0), sparkTransforms[i].pos)
	end
	sparkSounds = LoadSound("spark0.ogg")
	random = 0
	justSparked = false
	sparkTimer = 0
	glimmerTimer = 0
	unbroken = true
	isdone = false
	rndSpark = math.random(#sparks)	
end

function client.render(dt)
	if isdone then return end
	if IsShapeBroken(teslacube) and unbroken then
		glimmerTimer = 0.5
		unbroken = false
	else
		if glimmerTimer > 0 then
			if justSparked then
				SetShapeEmissiveScale(sparks[rndSpark], sparkTimer*4)
				if sparkTimer < 0 then
					random = (math.random(2)-1)*0.3
					justSparked = false
				end
			end
			if random < 0 and not justSparked then
				rndSpark = math.random(#sparks)
				justSparked = true
				sparkTimer = 0.1
				PlaySound(sparkSounds,GetBodyTransform(sparks[rndSpark]).pos)
			end
			
			if sparkTimer >= 0 then
				SetBodyTransform(sparks[rndSpark], sparkTransforms[rndSpark])
				SetShapeEmissiveScale(sparks[rndSpark], glimmerTimer)
			end
			
			glimmerTimer = glimmerTimer - dt
		end
	end

	if glimmerTimer <= 0 and not unbroken then
		for i = 1,#sparks do
			if justSparked then
				justSparked = false
			end		
		end
		isdone = true
	end
	random = random - dt
	sparkTimer = sparkTimer - dt
end
