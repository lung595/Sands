pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "../daemon/PlainText.js" as PlainText
import "PourMotion.js" as M
import "SandTint.js" as Tint

// The Island pour, the part over the whole screen: at the ring the Island
// opens its own sheet (PourFace), the sand falls through its bottom edge and
// heaps into the dune; Stop sends the sand back up. This item keeps the clock both share. Pure of windows, so the layer
// host, the preview and the tests use the same item. Cost rules as for the
// band: one clock steps once a frame and stops by itself once the sand has
// settled (a 20 fps tick then keeps the dune breathing), and the sand is
// drawn by shaders from a handful of numbers, never by JS.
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
    // The open sheet, two centred rows over the sand. w and open: width and
    // height with the sand; slimW and slim: once it is out; head: where the
    // chamber starts
    readonly property var sheet: ({
            w: 432,
            slimW: 302,
            open: 264,
            slim: 172,
            head: 108
        })

    // The buttons of the sheet take clicks
    readonly property bool actionsLive: st.s < 0 && st.open > 0.6
    readonly property bool animating: clock.running
    readonly property var st: M.stateAt(t, _stopAt, fall)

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

    // Seconds since the ring: the scene is created by it
    property real t: 0
    property double _t0: Date.now()
    property real _stopAt: Infinity

    Component.onCompleted: {
        _restW = island.width;
        _restTop = island.y;
        _lastName = name;
        _t0 = Date.now();
    }

    // One step a frame, in time with the screen whatever its rate
    FrameAnimation {
        id: clock
        running: !scene.st.still && !scene.st.done
        onTriggered: {
            scene.t = (Date.now() - scene._t0) / 1000;
            scene.breath = scene.t;
            if (scene.st.done)
                scene.finished();
        }
    }

    readonly property real cx: island.x + island.width / 2
    // Where the sand leaves the Island: the bottom edge of its sheet, as it opens
    readonly property real exitY: island.y + island.height
    // The Island at rest, read once as the scene opens
    property real _restW: 208
    property real _restTop: 0
    // Seconds from the open sheet to the floor of the screen
    readonly property real fall: M.fallT(height - 24 - (_restTop + sheet.open))
    // The sheet the Island opens to, never narrower than the Island at rest:
    // open at the ring, lower and narrower once the sand is out. Steps: both
    // sizes change at once and the Island moves them on one spring, so the
    // fold is one move
    readonly property bool folded: st.slim >= 0.5
    readonly property size openSize: Qt.size(Math.max(sheet.w, _restW), sheet.open)
    readonly property size slimSize: Qt.size(Math.max(sheet.slimW, _restW), sheet.slim)
    readonly property size faceSize: folded ? slimSize : openSize
    // The sand is back up: the Island closes its sheet
    readonly property bool closing: st.s >= M.CLOSE_S

    function _rgb(c) {
        return {
            r: c.r,
            g: c.g,
            b: c.b
        };
    }
    // [deep shade, shade, base, light]: the flat tints of the Last grains dune,
    // pushed warm, as CSS for the sheet's canvases
    readonly property var sand: Tint.tints(Tint.warm(_rgb(Theme.primary)), _rgb(Theme.onPrimary), _rgb(Theme.surfaceText)).plain.map(Tint.css)

    // Breath of the idle life (ripples, glints, the ember of the glow): the
    // scene's clock while the sand moves, then a slow tick of its own while it
    // waits for Stop, so the shaders draw 20 frames a second at rest
    property real breath: 0
    Timer {
        id: idle
        interval: 50
        repeat: true
        running: scene.st.still
        onTriggered: scene.breath = (Date.now() - scene._t0) / 1000
    }
    readonly property bool breathing: idle.running

    // Everything below is drawn on the GPU from a few numbers a frame
    // (shaders/): a column under the Island and a band at the bottom for the
    // dune, the threads and the glow, and the loose grains over the whole
    // scene, of which only the grains themselves are shaded
    readonly property real bandH: 280
    readonly property var _rgba: Tint.tints(Tint.warm(_rgb(Theme.primary)), _rgb(Theme.onPrimary), _rgb(Theme.surfaceText)).plain.map(c => Qt.rgba(c.r, c.g, c.b, 1))
    // The warm light where the sand lands: the lightest sand tint, brighter
    readonly property color glow: Qt.lighter(_rgba[3], 1.25)

    component Field: ShaderEffect {
        readonly property point origin: Qt.point(x, y)
        readonly property point area: Qt.point(width, height)
        readonly property real t: scene.t
        readonly property real s: scene.st.s
        readonly property real heap: scene.st.heap
        readonly property real breath: scene.breath
        readonly property real cx: scene.cx
        readonly property real yF: scene.exitY
        readonly property real sceneH: scene.height
        readonly property real fall: scene.fall
        readonly property color deep: scene._rgba[0]
        readonly property color shade: scene._rgba[1]
        readonly property color base: scene._rgba[2]
        readonly property color light: scene._rgba[3]
        readonly property color glow: scene.glow
        fragmentShader: Qt.resolvedUrl("shaders/pour_field.frag.qsb")
    }
    Field {
        x: scene.cx - width / 2
        width: 160
        height: Math.max(0, parent.height - scene.bandH)
    }
    Field {
        y: parent.height - height
        width: parent.width
        height: scene.bandH
    }
    ShaderEffect {
        anchors.fill: parent
        readonly property real t: scene.t
        readonly property real s: scene.st.s
        readonly property real heap: scene.st.heap
        readonly property real breath: scene.breath
        readonly property real cx: scene.cx
        readonly property real yF: scene.exitY
        readonly property real sceneH: scene.height
        readonly property real fall: scene.fall
        readonly property color shade: scene._rgba[1]
        readonly property color base: scene._rgba[2]
        readonly property color light: scene._rgba[3]
        readonly property color glow: scene.glow
        // 4 columns a grain, 580 grains (pour_grains.vert)
        mesh: GridMesh {
            resolution: Qt.size(2320, 1)
        }
        vertexShader: Qt.resolvedUrl("shaders/pour_grains.vert.qsb")
        fragmentShader: Qt.resolvedUrl("shaders/pour_grains.frag.qsb")
    }
}
