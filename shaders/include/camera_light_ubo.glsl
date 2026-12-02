// Shared camera/light uniform blocks, GPU structs, and math helpers

layout(std140, binding = 0) uniform FrameCameraCB {
    vec4 camPos;       // xyz, w = timeSeconds
    vec4 camForward;   // xyz, w = tanHalfFovY
    vec4 camRight;     // xyz, w = aspectRatio
    vec4 camUp;        // xyz, w = nearZ
    vec4 projParams;   // x = projX, y = projY, z = nearZ, w = farZ
    vec4 prevCamPos;   // xyz, w = hasHistory
    vec4 prevCamFwd;   // xyz, w = prevProjX
    vec4 prevCamRight; // xyz, w = prevProjY
    vec4 prevCamUp;    // xyz, w = frameIndex
    vec4 targetSize;   // x = w, y = h, z = 1/w, w = 1/h
};

layout(std140, binding = 1) uniform FrameLightCB {
    vec4 skyTint;      // rgb, w = skyboxRotation
    vec4 sunDir;       // xyz, w = sunBrightness
    vec4 sunColor;     // rgb, w = sunSpread
    vec4 ambientColor; // rgb, w = ambientExponent
    vec4 fogColor;     // rgb, w = waterAlpha
    vec4 fogParams;    // x = fogStart, y = fogEnd, z = fogDensity, w = fogPower
    vec4 postParams;   // x = expMin, y = expMax, z = gamma, w = qualityMode
    vec4 miscParams;   // x = lightCount, y = bvhNodeCount, z = sunGlare, w = sunFogScale
    vec4 waterParams;  // x = hasWater, y = waterLevel, z = isUnderwater, w = waterAlpha
    vec4 waterColor;   // rgb = waterTint, w = giEnabled
};

struct GpuMaterial {
    vec4 albedoAlpha;
    vec4 pbr; // x=reflectivity, y=roughness, z=metalness, w=emissive
};

struct GpuChunk {
    vec4 posScale;
    vec4 rot;
    vec4 invRot;
    uvec4 dimsMacro; // xyz=dims, w=macroOffset
    uvec4 meta;      // x=paletteId, y=texInfo, z=flags, w=entityHandle
};

struct GpuBvhNode {
    vec4 minFirst; // xyz=min, w=uintBitsToFloat/floatBitsToUint(rightOrFirst)
    vec4 maxCount; // xyz=max, w=floatBitsToUint(count)
};

struct GpuBrick {
    uvec4 data; // x=occLo, y=occHi, z=payload, w=flags
};

struct GpuLight {
    vec4 posReach;
    vec4 dirIntensity;
    vec4 colorType;
    vec4 coneArea;
    vec4 extra;
};

float saturate(float x) {
    return clamp(x, 0.0, 1.0);
}

vec3 saturate3(vec3 x) {
    return clamp(x, vec3(0.0), vec3(1.0));
}

vec3 rotateQuat(vec4 q, vec3 v) {
    vec3 t = 2.0 * cross(q.xyz, v);
    return v + q.w * t + cross(q.xyz, t);
}

vec3 rotateSkyboxDir(vec3 d, float rot) {
    if (abs(rot) < 1e-5) return d;
    float c = cos(rot);
    float s = sin(rot);
    return vec3(c * d.x + s * d.z, d.y, s * d.x - c * d.z);
}

vec3 safeInvDir(vec3 d) {
    return vec3(
        abs(d.x) > 1e-7 ? (1.0 / d.x) : (d.x >= 0.0 ? 1e7 : -1e7),
        abs(d.y) > 1e-7 ? (1.0 / d.y) : (d.y >= 0.0 ? 1e7 : -1e7),
        abs(d.z) > 1e-7 ? (1.0 / d.z) : (d.z >= 0.0 ? 1e7 : -1e7)
    );
}

bool intersectAabb(vec3 orig, vec3 invDir, vec3 bmin, vec3 bmax, float maxT, out float tNear) {
    vec3 t0 = (bmin - orig) * invDir;
    vec3 t1 = (bmax - orig) * invDir;
    vec3 mn = min(t0, t1);
    vec3 mx = max(t0, t1);
    tNear = max(mn.x, max(mn.y, mn.z));
    float tFar = min(mx.x, min(mx.y, mx.z));
    return tFar >= max(tNear, 0.0) && tNear <= maxT;
}
