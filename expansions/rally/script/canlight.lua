#version 2

light = nil
light_shape = nil
clock = 0.0
intro_done = false
scene_seed = 0.0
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

INTENSITY_SCALE = 1.0
TAU = 6.283185307
light_enabled_state = false
light_color_r = 1.0
light_color_g = 1.0
light_color_b = 1.0
light_emissive_scale = 0.0
last_light_enabled_state = nil
last_light_color_r = nil
last_light_color_g = nil
last_light_color_b = nil
last_light_emissive_scale = nil

function clamp(v, a, b)
    if v < a then
        return a
    end
    if v > b then
        return b
    end
    return v
end

function smoothstep01(x)
    x = clamp(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)
end

function lerp(a, b, t)
    return a + (b - a) * t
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

function run_intro_scene(t)
    -- Stage-style intro: dark -> warm sweep -> hard white hit -> color bloom.
    if t < 0.7 then
        set_light_enabled(false)
        set_light_emissive(0.0)
        return
    end

    if t < 2.2 then
        local k = smoothstep01((t - 0.7) / 1.5)
        set_light_enabled(true)
        set_light_color(1.0, lerp(0.14, 0.52, k), 0.05)
        set_light_emissive(lerp(0.25, 2.7, k) * INTENSITY_SCALE)
        return
    end

    if t < 3.3 then
        set_light_enabled(true)
        set_light_color(1.0, 1.0, 1.0)
        set_light_emissive(3.9 * INTENSITY_SCALE)
        return
    end

    if t < 5.0 then
        local k = smoothstep01((t - 3.3) / 1.7)
        local c = get_palette_color(3.0 + k * 2.5)
        set_light_enabled(true)
        set_light_color(c[1], c[2], c[3])
        set_light_emissive(lerp(2.4, 3.4, k) * INTENSITY_SCALE)
        return
    end

    intro_done = true
end

function run_show_mode(t)
    -- Continuous can-light look with layered rhythms.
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
end

function server.tick(dt)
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
    if light_shape == 0 then
        return
    end

    clock = clock + dt
    if not intro_done then
        run_intro_scene(clock)
        return
    end

    run_show_mode(clock - 5.0)
end

function client.render(dt)
    apply_light_state()
end
