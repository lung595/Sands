pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import "PourMotion.js" as M

// The sand's sheet inside the DMS Island: the glass chamber and the sand left
// in it, the last seconds' countdown, then the name and the actions once
// ringing. The Island loads it in the slot Sands borrows (DuneWindows) and
// draws the sheet itself, so colour, blur, shadow and corners are the user's
// DMS ones. The clock and the sand tints come from the PourScene.
Item {
    id: face

    required property var scene
    // The Island's controller, told the size of the sheet; null in the preview
    property var controller: null
    // How much of the Island shows now, while it opens or closes
    property real liveWidth: width
    property real liveHeight: height
    // The Island's colour, opaque, and its own see-through
    property color islandColor: Theme.surface
    property real islandAlpha: 1
    // How solid the sheet turns above the sand, 0..1
    property real sheetAlpha: 0.95
    // Bottom corners of the Island's sheet
    property real radius: Theme.cornerRadius

    readonly property size want: scene.faceSize
    onWantChanged: report()
    function report() {
        controller?.setPowerMenuContentWidth(want.width);
        controller?.setDestinationContentHeight("powermenu", want.height);
    }
    Component.onCompleted: {
        report();
        controller?.markVisualsReady("powermenu");
    }
    Component.onDestruction: controller?.setVisualsReady("powermenu", false)

    // The part of the sheet the Island shows: the face is laid out at the
    // settled size, the Island grows to it
    Item {
        id: view
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, Math.min(face.width, face.liveWidth))
        height: Math.max(0, Math.min(face.height, face.liveHeight))
    }

    Canvas {
        id: sheet
        anchors.fill: view
        property real tt: face.scene.t
        onTtChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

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
            const scene = face.scene, st = scene.st, W = width, H = height, m = W / 2;
            const r = Math.max(0, Math.min(face.radius, H / 2, W / 2));
            // The Island's own look at the top, turning sheetAlpha solid at 70 % of the height
            const a = face.islandAlpha, o = face.sheetAlpha > a ? (face.sheetAlpha - a) / (1 - a) : 0;
            if (o > 0 && H > 0) {
                const col = face.islandColor, fade = c.createLinearGradient(0, 0, 0, H);
                fade.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0));
                fade.addColorStop(0.7, Qt.rgba(col.r, col.g, col.b, o));
                fade.addColorStop(1, Qt.rgba(col.r, col.g, col.b, o));
                box(c, 0, 0, W, H, 0, r);
                c.fillStyle = fade;
                c.fill();
            }
            // The chamber: an even 6 px from the sides and the bottom, its corners concentric with the sheet's
            const g = 6, cl = g, cr = W - g, ct = 52 + 16 * st.open, cb = H - g, ch = cb - ct;
            if (ch < 4 || cr - cl < 8)
                return;
            const rr = Math.max(0, Math.min(r - g, ch / 2));
            c.save();
            box(c, cl, ct, cr - cl, ch, rr, rr);
            c.clip();
            const glass = c.createLinearGradient(0, ct, 0, cb);
            glass.addColorStop(0, Qt.darker(face.islandColor, 1.8));
            glass.addColorStop(1, Qt.lighter(face.islandColor, 1.2));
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
        anchors.fill: view
        clip: true

        // The last seconds: a large digit that beats once per second
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 3
            height: 46
            spacing: 14
            opacity: face.scene._rung ? 1 - M.clamp((face.scene.t - face.scene._ringAt) / 0.12) : M.clamp(face.scene.st.half * 2 - 0.5)

            StyledText {
                readonly property real secs: Math.max(0.001, face.scene._ringAt - face.scene.t)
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
                    text: face.scene.shownName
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
            width: parent.width
            height: 52
            y: 6
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: M.clamp((face.scene.st.open - 0.35) * 2.5) * (1 - M.clamp((face.scene.st.s - M.CLOSE_S + 0.2) / 0.15))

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
                    text: face.scene.shownName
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
                            enabled: face.scene.actionsLive
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: face.scene.extendRequested(chip.modelData)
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
                        enabled: face.scene.actionsLive
                        cursorShape: Qt.PointingHandCursor
                        onClicked: face.scene.stopRequested()
                    }
                }
            }
        }
    }
}
