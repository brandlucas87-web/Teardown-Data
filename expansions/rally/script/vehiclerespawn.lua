#version 2

#include "script/common.lua"
#include "script/include/player.lua"

loc = nil

ready = false
timer = 3
xml = GetStringParam("prefab", "MOD/prefab/rally1.xml")
trigger = nil

spawnedvehicle = nil
submergedTime = 0
lowHealthTime = 0

function server.init()
    loc = FindLocation()
	trigger = FindTrigger()

    --spawnedvehicle = FindVehicle()
end

function server.tick(dt)
    local empty = IsTriggerEmpty(trigger)
    if empty then
        for p in Players() do
            local playerPoint = VecAdd(GetPlayerTransform(p).pos, Vec(0, 1.5, 0))
            if IsPointInTrigger(trigger, playerPoint) then
                empty = false
                break
            end
        end
    end
    if empty and ready then
        entities = Spawn(xml, GetLocationTransform(loc))            

        for i=1, #entities do
            if GetEntityType(entities[i]) == "vehicle" then
                spawnedvehicle = entities[i]
            end
        end

        ready = false
        timer = 3
        submergedTime = 0
        lowHealthTime = 0
    end
    if not ready then
        if empty then
            timer = timer - dt
        end
        if timer < 0 then
            if spawnedvehicle == nil or spawnedvehicle == 0 or not IsHandleValid(spawnedvehicle) then
                submergedTime = 0
                lowHealthTime = 0
                if empty then
                    ready = true
                end
            else
                local hasDriver = false
                for p in Players() do
                    if GetPlayerVehicle(p) == spawnedvehicle and IsPlayerVehicleDriver(spawnedvehicle, p) then
                        hasDriver = true
                        break
                    end
                end

                if hasDriver then
                    submergedTime = 0
                    lowHealthTime = 0
                else
                    local health = GetVehicleHealth(spawnedvehicle)
                    local shouldDelete = false

                    if health < 0.3 then
                        lowHealthTime = lowHealthTime + dt
                        if lowHealthTime >= 5 then
                            shouldDelete = true
                        end
                    else
                        lowHealthTime = 0
                    end

                    if not shouldDelete then
                        local t = GetVehicleTransform(spawnedvehicle)
                        local inWater, depth = IsPointInWater(t.pos)
                        if inWater and depth > 0.5 then
                            submergedTime = submergedTime + dt
                            if submergedTime >= 5 then
                                shouldDelete = true
                            end
                        else
                            submergedTime = 0
                        end
                    end

                    if shouldDelete then
                        Delete(spawnedvehicle)
                        spawnedvehicle = nil
                        submergedTime = 0
                        lowHealthTime = 0
                        if empty then
                            ready = true
                        end
                    end
                end
            end
        end
    end
end
