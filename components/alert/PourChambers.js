.pragma library
.import "PourMotion.js" as M

// The sand's chamber in the Island sheet: a pane of frosted glass, tinted
// with the primary colour, with the sand blurred behind it. The pixels are
// shaded on the GPU (shaders/pour_chamber.frag); here are the few numbers it
// takes, worked out once a frame. A box is { l, r, t, b, m, rr, g, px, ox,
// oy }: sides, top, bottom, middle, corner radius, gap to the sheet's edge,
// the size of one device pixel and where the sheet sits in the window, so
// hairlines are one device pixel wide and lie on the pixel grid. Everything
// comes from the scene's clock alone, so the frame is still once the sand
// has settled.

// How far the sand is blurred behind the glass: PourFace's MultiEffect blur,
// in sixteenths of its blurMax of 16
var BLUR = 4;

// What moves the chamber now: the sand's height `lh` and its crater over the
// drain, how hard the sand runs out (`flow`, 0..1) or comes back after Stop
// (`back`), and `neck`, the width of the sand in the gap under the chamber.
// The crater and the specks were drawn for a chamber 628 px wide: `wide` is
// the share of that width this one has, and they follow it.
function live(scene, b) {
    const st = scene.st, ch = b.b - b.t, tau = scene.t - st.from, wide = (b.r - b.l) / 628;
    const pouring = tau > 0, x = pouring ? tau / M.POUR_S : 0;
    const lh = Math.max(st.level * 0.74 * ch, st.resid);
    const kc = !pouring ? 0 : st.s > 0 ? 0.92 * (1 - M.smooth(st.s / 0.3)) : 0.92 * M.smooth(tau / 0.3);
    const wc = (50 + 230 * (1 - st.level)) * wide;
    const flow = x > 0 && x < 1 && st.s <= 0 ? M.smooth(tau / 0.3) * Math.pow(1 - x, 0.6) : 0;
    const back = st.s > 0 ? M.smooth(st.s / 0.2) * (1 - M.smooth((st.s - 0.45) / 0.3)) : 0;
    // The sand on its way through the gap under the chamber: as wide as the thread that leaves the Island
    let neck = 0;
    if (flow > 0 && !(x > 0.86 && Math.sin(scene.t * 75) < 0.2))
        neck = Math.max(2.6, 15 * Math.min(1, x / 0.04) * Math.pow(1 - x, 0.4));
    else if (back > 0)
        neck = 3 + 8 * back;
    return {
        x: x,
        lh: lh,
        kc: kc,
        wc: wc,
        wide: wide,
        flow: flow,
        back: back,
        neck: neck
    };
}

// The lighter and the darker of the Island's colour and its text colour: the
// light on the glass and its shade, in a dark theme and in a light one
function tones(pal) {
    const lum = col => 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b, dark = lum(pal.text) > lum(pal.island);
    return { dark: dark, light: dark ? pal.text : pal.island, shade: dark ? pal.island : pal.text };
}

// The chamber's glass on the pixel grid: its sides moved to the nearest
// device pixel, so a hairline half a pixel inside lies on one row of pixels
function glass(b) {
    const px = b.px || 1, snap = (v, o) => Math.round((v + o) / px) * px - o;
    return { l: snap(b.l, b.ox || 0), t: snap(b.t, b.oy || 0), r: snap(b.r, b.ox || 0), b: snap(b.b, b.oy || 0) };
}
