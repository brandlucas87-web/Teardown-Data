--Minigun custom tool example

#version 2

#include "script/include/player.lua"
#include "script/toolanimation.lua"

players = {}

function createPlayerData()
    return {
		angle = 0.0,
		angVel = 0.0,
		coolDown = 0.0,
		smoke = 0.0,
		body = nil,
		barrel = nil,
		barrelTransform = nil,
		toolAnimator = ToolAnimator(),
		oldPipePos = Vec(),
		particleTimer = 0.0,
	}
end

function server.init()
	RegisterTool("minigun", "loc@MINIGUN", "MOD/prefab/minigun.xml", 6)
	SetToolAmmoPickupAmount("minigun", 30)
end

--Return a random vector of desired length
function rndVec(length)
	local v = VecNormalize(Vec(math.random(-100,100), math.random(-100,100), math.random(-100,100)))
	return VecScale(v, length)	
end

function rnd(mi, ma)
	return math.random(1000)/1000*(ma-mi) + mi
end

function server.tick(dt)
	for p in PlayersAdded() do
		players[p] = createPlayerData()
		SetToolEnabled("minigun", true, p)
		SetToolAmmo("minigun", 200, p)
	end

	for p in PlayersRemoved() do
		players[p] = nil
	end

	for p in Players() do
		server.tickPlayer(p, dt)
	end
end

function server.tickPlayer(p, dt)
	
	if GetPlayerTool(p) ~= "minigun" then
		return
	end
	
	local ammo = GetToolAmmo("minigun", p)
	local data = players[p]

	--Check if firing
	if InputDown("usetool", p) and ammo > 0 and GetPlayerVehicle(p) == 0 then
		local mt = GetToolLocationWorldTransform("muzzle", p)

		if mt == nil then
			return
		end

		data.angVel = math.min(1000, data.angVel + dt*2000)
		if data.angVel == 1000 then
			if data.coolDown < 0 then
				local _,pos,_,dir = GetPlayerAimInfo(mt.pos, 100, p)
				dir = VecAdd(dir, rndVec(0.02))
				Shoot(pos, dir, "bullet", 1.0, 100.0, p, "minigun")

				data.coolDown = 0.07

				if ammo < 9999 then
					SetToolAmmo("minigun", ammo-1, p)
				end
			end
		end
	else
		data.angVel = math.max(0, data.angVel - dt*1000)
	end
	data.coolDown = data.coolDown - dt
end

function client.init()
	spinSnd = LoadLoop("MOD/snd/spin.ogg")
	shootSnd = {}
	for i=0, 7 do
		shootSnd[i] = LoadSound("tools/gun"..i..".ogg")
	end

	shootHaptic = LoadHaptic("MOD/haptic/gun_fire.xml")
	local toolHaptic = LoadHaptic("MOD/haptic/background.xml")
	SetToolHaptic("minigun", toolHaptic);
end

function client.tick(dt)
	for p in PlayersAdded() do
		players[p] = createPlayerData();
	end

	for p in PlayersRemoved() do
		players[p] = nil
	end

	for p in Players() do
		client.tickPlayer(p, dt)
	end
end

function client.tickPlayer(p, dt)
	if GetPlayerTool(p) ~= "minigun" then
		return
	end

	local pt = GetPlayerTransform(p)
	local mt = GetToolLocationWorldTransform("muzzle", p)

	local ammo = GetToolAmmo("minigun", p)

	if mt == nil then
		return
	end

	-- Simulate coolDown and angle as server does
	-- but only use them for rotating barrel + recoil.
	local data = players[p]

	if InputDown("usetool", p) and ammo > 0 and GetPlayerVehicle(p) == 0 then
		data.angVel = math.min(1000, data.angVel + dt*2000)
		if data.angVel == 1000 then
			if data.coolDown < 0 then
				--Light, particles and sound
				PointLight(mt.pos, 1, 0.7, 0.5, 3)
				PlaySound(shootSnd[math.random(0,#shootSnd)], pt.pos)

				data.coolDown = 0.07
				data.smoke = math.min(1.0, data.smoke + 0.1)
			end
		end
		PlayLoop(spinSnd, pt.pos)

		if IsPlayerLocal(p) then
			PlayHaptic(shootHaptic, 1)
		end
	else
		data.angVel = math.max(0, data.angVel - dt*1000)
	end

	--Emit smoke from the pipe, but not when firing
	if not InputDown("usetool", p) then
		if data.smoke > 0 then
			if data.particleTimer < 0.0 then
				data.particleTimer = dt + (1.0-data.smoke)*0.05
				local vel = VecScale(VecSub(mt.pos, data.oldPipePos), 0.5/ dt)
				vel = VecAdd(vel, Vec(0, rnd(0, 2), 0))
				ParticleType("smoke")
				ParticleRadius(0.08, 0.15)
				ParticleAlpha(data.smoke*0.4, 0)
				ParticleDrag(1.0)
				SpawnParticle(mt.pos, VecAdd(vel, rndVec(0.1)), 2.0)
			end
		end
	end

	data.particleTimer = data.particleTimer - dt
	data.oldPipePos = mt.pos

	data.coolDown = data.coolDown - dt
	data.angle = data.angle + data.angVel*dt
	--Move tool a bit to the right and recoil
	local t = Transform()
	local recoil = math.max(0, data.coolDown)
	data.toolAnimator.offsetTransform = Transform(Vec(0,recoil,0))
	tickToolAnimator(data.toolAnimator, dt, nil, p)

	--Animate barrel around the attachment point
	local b = GetToolBody(p)
	local voxSize = 0.05
	local attach = Transform(Vec(0.5*voxSize, 0.5*voxSize, 0))
	if data.body ~= b then
		data.body = b
		-- Barrel is the second shape in vox file. Remember original position in attachment frame
		local shapes = GetBodyShapes(b)
		data.barrel = shapes[1]
		data.barrelTransform = TransformToLocalTransform(attach, GetShapeLocalTransform(data.barrel))
	end
	if data.barrel then
		attach.rot = QuatEuler(0, 0, data.angle)
		t = TransformToParentTransform(attach, data.barrelTransform)
		SetShapeLocalTransform(data.barrel, t)
	end
	data.smoke = math.max(0.0, data.smoke - dt/3)
end
