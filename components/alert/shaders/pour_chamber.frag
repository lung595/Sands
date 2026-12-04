#version 440

// The Island sheet of the pour (PourFace), on the GPU, in one of three ways
// (`mode`): 0 the sheet turning solid towards its foot with the glass chamber
// cut in it; 1 the sand left in the chamber, sharp, `pad` px past the walls
// and the floor too, for PourFace's MultiEffect to blur; 2 the glass in
// white, the mask that cuts the blurred sand. A few sums per pixel; it used
// to be three canvases painted by JS every frame. The numbers come from
// PourChambers.js once a frame, so nothing is drawn again once the scene's
// clock has stopped.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 area;       // the item's size, px
    float mode;      // 0 the sheet, 1 the sand, 2 the mask
    float pad;       // how far the item reaches past the sheet all round, px
    float sheetR;    // its bottom corners
    float fadeA;     // how solid it turns at 70 % of its height
    vec4 island;     // the Island's colour
    float hasGlass;  // 0 while the sheet is too small for a chamber
    vec4 box;        // the chamber: left, top, right, bottom
    vec4 glass;      // the same on the device's pixel grid
    float rr;        // its corner radius
    float px;        // one device pixel
    float mouth;     // the hairline is open that far each side of the drain
    float run;       // how hard the sand runs out or comes back, 0..1
    float neckW;     // the sand in the gap under the chamber
    float dark;      // 1 in a dark theme
    vec4 primary;
    vec4 light;      // the light on the glass and its shade (PourChambers.tones)
    vec4 shade;
    float lh;        // the sand's height, its crater's depth and width (PourChambers.live)
    float kc;
    float wc;
    float specks;    // how many specks in the sand
    vec4 sand0;      // the four sand tints, darkest first
    vec4 sand1;
    vec4 sand2;
    vec4 sand3;
} ubuf;

// PourMotion.rnd
float rnd(float i) {
    return fract(sin(i * 127.1 + 311.7) * 43758.5453);
}

// One value a device pixel for the frost
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Signed distance to the chamber's outline `d` px inside the glass, negative
// inside. Superellipse corners |u|^3 + |v|^3 = 1 of radius k = 1.42 r: as tight
// in the corner as a circle of radius r and no kink where the edges start.
// Near the curve its implicit value over its gradient is the distance.
float outline(vec2 p, float d) {
    vec2 lo = ubuf.glass.xy + d, hi = ubuf.glass.zw - d, hs = (hi - lo) * 0.5;
    float r = max(0.0, min(ubuf.rr - d, min(hs.x, hs.y)));
    float k = r < 1.0 ? r : min(1.42 * r, min(hs.x, hs.y));
    vec2 q = abs(p - (lo + hi) * 0.5) - (hs - k);
    if (q.x <= 0.0 || q.y <= 0.0)
        return max(q.x, q.y) - k;
    if (r < 1.0)
        return length(q) - k;
    return (q.x * q.x * q.x + q.y * q.y * q.y - k * k * k) / (3.0 * length(q * q));
}

// The share of a pixel a fill covers, and a stroke one device pixel wide
float fill(float d) {
    return clamp(0.5 - d / ubuf.px, 0.0, 1.0);
}
float hairline(float d) {
    return clamp(1.0 - abs(d) / ubuf.px, 0.0, 1.0);
}

// Premultiplied `col` at `a` over `dst`
vec4 over(vec4 dst, vec3 col, float a) {
    return vec4(col * a, a) + dst * (1.0 - a);
}

// The top of the sand and its slope: the level, the crater over the drain and a slow wave
float top(float x) {
    float m = (ubuf.box.x + ubuf.box.z) * 0.5, e = (x - m) / ubuf.wc;
    return ubuf.box.w - ubuf.lh * (1.0 - ubuf.kc * exp(-e * e)) - 1.5 * sin(x * 0.05 + 1.0);
}
float slope(float x) {
    float m = (ubuf.box.x + ubuf.box.z) * 0.5, e = (x - m) / ubuf.wc;
    return -2.0 * ubuf.lh * ubuf.kc * exp(-e * e) * e / ubuf.wc - 0.075 * cos(x * 0.05 + 1.0);
}

// The sand: two layers, the lower one darker, with specks. Past the walls
// it goes on at the height it has at the wall and under the floor it goes on
// as the lower layer, so the blur does not fade at the edge of the glass.
vec4 sand(vec2 p) {
    float l = ubuf.box.x, r = ubuf.box.z, b = ubuf.box.w;
    float x = clamp(p.x, l, r), y0 = top(x), y1 = b - (b - y0) * 0.46;
    // Edges a device pixel soft across the surface, not straight down, where the crater is steep
    float s0 = p.x == x ? slope(x) : 0.0;
    float a0 = fill((y0 - p.y) / sqrt(1.0 + s0 * s0));
    float a1 = min(a0, fill((y1 - p.y) / sqrt(1.0 + 0.2116 * s0 * s0)));
    vec4 c = ubuf.sand2 * (a0 - a1) + ubuf.sand1 * a1;
    // One speck in each of `specks` columns, somewhere in the sand under it:
    // a 2 px square at 0.4
    float n = max(1.0, ubuf.specks), cw = (r - l) / n, i0 = floor((p.x - l) / cw);
    for (float j = -1.0; j <= 1.0; j++) {
        float i = i0 + j;
        if (i < 0.0 || i >= n)
            continue;
        float xs = l + (i + rnd(i + 40.0)) * cw;
        vec2 dv = abs(p - vec2(xs + 1.0, b - rnd(i + 900.0) * (b - top(xs)) * 0.94 + 1.0));
        float a = 0.4 * fill(dv.x - 1.0) * fill(dv.y - 1.0);
        c = over(c, mod(i, 3.0) == 0.0 ? ubuf.sand3.rgb : ubuf.sand0.rgb, a * c.a);
    }
    return c;
}

void main() {
    vec2 p = qt_TexCoord0 * ubuf.area - ubuf.pad;
    if (ubuf.mode > 0.5) {
        if (ubuf.hasGlass < 0.5)
            fragColor = vec4(0.0);
        else
            fragColor = (ubuf.mode < 1.5 ? sand(p) : vec4(fill(outline(p, 0.0)))) * ubuf.qt_Opacity;
        return;
    }
    float W = ubuf.area.x, H = ubuf.area.y, R = ubuf.sheetR;

    // The Island's own look at the top, turning solid at 70 % of the height,
    // round at the bottom corners
    vec2 cc = vec2(clamp(p.x, R, W - R), H - R);
    float edge = p.y > H - R ? fill(length(p - cc) - R) : 1.0;
    vec4 o = vec4(ubuf.island.rgb, 1.0) * ubuf.fadeA * clamp(p.y / (0.7 * H), 0.0, 1.0) * edge;

    vec4 bx = ubuf.box;
    if (ubuf.hasGlass > 0.5 && p.y > ubuf.glass.y - 4.0) {
        float ch = bx.w - bx.y, f = clamp((p.y - bx.y) / ch, 0.0, 1.0);
        float in0 = fill(outline(p, 0.0));
        if (in0 > 0.0) {
            // The sheet cut away so the Island shows, a light milky veil, a
            // frost that takes the primary colour towards the floor, a faint
            // grain of single device pixels
            o *= 1.0 - in0;
            float veil = f < 0.45 ? mix(0.056, 0.028, f / 0.45) : mix(0.028, 0.04, (f - 0.45) / 0.55);
            float tint = f < 0.4 ? mix(0.0, 0.052, f / 0.4) : mix(0.052, 0.13, (f - 0.4) / 0.6);
            o = over(o, ubuf.light.rgb, veil * in0);
            o = over(o, ubuf.primary.rgb, tint * in0);
            float g = hash(floor((p - ubuf.glass.xy) / ubuf.px)), dens = ubuf.px * ubuf.px / 150.0;
            if (g < dens)
                o = over(o, g < dens * 0.5 ? ubuf.light.rgb : ubuf.shade.rgb, 0.03 * in0 * ((g < dens * 0.5) == (ubuf.dark > 0.5) ? 1.0 : 0.5));
        }
        // The sand in the gap under the chamber
        float m = (bx.x + bx.z) * 0.5;
        if (ubuf.neckW > 0.0 && p.y > bx.w - 1.0)
            o = over(o, ubuf.sand2.rgb, clamp((ubuf.neckW * 0.5 - abs(p.x - m)) / ubuf.px + 0.5, 0.0, 1.0));
        // A single hairline in the primary colour, strong at the top, its
        // foot brighter while the sand runs or comes back, open over the drain
        float line = hairline(outline(p, ubuf.px * 0.5));
        if (ubuf.mouth > 0.5)
            line *= max(clamp((bx.w - 8.0 - p.y) / ubuf.px + 0.5, 0.0, 1.0), clamp((abs(p.x - m) - ubuf.mouth) / ubuf.px + 0.5, 0.0, 1.0));
        float la = f < 0.35 ? mix(0.9, 0.4, f / 0.35) : mix(0.4, 0.3 + 0.5 * ubuf.run, (f - 0.35) / 0.65);
        o = over(o, ubuf.primary.rgb, la * line);
        // The glint: the corner's own curve a little inside, in the top left
        // corner, fading at both ends
        vec2 gs = vec2(max(26.0, 2.4 * ubuf.rr), max(20.0, 1.8 * ubuf.rr)), gp = p - bx.xy;
        if (gp.x >= 0.0 && gp.y >= 0.0 && gp.x <= gs.x && gp.y <= gs.y) {
            vec2 ab = vec2(gs.x, -gs.y);
            float s = dot(gp - vec2(0.0, gs.y), ab) / dot(ab, ab);
            float ga = max(0.0, 1.0 - abs(s - 0.5) / 0.4) * (ubuf.dark > 0.5 ? 0.6 : 0.9);
            o = over(o, ubuf.light.rgb, ga * hairline(outline(p, 3.0 + ubuf.px * 0.5)));
        }
    }
    fragColor = o * ubuf.qt_Opacity;
}
