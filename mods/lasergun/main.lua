#version 2
--Laser Gun example mod
#include "script/include/player.lua"


playerStates = {}

function server.init()
	--Register tool and enable it
	RegisterTool("lasergun", "loc@LASER_GUN", "MOD/vox/lasergun.vox")
	SetToolAmmoPickupAmount("lasergun", 10)
	SetBool("game.tool.lasergun.enabled", true)
		
	openSnd = LoadSound("MOD/snd/open.ogg")
	closeSnd = LoadSound("MOD/snd/close.ogg")
	laserSnd = LoadLoop("MOD/snd/laser.ogg")
	hitSnd = LoadLoop("MOD/snd/hit.ogg")
end

--Return a random vector of desired length
function rndVec(length)
	local v = VecNormalize(Vec(math.random(-100,100), math.random(-100,100), math.random(-100,100)))
	return VecScale(v, length)	
end

function server.tick(dt)

	for p in PlayersAdded() do
		SetToolEnabled("lasergun", true, p)
		SetToolAmmo("lasergun", 60, p)

		playerStates[p] = {
			ready = 0,
			body = 0,
			t0 = nil,
			t1 = nil,
		}
	end

	for p in Players() do
		local state = playerStates[p]

		local ammo = GetToolAmmo("lasergun", p)

		--Check if tool is firing
		if GetPlayerTool(p) == "lasergun" and GetPlayerVehicle(p) == 0 and InputDown("usetool", p) and ammo > 0 then
			local toolBodyTransform = GetBodyTransform(GetToolBody(p))
			local toolFwd = TransformToParentVec(toolBodyTransform, Vec(0,0,-1))
			local muzzlePosition = VecAdd(toolBodyTransform.pos, VecScale(toolFwd, 0.9))

			if state.ready == 0 then 
				PlaySound(openSnd, muzzlePosition) 
			end
			state.ready = math.min(1.0, state.ready + dt*4)
			if state.ready == 1.0 then
				PlayLoop(laserSnd, muzzlePosition)

				local maxDist = 20
				local _, startPoint, endPoint = GetPlayerAimInfo(muzzlePosition, maxDist, p)

				local dir = VecNormalize(VecSub(endPoint, startPoint))
				local len = VecLength(VecSub(endPoint, startPoint))

				local hit, dist, shape, player, hitFactor, normal = QueryShot(startPoint, dir, len+0.2, 0, p)

				local hitPos = VecAdd(startPoint, VecScale(dir, dist))

				--Make damage and spawn particles
				if hit then
					PlayLoop(hitSnd, hitPos)

					if player then
						ApplyPlayerDamage(player, 0.75 * dt * hitFactor, "lasergun", p)
					end

					if shape then
						SpawnFire(hitPos)
						MakeHole(hitPos, 0.4, 0.2, 0.0, true)
					end

					--SpawnParticle("fire", e, rndVec(0.5), 0.5, 0.5)
					local size = 0.5
					ParticleReset()
					ParticleType("fire")
					ParticleDrag(0.001)
					ParticleGravity(0, 1)
					ParticleColor(1, 0.9, 0.8, 1, 0.5, 0.4)
					ParticleAlpha(0.5, 0.0)
					ParticleRadius(size * 0.1, size)
					ParticleEmissive(10, 0)
					SpawnParticle(hitPos, rndVec(0.5), 0.5)

					--SpawnParticle("smoke", e, rndVec(0.5), 1.0, 1.0)
					size = 1.0
					ParticleReset()
					ParticleType("smoke")
					ParticleDrag(0)
					ParticleGravity(-2, -4)
					ParticleColor(1, 1, 1)
					ParticleAlpha(0.5, 0.0, "linear", 0.05)
					ParticleRadius(0.5 * size, size)
					ParticleCollide(0, 1)
					SpawnParticle(hitPos, rndVec(0.5), 1.0)
				end
				
				state.fireTime = state.fireTime + dt
				if ammo < 9999 then
					ammo = ammo - dt
					SetToolAmmo("lasergun", math.max(0, ammo), p)
				end
			end
		else
			state.fireTime = 0
			if state.ready == 1 then
				PlaySound(closeSnd)
			end
			state.ready = math.max(0.0, state.ready - dt*4)
		end
	end

end

function client.init()
end

function client.tick(dt)

	for p in PlayersAdded() do
		playerStates[p] = {
			ready = 0,
			fireTime = 0,
			body = 0,
			t0 = nil,
			t1 = nil
		}
	end

	for p in Players() do

		if GetPlayerTool(p) == "lasergun" and IsPlayerLocal(p) then
			local ammo = GetToolAmmo("lasergun", p)
			if ammo < 9999 then
				SetString("game.tool.lasergun.ammo.display", tostring(math.floor(ammo*10)/10))
			end
		end

		local state = playerStates[p]

		local ammo = GetToolAmmo("lasergun", p)

		--Check if tool is firing
		if GetPlayerTool(p) == "lasergun" and GetPlayerVehicle(p) == 0 and InputDown("usetool", p) and ammo > 0 then
			state.ready = math.min(1.0, state.ready + dt*4)
			if state.ready == 1.0 then
				local toolBodyTransform = GetBodyTransform(GetToolBody(p))
				local toolFwd = TransformToParentVec(toolBodyTransform, Vec(0,0,-1))
				local muzzlePosition = VecAdd(toolBodyTransform.pos, VecScale(toolFwd, 0.9))
				
				local maxDist = 20
				local _, startPoint, endPoint = GetPlayerAimInfo(muzzlePosition, maxDist, p)

				local dir = VecNormalize(VecSub(endPoint, startPoint))
				local len = VecLength(VecSub(endPoint, startPoint))
				
				local hit, dist, shape, player, hitFactor, normal = QueryShot(startPoint, dir, len+0.01, 0, p)

				local hitPos = VecAdd(startPoint, VecScale(dir, dist))

				--Draw laser line in ten segments with random offset
				local last = muzzlePosition
				for i=1, 20 do
					local tt = i/20
					local p = VecLerp(muzzlePosition, hitPos, tt)
					p = VecAdd(p, rndVec(0.2*tt))
					DrawLine(last, p, 1, 0.5, 0.7)
					last = p
				end
				
				state.fireTime = state.fireTime + dt
			end
		else
			state.fireTime = 0
			state.ready = math.max(0.0, state.ready - dt*4)
		end

		local b = GetToolBody(p)
		if GetPlayerTool(p) == "lasergun" and b ~= 0 then
			local shapes = GetBodyShapes(b)

			--Control emissiveness
			for i=1, #shapes do
				SetShapeEmissiveScale(shapes[i], state.ready)
			end
	
			--Add some light
			if state.ready > 0 then
				local p = TransformToParentPoint(GetBodyTransform(state.body), Vec(0, 0, -2))
				PointLight(p, 1, 0.5, 0.7, state.ready * math.random(10, 15) / 10)
			end
			
			--Move tool
			local toolTransform = Transform(Vec(0.0, -0.4, -0.2))
			if not IsPlayerLocal(p) or GetBool("game.thirdperson") then
				toolTransform = Transform(Vec(0.2, -0.5, -0.2))
				SetToolHandPoseLocalTransform(Transform(Vec(0.2,0.0,0.0), QuatAxisAngle(Vec(0,1,0), 90.0)), Transform(Vec(-0.1, 0.0, -0.4)), p)
			end

			local offset = VecScale(rndVec(0.01), state.ready*math.min(state.fireTime/5, 1.0))
			toolTransform.pos = VecAdd(toolTransform.pos, offset)
			SetToolTransform(toolTransform, 1.0, p)
			
			--Animate 
			local t	= 1-state.ready
			t = t*t
			offset = t*0.15
			
			if b ~= state.body then
				state.body = b
				--Get default transforms
				state.t0 = GetShapeLocalTransform(shapes[2])
				state.t1 = GetShapeLocalTransform(shapes[1])
			end

			t = TransformCopy(state.t0)
			t.pos = VecAdd(t.pos, Vec(offset))
			SetShapeLocalTransform(shapes[2], t)

			t = TransformCopy(state.t1)
			t.pos = VecAdd(t.pos, Vec(-offset))
			SetShapeLocalTransform(shapes[1], t)
		end
	end
end
