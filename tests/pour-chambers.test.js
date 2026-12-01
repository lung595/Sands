// PourChambers.js tests — run with: gjs tests/pour-chambers.test.js
// The glass and the sand behind it, painted on a stand-in canvas over the
// whole alert (ring, pour, settled, stop) in sheets of several sizes and with
// round and square corners: it draws something, and no number it hands the
// canvas is NaN or infinite. The hairlines lie on the device's pixels.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const cache = {};
const C = load("components/alert/PourChambers.js", cache), M = load("components/alert/PourMotion.js", cache);

// Records every call; a number that is not finite, or a colour stop outside 0..1, is kept as bad
function canvas() {
    const log = { calls: [], bad: [] };
    const note = (name, args) => {
        log.calls.push(name + "(" + args.map(a => typeof a === "number" ? a.toFixed(3) : typeof a).join(",") + ")");
        if (args.some(a => typeof a === "number" && !isFinite(a)) || (name === "addColorStop" && !(args[0] >= 0 && args[0] <= 1)))
            log.bad.push(name + "(" + args.join(",") + ")");
    };
    const proxy = target => new Proxy(target, {
        get: (o, name) => name in o ? o[name] : (...args) => {
            note(name, args);
            return name === "createLinearGradient" || name === "createRadialGradient" ? proxy({}) : undefined;
        },
        set: (o, name, v) => {
            o[name] = v;
            return true;
        }
    });
    log.c = proxy({});
    return log;
}

const RING = 0, STOP = 8, FALL = 0.42;
function scene(t, stopAt) {
    return { t: t, _stopAt: stopAt, fall: FALL, st: M.stateAt(t, stopAt, FALL), sand: ["#111", "#222", "#333", "#444"] };
}
const col = { r: 0.5, g: 0.4, b: 0.9 }, pal = { island: col, primary: col, text: col };
const box = (w, h, top, rr) => ({ l: 6, r: w - 6, t: top, b: h - 6, m: w / 2, rr: rr, g: 6 });
const BOXES = [box(432, 264, 108, 18), box(640, 238, 68, 18), box(432, 172, 108, 18), box(302, 172, 108, 18), box(367, 218, 108, 18), box(432, 264, 108, 0), box(208, 40, 30, 2)];

for (const [what, draw] of [["the glass", (c, b, sc) => C.paint(c, b, sc, pal)], ["the sand", (c, b, sc) => C.paintSand(c, b, sc, 12)], ["the mask", (c, b) => C.paintMask(c, b)]]) {
    const bad = [];
    let fewest = Infinity;
    for (const b of BOXES) {
        for (let t = 0; t < STOP + 2; t += 0.07) {
            const log = canvas();
            draw(log.c, b, scene(t, t >= STOP ? STOP : Infinity));
            bad.push(...log.bad);
            fewest = Math.min(fewest, log.calls.length);
        }
    }
    eq(bad.slice(0, 3), [], what + ": every number given to the canvas is finite");
    eq(fewest > 5, true, what + ": always draws");
}
const alone = canvas();
C.paintSand(alone.c, BOXES[1], scene(RING + 1.5, Infinity), 12);
eq(alone.calls.filter(n => n.startsWith("fillRect")).length, 115, "the sand's own layer: the 110 specks, and the sand carried past both walls and the floor");
// A narrower chamber keeps the look: fewer specks, a narrower crater
const narrow = canvas(), late = scene(RING + 3, Infinity);
C.grains(narrow.c, BOXES[0], late, C.live(late, BOXES[0]));
eq(narrow.calls.filter(n => n.startsWith("fillRect")).length, Math.round(110 * 420 / 628), "specks in step with the chamber's width");
eq(Math.abs(C.live(late, BOXES[0]).wc / C.live(late, BOXES[1]).wc - 420 / 628) < 1e-9, true, "the crater in step with it too");
// On a screen at scale 1.5, the sheet a fraction of a pixel off the window's grid: a hairline half a pixel inside the outline has its middle in the middle of a device pixel
const px = 1 / 1.5, fine = Object.assign({}, BOXES[1], { t: 67.3, px: px, ox: 533.4, oy: 8.2 }), line = canvas();
C.outline(line.c, fine, px / 2);
const [x0, y0] = line.calls[0].slice(7, -1).split(",").map(Number), off = v => Math.abs((v / px) % 1 - 0.5);
eq(line.calls[0].startsWith("moveTo"), true, "the outline starts on its top edge");
eq(off(y0 + fine.oy) < 0.01, true, "a hairline's top edge lies on the middle of a device pixel");
done();
