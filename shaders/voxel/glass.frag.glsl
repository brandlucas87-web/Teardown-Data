#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/bounce_lighting.glsl"

layout(binding = 0) uniform sampler2D g_gbufNormT;
layout(binding = 1) uniform sampler2D g_hdrBg;
layout(binding = 2) uniform sampler2D g_perlinTex;
layout(binding = 3) uniform sampler2D g_foamTex;
layout(binding = 4) uniform samplerCube g_skyboxTex;

in vec3 vWorldPos;
flat in uint vChunkIdx;

layout(location = 0) out vec4 outColor;

void main() {
    GpuChunk c = g_chunks[vChunkIdx];
    ivec2 px = ivec2(gl_FragCoord.xy);
    float opaqueT = texelFetch(g_gbufNormT, px, 0).w;
    float maxT = (opaqueT > 0.0) ? opaqueT : projParams.w;

    vec3 worldRay = normalize(vWorldPos - camPos.xyz);
    float hitT = 0.0; vec3 localNormal = vec3(0.0); uint colIdx = 0u; vec3 localHit = vec3(0.0);
    if (!traceChunkExact(c, camPos.xyz, worldRay, maxT, false, 160u, hitT, localNormal, colIdx, localHit)) {
        discard;
    }
    if (hitT >= maxT) discard;

    GpuMaterial mat = g_materials[c.meta.x * 256u + colIdx];
    vec3 N = rotateQuat(c.rot, localNormal);
    vec3 hitPos = camPos.xyz + worldRay * hitT;
    vec3 gBias = hitPos + N * clamp(hitT * 0.001, 0.015, 0.045);
    vec3 sDir = normalize(sunDir.xyz);

    vec3 R = reflect(worldRay, N);
    vec3 skyR = max(textureLod(g_skyboxTex, rotateSkyboxDir(R, skyTint.w), 0.2).rgb, vec3(0.0)) * skyTint.rgb;

    vec3 dynGlass;
    vec3 sCol1, sDir1, sCol2, sDir2;
    float sDist1, sDist2;
    evalDynamicLightsCollect(gBias, N, -worldRay, 0.08, vec3(0.08), mat.albedoAlpha.rgb * 0.6,
                             8u, hitT < 28.0, dynGlass, sCol1, sDir1, sDist1, sCol2, sDir2, sDist2);

    vec3 reflCol = skyR;
    vec3 bPos = vec3(0.0);
    vec3 bSunContrib = vec3(0.0);
    bool bSunNeed = false;
    if (hitT < 36.0) {
        float bt = 0.0; vec3 bn = vec3(0.0); uint bPal = 0u;
        if (traceWorldBvh(gBias, R, 36.0, 24u, bt, bn, bPal)) {
            GpuMaterial bMat = g_materials[bPal];
            vec3 bDiff = bMat.albedoAlpha.rgb * (1.0 - bMat.pbr.z);
            bPos = (gBias + R * bt) + bn * clamp(bt * 0.001, 0.015, 0.045);

            vec3 dUnsh, dCol1, dDir1;
            float dDist1;
            evalBounceDiffuseLight(bPos, bn, bDiff, 4u, false, dUnsh, dCol1, dDir1, dDist1);

            float hIn = bn.y * 0.2 + 0.8;
            vec3 skyAmb = max(textureLod(g_skyboxTex, rotateSkyboxDir(bn, skyTint.w), 5.0).rgb, vec3(0.0)) * skyTint.rgb;
            float skyVisApprox = 0.35 + 0.50 * smoothstep(-0.25, 0.75, bn.y);
            reflCol = dUnsh + bMat.albedoAlpha.rgb * bMat.pbr.w + bDiff * (skyAmb * skyVisApprox + ambientColor.rgb * (10.0 * hIn));

            if (sunDir.w > 0.001) {
                float bNdotL = saturate(dot(bn, sDir));
                if (bNdotL > 0.0) {
                    bSunNeed = true;
                    bSunContrib = (bDiff * 0.31830989) * (sunColor.rgb * sunDir.w) * bNdotL;
                }
            }
        }
    }

    float gSunVis = 0.0;
    vec3 shOrig[3];
    vec3 shDir[3];
    float shMaxT[3];
    uint shSteps[3];
    uint shMask = 0u;

    if (sDist1 > 0.0 && hitT < 28.0) {
        shOrig[0] = gBias; shDir[0] = sDir1; shMaxT[0] = min(sDist1, 16.0); shSteps[0] = 20u;
        shMask |= 1u;
    }
    if (sunDir.w > 0.001 && dot(N, sDir) > 0.0 && hitT < 80.0) {
        shOrig[1] = gBias; shDir[1] = sDir; shMaxT[1] = 52.0; shSteps[1] = 24u;
        shMask |= 2u;
    } else if (sunDir.w > 0.001 && dot(N, sDir) > 0.0) {
        gSunVis = 1.0;
    }
    if (bSunNeed) {
        shOrig[2] = bPos; shDir[2] = sDir; shMaxT[2] = 36.0; shSteps[2] = 20u;
        shMask |= 4u;
    }

    for (uint sh = 0u; sh < 3u; ++sh) {
        if ((shMask & (1u << sh)) == 0u) continue;
        if (!traceWorldBvhAnyHit(shOrig[sh], shDir[sh], shMaxT[sh], shSteps[sh])) {
            if (sh == 0u) dynGlass += sCol1;
            else if (sh == 1u) gSunVis = 1.0;
            else reflCol += bSunContrib;
        }
    }

    vec3 glassIrrad = sunColor.rgb * (sunDir.w * saturate(dot(N, sDir)) * gSunVis / 3.14159265);
    float gIn = N.y * 0.2 + 0.8;
    vec3 gSkyD = max(textureLod(g_skyboxTex, rotateSkyboxDir(N, skyTint.w), 6.5).rgb, vec3(0.0)) * skyTint.rgb;
    glassIrrad += gSkyD * (0.45 + 0.55 * gIn) + ambientColor.rgb * (10.0 * gIn);

    vec3 H = normalize(-worldRay + sDir);
    float spec = pow(max(saturate(dot(N, H)), 0.0), 128.0) * sunDir.w * gSunVis;
    float f1 = 1.0 - saturate(dot(-worldRay, N));
    float f2 = f1 * f1;
    float fresnel = 0.08 + 0.92 * (f2 * f2 * f1);
    float alpha = saturate(mat.albedoAlpha.a * 0.65 + fresnel * 0.45);
    vec3 glassBody = mat.albedoAlpha.rgb * (glassIrrad * 0.6) + dynGlass + mat.albedoAlpha.rgb * mat.pbr.w;
    vec3 glassRgb = mix(glassBody, reflCol, fresnel) + sunColor.rgb * spec;

    float fogTDist = saturate((hitT - max(fogParams.x, 1.0)) / max(fogParams.y - fogParams.x, 10.0));
    if (fogTDist > 0.001 && fogParams.z > 0.001) {
        float fogTHeight = pow(max(saturate(1.0 - worldRay.y), 0.0), clamp(fogParams.w, 0.5, 8.0));
        float fogFactor = saturate(fogTHeight * fogTDist * fogTDist * fogParams.z);
        if (fogFactor > 0.001) {
            vec3 lCol = mix(sqrt(max(glassRgb, vec3(0.0))), sqrt(max(fogColor.rgb, vec3(0.0))), fogFactor);
            glassRgb = lCol * lCol;
        }
    }
    if (waterParams.z > 0.5) {
        float uwVis = max(2.0, (1.0 - waterParams.w) * 14.0);
        float uwT = sqrt(saturate(hitT / uwVis));
        float uwLight = saturate(length(glassIrrad) * 2.0 + length(glassRgb) * 2.0 + gSunVis);
        vec3 uwFog = max(ambientColor.rgb * 10.0, vec3(0.05, 0.12, 0.14)) * waterColor.rgb * uwLight;
        glassRgb = mix(glassRgb, uwFog, uwT);
    }
    outColor = vec4(glassRgb, alpha);
}
