#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/surface_detail.glsl"

layout(depth_less) out float gl_FragDepth;

void main() {
    shadeChunkGbuffer(true);
    gl_FragDepth = min(gl_FragDepth, gl_FragCoord.z);
}
