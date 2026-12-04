#version 440

// The sand of the Last grains and Wind dunes (GrainsScene, WindScene) on the
// GPU: the outline, the shaded faces, the speckle and the wind's lit ridge,
// from the 24 column heights of the current step. One pass, a few sums per
// pixel and no loop over grains: each speck lives in a cell of its own, so a
// pixel only looks at its cell. The maths are those of the Canvas this
// replaces and of SandTint.js (macro, tone, level): keep them in step.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;   // this item's place in the scene, px
    vec2 area;     // this item's size, px
    vec2 sceneSize; // size of the scene, px
    float reach;   // share of the scene height a height of 1 reaches
    vec4 cap;      // caption box: left, right, top (scene px), margin
    vec4 h0;       // the 24 column heights (DuneMotion.COLUMNS), four by four
    vec4 h1;
    vec4 h2;
    vec4 h3;
    vec4 h4;
    vec4 h5;
    vec4 base;     // Tint.palette: the sand, and the far colours of its shading
    vec4 lit;
    vec4 dark;
    vec4 lim;      // share of lit and dark a tint may take: free, then capped
    vec2 seedOff;  // where the run's seed moves the speckle
    float cell;    // side of a speckle cell, px: one grain per cell
    float ridge;   // opacity of the wind's lit ridge, 0 for none
    float crest;   // the ridge runs from the left edge to this x, px
    float body;    // 1 to draw the sand, 0 for the ridge alone (drawn over the loose grains)
} ubuf;

const int N = 24;

float hAt(int i) {
    vec4 v = i < 4 ? ubuf.h0 : i < 8 ? ubuf.h1 : i < 12 ? ubuf.h2 : i < 16 ? ubuf.h3 : i < 20 ? ubuf.h4 : ubuf.h5;
    // No bit-wise maths or indexed vectors: the GLSL 1.20 build has neither
    int k = i - (i / 4) * 4;
    return k == 0 ? v.x : k == 1 ? v.y : k == 2 ? v.z : v.w;
}

// Height of a column share h as a scene y
float yOf(float h) {
    return ubuf.sceneSize.y - h * ubuf.sceneSize.y * ubuf.reach;
}

// GrainsScene._surface: y at share x of the width, linear between the column centres
float surface(float x) {
    float p = clamp(x * float(N) - 0.5, 0.0, float(N - 1));
    int i = int(floor(p));
    int j = min(N - 1, i + 1);
    float f = p - float(i);
    return yOf(hAt(i) * (1.0 - f) + hAt(j) * f);
}

// The outline the Canvas drew: a quadratic through the column centres, from
// the middle between two columns to the next, then a line to the right edge.
// Returns y and its slope dy/dx at scene x.
vec2 outline(float x) {
    float u = clamp(x / ubuf.sceneSize.x * float(N), 0.0, float(N) - 1e-4);
    int i = int(floor(u));
    float t = u - float(i);
    float c = hAt(i);
    float a = i == 0 ? c : (hAt(i - 1) + c) * 0.5;
    if (i == N - 1) {
        float y = mix(a, c, t);
        return vec2(yOf(y), (yOf(c) - yOf(a)) * float(N) / ubuf.sceneSize.x);
    }
    float b = (c + hAt(i + 1)) * 0.5;
    float y = (1.0 - t) * (1.0 - t) * a + 2.0 * t * (1.0 - t) * c + t * t * b;
    float dy = 2.0 * (1.0 - t) * (c - a) + 2.0 * t * (b - c);
    return vec2(yOf(y), -dy * ubuf.sceneSize.y * ubuf.reach * float(N) / ubuf.sceneSize.x);
}

// SandTint.macro
float macro(float slope, float depth, float foot) {
    float face = clamp(0.2 + slope * 0.9, -1.0, 1.0);
    return clamp(face * exp(-depth * 3.0) - 0.6 * pow(clamp(foot, 0.0, 1.0), 1.5), -1.0, 1.0);
}

// GrainsScene._shade: -1 shaded .. 1 lit, from the local slope, the depth
// under the skin and the share of the way down to the foot
float shade(float x, float y, float extra) {
    float H = ubuf.sceneSize.y, top = surface(x);
    float slope = (top - surface(min(1.0, x + 0.01))) / H / 0.02 / ubuf.reach;
    float depth = max(0.0, y - top) / (H * ubuf.reach), foot = (y - top) / max(1.0, H - top);
    return macro(slope * 0.9, depth, foot) + extra;
}

// SandTint.tone: the base mixed toward lit or dark, held to the caption
// contrast floor when capped
vec3 tone(float v, bool capped) {
    vec2 l = capped ? ubuf.lim.zw : ubuf.lim.xy;
    return v > 0.0 ? mix(ubuf.base.rgb, ubuf.lit.rgb, v * l.x) : mix(ubuf.base.rgb, ubuf.dark.rgb, -v * l.y);
}

// SandTint.level, as the shade of the flat tint it picks (LEVELS)
float level(float v) {
    return v < -0.62 ? -1.0 : v < -0.2 ? -0.45 : v < 0.45 ? 0.0 : 1.0;
}

// GrainsScene._inBand: the caption box and a margin round it
bool inBand(vec2 q) {
    float m = ubuf.cap.w;
    return q.y >= ubuf.cap.z - m && q.x >= ubuf.cap.x - m && q.x <= ubuf.cap.y + m;
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Paints `c` over the premultiplied `acc` with coverage `a`
vec4 over(vec4 acc, vec3 c, float a) {
    return vec4(c * a, a) + acc * (1.0 - a);
}

// Depth rows of the faces, as shares of the way from the skin to the floor:
// the sand is tinted from the shade at the top of its row, so the strata
// follow the skin. A function, not a const array: GLSL ES 1.00 has no array
// constructors
float row(int b) {
    return b == 1 ? 0.03 : b == 2 ? 0.08 : b == 3 ? 0.15 : b == 4 ? 0.25 : b == 5 ? 0.4 : b == 6 ? 0.6 : 0.82;
}

void main() {
    vec2 pc = ubuf.origin + qt_TexCoord0 * ubuf.area;
    vec2 ip = floor(pc);
    float W = ubuf.sceneSize.x, H = ubuf.sceneSize.y, sx = pc.x / W;
    vec4 acc = vec4(0.0);

    // Inside the outline, with a one-pixel soft edge across the slope
    vec2 o = outline(pc.x);
    float a = ubuf.body * clamp((pc.y - o.x) / sqrt(1.0 + o.y * o.y) + 0.5, 0.0, 1.0);
    if (a > 0.0) {
        // Faces: the row this pixel is in, shaded continuously along x
        float top = surface(sx), span = H - top, ry = top;
        for (int b = 1; b < 8; b++)
            if (pc.y >= top + span * row(b))
                ry = top + span * row(b);
        vec3 c = tone(shade(sx, ry, 0.0), inBand(ip));

        // Speckle: one grain of 2 to 4 px per cell, at a seeded place in it,
        // only below the surface; strata come from its noise
        vec2 id = floor(pc / ubuf.cell), k = id + ubuf.seedOff;
        float size = 2.0 + floor(hash(k) * 3.0);
        vec2 g = floor(id * ubuf.cell + vec2(hash(k + 3.1), hash(k + 7.7)) * (ubuf.cell - size));
        if (all(greaterThanEqual(ip, g)) && all(lessThan(ip, g + size)) && g.y >= surface(g.x / W)) {
            float noise = hash(k + 11.3) - 0.5;
            c = tone(level(shade(g.x / W, g.y, noise * 1.1)), inBand(g));
        }
        acc = over(acc, c, a);
    }

    // Wind: a 1 px lit edge along the windward slope up to the crest, out of
    // the caption band
    if (ubuf.ridge > 0.0 && pc.x <= ubuf.crest + 1.0) {
        float y = surface(sx) + 0.5, k = (surface(min(1.0, sx + 1.0 / W)) - surface(sx));
        float r = clamp(1.0 - abs(pc.y - y) / sqrt(1.0 + k * k), 0.0, 1.0) * clamp(ubuf.crest + 1.0 - pc.x, 0.0, 1.0);
        if (r > 0.0 && !inBand(vec2(pc.x, y + 6.0)))
            acc = over(acc, tone(1.0, false), r * ubuf.ridge);
    }

    fragColor = acc * ubuf.qt_Opacity;
}
