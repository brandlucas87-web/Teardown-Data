#version 2

#include "script/include/player.lua"

strength = 2000	--Strength of shockwave impulse
maxDist = 15	--The maximum distance for bodies to be affected
maxMass = 1000	--The maximum mass for a body to be affected
ammo = GetIntParam("ammo", 3)
reach = 500
reloadTime = 0
reticle1 = nil
reticle2 = nil
reticle3 = nil

function server.init()
    tank = FindVehicle("tank")
	body = FindBody("body")

	originalMass = GetBodyMass(body)

	recoil = 150000
	explosionSize = 3

	didImpact = false
	impactPoint = Vec(0,0,0)

	projectileTime = 0.0
	projectileTimeMax = 0.3
	projectileStartPos = Vec(0,0,0)
	projectileHitPos = Vec(0,0,0)

	shootSnd = {}
	for i=0, 3 do
		shootSnd[i] = LoadSound("tools/tankgun"..i..".ogg")
	end
end
    
function server.tick(dt)	
	local health = GetVehicleHealth(tank)
	if health <= 0 then
		return
	end

	for j in Players() do
		if GetPlayerVehicle(j) == tank then
			shoot(dt, j)
		end
	end

	if projectileTime > 0 then
		projectileTime = projectileTime - dt
		local projectTilePos = VecLerp(projectileHitPos, projectileStartPos, projectileTime/projectileTimeMax)
		
		local size = 1
		ParticleReset()
		ParticleType("smoke")
		ParticleDrag(0)
		ParticleGravity(-2, -4)
		ParticleColor(1, 1, 1)
		ParticleAlpha(0.5, 0.0, "linear", 0.05)
		ParticleRadius(0.5 * size, size)
		ParticleCollide(0, 1)

		SpawnParticle(projectTilePos, VecScale(VecNormalize(VecSub(projectTilePos,projectileHitPos)),2), 0.5)
		PointLight(projectTilePos, 0.5, 0.5, 0.5, math.random(1,15))
	elseif didImpact then
		didImpact = false
		Explosion(impactPoint,explosionSize)
	end
end

function drawReticleSprite(t)
	--t.rot = QuatLookAt(t.pos, GetCameraTransform().pos)
	t.rot = QuatLookAt(t.pos, GetBodyTransform(body).pos)
	local tr = QuatEuler(0,0,GetTime()*60)
	t.rot = QuatRotateQuat(t.rot,tr)

	local size = 1.2

	DrawSprite(reticle1, t, size, size, .5, 0, 0, 1, false, false)
	DrawSprite(reticle1, t, size, size, .5, 0, 0, 1, true, false)

	tr = QuatEuler(0,0,GetTime()*-80)
	t.rot = QuatRotateQuat(t.rot,tr)
	
	DrawSprite(reticle2, t, size, size, .5, 0, 0, 1, false, false)
	DrawSprite(reticle2, t, size, size, .5, 0, 0, 1, true, false)
	
	tr = QuatEuler(0,0,GetTime()*100)
	t.rot = QuatRotateQuat(t.rot,tr)

	DrawSprite(reticle3, t, size, size, .5, 0, 0, 1, false, false)
	DrawSprite(reticle3, t, size, size, .5, 0, 0, 1, true, false)
end

function shoot(dt, playerId)
	local t = GetBodyTransform(body)
	local direction = Vec(0,0,1)
	direction = TransformToParentVec(t, direction)		
	local muzzle = Vec(0,1.2,0)
	muzzle = VecAdd(muzzle,VecAdd(t.pos,VecScale(direction,4.9)))
	QueryRejectBody(body)
	local hit, dist, _, _ = QueryRaycast(muzzle, direction, reach)
	local hitPoint = VecAdd(muzzle, VecScale(direction, dist))

	if reloadTime > 0 then
		reloadTime = reloadTime - dt
		return
	end

	projectileHitPos = VecCopy(hitPoint)
	if InputDown("vehicleraise", playerId) then
		--DebugCross(t.pos,0,0.5,0.5)
		--DebugCross(muzzle,1,0.5,0.5)

		--DebugWatch("dir",direction)
		--DebugCross(t.pos, 0, 1, 0)        
		--DebugCross(VecAdd(t.pos, direction), 0, 0, 1)
		--DebugLine(t.pos, VecAdd(t.pos, VecScale(direction, 1)), 1, 0, 0)
		if ammo > 0 or GetInt("level.sandbox") == 1 then		
			--animate projectile light
			projectileTime = projectileTimeMax				
			projectileStartPos = VecCopy(muzzle)

			PlaySound(shootSnd[math.random(0,#shootSnd)], projectileStartPos)
			reloadTime = 1
			ammo = ammo - 1
			for p in Players() do
				ClientCall(p, "client.setAmmo", ammo)
			end
			shockwave(muzzle,direction)

			local size = 2
			ParticleReset()
			ParticleType("smoke")
			ParticleDrag(0)
			ParticleGravity(-2, -4)
			ParticleColor(1, 1, 1)
			ParticleAlpha(0.5, 0.0, "linear", 0.05)
			ParticleRadius(0.5 * size, size)
			ParticleCollide(0, 1)

			SpawnParticle(muzzle, VecScale(direction,3), 5)
			ApplyBodyImpulse(body, t.pos, VecScale(direction,(-recoil*GetBodyMass(body)/originalMass)))

			didImpact = hit
			
			if hit then
				hitPoint = VecAdd(muzzle, VecScale(direction, dist))
				impactPoint = VecCopy(hitPoint)
				projectileHitPos = VecCopy(hitPoint)
			else
				projectileHitPos = VecAdd(muzzle,VecScale(VecNormalize(direction),50))--reach/4)
			end
		end
	end
end

function shockwave(muzzle,direction)
	--Get all physical and dynamic bodies in front of the tank
	local mi = VecAdd(muzzle, Vec(-maxDist/2, -1, -maxDist/2))
	local ma = VecAdd(muzzle, Vec(maxDist/2, 2, maxDist/2))
	
	QueryRequire("physical dynamic")
	QueryRejectBody(body)
	local bodies = QueryAabbBodies(mi, ma)		
	--Loop through bodies and push them
	for i=1,#bodies do
		local b = bodies[i]

		--Compute body center point and distance
		local bmi, bma = GetBodyBounds(b)
		local bc = VecLerp(bmi, bma, 0.5)
		local dir = VecSub(bc, muzzle)
		local dist = VecLength(dir)
		dir = VecScale(dir, 1.0/dist)

		--Get body mass
		local mass = GetBodyMass(b)
		
		--Make sure direction is always pointing slightly upwards
		dir[2] = 0.5
		dir = VecNormalize(dir)	
		
		--Compute how much velocity to add
		local massScale = 1 - math.min(mass/maxMass, 1.0)
		local distScale = 1 - math.min(dist/maxDist, 1.0)
		local add = VecScale(dir, strength * massScale * distScale)

		ApplyBodyImpulse(b, bc, add)
	end
end

function client.init()
	projectileHitPos = Vec(0,0,0)
    tank = FindVehicle("tank")
	body = FindBody("body")
	shootHaptic = LoadHaptic("haptic/vehicle_rocket.xml")
	reticle1 = LoadSprite("gfx/reticle1.png")
	reticle2 = LoadSprite("gfx/reticle2.png")
	reticle3 = LoadSprite("gfx/reticle3.png")
end

function client.draw(dt)
	if GetPlayerVehicle() == tank and GetString("level.state") == "" then
		drawTool()
	end
end

function client.tick(dt)
	local t = GetBodyTransform(body)
	local direction = Vec(0,0,1)
	direction = TransformToParentVec(t, direction)		
	local muzzle = Vec(0,1.2,0)
	muzzle = VecAdd(muzzle,VecAdd(t.pos,VecScale(direction,4.9)))
	QueryRejectBody(body)
	local hit, dist, _normal, _shape = QueryRaycast(muzzle, direction, reach)
	local drawReticle = hit
	local hitPoint = VecAdd(muzzle, VecScale(direction, dist))

	if InputDown("vehicleraise") then
		if ammo > 0 or GetInt("level.sandbox") == 1 then
			PlayHaptic(shootHaptic, 1)
		end
	end

	if reloadTime > 0 then
		reloadTime = reloadTime - dt
		drawReticle = false
	else
		projectileHitPos = VecCopy(hitPoint)
	end

	if drawReticle and GetPlayerVehicle() == tank then
		if ammo > 0 or GetInt("level.sandbox") == 1 then
			local t1 = Quat()
			t1.pos = projectileHitPos
			drawReticleSprite(t1)
		end
	end
end

function client.setAmmo(a)
	ammo = a
	reloadTime = 1
end

function drawTool()
	UiPush()
		UiTranslate(UiCenter(), UiHeight()-70)
		UiAlign("top left")
		UiPush()
			UiFont("bold.ttf", 26)
			UiAlign("center")	
			UiScale(1)
			UiTextOutline(0,0,0,1, 0.1)
			UiColor(1, 1, 1, 1.0)			
			UiText(string.upper(GetTranslatedStringByKey("TXT_VEHICLE_TANK")))
			UiTranslate(0, -24)
			UiScale(1.6)
			if ammo < 2001 and GetInt("level.sandbox") ~= 1 then
				local a = math.floor(ammo)
				UiText(a)
			end
		UiPop()
		UiTranslate(150, 0)
	UiPop()
end


function drawAABB(mi,ma)
	DebugLine(Vec(mi[1],mi[2],mi[3]), Vec(ma[1],mi[2],mi[3]), 1, 0, 0)
	DebugLine(Vec(mi[1],mi[2],mi[3]), Vec(mi[1],mi[2],ma[3]), 1, 0, 0)
	DebugLine(Vec(ma[1],mi[2],ma[3]), Vec(ma[1],mi[2],mi[3]), 1, 0, 0)
	DebugLine(Vec(ma[1],mi[2],ma[3]), Vec(mi[1],mi[2],ma[3]), 1, 0, 0)

	DebugLine(Vec(mi[1],ma[2],mi[3]), Vec(ma[1],ma[2],mi[3]), 0, 1, 0)
	DebugLine(Vec(mi[1],ma[2],mi[3]), Vec(mi[1],ma[2],ma[3]), 0, 1, 0)
	DebugLine(Vec(ma[1],ma[2],ma[3]), Vec(ma[1],ma[2],mi[3]), 0, 1, 0)
	DebugLine(Vec(ma[1],ma[2],ma[3]), Vec(mi[1],ma[2],ma[3]), 0, 1, 0)

	DebugLine(Vec(mi[1],mi[2],mi[3]), Vec(mi[1],ma[2],mi[3]), 0, 0, 1)
	DebugLine(Vec(mi[1],mi[2],ma[3]), Vec(mi[1],ma[2],ma[3]), 0, 0, 1)
	DebugLine(Vec(ma[1],mi[2],mi[3]), Vec(ma[1],ma[2],mi[3]), 0, 0, 1)
	DebugLine(Vec(ma[1],mi[2],ma[3]), Vec(ma[1],ma[2],ma[3]), 0, 0, 1)
end