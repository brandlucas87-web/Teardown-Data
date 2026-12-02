#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(location = 0) in vec3 inPos;
layout(location = 1) in vec3 inNormal;
layout(location = 2) in vec3 inColor;

out vec3 vWorldPos;
out vec3 vNormal;
out vec4 vColor;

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
    vNormal = normalize(inNormal);
    float maxC = max(inColor.r, max(inColor.g, inColor.b));
    float emissive = max(0.0, maxC - 1.0);
    vec3 baseCol = (maxC > 1.0) ? (inColor / maxC) : saturate3(inColor);
    vColor = vec4(pow(max(saturate3(baseCol), vec3(0.0)), vec3(2.2)), emissive);
}
