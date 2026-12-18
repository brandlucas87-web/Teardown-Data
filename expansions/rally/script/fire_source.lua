#version 2

-- Add ONE instance of this script to the level.
-- Tag a vox/shape or body: fire_source fire_size=1
-- fire_size is a positive size multiplier (default 1).
-- Damage and ignition radius: 0.5 * fire_size meters.
-- A tagged body groups its initial shapes into one source.
-- Sources are collected at level start; locations are not voxel sources.
-- Stops permanently at <= 50% of the initial tracked voxel count.
-- Detached fragments are not tracked: they count as lost source material.
-- Existing particles fade out; fires already spread remain engine-managed.
-- API: https://teardowngame.com/modding/api.html

-- Return remaining voxels and the center of the surviving source bounds.
function sourceGeometry(shapes)
    local count, low, high = 0, nil, nil
    for _, shape in ipairs(shapes) do
        if IsHandleValid(shape) then
            local n = GetShapeVoxelCount(shape)
            if n > 0 then
                count = count + n
                local a, b = GetShapeBounds(shape)
                if not low then
                    low, high = a, b
                else
                    for axis = 1, 3 do
                        low[axis] = math.min(low[axis], a[axis])
                        high[axis] = math.max(high[axis], b[axis])
                    end
                end
            end
        end
    end
    if low then return count, VecLerp(low, high, 0.5), high[2] end
    return 0, nil
end

function fireLightTransform(center, top, size)
    -- Keep the light above the source geometry so it can illuminate its surroundings.
    return Transform(Vec(center[1], math.max(top + 0.2, center[2] + 0.5 * size), center[3]))
end

function server.init()
    shared.sources = {}
    server.spreadTime = 0
    local claimed = {}

    local function addSource(entity, shapes)
        local count, center, top = sourceGeometry(shapes)
        if count == 0 then return end
        local size = tonumber(GetTagValue(entity, "fire_size")) or 1
        if size <= 0 or size ~= size or size == math.huge then size = 1 end
        shared.sources[#shared.sources + 1] = {
            shapes = shapes, initial = count, size = size, active = true
        }
        for _, shape in ipairs(shapes) do claimed[shape] = true end
    end

    for _, body in ipairs(FindBodies("fire_source", true)) do
        addSource(body, GetBodyShapes(body))
    end
    for _, shape in ipairs(FindShapes("fire_source", true)) do
        if not claimed[shape] then addSource(shape, {shape}) end
    end
end

function server.tick(dt)
    server.spreadTime = server.spreadTime + dt
    local spread = server.spreadTime >= 0.5
    if spread then server.spreadTime = server.spreadTime % 0.5 end
    local players = GetAllPlayers()

    for index, source in ipairs(shared.sources) do
        if source.active then
            local count, center, top = sourceGeometry(source.shapes)
            if count <= source.initial * 0.5 then
                source.active = false
            else
                center = VecAdd(center, Vec(0, 0.5 * source.size, 0))
                local radius = 1.0 * source.size
                for _, player in ipairs(players) do
                    local pos = VecAdd(GetPlayerTransform(player).pos, Vec(0, 1, 0))
                    if VecLength(VecSub(pos, center)) <= radius then
                        ApplyPlayerDamage(player, 0.2 * dt, "fire")
                    end
                end

                if spread then
                    local extent = Vec(radius, radius, radius)
                    local nearby = QueryAabbShapes(VecSub(center, extent), VecAdd(center, extent))
                    for _, shape in ipairs(nearby) do
                        local ownShape = false
                        for _, own in ipairs(source.shapes) do
                            if shape == own then ownShape = true; break end
                        end
                        if not ownShape then
                            local hit, point = GetShapeClosestPoint(shape, center)
                            if hit and VecLength(VecSub(point, center)) <= radius then
                                SpawnFire(point)
                            end
                        end
                    end
                end
            end
        end
    end
end

function emitFire(center, size)
    local angle = math.random() * 2 * math.pi
    local radius = math.sqrt(math.random()) * 0.45 * size
    local pos = VecAdd(center, Vec(math.cos(angle) * radius, 0, math.sin(angle) * radius))
    local velocity = Vec(0, 1.8 * size, 0)

    ParticleReset()
    ParticleType("plain")
    ParticleTile(5)
    ParticleRotation((math.random() * 2 - 1) * 3)
    ParticleColor(1, 0.70, 0.40, 0.90, 0.40, 0.20)
    ParticleRadius(0.25 * size, 0.6 * size)
    ParticleAlpha(0.5, 0.2)
    ParticleEmissive(3, 0)
    ParticleCollide(0)
    SpawnParticle(pos, velocity, 0.65)

    -- Keep smoke at approximately seven particles per second.
    if math.random() < 7 / 60 then
        ParticleReset()
        ParticleType("smoke")
        ParticleTile(0)
        ParticleColor(0.2, 0.2, 0.2, 0.35, 0.35, 0.35)
        ParticleRadius(math.min(0.25 * size, 1), math.min(0.8 * size, 1))
        ParticleAlpha(0.45, 0)
        ParticleGravity(0.3 * size)
        ParticleCollide(0, 1)
        SpawnParticle(VecAdd(pos, Vec(0, 0.5 * size, 0)), velocity, 2)
    end

    if math.random() < 0.3 then
        ParticleReset()
        ParticleType("plain")
        ParticleTile(0)
        ParticleColor(1, 0.55, 0.18)
        ParticleRadius(0.025 * size, 0)
        ParticleEmissive(5, 0)
        ParticleGravity(-0.5 * size)
        ParticleCollide(0, 1)
        local drift = Vec((math.random() - 0.5) * size, 2.5 * size, (math.random() - 0.5) * size)
        SpawnParticle(pos, drift, 1.2)
    end
end

function client.init()
    client.emitTime = 0
    client.lights = {}
end

function client.tick(dt)
    if not shared.sources then return end
    -- Lights are client-owned visuals; clients must not modify server-authored lights.
    for index, source in ipairs(shared.sources) do
        local light = client.lights[index]
        if source.active then
            local count, center, top = sourceGeometry(source.shapes)
            if center then
                local transform = fireLightTransform(center, top, source.size)
                if not light or not IsHandleValid(light) then
                    local entities = Spawn('<light type="sphere" size="0.1" reach="10" color="0.84 0.57 0.16" scale="25" unshadowed="0.2"/>', transform, true)
                    light = 0
                    for _, handle in ipairs(entities) do
                        if GetEntityType(handle) == "light" then light = handle; break end
                    end
                    client.lights[index] = light
                    if light ~= 0 then SetLightEnabled(light, true) end
                end
                if light ~= 0 and IsHandleValid(light) then
                    local t = GetTime()
                    local flicker = 25 + 3 * math.sin(t * 11 + index * 2.3)
                        + 2 * math.sin(t * 23 + index * 4.1)
                    SetLightIntensity(light, flicker)
                    SetProperty(light, "transform", transform)
                end
            end
        elseif light and IsHandleValid(light) then
            Delete(light)
            client.lights[index] = nil
        end
    end
    client.emitTime = client.emitTime + dt
    -- 60 flames and approximately 18 embers per second per source.
    while client.emitTime >= 1 / 30 do
        client.emitTime = client.emitTime - 1 / 30
        for _, source in ipairs(shared.sources) do
            if source.active then
                local _, center = sourceGeometry(source.shapes)
                if center then emitFire(center, source.size) end
            end
        end
    end
end

function client.destroy()
    for _, light in pairs(client.lights or {}) do
        if IsHandleValid(light) then Delete(light) end
    end
end
