pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.Common
import qs.Widgets
import "PourChambers.js" as Chambers
import "PourMotion.js" as M
import qs.DCommon.Widgets as DC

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
    // sheet. The sand and the glass's mask are shaded on the GPU like the
    // sheet (shaders/pour_chamber.frag, from the sheet's numbers), `pad`
    // larger than the sheet all round, so the blur finds sand past the walls.
    Item {
        id: behind
        anchors.fill: view
        anchors.margins: -pad
        readonly property real pad: 12

        ShaderEffect {
            id: sandLayer
            anchors.fill: parent
            visible: false
            readonly property real mode: 1
            readonly property real pad: behind.pad
            readonly property point area: Qt.point(width, height)
            readonly property real hasGlass: sheet.hasGlass
            readonly property vector4d box: sheet.box
            readonly property real px: sheet.px
            readonly property real lh: sheet.lh
            readonly property real kc: sheet.kc
            readonly property real wc: sheet.wc
            readonly property real specks: sheet.specks
            readonly property color sand0: sheet.sand0
            readonly property color sand1: sheet.sand1
            readonly property color sand2: sheet.sand2
            readonly property color sand3: sheet.sand3
            fragmentShader: sheet.fragmentShader
        }
        ShaderEffect {
            id: glassMask
            anchors.fill: parent
            visible: false
            // Without a layer of its own the MultiEffect finds an empty mask and shows no sand
            layer.enabled: true
            readonly property real mode: 2
            readonly property real pad: behind.pad
            readonly property point area: Qt.point(width, height)
            readonly property real hasGlass: sheet.hasGlass
            readonly property vector4d glass: sheet.glass
            readonly property real rr: sheet.rr
            readonly property real px: sheet.px
            fragmentShader: sheet.fragmentShader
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

    // The sheet under the name and the actions and the glass chamber in it,
    // shaded on the GPU (shaders/pour_chamber.frag) from the numbers below.
    // They follow the scene's clock, so nothing is drawn again once it has
    // stopped.
    ShaderEffect {
        id: sheet
        anchors.fill: view
        readonly property real mode: 0
        readonly property real pad: 0
        readonly property var b: face.chamberBox()
        readonly property var lv: b ? Chambers.live(face.scene, b) : null
        readonly property var gl: b ? Chambers.glass(b) : null
        readonly property var tn: Chambers.tones({
            island: face.islandColor,
            primary: Theme.primary,
            text: Theme.surfaceText
        })
        readonly property point area: Qt.point(width, height)
        readonly property real sheetR: Math.max(0, Math.min(face.radius, height / 2, width / 2))
        // The Island's own look at the top, turning sheetAlpha solid at 70 % of the height
        readonly property real fadeA: face.sheetAlpha > face.islandAlpha ? (face.sheetAlpha - face.islandAlpha) / (1 - face.islandAlpha) : 0
        readonly property color island: face.islandColor
        readonly property real hasGlass: b ? 1 : 0
        readonly property vector4d box: b ? Qt.vector4d(b.l, b.t, b.r, b.b) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d glass: gl ? Qt.vector4d(gl.l, gl.t, gl.r, gl.b) : Qt.vector4d(0, 0, 0, 0)
        readonly property real rr: b ? b.rr : 0
        readonly property real px: 1 / Screen.devicePixelRatio
        readonly property real mouth: 9 * face.scene.st.open
        readonly property real run: lv ? Math.max(lv.flow, lv.back) : 0
        readonly property real neckW: lv ? lv.neck : 0
        readonly property real dark: tn.dark ? 1 : 0
        readonly property color primary: Theme.primary
        readonly property color light: tn.light
        readonly property color shade: tn.shade
        readonly property real lh: lv ? lv.lh : 0
        readonly property real kc: lv ? lv.kc : 0
        readonly property real wc: lv ? lv.wc : 1
        // The specks were drawn for a chamber 628 px wide: fewer in a narrower one
        readonly property real specks: lv ? Math.round(110 * lv.wide) : 1
        readonly property color sand0: face.scene._rgba[0]
        readonly property color sand1: face.scene._rgba[1]
        readonly property color sand2: face.scene._rgba[2]
        readonly property color sand3: face.scene._rgba[3]
        fragmentShader: Qt.resolvedUrl("shaders/pour_chamber.frag.qsb")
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
                DC.DIcon {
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
                        DC.DIcon {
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
