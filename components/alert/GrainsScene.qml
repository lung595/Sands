pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "DuneMotion.js" as Motion
import "SandTint.js" as Tint

// Option A "Last grains": the falling thread, the heap and the grains rolling
// ahead of the two fronts, drawn from the state DuneMotion gives for the
// current step. Matte on purpose: flat tints, no gloss and no highlight.
// The sand is a shader (shaders/dune_sand.frag) fed with the 24 column
// heights, so a step only changes a few numbers and nothing is rasterized on
// the CPU; once the band's timer has stopped, the state no longer changes and
// nothing is drawn again.
Item {
    id: scene

    // State of the current step (DuneMotion.stateAt)
    property var duneState: Motion.posed("grains")
    // Run seed, so the speckle of one alert is the same on every frame
    property int seed: 1

    // Share of the band the posed crest may reach; the rest is for the legend
    readonly property real reach: 0.62
    // Grain sizes 2 to 4 px, one grain per 160 px² of the scene, capped at
    // 1500 for a wide screen as the Canvas did, so the sand looks the same
    readonly property real speckCell: Math.sqrt(Math.max(160, width * height / 1500))

    // What a style built on this scene turns off or changes (WindScene): the
    // falling thread, and loose grains that hop on the sand instead of the floor
    property bool thread: true
    property bool grainsRide: false
    // Opacity of the lit edge along the windward slope (WindScene), 0 for none
    property real ridge: 0

    // Caption box in scene coordinates: tints behind it are held to a contrast
    // floor against the on-primary caption (set by the band)
    property real capLeft: 0
    property real capRight: 0
    property real capTop: height

    function _rgb(c) {
        return {
            r: c.r,
            g: c.g,
            b: c.b
        };
    }

    // Far colours and their free and capped limits, for continuous shading
    readonly property var _pal: Tint.palette(_rgb(Theme.primary), _rgb(Theme.onPrimary), _rgb(Theme.surfaceText))
    function _color(c) {
        return Qt.rgba(c.r, c.g, c.b, 1);
    }
    // The light flat tint (Tint.tints, plain[3]), for the loose grains
    readonly property color _light: _color(Tint.mix(_pal.base, _pal.lit, _pal.free.lit))

    // Surface y at share x of the width, linear between the column centres
    // (the shader has the same function, for the sand itself)
    function _surface(heights, x) {
        const n = heights.length, p = Math.max(0, Math.min(n - 1, x * n - 0.5));
        const i = Math.floor(p), j = Math.min(n - 1, i + 1), f = p - i;
        return height - (heights[i] * (1 - f) + heights[j] * f) * height * reach;
    }

    // The sand: outline, faces and speckle, then the wind's ridge over the
    // loose grains as the Canvas stroked it, both from the same shader. Sized
    // to the bottom of the scene the dune may reach (a wind front stands a
    // little over the posed crest), since the sky above it never changes
    Repeater {
        model: 2
        ShaderEffect {
            required property int index
            visible: index === 0 || scene.ridge > 0
            z: index * 2
            y: parent.height - height
            width: parent.width
            height: Math.min(parent.height, Math.ceil(parent.height * scene.reach * 1.15) + 4)

            readonly property var _h: scene.duneState.heights
            function _four(k) {
                return Qt.vector4d(_h[k] || 0, _h[k + 1] || 0, _h[k + 2] || 0, _h[k + 3] || 0);
            }
            readonly property point origin: Qt.point(x, y)
            readonly property point area: Qt.point(width, height)
            readonly property point sceneSize: Qt.point(parent.width, parent.height)
            readonly property real reach: scene.reach
            readonly property vector4d cap: Qt.vector4d(scene.capLeft, scene.capRight, scene.capTop, 4)
            readonly property vector4d h0: _four(0)
            readonly property vector4d h1: _four(4)
            readonly property vector4d h2: _four(8)
            readonly property vector4d h3: _four(12)
            readonly property vector4d h4: _four(16)
            readonly property vector4d h5: _four(20)
            readonly property color base: scene._color(scene._pal.base)
            readonly property color lit: scene._color(scene._pal.lit)
            readonly property color dark: scene._color(scene._pal.dark)
            readonly property vector4d lim: Qt.vector4d(scene._pal.free.lit, scene._pal.free.dark, scene._pal.capped.lit, scene._pal.capped.dark)
            readonly property point seedOff: {
                const r = Motion.rng(scene.seed);
                return Qt.point(Math.floor(r() * 1000), Math.floor(r() * 1000));
            }
            readonly property real cell: scene.speckCell
            readonly property real ridge: index === 1 ? scene.ridge : 0
            readonly property real body: index === 0 ? 1 : 0
            readonly property real crest: scene.duneState.crest * parent.width
            fragmentShader: Qt.resolvedUrl("shaders/dune_sand.frag.qsb")
        }
    }

    // The thread falls from the top edge while the heap grows under it
    Rectangle {
        readonly property real t: scene.duneState.step / Motion.STEP_HZ
        visible: scene.thread && !scene.duneState.done && t < 1.5
        z: 1
        x: Math.round(scene.width / 2) - 1
        width: 2
        height: Math.max(0, Math.min(scene._surface(scene.duneState.heights, 0.5), scene.height * Math.min(1, t / 0.4)))
        color: scene._color(scene._pal.base)
    }

    // Loose grains: y is a share of the band height above the floor. Clipped
    // to the scene, as the wind blows some of them past its edge
    Item {
        anchors.fill: parent
        z: 1
        clip: true
        Repeater {
            model: Motion.GRAINS.grains
            Rectangle {
                required property int index
                readonly property var g: scene.duneState.grains[index] || null
                visible: g !== null
                x: g ? Math.round(g.x * scene.width) : 0
                y: g ? Math.round((scene.grainsRide ? scene._surface(scene.duneState.heights, Math.max(0, Math.min(1, g.x))) : scene.height) - g.y * scene.height * scene.reach - 3) : 0
                width: 3
                height: 3
                color: scene._light
            }
        }
    }
}
