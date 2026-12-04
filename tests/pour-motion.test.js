// PourMotion.js tests — run with: gjs tests/pour-motion.test.js
// The Island pour as numbers, from the ring: the sheet opens, the sand in it
// ends up on the floor, a stop brings everything back, and nothing is ever NaN.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const M = load("components/alert/PourMotion.js");

const FALL = 0.5;
const at = (t, stopAt) => M.stateAt(t, stopAt === undefined ? Infinity : stopAt, FALL);
const near = (v, to) => Math.abs(v - to) < 0.02;

// The ring, t = 0: the sheet is closed and full, nothing has left it, nothing is on the floor
let s = at(0);
eq([s.open, s.slim, s.closed, s.level, s.resid, s.heap, s.still, s.done], [0, 0, 0, 1, 0, 0, false, false], "at the ring: closed, full, no sand out");
s = at(M.OPEN_S);
eq([s.open > 0.9, s.level, s.heap], [true, 1, 0], "the floor gives way once the sheet is open: still full");
let levels = [];
for (let t = 0; t < 6; t += 0.05)
    levels.push(at(t).level);
eq(levels.every((v, i) => i === 0 || v <= levels[i - 1] + 1e-9), true, "the level only drops until the stop");

// The pour: the sheet empties and folds; the sand is on the floor
s = at(M.OPEN_S + M.POUR_S / 2);
eq([near(s.open, 1), s.level > 0.05 && s.level < 0.6, s.heap > 0.3 && s.heap < 0.9], [true, true, true], "mid pour: open, level dropping, heap rising");
s = at(M.OPEN_S + M.POUR_S + FALL + 2);
eq([s.level, s.heap, near(s.slim, 1), s.still, s.done], [0, 1, true, true, false], "poured: empty, whole heap, folded, nothing moves");
eq(near(s.resid, 15), true, "a few px of sand never leave the sheet");
let heaps = [];
for (let t = 0; t < 6; t += 0.05)
    heaps.push(at(t).heap);
eq(heaps.every((v, i) => i === 0 || v >= heaps[i - 1] - 1e-9), true, "the heap only grows until the stop");

// The stop: the sand goes back up, the sheet closes, then done
s = at(10.3, 10);
eq([s.still, s.heap > 0 && s.heap < 1, s.closed], [false, true, 0], "just after the stop: moving again, heap shrinking, sheet still open");
eq(at(9, 12).still, false, "a stop on its way keeps the clock running: it is not still before it");
s = at(10 + M.EXIT_S + 0.01, 10);
eq([s.heap, near(s.closed, 1), s.done], [0, true, true], "after the exit: no sand on the floor, sheet closed, done");
eq(M.CLOSE_S < M.EXIT_S, true, "the sheet starts to close before the exit ends");
s = at(1 + M.EXIT_S + 0.01, 1);
eq([s.heap, s.done], [0, true], "a stop during the pour ends the same way");

// The fold, read from the Island's live width: 0 open, 1 folded, never outside
eq([M.folded(432, 432, 302), M.folded(367, 432, 302), M.folded(302, 432, 302)], [0, 0.5, 1], "the fold follows the Island's width");
eq([M.folded(436, 432, 302), M.folded(300, 432, 302), M.folded(208, 432, 302)], [0, 1, 1], "past either size (the Island's spring, or closing) the fold stays at its end");
eq([M.folded(600, 600, 600), M.folded(432, 432, 431)], [1, 1], "an Island that does not narrow folds in one step");

// Never NaN, whatever the moment
let bad = 0;
for (const stopAt of [undefined, 0, 0.1, 2, 12])
    for (let t = 0; t < 22; t += 0.37)
        for (const v of Object.values(at(t, stopAt)))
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
