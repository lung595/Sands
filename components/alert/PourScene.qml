pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import "../daemon/PlainText.js" as PlainText
import "PourMotion.js" as M
import "SandTint.js" as Tint

// The Island pour, drawn over a whole screen: a sheet grows out of the Island
// (half open for the last seconds, open at the ring), its sand falls through
// its bottom edge and heaps into the dune; Stop sends the sand back up.
// Pure of windows, so the layer host, the preview and the tests use the same
// item. Cost rules as for the band: one plain Timer advances the clock (no QML
// animation loops), it stops by itself once the sand has settled, and only the
// sheet, a column under it and a band at the bottom are ever repainted.
Item {
    id: scene

    // The Island at rest, in this item's coordinates, and its look
    property rect island: Qt.rect(0, 0, 208, 40)
    property real islandRadius: 20
    property color sheetColor: Theme.surface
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

    // The row of buttons, the only part that takes clicks
    readonly property alias actions: actionRow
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
    readonly property real topY: island.y
    readonly property real openW: Math.min(640, width - 16)
    readonly property real halfW: Math.min(openW, Math.max(320, island.width))
    readonly property real sheetW: island.width + (halfW - island.width) * st.half + (openW - halfW) * st.open - (openW - island.width) * st.closed
    readonly property real sheetH: island.height + 65 * st.half + 134 * st.open - 100 * st.slim - 99 * st.closed
    readonly property real sheetR: Math.min(sheetH / 2, islandRadius + (26 - islandRadius) * M.clamp(st.half - st.closed))
    readonly property real chamberTop: topY + 52 + 16 * st.open
    readonly property real floorY: topY + sheetH - 12
    // Where the sand leaves the sheet: its plain bottom edge
    readonly property real exitY: topY + sheetH
    // Seconds from the open sheet to the floor of the screen
    readonly property real fall: M.fallT(height - 24 - (topY + island.height + 199))
    // The sheet covers the Island only while it is larger than it
    readonly property real sheetOpacity: M.clamp(st.half * 8) * (1 - M.smooth((st.s - M.CLOSE_S - 0.45) / 0.25))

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

    // The sheet: body, glass chamber and the sand left in it
    Canvas {
        id: sheet
        x: scene.cx - width / 2
        y: scene.topY
        width: 760
        height: 340
        opacity: scene.sheetOpacity
        property real tt: scene.t
        onTtChanged: requestPaint()

        function box(c, x, y, w, h, rt, rb) {
            c.beginPath();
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

        onPaint: {
            const c = getContext("2d");
            c.reset();
            const st = scene.st, m = width / 2, W = scene.sheetW, H = scene.sheetH, r = scene.sheetR;
            const xl = m - W / 2, xr = m + W / 2;
            // An Island that touches the top edge keeps its square top corners
            box(c, xl, 0, W, H, scene.topY <= 1 ? 0 : r, r);
            c.fillStyle = scene.sheetColor;
            c.fill();

            const cl = xl + 14, cr = xr - 14, ct = scene.chamberTop - scene.topY, cb = scene.floorY - scene.topY, ch = cb - ct;
            if (ch < 4)
                return;
            const rr = Math.min(18, ch / 2);
            c.save();
            box(c, cl, ct, cr - cl, ch, rr, rr);
            c.clip();
            const glass = c.createLinearGradient(0, ct, 0, cb);
            glass.addColorStop(0, Qt.darker(scene.sheetColor, 1.8));
            glass.addColorStop(1, Qt.lighter(scene.sheetColor, 1.2));
            c.fillStyle = glass;
            c.fillRect(cl, ct, cr - cl, ch);

            // The level drops and a crater widens over the way out
            const pouring = scene._rung && scene.t > st.from;
            const lh = Math.max(st.level * 0.74 * ch, st.resid);
            const kc = !pouring ? 0 : st.s > 0 ? 0.92 * (1 - M.smooth(st.s / 0.3)) : 0.92 * M.smooth((scene.t - st.from) / 0.3);
            const wc = 50 + 230 * (1 - st.level);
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
            for (let i = 0; i < 110; i++) {
                const x = cl + M.rnd(i + 40) * (cr - cl);
                c.fillStyle = scene.sand[i % 3 === 0 ? 3 : 0];
                c.fillRect(x, cb - M.rnd(i + 900) * (cb - top(x)) * 0.94, 2, 2);
            }
            // A slant of light on the glass
            c.globalAlpha = 0.05;
            c.fillStyle = "#ffffff";
            c.beginPath();
            c.moveTo(cl + 30, ct);
            c.lineTo(cl + 90, ct);
            c.lineTo(cl + 40, cb);
            c.lineTo(cl - 20, cb);
            c.closePath();
            c.fill();
            c.restore();
            c.globalAlpha = 0.6;
            c.strokeStyle = Theme.outlineVariant;
            c.lineWidth = 1;
            box(c, cl + 0.5, ct + 0.5, cr - cl - 1, ch - 1, rr, rr);
            c.stroke();
        }
    }

    // What the sheet says
    Item {
        x: scene.cx - width / 2
        y: scene.topY
        width: scene.sheetW
        height: scene.sheetH
        clip: true
        opacity: scene.sheetOpacity

        // The last seconds: a large digit that beats once per second
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 3
            height: 46
            spacing: 14
            opacity: scene._rung ? 1 - M.clamp((scene.t - scene._ringAt) / 0.12) : M.clamp(scene.st.half * 2 - 0.5)

            StyledText {
                readonly property real secs: Math.max(0.001, scene._ringAt - scene.t)
                anchors.verticalCenter: parent.verticalCenter
                width: 50
                horizontalAlignment: Text.AlignHCenter
                text: Math.ceil(secs)
                font.pixelSize: 40
                font.weight: Font.ExtraBold
                color: Theme.primary
                scale: 1 + 0.28 * (1 - M.spring(Math.ceil(secs) - secs, 0.5, 30))
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                StyledText {
                    width: Math.min(implicitWidth, 180)
                    text: scene.shownName
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: Theme.surfaceText
                    elide: Text.ElideRight
                }
                StyledText {
                    text: "seconds left"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }
        }

        // Ringing: the name and the actions
        Item {
            width: scene.openW
            height: 52
            y: 6
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: M.clamp((scene.st.open - 0.35) * 2.5) * (1 - M.clamp((scene.st.s - M.CLOSE_S + 0.2) / 0.15))

            Rectangle {
                id: badge
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                radius: 20
                color: Theme.primaryContainer
                DankIcon {
                    anchors.centerIn: parent
                    name: "hourglass_bottom"
                    size: 22
                    color: Theme.primary
                }
            }
            Column {
                anchors.left: badge.right
                anchors.leftMargin: Theme.spacingM
                anchors.right: actionRow.left
                anchors.rightMargin: Theme.spacingM
                anchors.verticalCenter: parent.verticalCenter
                StyledText {
                    width: parent.width
                    text: scene.shownName
                    font.pixelSize: Theme.fontSizeXLarge
                    font.weight: Font.Bold
                    color: Theme.surfaceText
                    elide: Text.ElideRight
                }
                StyledText {
                    text: "Done"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }
            Row {
                id: actionRow
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingS

                Repeater {
                    model: [1, 5]
                    Rectangle {
                        id: chip
                        required property int modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: 76
                        height: 36
                        radius: chipArea.pressed ? 10 : 18
                        color: chipArea.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        Accessible.role: Accessible.Button
                        Accessible.name: "Add " + modelData + " min"
                        Behavior on radius {
                            NumberAnimation {
                                duration: 150
                            }
                        }
                        StyledText {
                            anchors.centerIn: parent
                            text: "+" + chip.modelData + " min"
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: Theme.surfaceText
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            enabled: scene.actionsLive
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: scene.extendRequested(chip.modelData)
                        }
                    }
                }
                // Pressed, the pill squares up
                Rectangle {
                    width: 98
                    height: 40
                    radius: stopArea.pressed ? 11 : 20
                    scale: stopArea.pressed ? 0.94 : 1
                    color: Theme.primary
                    Accessible.role: Accessible.Button
                    Accessible.name: "Stop"
                    Behavior on radius {
                        NumberAnimation {
                            duration: 150
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 150
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.spacingXS
                        DankIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "stop"
                            size: 20
                            filled: true
                            color: Theme.onPrimary
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Stop"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Bold
                            color: Theme.onPrimary
                        }
                    }
                    MouseArea {
                        id: stopArea
                        anchors.fill: parent
                        enabled: scene.actionsLive
                        cursorShape: Qt.PointingHandCursor
                        onClicked: scene.stopRequested()
                    }
                }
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
