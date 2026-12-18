#version 2
#include "script/mp/lib/mp.lua"
#include "script/include/player.lua"

BPM = 118
STEP = 6
LIGHT_ON = 2.5
LIGHT_OFF = 0.0

lights = {}
light_scales = {}
server_beat_timer = 0.0
server_active_phase = 1
client_active_phase = 1

local function setAllLights(scale)
    for i = 1, #lights do
        light_scales[i] = scale
    end
end

local function applyLightScales()
    for i = 1, #lights do
        local scale = light_scales[i] or LIGHT_OFF
        SetShapeEmissiveScale(lights[i], scale)
    end
end

local function setPatternForPhase(phase)
    for i = 1, #lights do
        if ((i - phase) % STEP) == 0 then
            light_scales[i] = LIGHT_ON
        else
            light_scales[i] = LIGHT_OFF
        end
    end
end

function server.init()
    server_beat_timer = 0.0
    server_active_phase = 1
end

function server.tick(dt)
    for p in PlayersAdded() do
        ClientCall(p, "client.setActivePhase", server_active_phase)
    end

    local beat_duration = 60.0 / BPM
    server_beat_timer = server_beat_timer + dt
    local phase_changed = false

    while server_beat_timer >= beat_duration do
        server_beat_timer = server_beat_timer - beat_duration
        server_active_phase = (server_active_phase % STEP) + 1
        phase_changed = true
    end

    if phase_changed then
        ClientCall(0, "client.setActivePhase", server_active_phase)
    end
end

function client.init()
    lights = FindShapes("trace_light")
    light_scales = {}
    client_active_phase = 1

    setAllLights(LIGHT_OFF)
    setPatternForPhase(client_active_phase)
end

function client.tick(dt)
end

function client.render(dt)
    applyLightScales()
end

function client.setActivePhase(phase)
    client_active_phase = phase
    setPatternForPhase(client_active_phase)
end
