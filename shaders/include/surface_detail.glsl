// Shared G-buffer surface detail atlas sampling & chunk fragment output

layout(binding = 0) uniform sampler2D g_albedoAtlas;
layout(binding = 1) uniform sampler2D g_normalAtlas;

in vec3 vWorldPos;
flat in uint vChunkIdx;
noperspective in float vBoxNdcZ;

layout(location = 0) out vec4 outAlbedoEmissive;
layout(location = 1) out vec4 outNormalHitT;
layout(location = 2) out vec4 outPbr;

void evalSurfaceDetail(GpuChunk c, vec3 localHitPos, vec3 localNormal, vec3 worldNormal,
                       vec3 baseAlbedo, out vec3 outAlbedo, out vec3 outWorldNormal) {
    outAlbedo = baseAlbedo;
    outWorldNormal = worldNormal;

    uint texTile = c.meta.y & 0xFFu;
    float texWeight = float((c.meta.y >> 8u) & 0xFFu) / 255.0;
    if (texTile == 0u || texWeight <= 0.01) return;

    vec2 uvLocal;
    if (abs(localNormal.x) > 0.5) uvLocal = localHitPos.zy;
    else if (abs(localNormal.y) > 0.5) uvLocal = localHitPos.xz;
    else uvLocal = localHitPos.xy;

    vec2 tileUv = clamp(fract(uvLocal / 32.0), vec2(0.002), vec2(0.998));
    uint col = texTile & 3u;
    uint row = (texTile >> 2u) & 7u;
    vec2 atlasUv = vec2((float(col) + tileUv.x) * 0.25, (float(row) + tileUv.y) * 0.125);

    vec3 texLin = textureLod(g_albedoAtlas, atlasUv, 0.0).rgb;
    outAlbedo = mix(baseAlbedo, baseAlbedo * (texLin * 1.15), texWeight * 0.55);

    vec3 nSample = textureLod(g_normalAtlas, atlasUv, 0.0).xyz * 2.0 - 1.0;
    vec3 localT = vec3(0.0, 0.0, 1.0);
    vec3 localB = vec3(0.0, 1.0, 0.0);
    if (abs(localNormal.y) > 0.5) { localT = vec3(1.0, 0.0, 0.0); localB = vec3(0.0, 0.0, 1.0); }
    else if (abs(localNormal.z) > 0.5) { localT = vec3(1.0, 0.0, 0.0); localB = vec3(0.0, 1.0, 0.0); }
    vec3 worldT = rotateQuat(c.rot, localT);
    vec3 worldB = rotateQuat(c.rot, localB);
    outWorldNormal = normalize(worldNormal + (worldT * nSample.x + worldB * nSample.y) * (texWeight * 0.28));
}

void shadeChunkGbuffer(bool clampToBox) {
    GpuChunk c = g_chunks[vChunkIdx];
    vec3 worldRay = normalize(vWorldPos - camPos.xyz);

    float hitT = 0.0;
    vec3 localNormal = vec3(0.0, 1.0, 0.0);
    uint colIdx = 0u;
    vec3 localHit = vec3(0.0);
    if (!traceChunkExact(c, camPos.xyz, worldRay, projParams.w, true, 224u,
                         hitT, localNormal, colIdx, localHit)) {
        discard;
    }

    float hitZ = hitT * dot(worldRay, camForward.xyz);
    if (hitZ < projParams.z) discard;

    GpuMaterial mat = g_materials[c.meta.x * 256u + colIdx];
    vec3 worldNormal = rotateQuat(c.rot, localNormal);
    vec3 albedo = mat.albedoAlpha.rgb;
    vec3 finalNormal = worldNormal;
    if (hitT < 16.0 && postParams.w >= 1.5) {
        evalSurfaceDetail(c, localHit, localNormal, worldNormal, mat.albedoAlpha.rgb, albedo, finalNormal);
    }

    float emissiveScale = float((c.meta.z >> 16u) & 0xFFFFu) / 256.0;
    float emissive = mat.pbr.w * emissiveScale;

    float nearZ = projParams.z;
    float farZ = projParams.w;
    float ndcDepth = (farZ - hitZ) * nearZ / ((farZ - nearZ) * hitZ);

    outAlbedoEmissive = vec4(albedo, emissive);
    outNormalHitT = vec4(finalNormal, hitT);
    outPbr = vec4(mat.pbr.x, mat.pbr.y, mat.pbr.z, 1.0);
    gl_FragDepth = clampToBox ? min(ndcDepth, vBoxNdcZ) : ndcDepth;
}
