#version 440

// The body of the Flat wave (wave_body.vert places it): the flat fill, the
// rim along the crest, the base line on the long slope and the sand specks
// under the skin. One pass, a few sums per pixel and no loop over specks:
// each pixel looks at the specks of its own cell and of the one before.
// Edges are antialiased over one pixel, as the canvas did.

layout(location = 0) in vec2 vPos;
layout(location = 1) in float vSurf;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 area;
    float reach;
    float lean;
    float wide;
    float lineEnd;
    float speckN;
    float seed;
    vec4 cap;
    vec4 h0;
    vec4 h1;
    vec4 h2;
    vec4 h3;
    vec4 h4;
    vec4 h5;
    vec4 base;
    vec4 rim;
    vec4 line;
    vec4 speck;
} ubuf;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float column(float k) {
    k = clamp(k, 0.0, 23.0);
    float g = floor(k / 4.0), c = k - 4.0 * g;
    vec4 v = g < 0.5 ? ubuf.h0 : g < 1.5 ? ubuf.h1 : g < 2.5 ? ubuf.h2 : g < 3.5 ? ubuf.h3 : g < 4.5 ? ubuf.h4 : ubuf.h5;
    return c < 0.5 ? v.x : c < 1.5 ? v.y : c < 2.5 ? v.z : v.w;
}

// Same curve as wave_body.vert and WaveScene._heightAt
float heightAt(float u) {
    float p = clamp(u * 24.0 - 0.5, 0.0, 23.0), i = floor(p), f = p - i;
    float a = column(i - 1.0), b = column(i), c = column(i + 1.0), d = column(i + 2.0);
    return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)));
}

// Surface y at x px: undo the lean by a few fixed-point steps (the shear is
// small next to the width, so three are enough), as WaveScene._surface does
float surfaceAt(float x) {
    float hd = ubuf.area.y * ubuf.reach, u = x / ubuf.area.x;
    for (int k = 0; k < 3; k++)
        u = (x - ubuf.lean * heightAt(u) * hd) / ubuf.area.x;
    return ubuf.area.y - heightAt(u) * hd;
}

// Share of a pixel `px` high, `d` below the middle of a band `w` thick
float band(float d, float w, float px) {
    return clamp((min(d + px * 0.5, w * 0.5) - max(d - px * 0.5, -w * 0.5)) / px, 0.0, 1.0);
}

void main() {
    vec2 p = vPos;
    // One pixel in scene units, and the slope of the surface in this cell
    float px = max(abs(dFdy(p.y)), 1e-3);
    float dx = dFdx(p.x);
    float slope = abs(dx) > 1e-6 ? dFdx(vSurf) / dx : 0.0;
    float k = sqrt(1.0 + slope * slope);
    // Distance under the surface, across it
    float dist = (p.y - vSurf) / k;
    float a = clamp(dist / px + 0.5, 0.0, 1.0);
    if (a <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    // Rim: the inner half of a 6 px stroke, thicker while the wave is squashed
    float w = ubuf.wide;
    vec3 c = mix(ubuf.base.rgb, ubuf.rim.rgb, clamp((3.0 * w - dist) / px + 0.5, 0.0, 1.0));
    // The base line, 1 px just under the rim, on the long slope only
    if (p.x < ubuf.lineEnd)
        c = mix(c, ubuf.line.rgb, band((p.y - vSurf - 3.0 * w - 0.5) / k, 1.0, px));

    // Specks: one in each cell of the width, 2 or 3 px, at a seeded depth
    // under the skin, out of the caption band
    vec2 ip = floor(p);
    float cw = ubuf.area.x / ubuf.speckN, ci = floor(p.x / cw);
    for (int j = 0; j < 2; j++) {
        float i = ci - float(j);
        if (i < 0.0 || i >= ubuf.speckN)
            continue;
        float x = floor((i + hash(vec2(i, ubuf.seed))) * cw + 0.5);
        float size = hash(vec2(i, ubuf.seed + 3.1)) < 0.7 ? 2.0 : 3.0;
        if (ip.x < x || ip.x >= x + size)
            continue;
        float d = hash(vec2(i, ubuf.seed + 1.3)) * hash(vec2(i, ubuf.seed + 2.7)) * 0.36;
        float y = floor(surfaceAt(x) + 6.0 + d * ubuf.area.y * ubuf.reach * w + 0.5);
        if (ip.y < y || ip.y >= y + size || y + size > ubuf.area.y)
            continue;
        if (y + size > ubuf.cap.z - 6.0 && x + size > ubuf.cap.x - 6.0 && x < ubuf.cap.y + 6.0)
            continue;
        c = hash(vec2(i, ubuf.seed + 4.9)) < 0.55 ? ubuf.speck.rgb : ubuf.line.rgb;
    }

    a *= ubuf.qt_Opacity;
    fragColor = vec4(c * a, a);
}
