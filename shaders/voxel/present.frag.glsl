#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(binding = 0) uniform sampler2D g_srcTex;
layout(binding = 1) uniform sampler2D g_bloomTex;

in vec2 vUv;

layout(location = 0) out vec4 outColor;

void main() {
    vec3 hdr = textureLod(g_srcTex, vUv, 0.0).rgb;
    vec3 bloom = textureLod(g_bloomTex, vUv, 0.0).rgb;
    hdr += bloom * 0.35;

    float exposure = clamp(postParams.x * 0.85 + 0.45, 0.65, 2.5);
    hdr *= exposure;
    vec3 mapped = 1.0 - exp(-max(hdr, vec3(0.0)));
    float gammaVal = clamp(postParams.z, 0.5, 2.0);
    vec3 srgb = pow(max(saturate3(mapped), vec3(0.0)), vec3(1.0 / (2.2 * gammaVal)));
    outColor = vec4(srgb, 1.0);
}
