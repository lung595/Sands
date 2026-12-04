#version 440

// The body of the Flat wave on the GPU: the item holds a GridMesh of one row
// and one column a point of the outline, and this shader lifts the top of
// each column to the wave. The heights are the 24 columns of the current
// step (DuneMotion.heights), joined by the same Catmull-Rom curve as before,
// and each point is pushed toward the crest by its height times the lean (one
// shear step). The bottom of each column stays on the floor, so the cells
// stand straight and the surface height varies with x only inside a cell;
// the fragment shader reads it back from vSurf. The top is lifted 3 px more
// so the antialiased edge has room.

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 vPos;
layout(location = 1) out float vSurf;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 area;      // the scene's size, px
    float reach;    // share of the height the posed crest reaches
    float lean;     // shear toward the crest side, per px of height
    float wide;     // rim and specks spread while the wave is squashed
    float lineEnd;  // the base line stops here, px
    float speckN;   // number of specks across the width
    float seed;     // run seed, kept small for the hash
    vec4 cap;       // caption box: left, right, top
    vec4 h0;        // the 24 column heights, four a vector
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

out gl_PerVertex { vec4 gl_Position; };

// Height of column k (clamped to 0..23)
float column(float k) {
    k = clamp(k, 0.0, 23.0);
    float g = floor(k / 4.0), c = k - 4.0 * g;
    vec4 v = g < 0.5 ? ubuf.h0 : g < 1.5 ? ubuf.h1 : g < 2.5 ? ubuf.h2 : g < 3.5 ? ubuf.h3 : g < 4.5 ? ubuf.h4 : ubuf.h5;
    return c < 0.5 ? v.x : c < 1.5 ? v.y : c < 2.5 ? v.z : v.w;
}

// WaveScene._heightAt: a smooth curve through the column centres, flat past
// the first and the last one (keep the two in step)
float heightAt(float u) {
    float p = clamp(u * 24.0 - 0.5, 0.0, 23.0), i = floor(p), f = p - i;
    float a = column(i - 1.0), b = column(i), c = column(i + 1.0), d = column(i + 2.0);
    return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)));
}

void main() {
    // The outline spans -0.2 .. 1.2 of the width, so the lean never opens a gap
    // at an edge; the item clips what falls outside
    float u = -0.2 + 1.4 * qt_MultiTexCoord0.x;
    float h = heightAt(u) * ubuf.area.y * ubuf.reach;
    float x = u * ubuf.area.x + ubuf.lean * h;
    vSurf = ubuf.area.y - h;
    vPos = vec2(x, qt_MultiTexCoord0.y > 0.5 ? ubuf.area.y : vSurf - 3.0);
    gl_Position = ubuf.qt_Matrix * vec4(vPos, 0.0, 1.0);
}
