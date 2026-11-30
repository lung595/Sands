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
// the whole screen holding a PourScene, the sand's sheet lent to that Island. It lives only inside the DuneAlert Loader, so nothing exists at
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
    // Given by the wiring: screen name → { host, surface, content, controller,
    // color, alpha } of an Island the sand can leave from, or null
    property var island: null
    // How solid the open sheet turns above the sand, 0..1
    property real sheetAlpha: 0.95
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
            // Takes no clicks: the buttons are in the Island
            mask: Region {}

            PourScene {
                id: pour
                anchors.fill: parent
                island: Qt.rect(pwin.sf.currentScreenX, pwin.sf.currentScreenY, pwin.sf.currentVisualWidth, pwin.sf.currentVisualHeight)
                name: root.name
                endAt: root.endAt
                ringing: root.ringing
                onStopRequested: root.stopRequested()
                onExtendRequested: minutes => root.extendRequested(minutes)
                // The sand is back up: the Island closes its sheet
                onClosingChanged: if (closing)
                    pwin.ctl.requestCollapse()
            }

            // The sheet the Island shows in place of its power menu for the
            // length of the alert. DMS has no plugin face for the Island yet
            // (2.2 brings one, see ROADMAP): like Shelf, Sands lends its own
            // face to a slot and gives the slot back afterwards.
            readonly property var sf: at.surface
            readonly property var ctl: at.controller
            property bool lent: false
            property var original: null
            Component {
                id: face
                PourFace {
                    scene: pour
                    controller: pwin.ctl
                    liveWidth: pwin.sf.currentVisualWidth
                    liveHeight: pwin.sf.currentVisualHeight
                    islandColor: pwin.at.color
                    islandAlpha: pwin.at.alpha
                    sheetAlpha: root.sheetAlpha
                    radius: pwin.ctl.cornerRadius ?? Theme.cornerRadius
                }
            }
            function open() {
                if (lent && !pour.closing && !ctl.expanded)
                    ctl.requestActivity("powermenu", true, false);
            }
            Component.onCompleted: {
                covered = CompositorService.fullscreenToplevelOnScreen(modelData);
                original = at.content.powerMenuExpandedComponent;
                at.content.powerMenuExpandedComponent = face;
                lent = true;
                open();
            }
            Component.onDestruction: {
                lent = false;
                try {
                    if (ctl.expanded && ctl.activeActivity === "powermenu")
                        ctl.requestCollapse();
                    if (at.content.powerMenuExpandedComponent === face)
                        at.content.powerMenuExpandedComponent = original;
                } catch (e) {} // the Island left first (screen unplugged)
            }
            // Only Stop and +N min close the sheet: a click elsewhere does not
            Binding {
                target: pwin.at.host.dismissWindow ?? null
                property: "visible"
                value: false
                when: pwin.lent && pwin.ctl.activeActivity === "powermenu"
                restoreMode: Binding.RestoreBindingOrValue
            }
            // shortcut: a free-floating Island keeps its own outside-click catcher, which DMS does not expose; hide it too if someone asks
            // Something else took the Island (a critical notification, the user's
            // launcher): the sheet opens again once the Island is free
            Connections {
                target: pwin.ctl
                function onExpandedChanged() {
                    if (!pwin.ctl.expanded)
                        reopen.restart();
                }
            }
            Timer {
                id: reopen
                interval: 300
                onTriggered: pwin.open()
            }
        }
    }
}
