#version 450 core

#include "../include/camera_light_ubo.glsl"

layout(binding = 0) uniform sampler2D g_giSunRaw;
layout(binding = 1) uniform sampler2D g_giSunHist;
layout(binding = 2) uniform sampler2D g_reflRaw;
layout(binding = 3) uniform sampler2D g_reflHist;
layout(binding = 4) uniform sampler2D g_gbufNormT;
layout(binding = 5) uniform sampler2D g_prevNormT;
layout(binding = 6) uniform sampler2D g_gbufPbr;

layout(rgba16f, binding = 0) writeonly uniform image2D g_giSunOut;
layout(rgba16f, binding = 1) writeonly uniform image2D g_reflOut;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

const ivec2 kTapOffs[5] = ivec2[5](
    ivec2(0,  0),
    ivec2(-1, 0), ivec2(1, 0),
    ivec2(0, -1), ivec2(0, 1)
);

void main() {
    uint w = uint(targetSize.x);
    uint h = uint(targetSize.y);
    ivec2 dtid = ivec2(gl_GlobalInvocationID.xy);
    if (uint(dtid.x) >= w || uint(dtid.y) >= h) return;

    vec4 centerNT = texelFetch(g_gbufNormT, dtid, 0);
    float hitT = centerNT.w;
    if (hitT <= 0.0) {
        imageStore(g_giSunOut, dtid, vec4(0.0, 0.0, 0.0, 1.0));
        imageStore(g_reflOut, dtid, vec4(0.0));
        return;
    }

    vec3 centerN = normalize(centerNT.xyz);
    float centerRough = texelFetch(g_gbufPbr, dtid, 0).y;
    int quality = int(postParams.w + 0.5);
    bool needRefl = (quality >= 2) && (centerRough < 0.46) && (hitT < 88.0);

    ivec2 halfDim = textureSize(g_giSunRaw, 0);
    uint phase = uint(prevCamUp.w) & 3u;
    ivec2 subOff = ivec2(int(phase & 1u), int((phase >> 1u) & 1u));
    ivec2 centerPx = dtid;
    ivec2 hCenter = (centerPx - subOff + 1) >> 1;

    vec4 giSum = vec4(0.0);
    float giWSum = 0.0;
    vec4 fallbackGi = vec4(0.0);
    float fallbackBestDist = 1e9;
    vec4 maxGiVal = vec4(0.0);
    float maxGiLum = -1.0;
    float maxGiW = 0.0;

    vec3 reflSum = vec3(0.0);
    float reflValidW = 0.0;
    float reflTotalW = 0.0;
    vec3 maxReflVal = vec3(0.0);
    float maxReflLum = -1.0;
    float maxReflW = 0.0;

    bool tightRefl = (centerRough < 0.14);
    float invDepthScale = 1.0 / max(0.06, hitT * 0.03);
    float invReflDepthScale = 1.0 / max(0.04, hitT * 0.015);

    for (uint ti = 0u; ti < 5u; ++ti) {
        ivec2 hp = hCenter + kTapOffs[ti];
        if (hp.x < 0 || hp.y < 0 || hp.x >= halfDim.x || hp.y >= halfDim.y) continue;
        ivec2 fp = hp * 2 + subOff;
        if (fp.x < 0 || fp.y < 0 || fp.x >= int(w) || fp.y >= int(h)) continue;
        ivec2 d = fp - centerPx;
        vec4 nt = texelFetch(g_gbufNormT, fp, 0);
        if (nt.w <= 0.0) continue;

        vec4 rawGi = texelFetch(g_giSunRaw, hp, 0);
        float dist2 = float(d.x * d.x + d.y * d.y);
        if (dist2 < fallbackBestDist) {
            fallbackBestDist = dist2;
            fallbackGi = rawGi;
        }

        float nDot = saturate(dot(centerN, nt.xyz));
        float n2 = nDot * nDot;
        float n4 = n2 * n2;
        float n8 = n4 * n4;
        float nW = n8 * n8;
        float dW = exp2((-abs(nt.w - hitT) * invDepthScale) * 1.44269504);
        float giLum = max(dot(rawGi.rgb, vec3(0.299, 0.587, 0.114)), 0.0);
        float giWeight = nW * dW * exp2((-0.10 * dist2) * 1.44269504);
        giSum += rawGi * giWeight;
        giWSum += giWeight;
        if (giLum > maxGiLum) {
            maxGiLum = giLum;
            maxGiVal = rawGi;
            maxGiW = giWeight;
        }

        if (needRefl && (!tightRefl || (abs(d.x) <= 1 && abs(d.y) <= 1))) {
            vec4 rawR = texelFetch(g_reflRaw, hp, 0);
            float rnw = tightRefl ? (nW * nW) : nW;
            float rdw = tightRefl ? exp2((-abs(nt.w - hitT) * invReflDepthScale) * 1.44269504) : dW;
            float rSp = (d.x == 0 && d.y == 0) ? 1.0 : (tightRefl ? 0.5 : exp2((-0.28 * dist2) * 1.44269504));
            float rw = rnw * rdw * rSp;
            reflTotalW += rw;
            if (rawR.a > 0.5) {
                float rLum = max(dot(rawR.rgb, vec3(0.299, 0.587, 0.114)), 0.0);
                reflSum += rawR.rgb * rw;
                reflValidW += rw;
                if (!tightRefl && rLum > maxReflLum) {
                    maxReflLum = rLum;
                    maxReflVal = rawR.rgb;
                    maxReflW = rw;
                }
            }
        }
    }

    vec4 giFiltered;
    if (giWSum > 1e-5) {
        giFiltered = giSum / giWSum;
        float remW = giWSum - maxGiW;
        if (remW > 1e-4) {
            vec3 otherRgb = (giSum.rgb - maxGiVal.rgb * maxGiW) / remW;
            float otherLum = max(dot(otherRgb, vec3(0.299, 0.587, 0.114)), 0.0);
            if (maxGiLum > otherLum * 6.0 + 1.5) {
                vec3 clampedRgb = min(maxGiVal.rgb, otherRgb * 4.5 + 1.2);
                giFiltered.rgb = ((giSum.rgb - maxGiVal.rgb * maxGiW) + clampedRgb * maxGiW) / giWSum;
            }
        }
    } else {
        giFiltered = fallbackGi;
    }

    vec4 reflFiltered = vec4(0.0);
    if (needRefl && reflValidW > 1e-5) {
        vec3 rRgb = reflSum / reflValidW;
        float rRemW = reflValidW - maxReflW;
        if (!tightRefl && rRemW > 1e-4) {
            vec3 rOther = (reflSum - maxReflVal * maxReflW) / rRemW;
            float rOtherLum = max(dot(rOther, vec3(0.299, 0.587, 0.114)), 0.0);
            if (maxReflLum > rOtherLum * 5.0 + 1.2) {
                vec3 rClamped = min(maxReflVal, rOther * 4.0 + 1.0);
                rRgb = ((reflSum - maxReflVal * maxReflW) + rClamped * maxReflW) / reflValidW;
            }
        }
        reflFiltered = vec4(rRgb, saturate(reflValidW / max(reflTotalW, 1e-5)));
    }

    if (prevCamPos.w > 0.5 && quality >= 2) {
        vec2 uv = (vec2(dtid) + 0.5) * targetSize.zw;
        vec2 ndc = uv * 2.0 - 1.0;
        vec3 rayDir = normalize(camForward.xyz + camRight.xyz * (ndc.x / projParams.x) + camUp.xyz * (ndc.y / projParams.y));
        vec3 worldPos = camPos.xyz + rayDir * hitT;

        vec3 dp = worldPos - prevCamPos.xyz;
        float pz = dot(dp, prevCamFwd.xyz);
        if (pz > projParams.z) {
            vec2 prevNdc = vec2(dot(dp, prevCamRight.xyz) * prevCamFwd.w, dot(dp, prevCamUp.xyz) * prevCamRight.w) / pz;
            vec2 prevUv = prevNdc * 0.5 + 0.5;
            if (all(greaterThanEqual(prevUv, vec2(0.0))) && all(lessThanEqual(prevUv, vec2(1.0)))) {
                ivec2 prevPx = clamp(ivec2(prevUv * targetSize.xy), ivec2(0), ivec2(int(w) - 1, int(h) - 1));
                vec4 pnt = texelFetch(g_prevNormT, prevPx, 0);
                if (pnt.w > 0.0) {
                    vec3 pRay = normalize(prevCamFwd.xyz + prevCamRight.xyz * (prevNdc.x / prevCamFwd.w) + prevCamUp.xyz * (prevNdc.y / prevCamRight.w));
                    vec3 prevWPos = prevCamPos.xyz + pRay * pnt.w;
                    float distErr = length(worldPos - prevWPos);
                    float nDot = dot(centerN, pnt.xyz);
                    if (distErr < max(0.08, hitT * 0.025) && nDot > 0.88) {
                        vec4 histGi = textureLod(g_giSunHist, prevUv, 0.0);
                        giFiltered = mix(histGi, giFiltered, 0.12);

                        if (needRefl) {
                            vec4 histRefl = textureLod(g_reflHist, prevUv, 0.0);
                            if (reflFiltered.a > 0.05 && histRefl.a > 0.05) {
                                float reflBlend = mix(0.45, 0.18, saturate(centerRough * 1.6));
                                reflFiltered.rgb = mix(histRefl.rgb, reflFiltered.rgb, reflBlend);
                                reflFiltered.a = mix(histRefl.a, reflFiltered.a, reflBlend);
                            } else if (reflFiltered.a <= 0.05 && histRefl.a > 0.05) {
                                reflFiltered = histRefl;
                            }
                        }
                    }
                }
            }
        }
    }

    imageStore(g_giSunOut, dtid, giFiltered);
    imageStore(g_reflOut, dtid, reflFiltered);
}
