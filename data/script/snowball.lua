#version 2

#include "script/include/player.lua"
#include "script/toolanimation.lua"

balls = {}
toolAnimators = {}

function server.init()
	throw = LoadSound("throw/m0.ogg")
	snd = LoadSound("tools/snowball0.ogg")

	RegisterTool("snowball", "loc@SNOWBALL", "prefab/snowball.xml")
end

function client.initPlayer(p)
	if toolAnimators[p] == nil then
		toolAnimators[p] = ToolAnimator()
		toolAnimators[p].armPitchScale = 0.2
		toolAnimators[p].toolPitchScale = 0.1
		toolAnimators[p].maxActionPoseTime = 0.05
	end
end

function rnd(mi, ma)
	return math.random()*(ma-mi)+mi
end

function rndVec(length)
	local v = VecNormalize(Vec(math.random()-0.5, math.random()-0.5, math.random()-0.5))
	return VecScale(v, length)	
end

function impact(shape, point, normal, velocity)
	local r = math.random()
	if r < 0.33 then
		AddSnow(shape, point, 0.22)
	elseif r < 0.66 then
		AddSnow(shape, point, 0.24)
	else
		AddSnow(shape, point, 0.26)
	end
	PlaySound(snd, point)
	ParticleReset()
	ParticleTile(4)
	ParticleCollide(1)
	ParticleSticky(0.1)
	local vel = VecSub(velocity, VecScale(normal, VecDot(normal, velocity)))
	for i=1, 150 do
		local dir = VecNormalize(VecAdd(normal, rndVec(0.7)))
		local p = VecAdd(point, VecScale(VecNormalize(VecSub(dir, VecScale(normal, VecDot(normal, dir)))), 0.2))
		local v = VecAdd(VecScale(vel, rnd(0, 0.5)), VecScale(dir, rnd(0, 2)))
		ParticleRadius(rnd(0.02, 0.06))
		ParticleGravity(rnd(-10, -5))
		SpawnParticle(p, v, rnd(2,3))
	end
	ParticleReset()
	ParticleType("smoke")
	ParticleCollide(0)
	for i=1, 20 do
		local dir = VecNormalize(VecAdd(normal, rndVec(0.9)))
		local p = VecAdd(point, VecScale(VecNormalize(VecSub(dir, VecScale(normal, VecDot(normal, dir)))), 0.2))
		local v = VecScale(dir, rnd(0, 2))
		ParticleAlpha(0.3, 0)
		ParticleRadius(0.15, 0.25)
		ParticleGravity(rnd(-2, -1))
		SpawnParticle(p, v, rnd(2,4))
	end
end

function server.tick(dt)
	for i in Players() do
		if GetPlayerTool(i) == "snowball" then
			SetToolAmmo("snowball", 9999, i)
			if InputPressed("usetool", i) and GetPlayerCanUseTool(i) then
				local t = GetPlayerEyeTransform(i)
				local fwd = TransformToParentVec(t, Vec(0,0,-1))
				local pos = TransformToParentPoint(t, Vec(0.3, -0.3, -0.5))
				local vel = VecAdd(VecScale(fwd, 16), Vec(0, 4, 0))

				local entities = Spawn("<body dynamic='true'><vox file='snowball.vox'/></body>", Transform(pos))
				local body = entities[1]
				local shape = entities[2]
				SetShapeCollisionFilter(shape, 0, 0)
				SetBodyVelocity(body, vel)
				SetBodyAngularVelocity(body, Vec(rnd(-5, 5), rnd(-5, 5), rnd(-5, 5)))
				local ball = {}
				ball.body = body
				ball.player = i
				balls[#balls+1] = ball
				PlaySound(throw, pos)
			end
		end
	end
end

function client.tick(dt)
	for p in PlayersAdded() do
		client.initPlayer(p)
	end

	for p in PlayersRemoved() do
		toolAnimators[p] = nil
	end

	for p in Players() do
		if GetPlayerTool(p) == "snowball" then
			tickToolAnimator(toolAnimators[p], dt, nil, p)
		end
	end
end

function server.update(dt)
	if #balls > 0 then
		local newBalls = {}
		for i=1, #balls do
			local body = balls[i].body
			local player = balls[i].player
			local pos = GetBodyTransform(body).pos
			if pos[2] < -5 then
				Delete(body)
			else
				QueryRejectBody(body)
				QueryRejectPlayer(player)
				local hit, point, normal, shape = QueryClosestPoint(pos, 0.3)
				if hit then
					point = VecAdd(point, VecScale(normal, 0.05))
					impact(shape, point, normal, GetBodyVelocity(body))
					Delete(body)
				else
					local ball = {}
					ball.body = body
					ball.player = player
					newBalls[#newBalls+1] = ball
				end
			end
		end
		balls = newBalls	
	end
end

function client.render(dt)
	for p in PlayersAdded() do
		client.initPlayer(p)
	end

	for p in Players() do
		if GetPlayerTool(p) == "snowball" then
			local toolBody = GetToolBody(p)
			local toolShapes = GetBodyShapes(toolBody)
			for i = 1, #toolShapes, 1 do
				if toolAnimators[p].timeSinceFire < 0.05 then -- and GetBool("game.player.canusetool")
					SetTag(toolShapes[i], "invisible")
				else
					RemoveTag(toolShapes[i], "invisible")
				end
			end
		end
	end
end
