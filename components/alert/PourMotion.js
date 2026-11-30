.pragma library

// Motion model of the Island pour: the Island opens as the top bulb of an
// hourglass, its sand falls down the screen and heaps into the dune. Pure:
// every value depends only on the times given, so a test replays the same
// frames and the view just draws them. Times are seconds on the scene's own
// clock, which starts when the sheet starts to open.

// Grains that fall one by one before the ring
var LEAKS = 30;
// Longest stretch before the ring that the sheet is half open for
var PEEK_S = 10;
// From the ring to the floor of the sheet giving way
var OPEN_S = 0.28;
// How long the sheet takes to empty
var POUR_S = 3.4;
// From the stop to the last grain back in the sheet and the sheet closed
var EXIT_S = 1.7;
// From the stop to the sheet starting to close
var CLOSE_S = 0.8;
var GRAVITY = 8000;
var SPEED = 260;

function clamp(v) {
    return v < 0 ? 0 : v > 1 ? 1 : v;
}

function smooth(v) {
    v = clamp(v);
    return v * v * (3 - 2 * v);
}

// Under-damped spring, 0 to 1. The defaults are the Material 3 Expressive
// default spatial spring (damping 0.8, stiffness 380).
function spring(x, damping, omega) {
    if (x <= 0)
        return 0;
    const z = damping || 0.8, w = omega || 19.5;
    const wd = w * Math.sqrt(1 - z * z);
    return 1 - Math.exp(-z * w * x) * (Math.cos(wd * x) + z * w / wd * Math.sin(wd * x));
}

// The same number for the same index, 0..1: where each grain goes
function rnd(i) {
    const v = Math.sin(i * 127.1 + 311.7) * 43758.5453;
    return v - Math.floor(v);
}

// Distance fallen after `tau` seconds, and the time to fall `y`
function fallY(tau) {
    return SPEED * tau + 0.5 * GRAVITY * tau * tau;
}

function fallT(y) {
    return y <= 0 ? 0 : (-SPEED + Math.sqrt(SPEED * SPEED + 2 * GRAVITY * y)) / GRAVITY;
}

// Time for the sand to climb `y` on the way back
function riseT(y) {
    return y <= 0 ? 0 : (-900 + Math.sqrt(810000 + 18000 * y)) / 9000;
}

// Share of the sand already through the floor, x in 0..1
function poured(x) {
    return 1 - Math.pow(1 - clamp(x), 1.6);
}

// When grain `i` leaves before a ring planned at `ringAt`: sparse first, a
// patter at the end. Never, when the sheet opens less than a second before.
function leakAt(i, ringAt) {
    const span = Math.min(ringAt, PEEK_S);
    return span < 1 ? Infinity : ringAt - span + 0.5 + (span - 0.7) * Math.pow(i / (LEAKS - 1), 0.62);
}

// Everything the view draws at time t.
//   ringAt: when the timer rings (planned, then the real time once `rung`)
//   stopAt: when the alert was dismissed, Infinity until then
//   fall: seconds the sand takes from the open sheet to the floor
// Gives the sheet (half = half open, open, slim = folded once empty, closed),
// the sand left in it (level 0..1 and resid, a few px that never leave), the
// sand on the floor (heap 0..1), `still` once nothing moves until the stop and
// `done` once the exit is over.
function stateAt(t, ringAt, rung, stopAt, fall) {
    const s = t - stopAt;
    const from = ringAt + OPEN_S;
    const out = rung ? poured((t - from) / POUR_S) : 0;
    let leaked = 0;
    for (let i = 0; i < LEAKS; i++)
        leaked += smooth((t - leakAt(i, ringAt) - fall * 1.15) / 0.2);
    const landed = 0.012 * leaked / LEAKS + 0.988 * (rung ? poured((t - from - fall) / POUR_S) : 0);
    return {
        s: s,
        from: from,
        half: spring(t),
        open: rung ? spring(t - ringAt) : 0,
        slim: rung ? spring(t - from - POUR_S - 0.35, 0.85, 16) : 0,
        closed: spring(s - CLOSE_S, 0.9, 17),
        level: s > 0 ? 0.75 * smooth((s - 0.18) / 0.5) : (1 - 0.05 * clamp(t / PEEK_S)) * (1 - out),
        resid: rung ? 15 * smooth((t - from) / 1.5) * (1 - smooth(s / 0.3)) : 0,
        heap: landed * (1 - smooth(s / 0.62)),
        still: rung && s < 0 && t > from + POUR_S + fall + 1.6,
        done: s > EXIT_S
    };
}

// Height of the dune at x (px) for a heap share u, centred on cx; three
// overlapping ridges, layer 0 at the back
function duneH(x, u, layer, cx) {
    if (u <= 0)
        return 0;
    const w = 44 + 800 * Math.pow(u, 0.75);
    const a = 112 * Math.pow(u, 0.45) * (1 - 0.18 * u);
    const b = 40 * smooth((u - 0.2) / 0.8);
    const z = (x - cx - [0, 130, -210][layer] * u) / w;
    const rip = 1 + 0.16 * Math.sin(x * 0.0041 + layer * 2.1) + 0.07 * Math.sin(x * 0.0113 + layer);
    return [1, 0.8, 0.56][layer] * (a * Math.exp(-z * z) + b * rip);
}
