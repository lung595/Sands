pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.Common
import qs.Widgets
import "PourChambers.js" as Chambers
import "PourMotion.js" as M

// The sand's sheet inside the DMS Island: the name and the actions, over the
// glass chamber and the sand left in it. The Island loads it in the slot Sands borrows (DuneWindows) and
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

    // The chamber in the sheet: an even 6 px from the sides and the bottom, its
    // corners concentric with the sheet's. With the size of a device pixel and
    // where the sheet sits in the window, for the hairlines. Null while too small.
    function chamberBox() {
        const W = view.width, H = view.height, g = 6, ct = scene.sheet.head - 16 + 16 * scene.st.open, ch = H - g - ct;
        if (ch < 4 || W - 2 * g < 8)
            return null;
        const r = Math.max(0, Math.min(radius, H / 2, W / 2)), at = view.mapToItem(null, 0, 0);
        return {
            l: g,
            r: W - g,
            t: ct,
            b: H - g,
            m: W / 2,
            rr: Math.max(0, Math.min(r - g, ch / 2)),
            g: g,
            px: 1 / Screen.devicePixelRatio,
            ox: at.x,
            oy: at.y
        };
    }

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

    // The part of the sheet the Island shows. The Island gives the face its
    // settled size at once and grows or folds to it: the glass follows the
    // Island, not the face, or it would jump to the folded size in one frame.
    // Centred by hand: a centre anchor moves in whole pixels and would shake.
    // shortcut: takes the Island to fold about its own middle; one a screen edge pushes off its pill moves sideways as it narrows, and the glass lags it. Follow the Island's live place if someone has that setup
    Item {
        id: view
        readonly property real fold: face.scene.folded ? M.folded(face.liveWidth, face.scene.openSize.width, face.scene.slimSize.width) : 0
        x: (parent.width - width) / 2
        width: Math.max(0, Math.min(face.scene.openSize.width, face.liveWidth))
        height: Math.max(0, Math.min(face.scene.sheet.open + (face.scene.sheet.slim - face.scene.sheet.open) * fold, face.liveHeight))
    }

    // The sand on a layer of its own, blurred and cut to the glass, under the
    // sheet that paints the glass. The layer is `pad` larger than the sheet
    // all round, so the blur finds sand past the walls. Nothing here repaints
    // once the scene's clock has stopped.
    Item {
        id: behind
        anchors.fill: view
        anchors.margins: -pad
        readonly property real pad: 12
        // Changes only when the glass moves by a device pixel
        readonly property string glassAt: {
            const b = face.chamberBox();
            return b ? [b.l, b.r, b.t, b.b, b.rr].map(v => Math.round(v / b.px)).join() : "";
        }
        onGlassAtChanged: glassMask.requestPaint()

        Canvas {
            id: sandLayer
            anchors.fill: parent
            visible: false
            property real tt: face.scene.t
            onTtChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), b = face.chamberBox();
                c.reset();
                if (!b)
                    return;
                c.translate(behind.pad, behind.pad);
                Chambers.paintSand(c, b, face.scene, behind.pad);
            }
        }
        Canvas {
            id: glassMask
            anchors.fill: parent
            visible: false
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), b = face.chamberBox();
                c.reset();
                if (!b)
                    return;
                c.translate(behind.pad, behind.pad);
                Chambers.paintMask(c, b);
            }
        }
        MultiEffect {
            anchors.fill: parent
            source: sandLayer
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 16
            blur: Chambers.BLUR / 16
            maskEnabled: true
            maskSource: glassMask
        }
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
            const scene = face.scene, W = width, H = height;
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
            const b = face.chamberBox();
            if (!b)
                return;
            Chambers.paint(c, b, scene, {
                island: face.islandColor,
                primary: Theme.primary,
                text: Theme.surfaceText
            });
        }
    }

    // What the sheet says
    Item {
        anchors.fill: view
        clip: true

        // The name and the actions in two centred rows: the badge and the name, then the buttons
        Item {
            id: head
            readonly property real pad: 18
            // As wide as the folded sheet from the start, and centred: the
            // name and the buttons hold still while the Island moves round them
            x: (parent.width - width) / 2
            width: face.scene.slimSize.width
            height: face.scene.sheet.head
            opacity: M.clamp((face.scene.st.open - 0.35) * 2.5) * (1 - M.clamp((face.scene.st.s - M.CLOSE_S + 0.2) / 0.15))

            Rectangle {
                id: badge
                x: Math.max(head.pad, (head.width - 52 - title.width) / 2)
                y: 10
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
                id: title
                x: badge.x + 40 + Theme.spacingM
                y: 30 - height / 2
                width: Math.max(0, Math.min(Math.max(Math.ceil(nameSize.advanceWidth) + 1, doneText.implicitWidth), head.width - 2 * head.pad - 40 - Theme.spacingM))
                // The name's own width, to centre it: the text's implicit width follows its wrapping
                TextMetrics {
                    id: nameSize
                    text: nameText.text
                    font: nameText.font
                }
                StyledText {
                    id: nameText
                    width: parent.width
                    text: face.scene.shownName
                    font.pixelSize: Theme.fontSizeXLarge
                    font.weight: Font.Bold
                    color: Theme.surfaceText
                    // One line: StyledText wraps by default, and a long name would run over the sand
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }
                StyledText {
                    id: doneText
                    text: "Done"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }
            Row {
                id: actionRow
                x: (head.width - width) / 2
                y: 78 - height / 2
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
