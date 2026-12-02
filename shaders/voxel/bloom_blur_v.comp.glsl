#version 450 core

layout(binding = 0) uniform sampler2D g_srcTex;
layout(rgba16f, binding = 0) writeonly uniform image2D g_dstUav;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    ivec2 dim = imageSize(g_dstUav);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    if (dtid.x >= dim.x || dtid.y >= dim.y) return;

    vec2 inv = 1.0 / vec2(dim);
    vec2 uv = (vec2(dtid) + 0.5) * inv;
    vec3 sum = textureLod(g_srcTex, uv, 0.0).rgb * 0.22702703;
    vec2 off1 = vec2(0.0, 1.38461538 * inv.y * 1.35);
    vec2 off2 = vec2(0.0, 3.23076923 * inv.y * 1.35);
    sum += (textureLod(g_srcTex, uv + off1, 0.0).rgb +
            textureLod(g_srcTex, uv - off1, 0.0).rgb) * 0.31621622;
    sum += (textureLod(g_srcTex, uv + off2, 0.0).rgb +
            textureLod(g_srcTex, uv - off2, 0.0).rgb) * 0.07027027;
    imageStore(g_dstUav, dtid, vec4(sum, 1.0));
}
