import QtQuick
import QtQuick.Window
import QtQuick.Effects
import qs.Common
import "../../components/alert"
import "../../components/alert/PourMotion.js" as M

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
        width: 208
        height: 40
        radius: win.args.indexOf("square") >= 0 ? 0 : Math.min(Theme.cornerRadius * 2, height / 2)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, win.backdrop ? 0.7 : 0.75)
        // The real Island's motion (DMS VectorSpringMotion at its defaults:
        // stiffness 560, damping 37, 240 steps a second): width and height on
        // the same spring, so they leave and arrive together. Stepped in
        // seconds after the ring and never past the moment of the picture,
        // the size the scene asks for worked out at each step (its own clock
        // ticks too coarsely to say when): every run draws the same Island at
        // the same moment however late its timers fire, so the pictures of a
        // film are evenly spaced. A plain Timer, as in the scene: a frame
        // animation draws without pause here, and the timers then run fast.
        property real vw: 0
        property real vh: 0
        property int steps: 0
        function advance(to) {
            let w = width, h = height, want = Qt.size(w, h);
            // To the nearest step: the moment of the picture is given with a few decimals only
            for (; (steps + 1) / 240 <= Math.min(to, win.grabS) + 1 / 480; steps++) {
                const st = M.stateAt((steps + 1) / 240, scene._stopAt, scene.fall);
                want = st.s >= M.CLOSE_S ? Qt.size(208, 40) : st.slim >= 0.5 ? scene.slimSize : scene.openSize;
                vw += (560 * (want.width - w) - 37 * vw) / 240;
                vh += (560 * (want.height - h) - 37 * vh) / 240;
                w += vw / 240;
                h += vh / 240;
            }
            if (Math.abs(want.width - w) + Math.abs(want.height - h) + Math.abs(vw) + Math.abs(vh) < 0.07) {
                w = want.width;
                h = want.height;
                vw = vh = 0;
            }
            width = w;
            height = h;
        }
        Timer {
            interval: 16
            repeat: true
            running: win.rung
            onTriggered: island.advance((Date.now() - scene._t0) / 1000)
        }
        PourFace {
            // Still while the Island moves round it, as in the real one: a centre anchor moves in whole pixels and would shake
            x: (parent.width - width) / 2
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

    // Stop, the frame count and the picture on the wall clock since the ring:
    // the scene's frame clock makes Qt's timers run fast offscreen, so their
    // own intervals cannot be trusted here
    property bool stopped: false
    property bool counting: false
    Timer {
        interval: 5
        repeat: true
        running: win.rung
        onTriggered: {
            const now = (Date.now() - scene._t0) / 1000;
            if (win.stopS >= 0 && !win.stopped && now >= win.stopS) {
                win.stopped = true;
                scene.dismiss();
                // On the dot, however late this fires
                scene._stopAt = win.stopS;
            }
            if (!win.counting && now >= win.grabS - 1) {
                win.counting = true;
                win.frames = 0;
            }
            if (now < win.grabS)
                return;
            running = false;
            // The picture at the moment asked, not when this tick came
            if (scene.animating)
                scene.t = win.grabS;
            scene.breath = win.grabS;
            island.advance(win.grabS);
            win.contentItem.grabToImage(r => {
                console.warn("frames in the last second:", win.frames);
                r.saveToFile(win.args[win.at]);
                Qt.quit();
            });
        }
    }
}
