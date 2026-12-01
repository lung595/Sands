import QtQuick
import QtQuick.Window
import QtQuick.Effects
import qs.Common
import "../../components/alert"

// Offscreen render of the Island pour from a made-up timer and a stand-in Island.
// Usage: QT_QPA_PLATFORM=offscreen qml-qt6 -I imports pour.qml -- [light] [square] [backdrop] [wall=FILE] [palette=FILE] [width=N] [name=...] <out.png> <grab s> [stop s]
// `square` gives the Island square corners, `width=N` the width of the screen, `name=` the timer's name.
// `backdrop` puts a colourful wallpaper behind, blurred under the Island as the compositor does, to judge the see-through.
// `wall=` puts that picture there instead; `palette=` takes the colours of a DMS dms-colors.json (needs QML_XHR_ALLOW_FILE_READ=1).
// The sand blurred behind the glass needs a GPU scene graph: QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl.
// Prints the frames drawn in the second before the picture: 0 once the sand has settled.
// Times are seconds after the ring: the moment of the picture and the optional stop.
// The ring comes 400 ms after the start, once the first frames are drawn, so an early picture is on time.
Window {
    id: win

    readonly property var args: Qt.application.arguments
    readonly property int at: args.findIndex(a => a.slice(-4) === ".png")
    readonly property real grabS: parseFloat(args[at + 1])
    readonly property real stopS: args.length > at + 2 ? parseFloat(args[at + 2]) : -1
    function arg(key, fallback) {
        const found = args.find(a => a.slice(0, key.length + 1) === key + "=");
        return found ? found.slice(key.length + 1) : fallback;
    }

    readonly property string wallFile: arg("wall", "")
    readonly property bool backdrop: args.indexOf("backdrop") >= 0 || wallFile !== ""
    // The colours DMS made from a wallpaper, in place of the stand-in theme's
    Component.onCompleted: {
        const file = arg("palette", "");
        if (!file)
            return;
        const x = new XMLHttpRequest();
        x.open("GET", "file://" + file, false);
        x.send();
        const c = JSON.parse(x.responseText).colors[Theme.light ? "light" : "dark"];
        Theme.primary = c.primary;
        Theme.primaryContainer = c.primary_container;
        Theme.onPrimary = c.on_primary;
        Theme.surface = c.surface;
        Theme.surfaceContainerHigh = c.surface_container_high;
        Theme.surfaceContainerHighest = c.surface_container_highest;
        Theme.surfaceText = c.on_surface;
        Theme.surfaceVariantText = c.on_surface_variant;
    }
    // The ring: the scene's clock starts over and the Island opens
    property bool rung: false
    Timer {
        interval: 400
        running: true
        onTriggered: {
            scene._t0 = Date.now();
            scene.t = 0;
            win.rung = true;
        }
    }
    property int frames: 0
    onFrameSwapped: frames++

    width: parseInt(arg("width", "1920"))
    height: 1080
    visible: true
    color: Theme.surfaceContainerHigh

    // A made-up wallpaper, and the part of it under the Island blurred
    Rectangle {
        id: wall
        anchors.fill: parent
        visible: win.backdrop
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#1f6f8b" }
            GradientStop { position: 0.5; color: "#f2a65a" }
            GradientStop { position: 1; color: "#7b2d8e" }
        }
        Repeater {
            model: win.backdrop && !win.wallFile ? 90 : 0
            Rectangle {
                required property int index
                readonly property real seed: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
                x: (Math.abs(Math.sin(index * 78.233) * 9631.77) % 1) * win.width - width / 2
                y: (Math.abs(Math.sin(index * 39.425) * 5417.31) % 1) * 420 - height / 2
                width: 30 + 170 * seed
                height: width * (0.5 + seed)
                radius: index % 3 === 0 ? 4 : width / 2
                rotation: 360 * seed
                color: ["#e63946", "#f1faee", "#2a9d8f", "#ffd166", "#264653", "#ef476f", "#06d6a0", "#118ab2"][index % 8]
            }
        }
        Image {
            anchors.fill: parent
            visible: win.wallFile !== ""
            source: win.wallFile ? "file://" + win.wallFile : ""
            fillMode: Image.PreserveAspectCrop
        }
    }
    Item {
        id: islandShape
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            x: island.x
            y: island.y
            width: island.width
            height: island.height
            radius: island.radius
        }
    }
    MultiEffect {
        anchors.fill: wall
        visible: win.backdrop
        source: wall
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 48
        maskEnabled: true
        maskSource: islandShape
    }

    // A stand-in for the DMS Island: it grows to the size the face asks for
    Rectangle {
        id: island
        x: (win.width - width) / 2
        y: 8
        z: 1
        // At rest until the ring, then it opens as the real one does
        width: !win.rung || scene.closing ? 208 : scene.faceSize.width
        height: !win.rung || scene.closing ? 40 : scene.faceSize.height
        radius: win.args.indexOf("square") >= 0 ? 0 : Math.min(Theme.cornerRadius * 2, height / 2)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, win.backdrop ? 0.7 : 0.75)
        Behavior on width {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
        PourFace {
            anchors.horizontalCenter: parent.horizontalCenter
            width: scene.faceSize.width
            height: scene.faceSize.height
            scene: scene
            liveWidth: island.width
            liveHeight: island.height
            islandColor: Theme.surface
            islandAlpha: win.backdrop ? 0.7 : 0.75
            radius: island.radius
        }
    }

    PourScene {
        id: scene
        anchors.fill: parent
        island: Qt.rect(island.x, island.y, island.width, island.height)
        name: win.arg("name", "Pasta")
        onFinished: console.warn("finished")
    }

    Timer {
        interval: Math.max(1, win.stopS * 1000)
        running: win.rung && win.stopS >= 0
        onTriggered: scene.dismiss()
    }
    Timer {
        interval: Math.max(1, win.grabS * 1000 - 1000)
        running: win.rung
        onTriggered: win.frames = 0
    }
    Timer {
        interval: win.grabS * 1000
        running: win.rung
        onTriggered: win.contentItem.grabToImage(r => {
            console.warn("frames in the last second:", win.frames);
            r.saveToFile(win.args[win.at]);
            Qt.quit();
        })
    }
}
