// OpenGL ES vertex-friendly view of GpuChunk (five RGBA32UI texels).
layout(binding = 8) uniform highp usamplerBuffer g_chunkBufferTex;

GpuChunk fetchGpuChunk(uint index) {
    int base = int(index * 5u);
    return GpuChunk(
        uintBitsToFloat(texelFetch(g_chunkBufferTex, base + 0)),
        uintBitsToFloat(texelFetch(g_chunkBufferTex, base + 1)),
        uintBitsToFloat(texelFetch(g_chunkBufferTex, base + 2)),
        texelFetch(g_chunkBufferTex, base + 3),
        texelFetch(g_chunkBufferTex, base + 4)
    );
}
