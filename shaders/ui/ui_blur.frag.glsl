#version 450 core

layout(binding = 0) uniform sampler2D uSrcTex;
uniform vec2 uTexelStep;

in vec2 vUv;

layout(location = 0) out vec4 outColor;

void main() {
    // 9-tap separable Gaussian weights
    const float w0 = 0.22702703;
    const float w1 = 0.19459459;
    const float w2 = 0.12162162;
    const float w3 = 0.05405405;
    const float w4 = 0.01621622;

    vec3 sum = texture(uSrcTex, vUv).rgb * w0;
    sum += (texture(uSrcTex, vUv + uTexelStep * 1.0).rgb +
            texture(uSrcTex, vUv - uTexelStep * 1.0).rgb) * w1;
    sum += (texture(uSrcTex, vUv + uTexelStep * 2.0).rgb +
            texture(uSrcTex, vUv - uTexelStep * 2.0).rgb) * w2;
    sum += (texture(uSrcTex, vUv + uTexelStep * 3.0).rgb +
            texture(uSrcTex, vUv - uTexelStep * 3.0).rgb) * w3;
    sum += (texture(uSrcTex, vUv + uTexelStep * 4.0).rgb +
            texture(uSrcTex, vUv - uTexelStep * 4.0).rgb) * w4;
    outColor = vec4(sum, 1.0);
}
