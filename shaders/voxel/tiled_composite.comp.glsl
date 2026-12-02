#version 450 core

#include "../include/camera_light_ubo.glsl"
#include "../include/world_trace.glsl"
#include "../include/bounce_lighting.glsl"

layout(binding = 0) uniform sampler2D g_gbufAlbedo;
layout(binding = 1) uniform sampler2D g_gbufNormT;
layout(binding = 2) uniform sampler2D g_gbufPbr;
layout(binding = 3) uniform sampler2D g_giSun;
layout(binding = 4) uniform samplerCube g_skyboxTex;
layout(binding = 5) uniform sampler2D g_reflTex;

layout(rgba16f, binding = 0) writeonly uniform image2D g_hdrOut;

shared uint gs_minT;
shared uint gs_maxT;
shared uint gs_tileLightCount;
shared uint gs_tileLightIndices[64];

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    uint w = uint(targetSize.x);
    uint h = uint(targetSize.y);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    uint gidx = gl_LocalInvocationIndex;
    bool inBounds = (uint(dtid.x) < w && uint(dtid.y) < h);

    if (gidx == 0u) {
        gs_minT = 0x7F7FFFFFu;
        gs_maxT = 0u;
        gs_tileLightCount = 0u;
    }
    memoryBarrierShared();
    barrier();

    vec4 normT = inBounds ? texelFetch(g_gbufNormT, dtid, 0) : vec4(0.0);
    float hitT = normT.w;
    if (inBounds && hitT > 0.0) {
        uint zBits = floatBitsToUint(hitT);
        atomicMin(gs_minT, zBits);
        atomicMax(gs_maxT, zBits);
    }
    memoryBarrierShared();
    barrier();

    vec2 tileCenterUv = (vec2(gl_WorkGroupID.xy * 8u) + 4.0) * targetSize.zw;
    vec2 tileCenterNdc = tileCenterUv * 2.0 - 1.0;
    vec3 tileRay = normalize(camForward.xyz + camRight.xyz * (tileCenterNdc.x / projParams.x) + camUp.xyz * (tileCenterNdc.y / projParams.y));
    float minT = uintBitsToFloat(gs_minT);
    float maxT = uintBitsToFloat(gs_maxT);
    bool tileHasGeo = (maxT > 0.0);

    if (tileHasGeo) {
        float midT = 0.5 * (minT + maxT);
        vec3 tileCenterWorld = camPos.xyz + tileRay * midT;
        float halfSpan = 0.5 * (maxT - minT);
        float tileAngRadius = max(6.0 * targetSize.z / projParams.x, 6.0 * targetSize.w / projParams.y);
        float tileRadius = sqrt(halfSpan * halfSpan + (maxT * tileAngRadius) * (maxT * tileAngRadius)) + 0.5;

        uint totalLights = uint(miscParams.x + 0.5);
        for (uint li = gidx; li < totalLights; li += 64u) {
            GpuLight L = g_lights[li];
            float reach = L.posReach.w + tileRadius;
            vec3 d = L.posReach.xyz - tileCenterWorld;
            if (dot(d, d) <= reach * reach) {
                uint dst = atomicAdd(gs_tileLightCount, 1u);
                if (dst < 64u) gs_tileLightIndices[dst] = li;
            }
        }
    }
    memoryBarrierShared();
    barrier();

    if (!inBounds) return;

    vec2 uv = (vec2(dtid) + 0.5) * targetSize.zw;
    vec2 ndc = uv * 2.0 - 1.0;
    vec3 rayDir = normalize(camForward.xyz + camRight.xyz * (ndc.x / projParams.x) + camUp.xyz * (ndc.y / projParams.y));
    vec3 sDir = normalize(sunDir.xyz);

    if (hitT <= 0.0) {
        vec3 sky = max(textureLod(g_skyboxTex, rotateSkyboxDir(rayDir, skyTint.w), 0.0).rgb, vec3(0.0)) * skyTint.rgb;
        if (sunDir.w > 0.001) {
            float sc = saturate(dot(rayDir, sDir));
            float disc = smoothstep(0.99935, 0.99988, sc);
            float glare = (pow(max(sc, 0.0), 48.0) * 0.45 + pow(max(sc, 0.0), 6.0) * 0.08) * miscParams.z;
            sky += sunColor.rgb * sunDir.w * (disc * 8.0 + glare);
        }
        float tHeight = pow(max(saturate(1.0 - rayDir.y), 0.0), clamp(fogParams.w, 0.5, 8.0));
        float fogFactor = saturate(tHeight * fogParams.z);
        if (fogFactor > 0.001) {
            vec3 lSky = mix(sqrt(max(sky, vec3(0.0))), sqrt(max(fogColor.rgb, vec3(0.0))), fogFactor);
            sky = lSky * lSky;
        }
        if (waterParams.z > 0.5) {
            float uwDist = (rayDir.y > 0.001) ? min(140.0, max(0.0, waterParams.y - camPos.y) / rayDir.y) : 140.0;
            float uwVis = max(2.0, (1.0 - waterParams.w) * 14.0);
            float uwT = sqrt(saturate(uwDist / uwVis));
            vec3 uwFog = max(ambientColor.rgb * 10.0, vec3(0.05, 0.12, 0.14)) * waterColor.rgb;
            sky = mix(sky, uwFog, uwT);
        }
        imageStore(g_hdrOut, dtid, vec4(sky, 1.0));
        return;
    }

    vec4 albEmit = texelFetch(g_gbufAlbedo, dtid, 0);
    vec4 pbr = texelFetch(g_gbufPbr, dtid, 0);
    vec4 giSun = texelFetch(g_giSun, dtid, 0);
    vec4 reflSample = texelFetch(g_reflTex, dtid, 0);

    vec3 albedo = albEmit.rgb;
    float emissive = albEmit.a;
    vec3 N = normalize(normT.xyz);
    vec3 V = -rayDir;
    float NdotV = max(dot(N, V), 0.001);

    float refl = pbr.x;
    float rough = clamp(pbr.y, 0.04, 1.0);
    float metal = pbr.z;
    vec3 giIrrad = max(giSun.rgb, vec3(0.0));
    float sunVis = giSun.a;

    vec3 F0 = mix(max(vec3(0.04), vec3(refl * 0.16)), albedo, metal);
    vec3 diffAlbedo = albedo * (1.0 - metal);

    // 1. Direct Sunlight
    vec3 radiance = vec3(0.0);
    if (sunDir.w > 0.001 && sunVis > 0.001) {
        float NdotL = saturate(dot(N, sDir));
        if (NdotL > 0.0) {
            vec3 H = normalize(V + sDir);
            float NdotH = saturate(dot(N, H));
            float HdotV = saturate(dot(H, V));
            float D = distributionGGX(NdotH, rough);
            float G = geometrySmith(NdotV, NdotL, rough);
            vec3 F = fresnelSchlick(HdotV, F0);
            vec3 spec = (D * G * F) / max(4.0 * NdotV * NdotL, 0.001);
            vec3 kD = (1.0 - F) * (1.0 - metal);
            radiance += (kD * albedo / 3.14159265 + spec) * (sunColor.rgb * sunDir.w) * NdotL * sunVis;
        }
    }

    // 2. Ray-Traced Global Illumination Diffuse Irradiance
    radiance += diffAlbedo * giIrrad;

    // 3. Tiled Dynamic Point / Spot / Area Lights with Dominant Ray-Traced Shadows
    vec3 worldPos = camPos.xyz + rayDir * hitT;
    int quality = int(postParams.w + 0.5);
    uint tileLights = min(gs_tileLightCount, (quality >= 3) ? 16u : 12u);
    bool canShadowDyn = (quality >= 2) && (hitT < 24.0);
    float radLum = dot(radiance, vec3(0.3, 0.6, 0.1));
    float shadowMin1 = max(0.012, radLum * 0.14);
    vec3 pCol1 = vec3(0.0);
    vec3 pDir1 = vec3(0.0, 1.0, 0.0);
    float pDist1 = 0.0;
    float pScore1 = 0.0;

    for (uint ti = 0u; ti < tileLights; ++ti) {
        vec3 contrib, lDir;
        float dist;
        bool canShadow;
        if (!evalSingleLightContribution(g_lights[gs_tileLightIndices[ti]], worldPos, N, V, rough, F0, diffAlbedo, contrib, lDir, dist, canShadow)) continue;
        if (canShadow && dist > 0.12) {
            if (canShadowDyn && dist < 18.0) {
                float score = dot(contrib, vec3(0.3, 0.6, 0.1));
                if (score > shadowMin1 && score > pScore1) {
                    pCol1 = contrib; pDir1 = lDir; pDist1 = min(max(dist - 0.08, 0.01), 16.0); pScore1 = score;
                }
            }
            continue;
        }
        radiance += contrib;
    }

    if (pDist1 > 0.0) {
        vec3 sOrig = worldPos + N * clamp(hitT * 0.001, 0.015, 0.045);
        if (!traceWorldBvhAnyHit(sOrig, pDir1, pDist1, 20u)) {
            radiance += pCol1;
        }
    }

    // 4. Ray-Traced Specular Reflections + Emissive
    vec3 specFallback = giIrrad;
    if (hitT >= 42.0 && reflSample.a < 0.99) {
        vec3 R = reflect(-V, N);
        specFallback = max(textureLod(g_skyboxTex, rotateSkyboxDir(R, skyTint.w), 5.0 * rough).rgb, vec3(0.0)) * skyTint.rgb;
    }
    vec3 specEnv = mix(specFallback, reflSample.rgb, saturate(reflSample.a));
    specEnv = mix(specEnv, specEnv * albedo, metal);
    float tFres = exp2(-8.656170 * saturate(NdotV));
    float roughFresnel = 0.1 + 0.9 * (1.0 - rough);
    float reflectivity = saturate(refl + tFres * (1.0 - refl) * roughFresnel);
    radiance = mix(radiance, specEnv, reflectivity);
    radiance += albedo * emissive;

    // 5. Classic Teardown Distance Fog + Underwater Fog
    float fogStart = max(fogParams.x, 1.0);
    float fogEnd = max(fogParams.y, fogStart + 10.0);
    float tDist = saturate((hitT - fogStart) / (fogEnd - fogStart));
    if (tDist > 0.001 && fogParams.z > 0.001) {
        float tHeight = pow(max(saturate(1.0 - rayDir.y), 0.0), clamp(fogParams.w, 0.5, 8.0));
        float fogFactor = saturate(tHeight * tDist * tDist * fogParams.z);
        if (fogFactor > 0.001) {
            float sc = saturate(dot(rayDir, sDir));
            float sc2 = sc * sc;
            float sc4 = sc2 * sc2;
            float sunScatter = (sc4 * sc4) * miscParams.w * sunDir.w * 0.25;
            vec3 fogCol = fogColor.rgb + sunColor.rgb * sunScatter;
            vec3 lCol = mix(sqrt(max(radiance, vec3(0.0))), sqrt(max(fogCol, vec3(0.0))), fogFactor);
            radiance = lCol * lCol;
        }
    }

    if (waterParams.z > 0.5) {
        float surfT = (rayDir.y > 0.001) ? max(0.0, (waterParams.y - camPos.y) / rayDir.y) : hitT;
        float uwDist = min(hitT, surfT);
        float uwVis = max(2.0, (1.0 - waterParams.w) * 14.0);
        float uwT = sqrt(saturate(uwDist / uwVis));
        float uwLight = saturate(length(giIrrad) * 4.0 + length(radiance) * 2.0 + sunVis);
        vec3 uwFog = max(ambientColor.rgb * 10.0, vec3(0.05, 0.12, 0.14)) * waterColor.rgb * uwLight;
        radiance = mix(radiance, uwFog, uwT);
    }

    imageStore(g_hdrOut, dtid, vec4(radiance, 1.0));
}
