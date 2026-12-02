#version 450 core

uniform vec2 uViewportSize;

layout(location = 0) in vec2 inPos;
layout(location = 1) in vec2 inUv;
layout(location = 2) in vec4 inColor;
layout(location = 3) in vec2 inLocalPos;
layout(location = 4) in vec2 inRectSize;
layout(location = 5) in vec2 inParams;
layout(location = 6) in int  inMode;

out vec2 vUv;
out vec4 vColor;
out vec2 vLocalPos;
flat out vec2 vRectSize;
flat out vec2 vParams;
flat out int  vMode;

void main() {
    vec2 ndc = vec2(
        (inPos.x / uViewportSize.x) * 2.0 - 1.0,
        1.0 - (inPos.y / uViewportSize.y) * 2.0
    );
    gl_Position = vec4(ndc, 0.0, 1.0);
    vUv = inUv;
    vColor = inColor;
    vLocalPos = inLocalPos;
    vRectSize = inRectSize;
    vParams = inParams;
    vMode = inMode;
}
