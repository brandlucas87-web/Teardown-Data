#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/bounce_lighting.glsl"

layout(binding = 0) uniform sampler2D g_gbufAlbedo;
layout(binding = 1) uniform sampler2D g_gbufNormT;
layout(binding = 2) uniform sampler2D g_gbufPbr;
layout(binding = 3) uniform sampler2D g_blueNoise;
layout(binding = 4) uniform samplerCube g_skyboxTex;

layout(rgba16f, binding = 0) writeonly uniform image2D g_giSunOut;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    ivec2 halfSize = imageSize(g_giSunOut);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    if (dtid.x >= halfSize.x || dtid.y >= halfSize.y) return;

    uint w = uint(targetSize.x);
    uint h = uint(targetSize.y);
    uint frameIdx = uint(prevCamUp.w);
    uint phase = frameIdx & 3u;
    uvec2 subOff = uvec2(phase & 1u, (phase >> 1u) & 1u);
    uvec2 fullPx = uvec2(dtid) * 2u + subOff;
    if (fullPx.x >= w || fullPx.y >= h) {
        imageStore(g_giSunOut, dtid, vec4(0.0, 0.0, 0.0, 1.0));
        return;
    }

    vec4 normT = texelFetch(g_gbufNormT, ivec2(fullPx), 0);
    float hitT = normT.w;
    if (hitT <= 0.0) {
        imageStore(g_giSunOut, dtid, vec4(0.0, 0.0, 0.0, 1.0));
        return;
    }

    vec2 uv = (vec2(fullPx) + 0.5) * targetSize.zw;
    vec2 ndc = uv * 2.0 - 1.0;
    vec3 rayDir = normalize(camForward.xyz + camRight.xyz * (ndc.x / projParams.x) + camUp.xyz * (ndc.y / projParams.y));
    vec3 worldNormal = normalize(normT.xyz);
    vec3 worldPos = camPos.xyz + rayDir * hitT;
    vec3 biasPos = worldPos + worldNormal * clamp(hitT * 0.001, 0.015, 0.045);

    uvec2 bnCoord = (fullPx + uvec2((frameIdx * 131u) & 511u, (frameIdx * 283u) & 511u)) & 511u;
    vec3 bn = texelFetch(g_blueNoise, ivec2(bnCoord), 0).rgb;

    vec3 sDir = normalize(sunDir.xyz);
    float ndotl = dot(worldNormal, sDir);
    int quality = int(postParams.w + 0.5);
    bool giEnabled = (waterColor.w > 0.5);

    vec3 shOrig[2];
    vec3 shDir[2];
    float shMaxT[2];
    uint shSteps[2];
    uint shMask = 0u;

    float sunVis = 1.0;
    if (sunDir.w > 0.001) {
        if (ndotl <= 0.0) {
            sunVis = 0.0;
        } else {
            vec3 jitDir = sDir;
            if (quality >= 2 && hitT < 240.0) {
                vec3 t = buildTangent(sDir);
                vec3 b = cross(sDir, t);
                float ang = bn.x * 6.2831853;
                float rad = sqrt(max(bn.y, 0.0)) * sunColor.w;
                jitDir = normalize(sDir + (t * cos(ang) + b * sin(ang)) * rad);
            }
            shOrig[0] = biasPos;
            shDir[0] = jitDir;
            shMaxT[0] = (hitT < 35.0) ? 56.0 : 38.0;
            shSteps[0] = (quality >= 3) ? 32u : 24u;
            shMask |= 1u;
            sunVis = 0.0;
        }
    }

    vec3 giCol = vec3(0.0);
    vec3 bSunContrib = vec3(0.0);
    float giRange = (quality >= 3) ? 40.0 : ((quality == 2) ? 30.0 : 20.0);
    if (!giEnabled || hitT >= giRange) {
        vec3 skyFar = max(textureLod(g_skyboxTex, rotateSkyboxDir(worldNormal, skyTint.w), 6.5).rgb, vec3(0.0)) * skyTint.rgb;
        float incoming = worldNormal.y * 0.2 + 0.8;
        giCol = skyFar * (0.45 + 0.55 * incoming) + ambientColor.rgb * (10.0 * incoming);
    } else {
        vec3 giDir = cosineHemisphere(worldNormal, bn.yz);
        float giMaxT = (quality >= 3) ? 20.0 : ((quality == 2) ? 16.0 : 12.0);
        uint giSteps = (quality >= 3) ? 24u : ((quality == 2) ? 20u : 16u);

        float ht = 0.0; vec3 hn = vec3(0.0); uint hPal = 0u;
        if (traceWorldBvh(biasPos, giDir, giMaxT, giSteps, ht, hn, hPal)) {
            GpuMaterial mat = g_materials[hPal];
            vec3 bAlb = mat.albedoAlpha.rgb;
            vec3 bDiff = bAlb * (1.0 - mat.pbr.z);
            vec3 bPos = (biasPos + giDir * ht) + hn * clamp(ht * 0.001, 0.015, 0.045);

            vec3 dUnsh, dCol1, dDir1;
            float dDist1;
            evalBounceDiffuseLight(bPos, hn, bDiff, 4u, false, dUnsh, dCol1, dDir1, dDist1);

            float hIn = hn.y * 0.2 + 0.8;
            vec3 skyAmb = max(textureLod(g_skyboxTex, rotateSkyboxDir(hn, skyTint.w), 5.5).rgb, vec3(0.0)) * skyTint.rgb;
            float skyVisApprox = 0.30 * smoothstep(-0.25, 0.75, hn.y) * saturate(ht * 0.30);
            giCol = dUnsh + bAlb * mat.pbr.w + bDiff * (skyAmb * skyVisApprox + ambientColor.rgb * (10.0 * hIn));

            if (sunDir.w > 0.001) {
                float bNdotL = saturate(dot(hn, sDir));
                if (bNdotL > 0.0) {
                    shOrig[1] = bPos;
                    shDir[1] = sDir;
                    shMaxT[1] = 40.0;
                    shSteps[1] = 20u;
                    shMask |= 2u;
                    bSunContrib = (bDiff * 0.31830989) * (sunColor.rgb * sunDir.w) * bNdotL;
                }
            }
        } else {
            vec3 skySample = max(textureLod(g_skyboxTex, rotateSkyboxDir(giDir, skyTint.w), 4.0).rgb, vec3(0.0)) * skyTint.rgb;
            float incoming = worldNormal.y * 0.2 + 0.8;
            giCol = skySample * (0.45 + 0.55 * incoming) + ambientColor.rgb * (10.0 * incoming);
        }
    }

    for (uint sh = 0u; sh < 2u; ++sh) {
        if ((shMask & (1u << sh)) == 0u) continue;
        if (!traceWorldBvhAnyHit(shOrig[sh], shDir[sh], shMaxT[sh], shSteps[sh])) {
            if (sh == 0u) sunVis = 1.0;
            else giCol += bSunContrib;
        }
    }

    imageStore(g_giSunOut, dtid, vec4(min(giCol, vec3(5.0)), sunVis));
}
