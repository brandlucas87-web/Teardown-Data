#version 450 core

uniform vec2 uViewportSize;
layout(binding = 0) uniform sampler2D uTex;

in vec2 vUv;
in vec4 vColor;
in vec2 vLocalPos;
flat in vec2 vRectSize;
flat in vec2 vParams;
flat in int  vMode;

layout(location = 0) out vec4 outColor;

float sdRoundedBox(vec2 p, vec2 halfSize, float radius) {
    float r = min(radius, min(halfSize.x, halfSize.y));
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    // 0: solid, 1: premul rgba tex, 2: r8 glyph,
    // 3: rounded rect fill, 4: rounded rect outline,
    // 5: circle fill, 6: circle outline,
    // 7: premul rgba tex masked by rounded rect,
    // 8: blurred backdrop masked by rounded rect
    if (vMode == 0) {
        outColor = vec4(vColor.rgb * vColor.a, vColor.a);
        return;
    }
    if (vMode == 1) {
        vec4 tex = texture(uTex, vUv);
        outColor = tex * vec4(vec3(vColor.rgb * vColor.a), vColor.a);
        return;
    }
    if (vMode == 2) {
        float cov = texture(uTex, vUv).r;
        float a = cov * vColor.a;
        outColor = vec4(vColor.rgb * a, a);
        return;
    }

    vec2 halfSize = vRectSize * 0.5;
    vec2 p = vLocalPos - halfSize;
    float aa = max(length(fwidth(vLocalPos)) * 0.70710678, 0.001);

    if (vMode == 3) {
        float dist = sdRoundedBox(p, halfSize, max(0.0, vParams.x));
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        float a = vColor.a * mask;
        outColor = vec4(vColor.rgb * a, a);
        return;
    }
    if (vMode == 4) {
        float halfT = vParams.y * 0.5;
        vec2 midHalf = max(halfSize - halfT, vec2(0.0));
        float midRad = max(0.0, vParams.x - halfT);
        float dist = abs(sdRoundedBox(p, midHalf, midRad)) - halfT;
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        float a = vColor.a * mask;
        outColor = vec4(vColor.rgb * a, a);
        return;
    }
    if (vMode == 5) {
        float dist = length(p) - vParams.x;
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        float a = vColor.a * mask;
        outColor = vec4(vColor.rgb * a, a);
        return;
    }
    if (vMode == 6) {
        float halfT = vParams.y * 0.5;
        float dist = abs(length(p) - vParams.x) - halfT;
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        float a = vColor.a * mask;
        outColor = vec4(vColor.rgb * a, a);
        return;
    }
    if (vMode == 7) {
        float dist = sdRoundedBox(p, halfSize, max(0.0, vParams.x));
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        vec4 tex = texture(uTex, vUv);
        outColor = tex * vec4(vec3(vColor.rgb * vColor.a), vColor.a) * mask;
        return;
    }
    if (vMode == 8) {
        float dist = sdRoundedBox(p, halfSize, max(0.0, vParams.x));
        float mask = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, dist);
        vec2 screenUv = gl_FragCoord.xy / uViewportSize;
        vec3 blurRgb = texture(uTex, screenUv).rgb;
        float a = vColor.a * mask;
        outColor = vec4(blurRgb * vColor.rgb * a, a);
        return;
    }

    outColor = vec4(0.0);
}
