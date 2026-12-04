// PourChambers.js tests — run with: gjs tests/pour-chambers.test.js
// The numbers the chamber's shader takes, over the whole alert (ring, pour,
// settled, stop) in sheets of several sizes and with round and square
// corners: none is NaN or infinite. The glass lies on the device's pixels.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const cache = {};
const C = load("components/alert/PourChambers.js", cache), M = load("components/alert/PourMotion.js", cache);

const RING = 0, STOP = 8, FALL = 0.42;
function scene(t, stopAt) {
    return { t: t, _stopAt: stopAt, fall: FALL, st: M.stateAt(t, stopAt, FALL) };
}
const box = (w, h, top, rr) => ({ l: 6, r: w - 6, t: top, b: h - 6, m: w / 2, rr: rr, g: 6 });
const BOXES = [box(432, 264, 108, 18), box(640, 238, 68, 18), box(432, 172, 108, 18), box(302, 172, 108, 18), box(367, 218, 108, 18), box(432, 264, 108, 0), box(208, 40, 30, 2)];

// The numbers the shader takes, over the whole alert in every sheet: all finite
const bad = [];
let necks = 0;
for (const b of BOXES) {
    for (let t = 0; t < STOP + 2; t += 0.07) {
        const lv = C.live(scene(t, t >= STOP ? STOP : Infinity), b), g = C.glass(b);
        for (const v of [lv.lh, lv.kc, lv.wc, lv.wide, lv.flow, lv.back, lv.neck, g.l, g.t, g.r, g.b])
            if (!isFinite(v))
                bad.push(t.toFixed(2) + " " + JSON.stringify(lv));
        if (lv.neck > 0)
            necks++;
    }
}
eq(bad.slice(0, 3), [], "every number handed to the shader is finite");
eq(necks > 0, true, "sand shows in the gap under the chamber while it runs");
eq(C.live(scene(RING + 0.1, Infinity), BOXES[0]).neck, 0, "none before the floor gives way");
// A narrower chamber keeps the look: fewer specks, a narrower crater
const late = scene(RING + 3, Infinity);
eq(Math.round(110 * C.live(late, BOXES[0]).wide), Math.round(110 * 420 / 628), "specks in step with the chamber's width");
eq(Math.abs(C.live(late, BOXES[0]).wc / C.live(late, BOXES[1]).wc - 420 / 628) < 1e-9, true, "the crater in step with it too");
// On a screen at scale 1.5, the sheet a fraction of a pixel off the window's grid: the glass's sides lie on device pixels, so a hairline half a pixel inside has its middle in the middle of one
const px = 1 / 1.5, fine = Object.assign({}, BOXES[1], { t: 67.3, px: px, ox: 533.4, oy: 8.2 }), g = C.glass(fine);
const on = (v, o) => Math.abs(Math.round((v + o) / px) - (v + o) / px) < 1e-6;
eq([on(g.l, fine.ox), on(g.r, fine.ox), on(g.t, fine.oy), on(g.b, fine.oy)], [true, true, true, true], "the glass's sides lie on the device's pixels");
eq(Math.abs(g.t - fine.t) <= px / 2, true, "moved by half a pixel at most");
done();
