#version 440

// The loose grains of the Island pour, placed on the GPU: the item holds a
// GridMesh of 4 columns a grain and one row, and this shader moves each
// grain's columns to its square. Columns 1 and 2 are its left and right
// sides; columns 0 and 3 fold onto a corner of them, so the cells between
// two grains have no area and are never shaded. A grain not in the air folds
// to one point. The CPU sends a few numbers a frame, however many grains.
// Same motion as before in PourScene (constants of PourMotion.js copied
// below, keep them in step):
//   0..259    fall from the sheet, spreading as they go
//   260..429  thrown up where the thread lands
//   430..579  swept back up to the sheet after Stop, swirling

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec4 vColor;
layout(location = 1) out vec3 vAt;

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

out gl_PerVertex { vec4 gl_Position; };

const float OPEN_S = 0.28;
const float POUR_S = 3.4;
const float GRAVITY = 8000.0;
const float SPEED = 260.0;
const float FALLING = 260.0;
const float THROWN = 170.0;
const float RISING = 150.0;
const float COLS = 4.0 * (FALLING + THROWN + RISING);

float rnd(float i) {
    return fract(sin(i * 127.1 + 311.7) * 43758.5453);
}

float smooth01(float v) {
    v = clamp(v, 0.0, 1.0);
    return v * v * (3.0 - 2.0 * v);
}

float duneH(float x, float u) {
    if (u <= 0.0)
        return 0.0;
    float w = 44.0 + 800.0 * pow(u, 0.75);
    float a = 112.0 * pow(u, 0.45) * (1.0 - 0.18 * u);
    float b = 40.0 * smooth01((u - 0.2) / 0.8);
    float z = (x - ubuf.cx) / w;
    float rip = 1.0 + 0.16 * sin(x * 0.0041) + 0.07 * sin(x * 0.0113);
    return a * exp(-z * z) + b * rip;
}

void main() {
    float col = floor(qt_MultiTexCoord0.x * COLS + 0.5);
    float g = floor(col / 4.0), k = col - 4.0 * g;
    bool low = qt_MultiTexCoord0.y > 0.5;
    float t = ubuf.t, s = ubuf.s, from = OPEN_S;
    float yG = ubuf.sceneH - duneH(ubuf.cx, ubuf.heap);
    vec2 at = vec2(0.0);
    bool live = false;
    float i = g;

    if (g < FALLING) {
        float tau = t - from - rnd(i + 300.0) * POUR_S;
        at = vec2(ubuf.cx + (rnd(i + 500.0) - 0.5) * 80.0 * tau, ubuf.yF + SPEED * tau + 0.5 * GRAVITY * tau * tau);
        live = s <= 0.0 && tau > 0.0 && at.y < yG;
    } else if (g < FALLING + THROWN) {
        i = g - FALLING;
        float tau = t - from - ubuf.fall - rnd(i + 900.0) * POUR_S * 0.94;
        at = vec2(ubuf.cx + (rnd(i + 1300.0) - 0.5) * 2.0 * (70.0 + 300.0 * rnd(i + 1700.0)) * tau,
                  yG - (170.0 + 380.0 * rnd(i + 2100.0)) * tau + 1300.0 * tau * tau);
        live = s <= 0.0 && tau > 0.0 && at.y < ubuf.sceneH - duneH(at.x, ubuf.heap) + 2.0;
    } else if (g < FALLING + THROWN + RISING) {
        i = g - FALLING - THROWN;
        float q = (s - rnd(i + 31.0) * 0.55) / 0.5;
        float x0 = ubuf.cx + (rnd(i + 61.0) - 0.5) * 800.0, y0 = ubuf.sceneH - 20.0 - 70.0 * rnd(i + 91.0);
        float swirl = 70.0 * q * (1.0 - q) * sin(q * 10.0 + rnd(i + 71.0) * 6.283);
        at = vec2(x0 + (ubuf.cx - x0) * (1.0 - pow(1.0 - clamp(q, 0.0, 1.0), 2.4)) + swirl, y0 + (ubuf.yF - y0) * q * q);
        live = s > 0.0 && s < 1.2 && q > 0.0 && q < 1.0;
    }

    if (!live) {
        gl_Position = vec4(-2.0, -2.0, 0.0, 1.0);
        vColor = vec4(0.0);
        vAt = vec3(0.0);
        return;
    }

    float d = 2.5 + rnd(i + 77.0) * 2.5, h = d * 0.5 + 0.5;
    // Columns 0 and 3 sit on the lower left and the upper right corner
    vec2 off = k < 0.5 ? vec2(-h, h) : k < 1.5 ? vec2(-h, low ? h : -h) : k < 2.5 ? vec2(h, low ? h : -h) : vec2(h, -h);
    float m = mod(i, 3.0);
    vec3 c = m < 0.5 ? ubuf.shade.rgb : m < 1.5 ? ubuf.base.rgb : ubuf.light.rgb;
    // One grain in five catches the light now and then
    float tw = step(0.8, rnd(i + 2500.0)) * pow(max(0.0, sin(ubuf.breath * 14.0 + rnd(i + 2600.0) * 40.0)), 6.0);
    c = mix(c, ubuf.glow.rgb, 0.8 * tw);
    vColor = vec4(c, 1.0);
    vAt = vec3(off, d * 0.5);
    gl_Position = ubuf.qt_Matrix * vec4(at + off, 0.0, 1.0);
}
