#version 440

// A grain of pour_grains.vert: a square with a soft one-pixel edge

layout(location = 0) in vec4 vColor;
layout(location = 1) in vec3 vAt;   // offset from the grain's middle, px; half its side
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float s;
    float heap;
    float breath;
    float cx;
    float yF;
    float sceneH;
    float fall;
    vec4 shade;
    vec4 base;
    vec4 light;
    vec4 glow;
} ubuf;

void main() {
    vec2 e = clamp(vAt.z - abs(vAt.xy) + 0.5, 0.0, 1.0);
    float a = e.x * e.y * ubuf.qt_Opacity;
    fragColor = vec4(vColor.rgb * a, a);
}
