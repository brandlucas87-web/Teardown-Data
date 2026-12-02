#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/bounce_lighting.glsl"

layout(early_fragment_tests) in;

layout(binding = 0) uniform sampler2D g_gbufNormT;
layout(binding = 1) uniform sampler2D g_hdrBg;
layout(binding = 2) uniform sampler2D g_perlinTex;
layout(binding = 3) uniform sampler2D g_foamTex;
layout(binding = 4) uniform samplerCube g_skyboxTex;

in vec3 vWorldPos;
in vec3 vColor;

layout(location = 0) out vec4 outColor;

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    vec4 bgNormT = texelFetch(g_gbufNormT, px, 0);
    vec3 bgHdr = texelFetch(g_hdrBg, px, 0).rgb;

    vec3 toSurf = vWorldPos - camPos.xyz;
    float waterT = length(toSurf);
    vec3 rayDir = toSurf / max(waterT, 1e-4);

    float t = camPos.w;
    float bgT = (bgNormT.w > 0.0) ? bgNormT.w : 60.0;
    float depthBelow = max(0.0, bgT - waterT);
    float shoreWaveFade = (bgNormT.w > 0.0) ? mix(0.25, 1.0, smoothstep(0.0, 1.0, depthBelow)) : 1.0;
    float distWaveFade = 1.0 / (1.0 + waterT * 0.045);
    float waveAmp = 0.18 * shoreWaveFade * distWaveFade;

    vec2 uv1 = vWorldPos.xz * 0.075 + vec2(t * 0.025, t * 0.015);
    vec2 uv2 = vWorldPos.xz * 0.18 - vec2(t * 0.018, t * 0.028);
    float n1 = texture(g_perlinTex, uv1).r;
    float n2 = texture(g_perlinTex, uv2).g;
    vec3 waveN = normalize(vec3((n1 - 0.5) * waveAmp, 1.0, (n2 - 0.5) * waveAmp));
    vec3 sDir = normalize(sunDir.xyz);
    vec3 wAbovePos = vWorldPos + vec3(0.0, 0.045, 0.0);

    bool traceLocal = (waterT < 72.0);
    bool lookingFromBelow = (camPos.y < vWorldPos.y + 0.05 && rayDir.y > 0.0);
    vec3 evalN = lookingFromBelow ? vec3(0.0, 1.0, 0.0) : waveN;
    vec3 evalDiffAlb = lookingFromBelow ? vec3(1.0) : (vColor * 0.9);
    float evalRough = lookingFromBelow ? 0.9 : 0.08;

    vec3 dynWaterLit;
    vec3 sCol1, sDir1, sCol2, sDir2;
    float sDist1, sDist2;
    evalDynamicLightsCollect(wAbovePos, evalN, lookingFromBelow ? vec3(0.0, 1.0, 0.0) : -rayDir,
                             evalRough, vec3(0.02), evalDiffAlb, 16u, traceLocal,
                             dynWaterLit, sCol1, sDir1, sDist1, sCol2, sDir2, sDist2);

    vec3 reflDir = reflect(rayDir, lookingFromBelow ? -waveN : waveN);
    vec3 rTraceDir = normalize(vec3(reflDir.x, max(reflDir.y, 0.02), reflDir.z));
    float cosI = lookingFromBelow ? saturate(dot(-rayDir, -waveN)) : 0.0;
    float sinT2 = lookingFromBelow ? ((1.333 * 1.333) * (1.0 - cosI * cosI)) : 2.0;
    vec3 refrDir = (lookingFromBelow && sinT2 < 1.0) ? normalize(refract(rayDir, -waveN, 1.333)) : vec3(0.0, 1.0, 0.0);
    float fresnel = 0.02 + 0.98 * exp2(-8.656170 * saturate(dot(-rayDir, waveN)));

    bool hitSec = false;
    vec3 secRes = vec3(0.0);
    vec3 secBPos = vec3(0.0);
    vec3 secBSun = vec3(0.0);
    bool secBSunNeed = false;

    bool wantSecRay = lookingFromBelow ? (traceLocal && sinT2 < 1.0) : (fresnel > 0.08);
    if (wantSecRay) {
        vec3 secDir = lookingFromBelow ? refrDir : rTraceDir;
        float secMaxT = lookingFromBelow ? 32.0 : 36.0;
        uint secSteps = 28u;
        float bt = 0.0; vec3 bn = vec3(0.0); uint bPal = 0u;
        if (traceWorldBvh(wAbovePos, secDir, secMaxT, secSteps, bt, bn, bPal)) {
            hitSec = true;
            GpuMaterial bMat = g_materials[bPal];
            vec3 bDiff = bMat.albedoAlpha.rgb * (1.0 - bMat.pbr.z);
            secBPos = (wAbovePos + secDir * bt) + bn * clamp(bt * 0.001, 0.015, 0.045);

            vec3 dUnsh, dCol1, dDir1;
            float dDist1;
            evalBounceDiffuseLight(secBPos, bn, bDiff, 4u, false, dUnsh, dCol1, dDir1, dDist1);

            float hIn = bn.y * 0.2 + 0.8;
            vec3 skyAmb = max(textureLod(g_skyboxTex, rotateSkyboxDir(bn, skyTint.w), 5.0).rgb, vec3(0.0)) * skyTint.rgb;
            float skyVisApprox = 0.35 + 0.50 * smoothstep(-0.25, 0.75, bn.y);
            secRes = dUnsh + bMat.albedoAlpha.rgb * bMat.pbr.w + bDiff * (skyAmb * skyVisApprox + ambientColor.rgb * (10.0 * hIn));

            if (sunDir.w > 0.001) {
                float bNdotL = saturate(dot(bn, sDir));
                if (bNdotL > 0.0) {
                    secBSunNeed = true;
                    secBSun = (bDiff * 0.31830989) * (sunColor.rgb * sunDir.w) * bNdotL;
                }
            }
        }
    }

    float waterSunVis = (sunDir.w > 0.001 && !traceLocal) ? 1.0 : 0.0;
    bool skyOccluded = false;

    vec3 shOrig[4];
    vec3 shDir[4];
    float shMaxT[4];
    uint shSteps[4];
    uint shMask = 0u;

    if (traceLocal && sunDir.w > 0.001) {
        shOrig[0] = wAbovePos; shDir[0] = sDir; shMaxT[0] = 56.0; shSteps[0] = 24u;
        shMask |= 1u;
    }
    if (traceLocal) {
        shOrig[1] = wAbovePos; shDir[1] = vec3(0.08, 1.0, -0.06); shMaxT[1] = 28.0; shSteps[1] = 18u;
        shMask |= 2u;
    }
    if (traceLocal && sDist1 > 0.0) {
        shOrig[2] = wAbovePos; shDir[2] = sDir1; shMaxT[2] = min(sDist1, 16.0); shSteps[2] = 20u;
        shMask |= 4u;
    }
    if (secBSunNeed) {
        shOrig[3] = secBPos; shDir[3] = sDir; shMaxT[3] = 40.0; shSteps[3] = 20u;
        shMask |= 8u;
    }

    for (uint sh = 0u; sh < 4u; ++sh) {
        if ((shMask & (1u << sh)) == 0u) continue;
        bool occ = traceWorldBvhAnyHit(shOrig[sh], shDir[sh], shMaxT[sh], shSteps[sh]);
        if (sh == 0u) { if (!occ) waterSunVis = 1.0; }
        else if (sh == 1u) { skyOccluded = occ; }
        else if (sh == 2u) { if (!occ) dynWaterLit += sCol1; }
        else { if (!occ) secRes += secBSun; }
    }

    vec3 waterSky = max(textureLod(g_skyboxTex, rotateSkyboxDir(vec3(0.0, 1.0, 0.0), skyTint.w), 5.0).rgb, vec3(0.0)) * skyTint.rgb;
    vec3 waterIrrad = waterSky * (skyOccluded ? 0.22 : 1.0) + ambientColor.rgb * 10.0;

    if (lookingFromBelow) {
        waveN = -waveN;
        float uwScale = saturate(length(waterIrrad) * 1.4 + waterSunVis * sunDir.w * 0.5 + length(dynWaterLit));
        vec3 uwFog = (vColor * 0.45 + vec3(0.015, 0.11, 0.16)) * uwScale;

        vec3 outCol;
        if (sinT2 < 1.0) {
            vec3 aboveCol;
            if (hitSec) {
                aboveCol = secRes;
            } else {
                vec3 aboveSky = max(textureLod(g_skyboxTex, rotateSkyboxDir(refrDir, skyTint.w), 0.25).rgb, vec3(0.0)) * skyTint.rgb;
                float sunSpot = pow(max(saturate(dot(refrDir, sDir)), 0.0), 48.0) * sunDir.w * waterSunVis * 0.65;
                aboveCol = aboveSky + sunColor.rgb * sunSpot;
            }
            float tirBlend = smoothstep(0.75, 1.0, sinT2);
            outCol = mix(aboveCol, uwFog * 1.35, tirBlend);
        } else {
            vec3 tirDir = reflect(rayDir, waveN);
            float shimmer = 0.85 + 0.30 * saturate(n1 * 0.6 + n2 * 0.4);
            outCol = uwFog * shimmer + (uwFog * 0.25) * saturate(1.0 + tirDir.y);
        }
        float uwVis = max(2.0, (1.0 - waterParams.w) * 14.0);
        float uwT = sqrt(saturate(waterT / uwVis));
        outCol = mix(outCol, uwFog, uwT);
        outColor = vec4(outCol, 1.0);
        return;
    }

    vec3 skyRefl = max(textureLod(g_skyboxTex, rotateSkyboxDir(rTraceDir, skyTint.w), 0.4).rgb, vec3(0.0)) * skyTint.rgb;
    vec3 reflFallback = skyOccluded ? waterIrrad : skyRefl;
    vec3 reflCol = hitSec ? secRes : reflFallback;

    ivec2 refrPx = clamp(ivec2(gl_FragCoord.xy + waveN.xz * (clamp(depthBelow, 0.0, 2.0) * 4.5)),
                         ivec2(0), ivec2(targetSize.xy) - 1);
    float refrBgT = texelFetch(g_gbufNormT, refrPx, 0).w;
    vec3 refrBg = (bgNormT.w > 0.0 && refrBgT > waterT + 0.05) ? texelFetch(g_hdrBg, refrPx, 0).rgb : bgHdr;

    vec3 directWaterSun = sunColor.rgb * (sunDir.w * saturate(dot(waveN, sDir)) * waterSunVis * 0.14);
    vec3 deepWater = vColor * (waterIrrad * 0.85 + directWaterSun) + dynWaterLit;

    float visibility = max(2.0, (1.0 - waterParams.w) * 14.0);
    float depthFraction = sqrt(saturate(depthBelow / visibility));
    vec3 transmitted = (bgNormT.w > 0.0) ? mix(refrBg * 0.72, deepWater, depthFraction) : deepWater;

    vec3 H = normalize(-rayDir + sDir);
    float sunSpec = pow(max(saturate(dot(waveN, H)), 0.0), 240.0) * sunDir.w * waterSunVis * 0.65;
    vec3 col = mix(transmitted, reflCol, fresnel) + sunColor.rgb * sunSpec;

    float fogTDist = saturate((waterT - max(fogParams.x, 1.0)) / max(fogParams.y - fogParams.x, 10.0));
    if (fogTDist > 0.001 && fogParams.z > 0.001) {
        float fogTHeight = pow(max(saturate(1.0 - rayDir.y), 0.0), clamp(fogParams.w, 0.5, 8.0));
        float fogFactor = saturate(fogTHeight * fogTDist * fogTDist * fogParams.z);
        if (fogFactor > 0.001) {
            vec3 lCol = mix(sqrt(max(col, vec3(0.0))), sqrt(max(fogColor.rgb, vec3(0.0))), fogFactor);
            col = lCol * lCol;
        }
    }
    outColor = vec4(col, 1.0);
}
