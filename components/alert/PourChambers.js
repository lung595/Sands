.pragma library
.import "PourMotion.js" as M

// The sand's chamber in the Island sheet: a pane of frosted glass, tinted
// with the primary colour, with the sand blurred behind it. Here only the
// glass is painted (paint). PourFace puts the sand (paintSand) on a layer of
// its own under it, blurred by BLUR px and cut to the glass (paintMask). A
// box is { l, r, t, b, m, rr, g, px, ox, oy }: sides, top, bottom, middle,
// corner radius, gap to the sheet's edge, the size of one device pixel and
// where the canvas sits in the window, so hairlines are one device pixel wide
// and lie on the pixel grid. Everything is drawn from the scene's clock alone,
// so the frame is still once the sand has settled.

// How far the sand is blurred behind the glass, in px
var BLUR = 4;

function blend(a, b, t) {
    return { r: a.r + (b.r - a.r) * t, g: a.g + (b.g - a.g) * t, b: a.b + (b.b - a.b) * t };
}

function css(col, alpha) {
    return "rgba(" + Math.round(col.r * 255) + "," + Math.round(col.g * 255) + "," + Math.round(col.b * 255) + "," + (alpha === undefined ? 1 : alpha) + ")";
}

// Adds a box to the path, with its own top and bottom corner radius
function shape(c, x, y, w, h, rt, rb) {
    c.moveTo(x + rt, y);
    c.lineTo(x + w - rt, y);
    c.arc(x + w - rt, y + rt, rt, -Math.PI / 2, 0, false);
    c.lineTo(x + w, y + h - rb);
    c.arc(x + w - rb, y + h - rb, rb, 0, Math.PI / 2, false);
    c.lineTo(x + rb, y + h);
    c.arc(x + rb, y + h - rb, rb, Math.PI / 2, Math.PI, false);
    c.lineTo(x, y + rt);
    c.arc(x + rt, y + rt, rt, Math.PI, Math.PI * 1.5, false);
    c.closePath();
}

// What moves the chamber now: the sand's height `lh` and its crater over the
// drain, how hard the sand runs out (`flow`, 0..1) or comes back after Stop
// (`back`). The crater and the specks were drawn for a chamber 628 px wide:
// `wide` is the share of that width this one has, and they follow it.
function live(scene, b) {
    const st = scene.st, ch = b.b - b.t, tau = scene.t - st.from, wide = (b.r - b.l) / 628;
    const pouring = tau > 0, x = pouring ? tau / M.POUR_S : 0;
    const lh = Math.max(st.level * 0.74 * ch, st.resid);
    const kc = !pouring ? 0 : st.s > 0 ? 0.92 * (1 - M.smooth(st.s / 0.3)) : 0.92 * M.smooth(tau / 0.3);
    const wc = (50 + 230 * (1 - st.level)) * wide;
    return {
        x: x,
        lh: lh,
        kc: kc,
        wc: wc,
        wide: wide,
        flow: x > 0 && x < 1 && st.s <= 0 ? M.smooth(tau / 0.3) * Math.pow(1 - x, 0.6) : 0,
        back: st.s > 0 ? M.smooth(st.s / 0.2) * (1 - M.smooth((st.s - 0.45) / 0.3)) : 0,
        top: px => b.b - lh * (1 - kc * Math.exp(-Math.pow((px - b.m) / wc, 2)))
    };
}

// The sand on its way through the gap under the chamber: as wide as the thread that leaves the Island
function neck(c, b, lv, scene) {
    let w = 0;
    if (lv.flow > 0 && !(lv.x > 0.86 && Math.sin(scene.t * 75) < 0.2))
        w = Math.max(2.6, 15 * Math.min(1, lv.x / 0.04) * Math.pow(1 - lv.x, 0.4));
    else if (lv.back > 0)
        w = 3 + 8 * lv.back;
    if (w > 0) {
        c.fillStyle = scene.sand[2];
        c.fillRect(b.m - w / 2, b.b - 1, w, b.g + 1);
    }
}

// The sand: the level drops and a crater widens over the way out; two layers and specks
function grains(c, b, scene, lv) {
    const cl = b.l, cr = b.r, cb = b.b, m = b.m, lh = lv.lh, kc = lv.kc, wc = lv.wc;
    const top = x => cb - lh * (1 - kc * Math.exp(-Math.pow((x - m) / wc, 2))) - 1.5 * Math.sin(x * 0.05 + 1);
    for (let pass = 0; pass < 2; pass++) {
        c.beginPath();
        c.moveTo(cl, cb);
        for (let x = cl; x <= cr; x += 4)
            c.lineTo(x, pass === 0 ? top(x) : cb - (cb - top(x)) * 0.46);
        c.lineTo(cr, cb);
        c.closePath();
        c.fillStyle = scene.sand[pass === 0 ? 2 : 1];
        c.fill();
    }
    c.globalAlpha = 0.4;
    for (let i = 0; i < Math.round(110 * lv.wide); i++) {
        const x = cl + M.rnd(i + 40) * (cr - cl);
        c.fillStyle = scene.sand[i % 3 === 0 ? 3 : 0];
        c.fillRect(x, cb - M.rnd(i + 900) * (cb - top(x)) * 0.94, 2, 2);
    }
    c.globalAlpha = 1;
}

// The lighter and the darker of the Island's colour and its text colour: the
// light on the glass and its shade, in a dark theme and in a light one
function tones(pal) {
    const lum = col => 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b, dark = lum(pal.text) > lum(pal.island);
    return { dark: dark, light: dark ? pal.text : pal.island, shade: dark ? pal.island : pal.text };
}

// Adds the chamber's outline `d` px inside its box, on the pixel grid. The
// corners are superellipse ones that sit as tight in the corner as a circle
// and meet the straight edges without a kink.
function outline(c, b, d) {
    const px = b.px || 1, snap = (v, o) => Math.round((v + o) / px) * px - o;
    const x = snap(b.l, b.ox || 0) + d, y = snap(b.t, b.oy || 0) + d, w = snap(b.r, b.ox || 0) - d - x, h = snap(b.b, b.oy || 0) - d - y;
    const r = Math.max(0, Math.min(b.rr - d, w / 2, h / 2));
    if (r < 1) {
        shape(c, x, y, w, h, r, r);
        return;
    }
    const k = Math.min(1.42 * r, w / 2, h / 2);
    c.moveTo(x + k, y);
    // Top right, bottom right, bottom left, top left: centre, then the axes the quarter turns between
    for (const q of [[x + w - k, y + k, 0, 1, -1, 0], [x + w - k, y + h - k, 1, 0, 0, 1], [x + k, y + h - k, 0, -1, 1, 0], [x + k, y + k, -1, 0, 0, -1]]) {
        for (let i = 0; i <= 8; i++) {
            const t = i / 8 * Math.PI / 2, u = Math.pow(Math.max(0, Math.cos(t)), 2 / 3), v = Math.pow(Math.sin(t), 2 / 3);
            c.lineTo(q[0] + k * (q[2] * u + q[3] * v), q[1] + k * (q[4] * u + q[5] * v));
        }
    }
    c.closePath();
}

// A colour whose strength changes from the top of the box to its floor: [share of the height, alpha] pairs
function fall(c, b, col, stops) {
    const g = c.createLinearGradient(0, b.t, 0, b.b);
    for (const s of stops)
        g.addColorStop(s[0], css(col, s[1]));
    return g;
}

// The glass itself: the sheet cut away so the Island shows, a light milky
// veil, a frost that takes the primary colour towards the floor and a faint
// grain. Leaves the canvas clipped to the glass.
function frostGlass(c, b, pal, tn) {
    const px = b.px || 1, w = b.r - b.l, h = b.b - b.t, veil = 0.04, tint = 0.13, grain = 0.03;
    c.save();
    c.beginPath();
    outline(c, b, 0);
    c.clip();
    c.globalCompositeOperation = "destination-out";
    c.fillStyle = "#000000";
    c.fillRect(b.l - 1, b.t - 1, w + 2, h + 2);
    c.globalCompositeOperation = "source-over";
    c.fillStyle = fall(c, b, tn.light, [[0, veil * 1.4], [0.45, veil * 0.7], [1, veil]]);
    c.fillRect(b.l - 1, b.t - 1, w + 2, h + 2);
    c.fillStyle = fall(c, b, pal.primary, [[0, 0], [0.4, tint * 0.4], [1, tint]]);
    c.fillRect(b.l - 1, b.t - 1, w + 2, h + 2);
    for (let pass = 0; pass < 2; pass++) {
        c.beginPath();
        for (let i = pass; i < w * h / 150; i += 2)
            c.rect(b.l + Math.floor(M.rnd(i + 7) * w / px) * px, b.t + Math.floor(M.rnd(i + 3000) * h / px) * px, px, px);
        c.fillStyle = css(pass === 0 ? tn.light : tn.shade, grain * (tn.dark === (pass === 0) ? 1 : 0.5));
        c.fill();
    }
}

// A hairline round the glass, `d` px inside its outline; with `mouth`, open that far to each side of the drain
function hairline(c, b, d, style, mouth) {
    c.save();
    if (mouth > 0.5) {
        c.beginPath();
        c.rect(b.l - 4, b.t - 4, b.r - b.l + 8, b.b - b.t - 4);
        c.rect(b.l - 4, b.b - 8, b.m - mouth - b.l + 4, 12);
        c.rect(b.m + mouth, b.b - 8, b.r - b.m - mouth + 4, 12);
        c.clip();
    }
    c.beginPath();
    outline(c, b, d);
    c.lineWidth = b.px || 1;
    c.strokeStyle = style;
    c.stroke();
    c.restore();
}

// The glass: a single hairline in the primary colour, strong at the top and
// open over the drain, its foot brighter while the sand runs or comes back,
// and a short glint in the top left corner
function paint(c, b, scene, pal) {
    const lv = live(scene, b), tn = tones(pal), px = b.px || 1, run = Math.max(lv.flow, lv.back);
    frostGlass(c, b, pal, tn);
    c.restore();
    neck(c, b, lv, scene);
    hairline(c, b, px / 2, fall(c, b, pal.primary, [[0, 0.9], [0.35, 0.4], [1, 0.3 + 0.5 * run]]), 9 * scene.st.open);
    // The glint: the corner's own curve, a little inside, fading at both ends
    c.save();
    c.beginPath();
    c.rect(b.l, b.t, Math.max(26, 2.4 * b.rr), Math.max(20, 1.8 * b.rr));
    c.clip();
    const glint = c.createLinearGradient(b.l, b.t + Math.max(20, 1.8 * b.rr), b.l + Math.max(26, 2.4 * b.rr), b.t);
    glint.addColorStop(0.1, css(tn.light, 0));
    glint.addColorStop(0.5, css(tn.light, tn.dark ? 0.6 : 0.9));
    glint.addColorStop(0.9, css(tn.light, 0));
    hairline(c, b, 3 + px / 2, glint, 0);
    c.restore();
}

// The sand alone, drawn `pad` px past the walls and the floor as well, so its
// blur does not fade at the edge of the glass
function paintSand(c, b, scene, pad) {
    const lv = live(scene, b);
    grains(c, b, scene, lv);
    for (const x of [b.l, b.r]) {
        const y = lv.top(x) - 1.5 * Math.sin(x * 0.05 + 1), x0 = x === b.l ? x - pad : x;
        c.fillStyle = scene.sand[2];
        c.fillRect(x0, y, pad, b.b - y);
        c.fillStyle = scene.sand[1];
        c.fillRect(x0, b.b - (b.b - y) * 0.46, pad, (b.b - y) * 0.46);
    }
    c.fillStyle = scene.sand[1];
    c.fillRect(b.l - pad, b.b, b.r - b.l + 2 * pad, pad);
}

// The glass as a mask for the sand
function paintMask(c, b) {
    c.beginPath();
    outline(c, b, 0);
    c.fillStyle = "#ffffff";
    c.fill();
}
