pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "DuneMotion.js" as Motion
import "SandTint.js" as Tint

// Option C "Flat wave": one flat cartoon ridge in the primary colour, a rim
// along its crest, a base line on the long slope, sand specks under the skin,
// eight round grains that hop off the crest at the overshoot and the fine sand
// thrown at each thud. The body (rise, overshoot, three beats, lean) comes from
// the state DuneMotion gives for the current step. Flat tints only, no gloss.
// The ridge, its rim, line and specks are a shader (shaders/wave_body.*) fed
// the 24 column heights of the step, so a step only changes a few numbers and
// nothing is rasterized on the CPU; the loose grains are plain rectangles
// placed from the same state. Once the band's timer stops, nothing changes.
Item {
    id: scene

    // State of the current step (DuneMotion.stateAt)
    property var duneState: Motion.posed("wave")
    // Run seed: the specks and the round grains of one alert stay the same
    property int seed: 1

    // Share of the band the posed crest reaches: tall enough that the deepest
    // squash still leaves the caption on the wave, low enough for the overshoot
    readonly property real reach: 0.8
    readonly property int speckCount: Math.min(160, Math.round(width / 5))
    readonly property int roundCount: 8

    // Caption box in scene coordinates: specks stay out of it (set by the band)
    property real capLeft: 0
    property real capRight: 0
    property real capTop: height

    // Tints from Theme roles, as colours for the shader and the grains
    readonly property var _pal: {
        const rgb = c => ({
                    r: c.r,
                    g: c.g,
                    b: c.b
                });
        const c = Tint.cel(rgb(Theme.primary), rgb(Theme.onPrimary), rgb(Theme.surfaceText));
        const q = v => Qt.rgba(v.r, v.g, v.b, 1);
        return {
            base: q(c.base),
            rim: q(c.rim),
            line: q(c.line),
            speck: q(c.speck)
        };
    }

    // Seeded round grains and slides, made again only when the size or the
    // seed changes. Lengths are shares of the width or of the wave height.
    readonly property var _parts: {
        const r = Motion.rng(seed), round = [], slide = [], c = Motion.CREST.wave;
        // The specks are the shader's now; their draws are skipped so the
        // round grains keep the places they had
        for (let i = 0; i < speckCount * 5; i++)
            r();
        for (let i = 0; i < roundCount; i++) {
            const g = {
                x: c - 0.24 + 0.5 * (i + r()) / roundCount,
                r: 3 + r(),
                dx: (r() - 0.5) * 0.42,
                hop: 0.36 + r() * 0.48,
                at: 0.5 + r() * 0.08,
                d: 0.34 + r() * 0.12,
                roll: 0
            };
            // Three of them do not stay: they land, then roll down away from the crest
            const far = 0.4 + r() * 0.27;
            if (i === 1 || i === 4 || i === 6)
                g.roll = (g.x < c ? -1 : 1) * far;
            round.push(g);
        }
        // Grains that trickle down the slip face while the dune builds back
        for (let i = 0; i < 7; i++)
            slide.push({
                t: 0.75 + r() * 0.8,
                x: c + 0.02 + r() * 0.1,
                dist: 0.1 + r() * 0.14,
                d: 0.4 + r() * 0.3
            });
        return {
            round,
            slide
        };
    }

    // Height (share of the reach) at share u of the width: a smooth curve
    // through the column centres, flat past the first and the last one
    // (shaders/wave_body.* draw the same curve, keep them in step)
    function _heightAt(heights, u) {
        const n = heights.length, p = Math.max(0, Math.min(n - 1, u * n - 0.5));
        const i = Math.floor(p), f = p - i, at = k => heights[Math.max(0, Math.min(n - 1, k))];
        const a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
        return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
    }

    // Surface y at x px. Every point of the outline is pushed toward the crest
    // side by its own height times the lean (one shear step); a few
    // fixed-point steps undo it, the shear being small next to the width
    function _surface(s, x) {
        const hd = height * reach;
        let u = x / width;
        for (let k = 0; k < 3; k++)
            u = (x - s.lean * _heightAt(s.heights, u) * hd) / width;
        return height - _heightAt(s.heights, u) * hd;
    }

    // Where the loose grains are this step: squares (fine sand thrown off the
    // crest, gone when it lands, and the slides) and the round grains
    readonly property var _bits: {
        const s = duneState, parts = _parts, hd = height * reach, t = s.step / Motion.STEP_HZ, sq = [], round = [];
        if (!s.done) {
            for (let k = 0; k < s.grains.length; k++) {
                const g = s.grains[k], x = g.x * width, size = 2 + k % 2;
                sq.push({
                    x: Math.round(x),
                    y: Math.round(_surface(s, x) - size - g.y * hd),
                    size
                });
            }
            for (const q of parts.slide) {
                const v = (t - q.t) / q.d;
                if (v < 0 || v > 1)
                    continue;
                const x = (q.x + q.dist * v * (2 - v)) * width;
                sq.push({
                    x: Math.round(x),
                    y: Math.round(_surface(s, x) - 2),
                    size: 3
                });
            }
        }
        for (const q of parts.round) {
            if (!s.done && t < q.at)
                continue;
            const v = s.done ? 1 : Motion.clamp((t - q.at) / q.d);
            const v2 = q.roll === 0 ? 0 : s.done ? 1 : Motion.clamp((t - q.at - q.d) / 0.7);
            const x = q.x * width + (q.dx * v + q.roll * v2 * v2) * hd;
            round.push({
                x,
                y: _surface(s, x) - q.r + 1 - q.hop * hd * 4 * v * (1 - v) - 0.08 * hd * Math.abs(Math.sin(2 * Math.PI * v2)) * (1 - v2),
                r: q.r
            });
        }
        return {
            sq,
            round
        };
    }

    ShaderEffect {
        anchors.fill: parent
        clip: true
        readonly property point area: Qt.point(width, height)
        readonly property real reach: scene.reach
        readonly property real lean: scene.duneState.lean
        readonly property real wide: 1 / (1 - Math.min(0.5, scene.duneState.squash))
        readonly property real lineEnd: (scene.duneState.crest - 0.2) * width
        readonly property real speckN: scene.speckCount
        // Small, so the sine hash keeps its precision
        readonly property real seed: scene.seed % 997
        readonly property vector4d cap: Qt.vector4d(scene.capLeft, scene.capRight, scene.capTop, 0)
        readonly property var _h: scene.duneState.heights
        readonly property vector4d h0: Qt.vector4d(_h[0], _h[1], _h[2], _h[3])
        readonly property vector4d h1: Qt.vector4d(_h[4], _h[5], _h[6], _h[7])
        readonly property vector4d h2: Qt.vector4d(_h[8], _h[9], _h[10], _h[11])
        readonly property vector4d h3: Qt.vector4d(_h[12], _h[13], _h[14], _h[15])
        readonly property vector4d h4: Qt.vector4d(_h[16], _h[17], _h[18], _h[19])
        readonly property vector4d h5: Qt.vector4d(_h[20], _h[21], _h[22], _h[23])
        readonly property color base: scene._pal.base
        readonly property color rim: scene._pal.rim
        readonly property color line: scene._pal.line
        readonly property color speck: scene._pal.speck
        // One column a point of the outline, about every 6 px as the canvas traced it
        mesh: GridMesh {
            resolution: Qt.size(Math.max(24, Math.ceil(scene.width / 6)), 1)
        }
        vertexShader: Qt.resolvedUrl("shaders/wave_body.vert.qsb")
        fragmentShader: Qt.resolvedUrl("shaders/wave_body.frag.qsb")
    }

    // Fine sand and slides: up to 33 puffs (DuneMotion.PUFFS) and 7 slides at once
    Repeater {
        model: 40
        Rectangle {
            required property int index
            readonly property var g: scene._bits.sq[index] ?? null
            visible: g !== null
            x: g ? g.x : 0
            y: g ? g.y : 0
            width: g ? g.size : 0
            height: width
            color: scene._pal.base
        }
    }

    // Round grains: a flat disc and a flat dot of the rim tint
    Repeater {
        model: scene.roundCount
        Rectangle {
            required property int index
            readonly property var g: scene._bits.round[index] ?? null
            visible: g !== null
            x: g ? g.x - g.r : 0
            y: g ? g.y - g.r : 0
            width: g ? 2 * g.r : 0
            height: width
            radius: width / 2
            antialiasing: true
            color: scene._pal.base

            Rectangle {
                x: parent.width / 2 - parent.width * 0.375
                y: x
                width: parent.width * 0.45
                height: width
                radius: width / 2
                antialiasing: true
                color: scene._pal.rim
            }
        }
    }
}
