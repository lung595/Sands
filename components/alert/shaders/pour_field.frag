#version 440

// The Island pour on the GPU, all but the loose grains (pour_grains.vert):
// the dune, the thread of sand from the Island to the dune, the thread that
// climbs back after Stop and the warm glow where the sand lands. One pass, a
// few sums per pixel and no loop over grains. Drawn by two items of the
// scene: a column under the Island and a band at the bottom, so the rest of
// the screen is never shaded. The motion is the one of PourMotion.js
// (constants copied below, keep them in step), on the scene's clock.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;   // this item's place in the scene, px
    vec2 area;     // this item's size, px
    float t;       // seconds since the ring
    float s;       // seconds since Stop, negative before
    float heap;    // sand on the floor, 0..1
    float breath;  // slow clock of the idle life (ripples, glints, glow)
    float cx;      // middle of the Island
    float yF;      // bottom edge of the open sheet
    float sceneH;  // height of the screen
    float fall;    // seconds from the sheet to the floor
    vec4 deep;     // the four sand tints, darkest first
    vec4 shade;
    vec4 base;
    vec4 light;
    vec4 glow;     // warm light where the sand lands
} ubuf;

// PourMotion.js
const float OPEN_S = 0.28;
const float POUR_S = 3.4;
const float GRAVITY = 8000.0;
const float SPEED = 260.0;

float smooth01(float v) {
    v = clamp(v, 0.0, 1.0);
    return v * v * (3.0 - 2.0 * v);
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float fallT(float y) {
    return y <= 0.0 ? 0.0 : (-SPEED + sqrt(SPEED * SPEED + 2.0 * GRAVITY * y)) / GRAVITY;
}

float riseT(float y) {
    return y <= 0.0 ? 0.0 : (-900.0 + sqrt(810000.0 + 18000.0 * y)) / 9000.0;
}

// PourMotion.duneH, with a slow breath on the ripples and the height
float duneH(float x, float u, int layer, float br) {
    if (u <= 0.0)
        return 0.0;
    float L = float(layer);
    float w = 44.0 + 800.0 * pow(u, 0.75);
    float a = 112.0 * pow(u, 0.45) * (1.0 - 0.18 * u);
    float b = 40.0 * smooth01((u - 0.2) / 0.8);
    float off = layer == 0 ? 0.0 : layer == 1 ? 130.0 : -210.0;
    float z = (x - ubuf.cx - off * u) / w;
    float rip = 1.0 + 0.16 * sin(x * 0.0041 + L * 2.1 + br * (0.3 + 0.1 * L)) + 0.07 * sin(x * 0.0113 + L - br * 0.45);
    float k = layer == 0 ? 1.0 : layer == 1 ? 0.8 : 0.56;
    return k * (a * exp(-z * z) * (1.0 + 0.012 * sin(br * 1.1 + L * 1.7)) + b * rip);
}

// Paints `c` over the premultiplied `acc` with coverage `a`
vec4 over(vec4 acc, vec3 c, float a) {
    return vec4(c * a, a) + acc * (1.0 - a);
}

// A thread of sand `w` px wide round `mid`: lit along its middle, a glint here and there
vec4 thread(vec4 acc, vec2 p, float mid, float w, float e) {
    float d = abs(p.x - mid), a = clamp(w * 0.5 - d + 0.5, 0.0, 1.0);
    if (a <= 0.0)
        return acc;
    float n = d / max(1.0, w * 0.5);
    vec3 c = mix(ubuf.base.rgb, ubuf.light.rgb, 0.45 * (1.0 - n * n));
    float g = step(0.93, hash(vec2(floor(p.y / 3.0), floor(e * 40.0))));
    c = mix(c, ubuf.glow.rgb, 0.6 * g);
    return over(acc, c, a);
}

void main() {
    vec2 p = ubuf.origin + qt_TexCoord0 * ubuf.area;
    float H = ubuf.sceneH, s = ubuf.s, t = ubuf.t, br = ubuf.breath;
    float yG = H - duneH(ubuf.cx, ubuf.heap, 0, 0.0);
    vec4 acc = vec4(0.0);

    // The dune: three ridges, back to front, each lit along its crest and
    // darker deeper down; specks of the light and the deep tint, a few of them
    // catching the light now and then
    if (ubuf.heap > 0.0 && p.y > H - 200.0) {
        float inside = 0.0;
        for (int l = 0; l < 3; l++) {
            float top = H - duneH(p.x, ubuf.heap, l, br);
            float a = clamp(p.y - top + 0.5, 0.0, 1.0);
            if (a > 0.0) {
                vec3 c = l == 0 ? ubuf.base.rgb : l == 1 ? ubuf.shade.rgb : ubuf.deep.rgb;
                float depth = p.y - top;
                c = mix(c, ubuf.light.rgb, 0.4 * exp(-depth / 2.5));
                c = mix(c, ubuf.deep.rgb, 0.22 * smooth01(depth / 140.0));
                acc = over(acc, c, a);
                inside = max(inside, a);
            }
        }
        if (inside > 0.0) {
            vec2 cell = floor(p / 2.0);
            float h = hash(cell);
            if (h > 0.982)
                acc.rgb = mix(acc.rgb, (h > 0.994 ? ubuf.light.rgb : ubuf.deep.rgb) * acc.a, 0.35);
            float k = hash(cell + 17.0);
            if (k > 0.996) {
                float tw = pow(max(0.0, sin(br * (1.5 + 3.0 * k) + k * 97.0)), 12.0);
                acc.rgb += ubuf.glow.rgb * tw * 0.8 * inside;
            }
        }
    }

    // The thread down: wide at the sheet, drawn thin by its own speed, breaking up at the end
    float from = OPEN_S;
    if (t > from && s <= 0.0 && p.y >= ubuf.yF && p.y <= yG + 4.0 && abs(p.x - ubuf.cx) < 40.0) {
        float tau = fallT(p.y - ubuf.yF), e = t - tau, x = (e - from) / POUR_S;
        if (x >= 0.0 && x <= 1.0 && !(x > 0.86 && sin(e * 75.0) < 0.2)) {
            float env = min(1.0, x / 0.04) * pow(1.0 - x, 0.4);
            float w = max(2.6, 15.0 * env * sqrt(SPEED / (SPEED + GRAVITY * tau)) * (1.0 + 0.1 * sin(e * 61.0)));
            acc = thread(acc, p, ubuf.cx + 1.8 * sin(e * 21.0) * min(1.0, tau * 4.0), w, e);
        }
    }

    // Stop: the thread climbs back, turning round itself as it goes
    if (s > 0.0 && s < 1.2 && p.y >= ubuf.yF && p.y <= yG && abs(p.x - ubuf.cx) < 40.0) {
        float tau = riseT(yG - p.y), x = (s - tau) / 0.6;
        if (x >= 0.0 && x <= 1.0) {
            float up = clamp((yG - p.y) / max(1.0, yG - ubuf.yF), 0.0, 1.0);
            float swirl = (1.8 + 9.0 * sin(3.14159 * up)) * sin(p.y * 0.035 - s * 17.0);
            float w = max(2.6, 11.0 * (1.0 - 0.6 * x) * sqrt(900.0 / (900.0 + 9000.0 * tau)) + 1.5);
            acc = thread(acc, p, ubuf.cx + swirl, w, s - tau);
        }
    }

    // The glow where the sand lands: bright while it pours, a slow ember on
    // the heap while it waits, a last flare as it leaves
    float tl = t - from - ubuf.fall;
    float lit = s <= 0.0 ? smooth01(tl / 0.25) * (1.0 - 0.75 * smooth01((tl / POUR_S - 0.8) / 0.4)) * (0.9 + 0.1 * sin(br * 1.4)) : (0.25 + 0.5 * smooth01(s / 0.1)) * (1.0 - smooth01(s / 0.7));
    if (lit > 0.0) {
        vec2 q = (p - vec2(ubuf.cx, yG)) / vec2(190.0, 80.0);
        float g = lit * 0.42 * exp(-2.2 * dot(q, q));
        acc.rgb += ubuf.glow.rgb * g;
        acc.a += g * (1.0 - acc.a);
    }

    fragColor = acc * ubuf.qt_Opacity;
}
