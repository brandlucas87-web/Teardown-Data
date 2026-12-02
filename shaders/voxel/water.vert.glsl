#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(location = 0) in vec3 inPos;
layout(location = 1) in vec3 inColor;

out vec3 vWorldPos;
out vec3 vColor;

void main() {
    vec3 d = inPos - camPos.xyz;
    float z = dot(d, camForward.xyz);
    float nearZ = projParams.z;
    float farZ = projParams.w;
    gl_Position = vec4(
        dot(d, camRight.xyz) * projParams.x,
        dot(d, camUp.xyz) * projParams.y,
        (farZ - z) * nearZ / (farZ - nearZ),
        z);
    vWorldPos = inPos;
    vColor = inColor;
}
