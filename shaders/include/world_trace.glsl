// 3-level DDA chunk traversal & BVH world raytracing

layout(std430, binding = 0) readonly buffer ChunkBuffer {
    GpuChunk g_chunks[];
};

layout(std430, binding = 1) readonly buffer BvhBuffer {
    GpuBvhNode g_bvh[];
};

layout(std430, binding = 2) readonly buffer MacroGridBuffer {
    uint g_macroGrid[];
};

layout(std430, binding = 3) readonly buffer SubBrickRefBuffer {
    uint g_subBrickRefs[];
};

layout(std430, binding = 4) readonly buffer BrickBuffer {
    GpuBrick g_bricks[];
};

layout(std430, binding = 5) readonly buffer BrickColorBuffer {
    uint g_brickColors[];
};

layout(std430, binding = 6) readonly buffer MaterialBuffer {
    GpuMaterial g_materials[];
};

ivec3 stepToNextCell(ivec3 bmin, int cellMaxOffset, ivec3 stepDir, int ax, ivec3 nextE, vec3 p0, vec3 localDir, float tNext) {
    ivec3 nv = ivec3(floor(p0 + localDir * (tNext + 1e-4)));
    ivec3 v = clamp(nv, bmin, bmin + cellMaxOffset);
    if (ax == 0)      v.x = (stepDir.x > 0) ? nextE.x : (nextE.x - 1);
    else if (ax == 1) v.y = (stepDir.y > 0) ? nextE.y : (nextE.y - 1);
    else              v.z = (stepDir.z > 0) ? nextE.z : (nextE.z - 1);
    return v;
}

bool traceChunkExact(
    GpuChunk chunk,
    vec3 worldOrigin,
    vec3 worldDir,
    float maxWorldT,
    bool wantOpaque,
    uint maxSteps,
    out float outWorldT,
    out vec3 outLocalNormal,
    out uint outColorIdx,
    out vec3 outLocalHitPos)
{
    outWorldT = 0.0;
    outLocalNormal = vec3(0.0, 1.0, 0.0);
    outColorIdx = 0u;
    outLocalHitPos = vec3(0.0);

    float scale = max(chunk.posScale.w, 1e-6);
    vec3 localOrig = rotateQuat(chunk.invRot, worldOrigin - chunk.posScale.xyz) / scale;
    vec3 localDir  = rotateQuat(chunk.invRot, worldDir);
    vec3 invDir = safeInvDir(localDir);

    uvec3 dims = chunk.dimsMacro.xyz;
    vec3 boxMax = vec3(dims);
    vec3 t0 = (vec3(0.0) - localOrig) * invDir;
    vec3 t1 = (boxMax - localOrig) * invDir;
    vec3 tmin = min(t0, t1);
    vec3 tmax = max(t0, t1);
    float tEnter = max(tmin.x, max(tmin.y, tmin.z));
    float tExit  = min(tmax.x, min(tmax.y, tmax.z));
    float maxLocalT = maxWorldT / scale;
    tExit = min(tExit, maxLocalT);
    float tStart = max(tEnter, 0.0);
    if (tExit <= tStart) return false;

    int entryAxis = 0;
    if (tmin.y >= tmin.x && tmin.y >= tmin.z) entryAxis = 1;
    else if (tmin.z >= tmin.x && tmin.z >= tmin.y) entryAxis = 2;

    vec3 p0 = localOrig + localDir * tStart;
    float tRel = 0.0;
    float tRelMax = tExit - tStart;

    ivec3 stepDir = ivec3(
        localDir.x >= 0.0 ? 1 : -1,
        localDir.y >= 0.0 ? 1 : -1,
        localDir.z >= 0.0 ? 1 : -1);
    ivec3 step01 = ivec3(
        stepDir.x > 0 ? 1 : 0,
        stepDir.y > 0 ? 1 : 0,
        stepDir.z > 0 ? 1 : 0);
    vec3 tDelta = abs(invDir);

    vec3 pInit = clamp(p0 + localDir * 1e-4, vec3(0.0), boxMax - 1e-4);
    ivec3 v = clamp(ivec3(floor(pInit)), ivec3(0), ivec3(dims) - 1);
    int lastAxis = entryAxis;
    vec3 tMax = (vec3(v + step01) - p0) * invDir;

    uvec3 macroDims = (dims + 7u) >> 3u;
    uint macroBase = chunk.dimsMacro.w;
    uint palBase = chunk.meta.x * 256u;

    ivec3 cachedMacro = ivec3(-1);
    uint macroVal = 0u;
    ivec3 cachedBrick = ivec3(-1);
    uvec4 curBrick = uvec4(0u);
    bool foundHit = false;

    for (uint iter = 0u; iter < maxSteps; ++iter) {
        if (any(lessThan(v, ivec3(0))) || any(greaterThanEqual(uvec3(v), dims))) break;

        ivec3 bc = v >> 2;
        if (any(notEqual(bc, cachedBrick))) {
            ivec3 mc = bc >> 1;
            if (any(notEqual(mc, cachedMacro))) {
                cachedMacro = mc;
                uint mIdx = macroBase + uint(mc.x) + macroDims.x * (uint(mc.y) + macroDims.y * uint(mc.z));
                macroVal = g_macroGrid[mIdx];
            }

            if (macroVal == 0u) {
                cachedBrick = ivec3(-1);
                ivec3 bmin = mc << 3;
                ivec3 nextE = bmin + (step01 << 3);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                lastAxis = ax;
                v = stepToNextCell(bmin, 7, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }

            if ((macroVal & 0x80000000u) != 0u) {
                bool typeMatch = wantOpaque ? ((macroVal & 0x100u) != 0u) : ((macroVal & 0x200u) != 0u);
                if (typeMatch) {
                    outWorldT = (tStart + tRel) * scale;
                    outColorIdx = macroVal & 0xFFu;
                    outLocalHitPos = p0 + localDir * tRel;
                    foundHit = true;
                    break;
                }
                cachedBrick = ivec3(-1);
                ivec3 bmin = mc << 3;
                ivec3 nextE = bmin + (step01 << 3);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                lastAxis = ax;
                v = stepToNextCell(bmin, 7, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }

            uvec3 sub = uvec3(bc & 1);
            uint subIdx = sub.x | (sub.y << 1u) | (sub.z << 2u);
            uint brickRef = g_subBrickRefs[(macroVal & 0x3FFFFFFFu) * 8u + subIdx];
            bool brickHasData = false;
            if (brickRef != 0u) {
                curBrick = g_bricks[brickRef - 1u].data;
                brickHasData = wantOpaque ? ((curBrick.w & 1u) != 0u) : ((curBrick.w & 2u) != 0u);
            }
            if (!brickHasData) {
                cachedBrick = ivec3(-1);
                ivec3 bmin = bc << 2;
                ivec3 nextE = bmin + (step01 << 2);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                lastAxis = ax;
                v = stepToNextCell(bmin, 3, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }
            cachedBrick = bc;
        }

        uvec3 lv = uvec3(v & 3);
        uint bitIdx = lv.x + 4u * (lv.y + 4u * lv.z);
        bool solid = ((bitIdx < 32u) ? (curBrick.x & (1u << bitIdx)) : (curBrick.y & (1u << (bitIdx - 32u)))) != 0u;
        if (solid) {
            uint colIdx = 0u;
            if ((curBrick.z & 0x80000000u) != 0u) {
                colIdx = curBrick.z & 0xFFu;
            } else {
                uint word = g_brickColors[curBrick.z * 16u + (bitIdx >> 2u)];
                colIdx = (word >> ((bitIdx & 3u) * 8u)) & 0xFFu;
            }
            if (colIdx != 0u) {
                bool validHit = true;
                if ((curBrick.w & 3u) == 3u) {
                    float a = g_materials[palBase + colIdx].albedoAlpha.a;
                    validHit = wantOpaque ? (a >= 0.99) : (a < 0.99);
                }
                if (validHit) {
                    outWorldT = (tStart + tRel) * scale;
                    outColorIdx = colIdx;
                    outLocalHitPos = p0 + localDir * tRel;
                    foundHit = true;
                    break;
                }
            }
        }

        int ax = 0; float tNext = tMax.x;
        if (tMax.y < tNext) { tNext = tMax.y; ax = 1; }
        if (tMax.z < tNext) { tNext = tMax.z; ax = 2; }
        if (tNext > tRelMax) break;
        tRel = max(tRel, tNext);
        lastAxis = ax;
        if (ax == 0)      { v.x += stepDir.x; tMax.x += tDelta.x; }
        else if (ax == 1) { v.y += stepDir.y; tMax.y += tDelta.y; }
        else              { v.z += stepDir.z; tMax.z += tDelta.z; }
    }
    if (foundHit) {
        outLocalNormal = vec3(
            lastAxis == 0 ? (stepDir.x > 0 ? -1.0 : 1.0) : 0.0,
            lastAxis == 1 ? (stepDir.y > 0 ? -1.0 : 1.0) : 0.0,
            lastAxis == 2 ? (stepDir.z > 0 ? -1.0 : 1.0) : 0.0);
    }
    return foundHit;
}

bool traceChunkAnyHit(
    GpuChunk chunk,
    vec3 worldOrigin,
    vec3 worldDir,
    float maxWorldT,
    uint maxSteps)
{
    float scale = max(chunk.posScale.w, 1e-6);
    vec3 localOrig = rotateQuat(chunk.invRot, worldOrigin - chunk.posScale.xyz) / scale;
    vec3 localDir  = rotateQuat(chunk.invRot, worldDir);
    vec3 invDir = safeInvDir(localDir);

    uvec3 dims = chunk.dimsMacro.xyz;
    vec3 boxMax = vec3(dims);
    vec3 t0 = (vec3(0.0) - localOrig) * invDir;
    vec3 t1 = (boxMax - localOrig) * invDir;
    vec3 tmin = min(t0, t1);
    vec3 tmax = max(t0, t1);
    float tEnter = max(tmin.x, max(tmin.y, tmin.z));
    float tExit  = min(tmax.x, min(tmax.y, tmax.z));
    tExit = min(tExit, maxWorldT / scale);
    float tStart = max(tEnter, 0.0);
    if (tExit <= tStart) return false;

    vec3 p0 = localOrig + localDir * tStart;
    float tRel = 0.0;
    float tRelMax = tExit - tStart;

    ivec3 stepDir = ivec3(
        localDir.x >= 0.0 ? 1 : -1,
        localDir.y >= 0.0 ? 1 : -1,
        localDir.z >= 0.0 ? 1 : -1);
    ivec3 step01 = ivec3(
        stepDir.x > 0 ? 1 : 0,
        stepDir.y > 0 ? 1 : 0,
        stepDir.z > 0 ? 1 : 0);
    vec3 tDelta = abs(invDir);

    vec3 pInit = clamp(p0 + localDir * 1e-4, vec3(0.0), boxMax - 1e-4);
    ivec3 v = clamp(ivec3(floor(pInit)), ivec3(0), ivec3(dims) - 1);
    vec3 tMax = (vec3(v + step01) - p0) * invDir;

    uvec3 macroDims = (dims + 7u) >> 3u;
    uint macroBase = chunk.dimsMacro.w;
    uint palBase = chunk.meta.x * 256u;

    ivec3 cachedMacro = ivec3(-1);
    uint macroVal = 0u;
    ivec3 cachedBrick = ivec3(-1);
    uvec4 curBrick = uvec4(0u);

    for (uint iter = 0u; iter < maxSteps; ++iter) {
        if (any(lessThan(v, ivec3(0))) || any(greaterThanEqual(uvec3(v), dims))) break;

        ivec3 bc = v >> 2;
        if (any(notEqual(bc, cachedBrick))) {
            ivec3 mc = bc >> 1;
            if (any(notEqual(mc, cachedMacro))) {
                cachedMacro = mc;
                uint mIdx = macroBase + uint(mc.x) + macroDims.x * (uint(mc.y) + macroDims.y * uint(mc.z));
                macroVal = g_macroGrid[mIdx];
            }

            if (macroVal == 0u) {
                cachedBrick = ivec3(-1);
                ivec3 bmin = mc << 3;
                ivec3 nextE = bmin + (step01 << 3);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                v = stepToNextCell(bmin, 7, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }

            if ((macroVal & 0x80000000u) != 0u) {
                if ((macroVal & 0x100u) != 0u) return true;
                cachedBrick = ivec3(-1);
                ivec3 bmin = mc << 3;
                ivec3 nextE = bmin + (step01 << 3);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                v = stepToNextCell(bmin, 7, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }

            uvec3 sub = uvec3(bc & 1);
            uint subIdx = sub.x | (sub.y << 1u) | (sub.z << 2u);
            uint brickRef = g_subBrickRefs[(macroVal & 0x3FFFFFFFu) * 8u + subIdx];
            bool brickHasData = false;
            if (brickRef != 0u) {
                curBrick = g_bricks[brickRef - 1u].data;
                brickHasData = ((curBrick.w & 1u) != 0u);
            }
            if (!brickHasData) {
                cachedBrick = ivec3(-1);
                ivec3 bmin = bc << 2;
                ivec3 nextE = bmin + (step01 << 2);
                vec3 te = (vec3(nextE) - p0) * invDir;
                int ax = 0; float tNext = te.x;
                if (te.y < tNext) { tNext = te.y; ax = 1; }
                if (te.z < tNext) { tNext = te.z; ax = 2; }
                if (tNext > tRelMax) break;
                tRel = max(tRel, tNext);
                v = stepToNextCell(bmin, 3, stepDir, ax, nextE, p0, localDir, tNext);
                tMax = (vec3(v + step01) - p0) * invDir;
                continue;
            }
            cachedBrick = bc;
        }

        uvec3 lv = uvec3(v & 3);
        uint bitIdx = lv.x + 4u * (lv.y + 4u * lv.z);
        bool solid = ((bitIdx < 32u) ? (curBrick.x & (1u << bitIdx)) : (curBrick.y & (1u << (bitIdx - 32u)))) != 0u;
        if (solid) {
            if ((curBrick.w & 3u) != 3u) return true;
            uint colIdx = 0u;
            if ((curBrick.z & 0x80000000u) != 0u) {
                colIdx = curBrick.z & 0xFFu;
            } else {
                uint word = g_brickColors[curBrick.z * 16u + (bitIdx >> 2u)];
                colIdx = (word >> ((bitIdx & 3u) * 8u)) & 0xFFu;
            }
            if (colIdx != 0u && g_materials[palBase + colIdx].albedoAlpha.a >= 0.99) return true;
        }

        int ax = 0; float tNext = tMax.x;
        if (tMax.y < tNext) { tNext = tMax.y; ax = 1; }
        if (tMax.z < tNext) { tNext = tMax.z; ax = 2; }
        if (tNext > tRelMax) break;
        tRel = max(tRel, tNext);
        if (ax == 0)      { v.x += stepDir.x; tMax.x += tDelta.x; }
        else if (ax == 1) { v.y += stepDir.y; tMax.y += tDelta.y; }
        else              { v.z += stepDir.z; tMax.z += tDelta.z; }
    }
    return false;
}

bool traceWorldBvh(
    vec3 origin,
    vec3 dir,
    float maxT,
    uint maxChunkSteps,
    out float outT,
    out vec3 outNormal,
    out uint outPalCol)
{
    outT = maxT;
    outNormal = vec3(0.0, 1.0, 0.0);
    outPalCol = 0u;

    uint nodeCount = floatBitsToUint(miscParams.y);
    if (nodeCount == 0u) return false;

    vec3 invDir = safeInvDir(dir);
    float rootT = 0.0;
    GpuBvhNode root = g_bvh[0];
    if (!intersectAabb(origin, invDir, root.minFirst.xyz, root.maxCount.xyz, maxT, rootT)) {
        return false;
    }

    uint stackNode[16];
    float stackT[16];
    int sp = 0;
    uint nodeIdx = 0u;
    float nodeT = rootT;
    bool hitAny = false;
    float bestT = maxT;

    for (uint guard = 0u; guard < 192u; ++guard) {
        if (nodeT >= bestT) {
            if (sp <= 0) break;
            --sp;
            nodeIdx = stackNode[sp];
            nodeT = stackT[sp];
            continue;
        }
        GpuBvhNode node = g_bvh[nodeIdx];
        uint rightOrFirst = floatBitsToUint(node.minFirst.w);
        uint cnt = floatBitsToUint(node.maxCount.w);

        if (cnt > 0u) {
            for (uint i = 0u; i < cnt; ++i) {
                GpuChunk c = g_chunks[rightOrFirst + i];
                if ((c.meta.z & 9u) != 9u) continue;
                float ht = 0.0;
                vec3 lnorm = vec3(0.0);
                uint colIdx = 0u;
                vec3 lpos = vec3(0.0);
                if (traceChunkExact(c, origin, dir, bestT, true, maxChunkSteps, ht, lnorm, colIdx, lpos)) {
                    if (ht < bestT) {
                        bestT = ht;
                        hitAny = true;
                        outT = ht;
                        outNormal = rotateQuat(c.rot, lnorm);
                        outPalCol = c.meta.x * 256u + colIdx;
                    }
                }
            }
            if (sp <= 0) break;
            --sp;
            nodeIdx = stackNode[sp];
            nodeT = stackT[sp];
        } else {
            uint leftIdx = nodeIdx + 1u;
            uint rightIdx = rightOrFirst;
            float tL = 0.0, tR = 0.0;
            bool hitL = intersectAabb(origin, invDir, g_bvh[leftIdx].minFirst.xyz, g_bvh[leftIdx].maxCount.xyz, bestT, tL);
            bool hitR = intersectAabb(origin, invDir, g_bvh[rightIdx].minFirst.xyz, g_bvh[rightIdx].maxCount.xyz, bestT, tR);
            if (hitL && hitR) {
                if (tL <= tR) {
                    if (sp < 16) { stackNode[sp] = rightIdx; stackT[sp] = tR; sp++; }
                    nodeIdx = leftIdx;
                    nodeT = tL;
                } else {
                    if (sp < 16) { stackNode[sp] = leftIdx; stackT[sp] = tL; sp++; }
                    nodeIdx = rightIdx;
                    nodeT = tR;
                }
            } else if (hitL) {
                nodeIdx = leftIdx;
                nodeT = tL;
            } else if (hitR) {
                nodeIdx = rightIdx;
                nodeT = tR;
            } else {
                if (sp <= 0) break;
                --sp;
                nodeIdx = stackNode[sp];
                nodeT = stackT[sp];
            }
        }
    }
    return hitAny;
}

bool traceWorldBvhAnyHit(
    vec3 origin,
    vec3 dir,
    float maxT,
    uint maxChunkSteps)
{
    uint nodeCount = floatBitsToUint(miscParams.y);
    if (nodeCount == 0u) return false;

    vec3 invDir = safeInvDir(dir);
    float rootT = 0.0;
    GpuBvhNode root = g_bvh[0];
    if (!intersectAabb(origin, invDir, root.minFirst.xyz, root.maxCount.xyz, maxT, rootT)) {
        return false;
    }

    uint stack[16];
    int sp = 0;
    uint nodeIdx = 0u;

    for (uint guard = 0u; guard < 192u; ++guard) {
        GpuBvhNode node = g_bvh[nodeIdx];
        uint rightOrFirst = floatBitsToUint(node.minFirst.w);
        uint cnt = floatBitsToUint(node.maxCount.w);

        if (cnt > 0u) {
            for (uint i = 0u; i < cnt; ++i) {
                GpuChunk c = g_chunks[rightOrFirst + i];
                if ((c.meta.z & 9u) != 9u) continue;
                if (traceChunkAnyHit(c, origin, dir, maxT, maxChunkSteps)) {
                    return true;
                }
            }
            if (sp <= 0) break;
            nodeIdx = stack[--sp];
        } else {
            uint leftIdx = nodeIdx + 1u;
            uint rightIdx = rightOrFirst;
            float tL = 0.0, tR = 0.0;
            bool hitL = intersectAabb(origin, invDir, g_bvh[leftIdx].minFirst.xyz, g_bvh[leftIdx].maxCount.xyz, maxT, tL);
            bool hitR = intersectAabb(origin, invDir, g_bvh[rightIdx].minFirst.xyz, g_bvh[rightIdx].maxCount.xyz, maxT, tR);
            if (hitL && hitR) {
                if (tL <= tR) {
                    if (sp < 16) stack[sp++] = rightIdx;
                    nodeIdx = leftIdx;
                } else {
                    if (sp < 16) stack[sp++] = leftIdx;
                    nodeIdx = rightIdx;
                }
            } else if (hitL) {
                nodeIdx = leftIdx;
            } else if (hitR) {
                nodeIdx = rightIdx;
            } else {
                if (sp <= 0) break;
                nodeIdx = stack[--sp];
            }
        }
    }
    return false;
}
