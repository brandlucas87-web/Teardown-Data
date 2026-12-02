#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/surface_detail.glsl"

void main() {
    shadeChunkGbuffer(false);
}
