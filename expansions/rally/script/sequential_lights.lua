
#version 2

-- Sequential blinking lights
-- All lights in this script's scope are included.
-- Multiplayer: server controls light states.

-- Editor parameters
blinkDuration   = GetFloatParam("blink_duration", 0.3)
blinkSeparation = GetFloatParam("blink_separation", 1.0)
waitTime        = GetFloatParam("wait_time", 2.0)

-- Server state
server.lights = {}
server.states = {}
server.timer = 0
server.cycleDuration = 0

function server.init()
    blinkDuration = math.max(0.01, blinkDuration)
    blinkSeparation = math.max(0.01, blinkSeparation)
    waitTime = math.max(0, waitTime)

    -- Find lights belonging to this script's scope
    server.lights = FindLights("", false)
    server.states = {}

    local count = #server.lights

    -- Start with all lights disabled
    for i = 1, count do
        local light = server.lights[i]
        SetLightEnabled(light, false)
        server.states[i] = false
    end

    -- Last light finishes, then wait before repeating
    if count > 0 then
        server.cycleDuration =
            (count - 1) * blinkSeparation
            + blinkDuration
            + waitTime
    end

    server.timer = 0
end

function server.tick(dt)
    local count = #server.lights
    if count == 0 then return end

    -- Advance the shared sequence clock
    server.timer = (server.timer + dt)
        % server.cycleDuration

    for i = 1, count do
        local light = server.lights[i]

        -- Offset based on light order (starting at zero)
        local startTime = (i - 1) * blinkSeparation
        local endTime = startTime + blinkDuration

        local enabled =
            server.timer >= startTime
            and server.timer < endTime

        -- Only update when state changes
        if enabled ~= server.states[i] then
            SetLightEnabled(light, enabled)
            server.states[i] = enabled
        end
    end
end
