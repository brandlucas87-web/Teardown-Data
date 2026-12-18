#version 2

-- Entity handles
light = 0
light_shape = 0
body_joint = 0
head_joint = 0

light_group = 0
time_offset = 0

-- Time and show state
clock = 0.0
scene_seed = 0.0

-- Motion state
bpm = GetIntParam("bpm", 118)
beat_hz = bpm / 60.0

palette = {
    {1.00, 0.12, 0.08}, -- red
    {1.00, 0.45, 0.05}, -- orange
    {1.00, 0.92, 0.12}, -- yellow
    {0.10, 1.00, 0.35}, -- green
    {0.10, 0.60, 1.00}, -- blue
    {0.78, 0.24, 1.00}, -- violet
    {1.00, 0.20, 0.78}  -- magenta
}

TAU = 6.283185307
INTENSITY_SCALE = 2.0
MOTOR_UPDATE_PERIOD_BEATS = 4
HEAD_UPDATE_PHASE = 1 -- beats 1,5,9,...
BODY_UPDATE_PHASE = 3 -- beats 3,7,11,...
MOTOR_STRENGTH = 50.0
MOTION_SEED = GetIntParam("motionseed", 1337)
MOTOR_BODY_RANDOM_VEL = 3.0
MOTOR_HEAD_RANDOM_VEL = 3.0

-- Desired light state (client side)
light_enabled_state = false
light_color_r = 1.0
light_color_g = 1.0
light_color_b = 1.0
light_emissive_scale = 0.0

function lerp(a, b, t)
    return a + (b - a) * t
end

function set_joint_velocity(joint, vel)
    SetJointMotor(joint, vel, MOTOR_STRENGTH)
end

function hash01(x)
    local n = math.sin(x * 12.9898 + MOTION_SEED * 78.233) * 43758.5453
    return n - math.floor(n)
end

function seeded_signed(beat_index, channel)
    return hash01(beat_index + channel * 131.0) * 2.0 - 1.0
end

function set_light_enabled(enabled)
    light_enabled_state = enabled
end

function set_light_color(r, g, b)
    light_color_r = r
    light_color_g = g
    light_color_b = b
end

function set_light_emissive(scale)
    light_emissive_scale = scale
end

function apply_light_state()
    if light ~= 0 then
        if light_enabled_state ~= last_light_enabled_state then
            SetLightEnabled(light, light_enabled_state)
            last_light_enabled_state = light_enabled_state
        end
        if light_color_r ~= last_light_color_r or light_color_g ~= last_light_color_g or light_color_b ~= last_light_color_b then
            SetLightColor(light, light_color_r, light_color_g, light_color_b)
            last_light_color_r = light_color_r
            last_light_color_g = light_color_g
            last_light_color_b = light_color_b
        end
    end

    if light_shape ~= 0 and light_emissive_scale ~= last_light_emissive_scale then
        SetShapeEmissiveScale(light_shape, light_emissive_scale)
        last_light_emissive_scale = light_emissive_scale
    end
end

function get_palette_color(t)
    local count = #palette
    local wrapped = t % count
    local i1 = math.floor(wrapped) + 1
    local i2 = (i1 % count) + 1
    local frac = wrapped - math.floor(wrapped)

    local c1 = palette[i1]
    local c2 = palette[i2]
    return {
        lerp(c1[1], c2[1], frac),
        lerp(c1[2], c2[2], frac),
        lerp(c1[3], c2[3], frac)
    }
end


function server.run_show_mode(t)
    -- Advance show state every frame; only send sparse, phase-offset motor velocity commands.
    local beat_index = math.floor((t+time_offset) * beat_hz)
    local beat_number = beat_index + 1
    local update_head = (beat_number % MOTOR_UPDATE_PERIOD_BEATS) == HEAD_UPDATE_PHASE
    local update_body = (beat_number % MOTOR_UPDATE_PERIOD_BEATS) == BODY_UPDATE_PHASE
    if last_body_update_beat == nil then
        update_body = true
    end
    if last_head_update_beat == nil then
        update_head = true
    end

    if update_body and last_body_update_beat ~= beat_index then
        local body_vel = seeded_signed(beat_index, 1.0) * MOTOR_BODY_RANDOM_VEL
        set_joint_velocity(body_joint, body_vel)
        last_body_update_beat = beat_index
    end
    if update_head and last_head_update_beat ~= beat_index then
        local head_vel = seeded_signed(beat_index, 2.0) * MOTOR_HEAD_RANDOM_VEL
        set_joint_velocity(head_joint, head_vel)
        last_head_update_beat = beat_index
    end
end

function client.run_show_mode(t)
    -- Continuous moving-head look with layered rhythms.
    local color_time = t * 0.35 + scene_seed
    local c = get_palette_color(color_time)

    local beat_phase = t * TAU * beat_hz
    -- Stronger BPM-linked breathing with a slightly sharpened envelope.
    local beat = 0.5 + 0.5 * math.sin(beat_phase)
    local beat_breath = math.pow(beat, 1.7)
    local shimmer = 0.5 + 0.5 * math.sin(beat_phase * 6.0 + 0.7)
    local intensity = 1.1 + beat_breath * 2.6 + shimmer * 0.35

    set_light_enabled(true)
    local color_phase = 0.75 + 0.25 * math.sin(beat_phase + scene_seed)
    set_light_color(c[1], c[2], c[3])
    set_light_emissive(intensity * color_phase * INTENSITY_SCALE)
end

function server.init()
    light_shape = FindShape("light")
    body_joint = FindJoint("body_joint")
    head_joint = FindJoint("head_joint")
    last_body_update_beat = nil
    last_head_update_beat = nil


    light_group = GetTagValue(FindShape("light_group"), "light_group")
    time_offset = (bpm/16) * (light_group) 
    -- In case traffic spikes ar to high add this
    -- time_offset = (bpm/16) * (light_group) + math.random(1,8)
end
function server.tick(dt)
    if body_joint == 0 or head_joint == 0 or IsShapeBroken(light_shape) or IsJointBroken(body_joint) or IsJointBroken(head_joint) then
        return
    end

    

    clock = clock + dt
   
    server.run_show_mode(clock)
end

function client.init()
    light = FindLight("light")
    light_shape = FindShape("light")
    scene_seed = math.random() * 10.0

    set_light_enabled(false)
    set_light_color(1.0, 1.0, 1.0)
    set_light_emissive(0.0)
end

function client.tick(dt)
    if light_shape == 0 or IsShapeBroken(light_shape) then
        return
    end

    clock = clock + dt

    client.run_show_mode(clock)
end

function client.render(dt)
    apply_light_state()
end
