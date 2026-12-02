#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(std430, binding = 0) readonly buffer ChunkBuffer {
    GpuChunk g_chunks[];
};

layout(location = 0) in uint inChunkIdx;

out vec3 vWorldPos;
flat out uint vChunkIdx;
noperspective out float vBoxNdcZ;

const uint kCubeIndices[36] = uint[36](
    0u, 2u, 1u, 1u, 2u, 3u,
    4u, 5u, 6u, 5u, 7u, 6u,
    0u, 1u, 4u, 1u, 5u, 4u,
    2u, 6u, 3u, 3u, 6u, 7u,
    0u, 4u, 2u, 2u, 4u, 6u,
    1u, 3u, 5u, 3u, 7u, 5u
);

void main() {
    GpuChunk c = g_chunks[inChunkIdx];
    vec3 dims = vec3(c.dimsMacro.xyz) * c.posScale.w;

    uint ci = kCubeIndices[gl_VertexID];
    vec3 corner = vec3(
        ((ci & 4u) != 0u) ? dims.x : 0.0,
        ((ci & 2u) != 0u) ? dims.y : 0.0,
        ((ci & 1u) != 0u) ? dims.z : 0.0);
    vec3 worldPos = c.posScale.xyz + rotateQuat(c.rot, corner);

    vec3 d = worldPos - camPos.xyz;
    float z = dot(d, camForward.xyz);
    float nearZ = projParams.z;
    float farZ = projParams.w;

    float zClip = (farZ - z) * nearZ / (farZ - nearZ);
    gl_Position = vec4(
        dot(d, camRight.xyz) * projParams.x,
        dot(d, camUp.xyz) * projParams.y,
        zClip,
        z);
    vWorldPos = worldPos;
    vChunkIdx = inChunkIdx;
    vBoxNdcZ = zClip / max(z, nearZ);
}
