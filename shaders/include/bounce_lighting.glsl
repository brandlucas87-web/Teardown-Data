// Shared PBR, hemisphere sampling, and dynamic light evaluation helpers

layout(std430, binding = 7) readonly buffer LightBuffer {
    GpuLight g_lights[];
};

vec3 buildTangent(vec3 n) {
    vec3 up = abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
    return normalize(cross(up, n));
}

vec3 cosineHemisphere(vec3 n, vec2 xi) {
    float phi = 6.2831853 * xi.x;
    float cosTheta = sqrt(max(0.0, 1.0 - xi.y));
    float sinTheta = sqrt(max(0.0, xi.y));
    vec3 t = buildTangent(n);
    vec3 b = cross(n, t);
    return normalize(t * (cos(phi) * sinTheta) + b * (sin(phi) * sinTheta) + n * cosTheta);
}

float distributionGGX(float NdotH, float rough) {
    float a = rough * rough;
    float a2 = a * a;
    float d = (NdotH * NdotH) * (a2 - 1.0) + 1.0;
    return a2 / max(3.14159265 * d * d, 1e-5);
}

float geometrySmith(float NdotV, float NdotL, float rough) {
    float r = rough + 1.0;
    float k = (r * r) * 0.125;
    float g1 = NdotV / (NdotV * (1.0 - k) + k);
    float g2 = NdotL / (NdotL * (1.0 - k) + k);
    return g1 * g2;
}

vec3 fresnelSchlick(float cosTheta, vec3 F0) {
    float x = saturate(1.0 - cosTheta);
    float x2 = x * x;
    return F0 + (1.0 - F0) * (x2 * x2 * x);
}

bool evalSingleLightContribution(
    GpuLight L,
    vec3 pos,
    vec3 N,
    vec3 V,
    float rough,
    vec3 F0,
    vec3 diffAlbedo,
    out vec3 outContrib,
    out vec3 outLDir,
    out float outDist,
    out bool outCanShadow)
{
    outContrib = vec3(0.0);
    outLDir = vec3(0.0, 1.0, 0.0);
    outDist = 0.0;
    outCanShadow = false;

    vec3 toL = L.posReach.xyz - pos;
    float distSq = dot(toL, toL);
    float reach = L.posReach.w;
    if (distSq >= reach * reach) return false;
    float dist = sqrt(max(distSq, 1e-4));
    vec3 lDir = toL / dist;
    float NdotL = saturate(dot(N, lDir));
    if (NdotL <= 0.0) return false;

    float win = saturate(1.0 - (distSq / (reach * reach)));
    float att = (win * win) / (distSq + L.extra.y * L.extra.y + 0.12);
    uint lType = uint(L.colorType.w + 0.5);
    if (lType == 3u) {
        float spotCos = dot(-lDir, L.dirIntensity.xyz);
        att *= smoothstep(L.coneArea.x, max(L.coneArea.x + 1e-4, L.coneArea.y), spotCos);
    } else if (lType == 4u) {
        float facing = saturate(dot(-lDir, L.dirIntensity.xyz));
        att *= facing;
    }
    if (att <= 1e-4) return false;

    vec3 H = normalize(V + lDir);
    float NdotH = saturate(dot(N, H));
    float D = distributionGGX(NdotH, rough);
    vec3 F = fresnelSchlick(saturate(dot(H, V)), F0);
    vec3 lCol = L.colorType.rgb * (L.dirIntensity.w * att);
    outContrib = (diffAlbedo / 3.14159265 + D * F * 0.25) * lCol * NdotL;
    outLDir = lDir;
    outDist = dist;
    outCanShadow = (L.extra.x < 0.5);
    return true;
}

void evalDynamicLightsCollect(
    vec3 pos,
    vec3 N,
    vec3 V,
    float rough,
    vec3 F0,
    vec3 diffAlbedo,
    uint maxCheck,
    bool collectShadows,
    out vec3 outUnshadowed,
    out vec3 outSCol1, out vec3 outSDir1, out float outSDist1,
    out vec3 outSCol2, out vec3 outSDir2, out float outSDist2)
{
    outUnshadowed = vec3(0.0);
    outSCol1 = vec3(0.0); outSDir1 = vec3(0.0, 1.0, 0.0); outSDist1 = 0.0;
    outSCol2 = vec3(0.0); outSDir2 = vec3(0.0, 1.0, 0.0); outSDist2 = 0.0;
    float pScore1 = 0.0;
    float pScore2 = 0.0;
    uint totalLights = min(uint(miscParams.x + 0.5), maxCheck);

    for (uint li = 0u; li < totalLights; ++li) {
        vec3 contrib, lDir;
        float dist;
        bool canShadow;
        if (!evalSingleLightContribution(g_lights[li], pos, N, V, rough, F0, diffAlbedo, contrib, lDir, dist, canShadow)) continue;
        if (collectShadows && canShadow && dist > 0.12) {
            float score = dot(contrib, vec3(0.3, 0.6, 0.1));
            if (score > 0.002) {
                float sDist = max(dist - 0.08, 0.01);
                if (score > pScore1) {
                    outSCol2 = outSCol1; outSDir2 = outSDir1; outSDist2 = outSDist1; pScore2 = pScore1;
                    outSCol1 = contrib; outSDir1 = lDir; outSDist1 = sDist; pScore1 = score;
                } else if (score > pScore2) {
                    outSCol2 = contrib; outSDir2 = lDir; outSDist2 = sDist; pScore2 = score;
                }
            }
            continue;
        }
        outUnshadowed += contrib;
    }
}

void evalBounceDiffuseLight(
    vec3 pos,
    vec3 N,
    vec3 diffAlbedo,
    uint maxCheck,
    bool collectOneShadow,
    out vec3 outUnshadowed,
    out vec3 outSCol1, out vec3 outSDir1, out float outSDist1)
{
    outUnshadowed = vec3(0.0);
    outSCol1 = vec3(0.0); outSDir1 = vec3(0.0, 1.0, 0.0); outSDist1 = 0.0;
    float pScore1 = 0.0;
    uint totalLights = min(uint(miscParams.x + 0.5), maxCheck);
    vec3 invPiAlb = diffAlbedo * 0.31830989;

    for (uint li = 0u; li < totalLights; ++li) {
        GpuLight L = g_lights[li];
        vec3 toL = L.posReach.xyz - pos;
        float distSq = dot(toL, toL);
        float reach = L.posReach.w;
        if (distSq >= reach * reach) continue;
        float dist = sqrt(max(distSq, 1e-4));
        vec3 lDir = toL / dist;
        float NdotL = saturate(dot(N, lDir));
        if (NdotL <= 0.0) continue;

        float win = saturate(1.0 - (distSq / (reach * reach)));
        float att = (win * win) / (distSq + L.extra.y * L.extra.y + 0.12);
        uint lType = uint(L.colorType.w + 0.5);
        if (lType == 3u) {
            att *= smoothstep(L.coneArea.x, max(L.coneArea.x + 1e-4, L.coneArea.y), dot(-lDir, L.dirIntensity.xyz));
        } else if (lType == 4u) {
            att *= saturate(dot(-lDir, L.dirIntensity.xyz));
        }
        if (att <= 2e-4) continue;

        vec3 contrib = invPiAlb * (L.colorType.rgb * (L.dirIntensity.w * att * NdotL));
        if (collectOneShadow && L.extra.x < 0.5 && dist > 0.12) {
            float score = dot(contrib, vec3(0.3, 0.6, 0.1));
            if (score > 0.03 && score > pScore1) {
                outSCol1 = contrib; outSDir1 = lDir; outSDist1 = max(dist - 0.08, 0.01);
                pScore1 = score;
            }
            continue;
        }
        outUnshadowed += contrib;
    }
}
