#version 2
#include "script/mp/lib/mp.lua"
#include "script/include/player.lua"

BPM = 128
BEATS_PER_LIGHT = 4

lights = {}
light_scales = {}
server_race_started_prev = false
client_race_started = false
client_race_started_prev = false
sequence_running = false
sequence_index = 0
step_timer = 0.0

local function setAllLights(scale)
    for i = 1, #lights do
        light_scales[i] = scale
    end
end

local function applyLightScales()
    for i = 1, #lights do
        local scale = light_scales[i] or 0.0
        SetShapeEmissiveScale(lights[i], scale)
    end
end

local function startSequence()
    sequence_running = true
    sequence_index = 0
    step_timer = 0.0

    if #lights > 0 then
        sequence_index = 1
        setAllLights(0.0)
        light_scales[sequence_index] = 1.0
    end
end

local function resetSequence()
    sequence_running = false
    sequence_index = 0
    step_timer = 0.0
    setAllLights(0.0)
end

function server.init()
    server_race_started_prev = GetBool("mod.racestarted")
end

function server.tick(dt)
    local race_started = GetBool("mod.racestarted")

    for p in PlayersAdded() do
        ClientCall(p, "client.setRaceStarted", race_started)
    end

    if race_started ~= server_race_started_prev then
        for p in Players() do
            ClientCall(p, "client.setRaceStarted", race_started)
        end
        server_race_started_prev = race_started
    end
end

function client.init()
    lights = FindShapes("stadium_light")
    light_scales = {}
    client_race_started = false
    client_race_started_prev = false
    resetSequence()
end

function client.tick(dt)
    local race_started = client_race_started

    if race_started and not client_race_started_prev then
        startSequence()
    elseif not race_started and client_race_started_prev then
        resetSequence()
    end
    client_race_started_prev = race_started

    if not sequence_running then
        return
    end

    local beat_duration = 60.0 / BPM
    local step_duration = beat_duration * BEATS_PER_LIGHT
    step_timer = step_timer + dt

    while step_timer >= step_duration and sequence_index < #lights do
        step_timer = step_timer - step_duration
        sequence_index = sequence_index + 1
        light_scales[sequence_index] = 1.0
    end

    if sequence_index >= #lights then
        sequence_running = false
    end

end

function client.render(dt)
    applyLightScales()
end

function client.setRaceStarted(started)
    client_race_started = started
end
