// PourMotion.js tests — run with: gjs tests/pour-motion.test.js
// The Island pour as numbers: the sheet opens in steps, the sand in it ends up
// on the floor, a stop brings everything back, and nothing is ever NaN.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const M = load("components/alert/PourMotion.js");

const FALL = 0.5;
const at = (t, ringAt, rung, stopAt) => M.stateAt(t, ringAt, rung, stopAt === undefined ? Infinity : stopAt, FALL);
const near = (v, to) => Math.abs(v - to) < 0.02;

// Before the ring: half open, full, nothing poured
let s = at(5, 10, false);
eq([near(s.half, 1), s.open, s.slim, s.closed], [true, 0, 0, 0], "last seconds: half open only");
eq([s.level > 0.9, s.heap > 0 && s.heap < 0.012, s.still, s.done], [true, true, false, false], "last seconds: full sheet, a few grains on the floor, still moving");
eq(at(30, 10, false).open, 0, "a planned ring that never comes does not open the sheet");

// The grains of the last seconds: in order, all before the ring, none for a sheet that opens too late
const leaks = Array.from({ length: M.LEAKS }, (_, i) => M.leakAt(i, 10));
eq(leaks.every((v, i) => v > 0 && v < 10 && (i === 0 || v > leaks[i - 1])), true, "30 grains in order inside the last 10 s");
eq(leaks[1] - leaks[0] > leaks[29] - leaks[28], true, "sparse first, a patter at the end");
eq(M.leakAt(0, 0.5), Infinity, "no single grains when the sheet opens under a second before the ring");
eq(M.leakAt(0, 25) > 15, true, "a sheet opened early keeps its grains for the last 10 s");

// The ring: the sheet opens, empties, folds; the sand is on the floor
s = at(10 + M.OPEN_S + M.POUR_S / 2, 10, true);
eq([near(s.open, 1), s.level > 0.05 && s.level < 0.6, s.heap > 0.3 && s.heap < 0.9], [true, true, true], "mid pour: open, level dropping, heap rising");
s = at(10 + M.OPEN_S + M.POUR_S + FALL + 2, 10, true);
eq([s.level, near(s.heap, 1), near(s.slim, 1), s.still, s.done], [0, true, true, true, false], "poured: empty, whole heap, folded, nothing moves");
eq(near(s.resid, 15), true, "a few px of sand never leave the sheet");
let heaps = [];
for (let t = 0; t < 16; t += 0.05)
    heaps.push(at(t, 10, true).heap);
eq(heaps.every((v, i) => i === 0 || v >= heaps[i - 1] - 1e-9), true, "the heap only grows until the stop");

// Ringing at once (a test, a timer that ends after sleep): no last seconds
s = at(0.6, 0, true);
eq([s.half > 0.9, s.open > 0.9], [true, true], "opened ringing: straight to open");

// The stop: the sand goes back up, the sheet closes, then done
s = at(20.3, 10, true, 20);
eq([s.still, s.heap > 0 && s.heap < 1, s.closed], [false, true, 0], "just after the stop: moving again, heap shrinking, sheet still open");
s = at(20 + M.EXIT_S + 0.01, 10, true, 20);
eq([s.heap, near(s.closed, 1), s.done], [0, true, true], "after the exit: no sand on the floor, sheet closed, done");
eq(M.CLOSE_S < M.EXIT_S, true, "the sheet starts to close before the exit ends");
s = at(4 + M.EXIT_S + 0.01, 10, false, 4);
eq([s.heap, s.done], [0, true], "a stop in the last seconds ends the same way");

// Never NaN, whatever the moment
let bad = 0;
for (const [ringAt, rung, stopAt] of [[10, false], [10, true], [0, true], [10, true, 12], [3, false, 1]])
    for (let t = 0; t < 22; t += 0.37)
        for (const v of Object.values(at(t, ringAt, rung, stopAt)))
            if (typeof v === "number" && Number.isNaN(v))
                bad++;
eq(bad, 0, "no NaN in any state");

// The spring and the falls
eq([M.spring(0), M.spring(-1), near(M.spring(2), 1), M.spring(0.27) > 1], [0, 0, true, true], "spring: 0 at rest, overshoots, settles on 1");
eq(near(M.fallY(M.fallT(1200)), 1200) || Math.abs(M.fallY(M.fallT(1200)) - 1200) < 0.001, true, "fallT undoes fallY");
eq([M.fallT(0), M.riseT(0), M.fallT(-5)], [0, 0, 0], "no distance, no time");

// The dune: nothing without sand, highest under the Island, never negative
eq(M.duneH(500, 0, 0, 960), 0, "no heap, no dune");
eq(M.duneH(960, 0.01, 0, 960) > M.duneH(700, 0.01, 0, 960), true, "a small heap sits under the Island");
let low = 0;
for (let x = 0; x <= 1920; x += 40)
    for (let layer = 0; layer < 3; layer++)
        if (!(M.duneH(x, 1, layer, 960) > 0))
            low++;
eq(low, 0, "a full dune covers the whole width, on every ridge");
eq(M.duneH(960, 1, 0, 960) < 200, true, "and stays inside its band");

done();
