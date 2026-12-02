#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/bounce_lighting.glsl"

layout(binding = 0) uniform sampler2D g_gbufAlbedo;
layout(binding = 1) uniform sampler2D g_gbufNormT;
layout(binding = 2) uniform sampler2D g_gbufPbr;
layout(binding = 3) uniform sampler2D g_blueNoise;
layout(binding = 4) uniform samplerCube g_skyboxTex;

layout(rgba16f, binding = 0) writeonly uniform image2D g_reflOut;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    ivec2 halfSize = imageSize(g_reflOut);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    if (dtid.x >= halfSize.x || dtid.y >= halfSize.y) return;

    uint w = uint(targetSize.x);
    uint h = uint(targetSize.y);
    uint frameIdx = uint(prevCamUp.w);
    uint phase = frameIdx & 3u;
    uvec2 subOff = uvec2(phase & 1u, (phase >> 1u) & 1u);
    uvec2 fullPx = uvec2(dtid) * 2u + subOff;
    if (fullPx.x >= w || fullPx.y >= h) {
        imageStore(g_reflOut, dtid, vec4(0.0));
        return;
    }

    vec4 normT = texelFetch(g_gbufNormT, ivec2(fullPx), 0);
    float hitT = normT.w;
    if (hitT <= 0.0 || hitT >= 1500.0) {
        imageStore(g_reflOut, dtid, vec4(0.0));
        return;
    }

    vec4 pbr = texelFetch(g_gbufPbr, ivec2(fullPx), 0);
    float refl = pbr.x;
    float rough = pbr.y;
    float metal = pbr.z;

    vec2 uv = (vec2(fullPx) + 0.5) * targetSize.zw;
    vec2 ndc = uv * 2.0 - 1.0;
    vec3 rayDir = normalize(camForward.xyz + camRight.xyz * (ndc.x / projParams.x) + camUp.xyz * (ndc.y / projParams.y));
    vec3 worldNormal = normalize(normT.xyz);

    int quality = int(postParams.w + 0.5);
    bool wantReflRay = (quality >= 2) && (hitT < 42.0) && (rough < 0.30) && (refl > 0.10 || metal > 0.25);
    if (!wantReflRay) {
        imageStore(g_reflOut, dtid, vec4(0.0));
        return;
    }

    vec3 worldPos = camPos.xyz + rayDir * hitT;
    vec3 biasPos = worldPos + worldNormal * clamp(hitT * 0.001, 0.015, 0.045);

    uvec2 bnCoord = (fullPx + uvec2((frameIdx * 131u) & 511u, (frameIdx * 283u) & 511u)) & 511u;
    vec3 bn = texelFetch(g_blueNoise, ivec2(bnCoord), 0).rgb;

    vec3 rDir = reflect(rayDir, worldNormal);
    if (rough > 0.05) {
        vec3 rt = buildTangent(rDir);
        vec3 rb = cross(rDir, rt);
        float ang = bn.x * 6.2831853;
        rDir = normalize(rDir + (rt * cos(ang) + rb * sin(ang)) * (rough * 0.30));
        if (dot(rDir, worldNormal) <= 0.02) {
            rDir = normalize(rDir + worldNormal * (0.04 - dot(rDir, worldNormal)));
        }
    }

    vec3 sDir = normalize(sunDir.xyz);
    vec3 reflCol = vec3(0.0);
    uint reflSteps = (quality >= 3) ? 34u : 24u;
    float ht = 0.0; vec3 hn = vec3(0.0); uint hPal = 0u;
    if (!traceWorldBvh(biasPos, rDir, 36.0, reflSteps, ht, hn, hPal)) {
        reflCol = max(textureLod(g_skyboxTex, rotateSkyboxDir(rDir, skyTint.w), rough * 6.0).rgb, vec3(0.0)) * skyTint.rgb;
    } else {
        GpuMaterial mat = g_materials[hPal];
        vec3 rAlb = mat.albedoAlpha.rgb;
        vec3 rDiff = rAlb * (1.0 - mat.pbr.z);
        vec3 bPos = (biasPos + rDir * ht) + hn * clamp(ht * 0.001, 0.015, 0.045);

        vec3 dUnsh, dCol1, dDir1;
        float dDist1;
        evalBounceDiffuseLight(bPos, hn, rDiff, 4u, false, dUnsh, dCol1, dDir1, dDist1);

        float hIn = hn.y * 0.2 + 0.8;
        vec3 skyAmb = max(textureLod(g_skyboxTex, rotateSkyboxDir(hn, skyTint.w), 5.0).rgb, vec3(0.0)) * skyTint.rgb;
        float skyVisApprox = 0.35 + 0.50 * smoothstep(-0.25, 0.75, hn.y);
        reflCol = dUnsh + rAlb * mat.pbr.w + rDiff * (skyAmb * skyVisApprox + ambientColor.rgb * (10.0 * hIn));

        if (sunDir.w > 0.001) {
            float rNdotL = saturate(dot(hn, sDir));
            if (rNdotL > 0.0) {
                if (!traceWorldBvhAnyHit(bPos, sDir, 36.0, 20u)) {
                    reflCol += (rDiff * 0.31830989) * (sunColor.rgb * sunDir.w) * rNdotL;
                }
            }
        }
    }

    imageStore(g_reflOut, dtid, vec4(reflCol, 1.0));
}
