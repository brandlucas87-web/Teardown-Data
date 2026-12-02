#version 450 core

#include "../include/camera_light_ubo.glsl"

in vec3 vWorldPos;
in vec3 vNormal;
in vec4 vColor;

layout(location = 0) out vec4 outAlbedoEmissive;
layout(location = 1) out vec4 outNormalHitT;
layout(location = 2) out vec4 outPbr;

void main() {
    outAlbedoEmissive = vColor;
    outNormalHitT = vec4(normalize(vNormal), length(vWorldPos - camPos.xyz));
    outPbr = vec4(0.05, 0.85, 0.0, 1.0);
}
