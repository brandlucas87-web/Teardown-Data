#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(binding = 0) uniform sampler2D g_srcTex;
layout(rgba16f, binding = 0) writeonly uniform image2D g_dstUav;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    ivec2 dim = imageSize(g_dstUav);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    if (dtid.x >= dim.x || dtid.y >= dim.y) return;

    vec2 uv = (vec2(dtid) + 0.5) / vec2(dim);
    vec3 c = textureLod(g_srcTex, uv, 0.0).rgb;
    float lum = max(max(c.r, c.g), c.b) + 0.001;
    float exposure = clamp(postParams.x * 0.85 + 0.45, 0.65, 2.5);
    float threshold = 1.15 / exposure;
    float contrib = clamp(lum - threshold, 0.0, 0.5) / lum;
    imageStore(g_dstUav, dtid, vec4(c * contrib * 2.2, 1.0));
}
