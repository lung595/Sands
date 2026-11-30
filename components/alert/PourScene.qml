pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "../daemon/PlainText.js" as PlainText
import "PourMotion.js" as M
import "SandTint.js" as Tint

// The Island pour, the part over the whole screen: the Island opens its own
// sheet (PourFace, half open for the last seconds, open at the ring), the sand
// falls through its bottom edge and heaps into the dune; Stop sends the sand
// back up. This item keeps the clock both share. Pure of windows, so the layer
// host, the preview and the tests use the same item. Cost rules as for the
// band: one plain Timer advances the clock (no QML animation loops), it stops
// by itself once the sand has settled, and only a column under the Island and
// a band at the bottom are ever repainted.
Item {
    id: scene

    // The Island as it is drawn now, in this item's coordinates
    property rect island: Qt.rect(0, 0, 208, 40)
    // Name of the timer; a typed em or en dash becomes a plain hyphen
    property string name: ""
    // The stopped timer leaves the list before the sand is back up: keep its name to the end
    property string _lastName: ""
    onNameChanged: if (name)
        _lastName = name
    readonly property string shownName: PlainText.plain(name || _lastName) || "Timer"
    // When the timer rings (ms since the epoch); read once, as the sheet opens
    property double endAt: 0
    // False for the last seconds, true from the ring
    property bool ringing: false

    // The buttons of the sheet take clicks
    readonly property bool actionsLive: _rung && st.s < 0 && st.open > 0.6
    readonly property bool animating: clock.running
    readonly property var st: M.stateAt(t, _ringAt, _rung, _stopAt, fall)

    signal stopRequested
    signal extendRequested(int minutes)
    signal finished

    // Sends the sand back up, then emits finished
    function dismiss() {
        if (_stopAt !== Infinity)
            return;
        // The clock stood still once the sand had settled: catch up first
        t = (Date.now() - _t0) / 1000;
        _stopAt = t;
    }

    property real t: 0
    property double _t0: Date.now()
    property real _ringAt: 0
    property bool _rung: false
    property real _stopAt: Infinity

    function _ring() {
        if (_rung)
            return;
        _ringAt = t;
        _rung = true;
    }
    onRingingChanged: if (ringing)
        _ring()
    Component.onCompleted: {
        _restW = island.width;
        _restBottom = island.y + island.height;
        _lastName = name;
        _t0 = Date.now();
        if (ringing)
            _ring();
        else
            _ringAt = Math.max(0, (endAt - _t0) / 1000);
    }

    // shortcut: 60 Hz whatever the display, raise it if the fall looks stepped on a fast screen
    Timer {
        id: clock
        interval: 16
        repeat: true
        running: !scene.st.still && !scene.st.done
        onTriggered: {
            scene.t = (Date.now() - scene._t0) / 1000;
            if (scene.st.done)
                scene.finished();
        }
    }

    readonly property real cx: island.x + island.width / 2
    // Where the sand leaves the Island: the bottom edge of its sheet, as it opens
    readonly property real exitY: island.y + island.height
    // The Island at rest, read once as the scene opens
    property real _restW: 208
    property real _restBottom: 40
    // Seconds from the open sheet to the floor of the screen
    readonly property real fall: M.fallT(height - 24 - (_restBottom + 199))
    // The sheet the Island opens to: half open for the last seconds, open at
    // the ring, slimmer once the sand is out. Steps, the Island animates between them
    readonly property size faceSize: !_rung ? Qt.size(Math.max(320, _restW), 104) : st.slim < 0.5 ? Qt.size(640, 238) : Qt.size(640, 138)
    // The sand is back up: the Island closes its sheet
    readonly property bool closing: st.s >= M.CLOSE_S

    function _rgb(c) {
        return {
            r: c.r,
            g: c.g,
            b: c.b
        };
    }
    // [deep shade, shade, base, light]: the flat tints of the Last grains dune
    readonly property var sand: Tint.tints(_rgb(Theme.primary), _rgb(Theme.onPrimary), _rgb(Theme.surfaceText)).plain.map(Tint.css)

    function _grain(c, x, y, i) {
        const d = 2.5 + M.rnd(i + 77) * 2.5;
        c.fillStyle = sand[1 + i % 3];
        c.fillRect(x - d / 2, y - d / 2, d, d);
    }

    // A strip of sand through [x, y, width] points
    function _ribbon(c, pts) {
        if (pts.length < 2)
            return;
        c.beginPath();
        c.moveTo(pts[0][0] - pts[0][2] / 2, pts[0][1]);
        for (let i = 1; i < pts.length; i++)
            c.lineTo(pts[i][0] - pts[i][2] / 2, pts[i][1]);
        for (let i = pts.length - 1; i >= 0; i--)
            c.lineTo(pts[i][0] + pts[i][2] / 2, pts[i][1]);
        c.closePath();
        c.fillStyle = sand[2];
        c.fill();
    }

    // Everything that moves between the sheet and the floor, in scene coordinates
    function _paintSand(c) {
        const s = st.s, from = st.from, u = st.heap;
        const yF = exitY, yG = height - M.duneH(cx, u, 0, cx);

        // Grains of the last seconds, each with one small bounce
        for (let i = 0; i < M.LEAKS && s <= 0; i++) {
            const tau = t - M.leakAt(i, _ringAt);
            if (!(tau > 0))
                continue;
            const x = cx + (M.rnd(i + 5) - 0.5) * 10 + (M.rnd(i + 9) - 0.5) * 24 * tau;
            const y = yF + M.fallY(tau);
            if (y < yG) {
                _grain(c, x, y, i);
                continue;
            }
            const b = tau - M.fallT(yG - yF), lift = 130 * b - 1300 * b * b;
            if (lift > 0)
                _grain(c, x + (M.rnd(i + 3) - 0.5) * 160 * b, yG - lift, i);
        }

        // The thread: wide at the edge, drawn thin by its own speed, breaking up at the end
        if (_rung && t > from && s <= 0) {
            let pts = [];
            for (let y = yF; y <= yG + 4; y += 5) {
                const tau = M.fallT(y - yF), e = t - tau, x = (e - from) / M.POUR_S;
                if (x < 0 || x > 1 || (x > 0.86 && Math.sin(e * 75) < 0.2)) {
                    _ribbon(c, pts);
                    pts = [];
                    continue;
                }
                const env = Math.min(1, x / 0.04) * Math.pow(1 - x, 0.4);
                const w = Math.max(2.6, 15 * env * Math.sqrt(M.SPEED / (M.SPEED + M.GRAVITY * tau)) * (1 + 0.1 * Math.sin(e * 61)));
                pts.push([cx + 1.8 * Math.sin(e * 21) * Math.min(1, tau * 4), y, w]);
            }
            _ribbon(c, pts);
            for (let i = 0; i < 260; i++) {
                const tau = t - from - M.rnd(i + 300) * M.POUR_S;
                const y = yF + M.fallY(tau);
                if (tau > 0 && y < yG)
                    _grain(c, cx + (M.rnd(i + 500) - 0.5) * 80 * tau, y, i);
            }
            // Grains thrown up where the thread lands
            for (let i = 0; i < 170; i++) {
                const tau = t - from - fall - M.rnd(i + 900) * M.POUR_S * 0.94;
                if (tau <= 0)
                    continue;
                const x = cx + (M.rnd(i + 1300) - 0.5) * 2 * (70 + 300 * M.rnd(i + 1700)) * tau;
                const y = yG - (170 + 380 * M.rnd(i + 2100)) * tau + 1300 * tau * tau;
                if (y < height - M.duneH(x, u, 0, cx) + 2)
                    _grain(c, x, y, i);
            }
        }

        // Stop: the sand goes back up
        if (s > 0 && s < 1.2) {
            const pts = [];
            for (let y = yG; y >= yF; y -= 5) {
                const tau = M.riseT(yG - y), x = (s - tau) / 0.6;
                if (x >= 0 && x <= 1)
                    pts.push([cx + 1.8 * Math.sin((s - tau) * 21), y, Math.max(2.6, 11 * (1 - 0.6 * x) * Math.sqrt(900 / (900 + 9000 * tau)) + 1.5)]);
            }
            _ribbon(c, pts);
            for (let i = 0; i < 150; i++) {
                const q = (s - M.rnd(i + 31) * 0.55) / 0.5;
                if (q <= 0 || q >= 1)
                    continue;
                const x0 = cx + (M.rnd(i + 61) - 0.5) * 800, y0 = height - 20 - 70 * M.rnd(i + 91);
                _grain(c, x0 + (cx - x0) * (1 - Math.pow(1 - q, 2.4)), y0 + (yF - y0) * q * q, i);
            }
        }
    }

    // The dune: a band at the bottom, repainted only while the heap changes
    Canvas {
        id: dune
        y: parent.height - height
        width: parent.width
        height: 260
        property real u: scene.st.heap
        onUChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            if (u <= 0)
                return;
            for (let layer = 0; layer < 3; layer++) {
                c.beginPath();
                c.moveTo(0, height);
                for (let x = 0; x <= width + 8; x += 8)
                    c.lineTo(x, height - M.duneH(x, u, layer, scene.cx));
                c.lineTo(width, height);
                c.closePath();
                c.fillStyle = scene.sand[2 - layer];
                c.fill();
            }
            c.globalAlpha = 0.35;
            for (let i = 0; i < 800; i++) {
                const x = M.rnd(i) * width, h = M.duneH(x, u, 0, scene.cx);
                if (h < 3)
                    continue;
                c.fillStyle = scene.sand[i % 3 === 0 ? 3 : 0];
                c.fillRect(x, height - h * M.rnd(i + 2000) * 0.96, 2, 2);
            }
        }
    }

    // The falling sand: a narrow column under the Island, and a wider band
    // near the floor for the grains the landing throws up
    Canvas {
        x: scene.cx - width / 2
        width: 160
        height: parent.height
        property real tt: scene.t
        onTtChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.translate(-x, -y);
            scene._paintSand(c);
        }
    }
    Canvas {
        x: scene.cx - width / 2
        y: parent.height - height
        width: 1100
        height: 420
        // Nothing reaches it before the sand lands or after it has gone back up
        property real tt: scene.st.heap > 0 ? scene.t : 0
        onTtChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.translate(-x, -y);
            scene._paintSand(c);
        }
    }
}
