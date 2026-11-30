pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Services
import "AlertPolicy.js" as Policy
import "PourMotion.js" as Motion

// Scene of the dune kind: one bottom-edge layer window per screen holding a
// DuneBand, or, on a screen whose Island can pour (`island`), one window over
// the whole screen holding a PourScene. It lives only inside the DuneAlert Loader, so nothing exists at
// rest. Like every scene it honours dismiss() and emits finished.
Item {
    id: root

    property string style: ""
    property string name: ""
    property string reason: ""
    property bool overFullscreen: false
    property int seed: 1
    // Names of the screens to draw on, taken at the ring point; a list that
    // matches no screen draws on all of them
    property var screenNames: []
    // False while the scene is open ahead of the ring: only the pour shows then
    property bool ringing: true
    // When the timer the scene opened for rings, ms since the epoch
    property double endAt: 0
    // Given by the wiring: screen name → { x, y, width, height, radius, color }
    // of an Island the sand can leave from, or null
    property var island: null
    // Read once, as the scene opens: an Island that moves or opens during the
    // alert does not swap the windows
    property var _islands: ({})
    Component.onCompleted: {
        const found = {};
        const list = Policy.pickScreens(Quickshell.screens, screenNames);
        for (let i = 0; i < list.length; i++) {
            const at = island ? island(list[i].name) : null;
            if (at)
                found[list[i].name] = at;
        }
        _islands = found;
    }
    readonly property bool _pours: Object.keys(_islands).length > 0

    readonly property int bandHeight: 200

    signal finished
    signal stopRequested
    signal extendRequested(int minutes)

    // Starts the exit (150 ms fade out, or the sand going back up); the windows go once it has ended
    function dismiss() {
        _shown = false;
        linger.restart();
    }

    property bool _shown: true

    // Keeps the windows just long enough for the fade out; one-shot
    Timer {
        id: linger
        interval: root._pours ? Motion.EXIT_S * 1000 + 50 : 200
        onTriggered: root.finished()
    }

    Variants {
        model: Array.prototype.filter.call(Policy.pickScreens(Quickshell.screens, root.screenNames), s => !root._islands[s.name])

        PanelWindow {
            id: win

            required property var modelData
            // Snapshot when the window is created (D482): a window entering or
            // leaving full screen during the ring does not replay the rise
            property bool covered: false
            Component.onCompleted: covered = CompositorService.fullscreenToplevelOnScreen(modelData)

            screen: modelData
            visible: root.ringing && Policy.shouldShow(Policy.DEFAULT_KIND, "always", {}, covered, root.overFullscreen)
            color: "transparent"
            anchors {
                left: true
                right: true
                bottom: true
            }
            implicitHeight: root.bandHeight
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "dms:sands-dune"
            WlrLayershell.layer: root.overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            // Only the legend takes clicks; the dune lets everything through
            mask: Region {
                item: band.legendVisible ? band.legend : null
            }

            DuneBand {
                id: band
                anchors.fill: parent
                shown: win.visible && root._shown
                style: root.style
                name: root.name
                reason: root.reason
                reduceMotion: SettingsData.reduceMotion
                seed: root.seed
                onStopRequested: root.stopRequested()
            }
        }
    }

    Variants {
        model: Array.prototype.filter.call(Policy.pickScreens(Quickshell.screens, root.screenNames), s => !!root._islands[s.name])

        PanelWindow {
            id: pwin

            required property var modelData
            readonly property var at: root._islands[modelData.name]
            property bool covered: false
            Component.onCompleted: covered = CompositorService.fullscreenToplevelOnScreen(modelData)
            readonly property bool shown: root._shown
            onShownChanged: if (!shown)
                pour.dismiss()

            screen: modelData
            visible: Policy.shouldShow(Policy.DEFAULT_KIND, "always", {}, covered, root.overFullscreen)
            color: "transparent"
            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "dms:sands-pour"
            // Above the Island, whatever layer its bar is on
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            // Only the buttons take clicks; everything else lets them through
            mask: Region {
                item: pour.actionsLive ? pour.actions : null
            }

            PourScene {
                id: pour
                anchors.fill: parent
                island: Qt.rect(pwin.at.x, pwin.at.y, pwin.at.width, pwin.at.height)
                islandRadius: pwin.at.radius
                sheetColor: pwin.at.color
                name: root.name
                endAt: root.endAt
                ringing: root.ringing
                onStopRequested: root.stopRequested()
                onExtendRequested: minutes => root.extendRequested(minutes)
            }
        }
    }
}
