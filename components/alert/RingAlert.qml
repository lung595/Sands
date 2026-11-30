import QtQuick
import Quickshell
import qs.Common
import qs.Services
import "AlertPolicy.js" as Policy
import "DuneStyles.js" as Styles
import "DuneMotion.js" as Motion
import "../daemon/Lifecycle.js" as Lifecycle
import "../daemon/Sound.js" as Sound

// Wires the visual alert to the timer engine: feeds the host with the saved
// choices and the state of the sound, and rings it when the engine rings.
// The sound, the DMS notification and the IPC are not touched here.
Item {
    id: root

    // The timer engine (TimerDaemon): ringing state, settings, the actions
    required property var engine
    // The alarm sound part, which owns the Do not disturb rule
    required property var sound

    // Several timers ending together share one dune named after the last one
    readonly property var lastRinging: Policy.lastRinging(engine.timers)
    // The saved choices, written by the rows of "Alerts & sounds"
    readonly property string kind: _read("alertKind", Policy.DEFAULT_KIND)
    readonly property string when: _read("alertWhen", Policy.DEFAULT_WHEN)
    readonly property string style: _read("duneStyle", Styles.DEFAULT)
    readonly property bool overFullscreen: _read("duneOverFullscreen", false) === true
    // All screens, the one with the focus at the ring point, or one by name
    readonly property string screen: Policy.screenOf(_read("alertScreen", Policy.DEFAULT_SCREEN))
    property int _seed: 1

    // The Island pour: Last grains leaves from the Island of a screen that has
    // one on its top edge. Switched off, or under Reduce motion, the plain dune stays.
    readonly property bool pours: Policy.kindOf(kind) === "dune" && Styles.pours(style, _read("pourFromIsland", true), SettingsData.reduceMotion)
    // The running timer in its last seconds, which the pour opens for
    readonly property var closing: Lifecycle.closing(engine.timers, engine.now)
    readonly property int _closingId: closing ? closing.id : -1

    // The Island of a screen the sand can leave from, or null. DMS 2.1 has no
    // plugin interface for the Island: Sands lends its sheet to the power menu
    // slot (DuneWindows). Every internal read here is checked first, so a DMS
    // that renames one keeps the plain dune.
    function _island(name) {
        if (!pours || typeof IslandHostRegistry === "undefined")
            return null;
        const hosts = Object.values(IslandHostRegistry.hosts ?? {});
        for (let i = 0; i < hosts.length; i++) {
            const h = hosts[i], sf = h?.surface, c = h?.islandController;
            // shortcut: top edge only, add the other edges when someone asks
            if (h?.screen?.name !== name || h.edge !== "top" || !sf || typeof sf.currentScreenX !== "number" || typeof sf.currentScreenY !== "number" || !(sf.currentVisualWidth > 0))
                continue;
            if (!["requestActivity", "requestCollapse", "markVisualsReady", "setVisualsReady", "setPowerMenuContentWidth", "setDestinationContentHeight"].every(f => typeof c?.[f] === "function") || typeof c.expanded !== "boolean" || typeof c.activeActivity !== "string" || !c.destinationState?.powermenu)
                continue;
            // An Island open on something else (the launcher…) keeps it: plain dune
            if (c.expanded && c.activeActivity !== "powermenu")
                continue;
            const content = _contentOf(sf);
            if (!content)
                continue;
            const col = sf.effectiveSurfaceColor ?? Theme.surface;
            return {
                "host": h,
                "surface": sf,
                "content": content,
                "controller": c,
                // The sheet turns this colour solid above the sand, over the Island's own see-through
                "color": Qt.rgba(col.r, col.g, col.b, 1),
                "alpha": col.a
            };
        }
        return null;
    }
    function _contentOf(node) {
        if (!node)
            return null;
        if (node.powerMenuExpandedComponent !== undefined)
            return node;
        const kids = node.children ?? [];
        for (let i = 0; i < kids.length; i++) {
            const found = _contentOf(kids[i]);
            if (found)
                return found;
        }
        return null;
    }
    readonly property bool _aimedAtIsland: _screenNames.some(n => _island(n) !== null)

    // A timer enters its last seconds: the sheet opens ahead of the ring. It
    // leaves them without ringing (paused, removed, more time): the sheet closes.
    on_ClosingIdChanged: {
        if (_closingId < 0) {
            if (alert.peeking)
                giveUp.restart();
            return;
        }
        giveUp.stop();
        if (!pours || alert.showing)
            return;
        _aim();
        if (_aimedAtIsland)
            alert.peek();
    }
    // The last seconds end one clock step before the ring is announced
    Timer {
        id: giveUp
        interval: 600
        onTriggered: if (alert.peeking)
            alert.dismiss()
    }
    // The screens of the alert on screen now, chosen when it starts
    property var _screenNames: []

    // Read by the settings page: greys the Edge halo card, holds the test button
    readonly property bool haloAvailable: alert.haloAvailable
    readonly property bool showing: alert.showing

    // Bumped when a setting of this plugin is saved, so the choices above are
    // read again without a restart. No timer, no polling.
    property int _rev: 0

    function _read(key, fallback) {
        _rev;
        return engine.setting(key, fallback);
    }

    // The output that has the focus, as DMS knows it from the compositor
    // (niri: the output of the focused workspace). "" when it cannot say.
    function _focusedName() {
        if (typeof CompositorService.getFocusedScreenName === "function")
            return CompositorService.getFocusedScreenName() || "";
        // Older DMS: only the screen itself is offered
        return CompositorService.getFocusedScreen()?.name ?? "";
    }

    // Chooses the screens of the alert that starts now. Kept for the whole
    // alert: moving the focus during the ring does not move the alert.
    function _aim() {
        const names = [];
        for (let i = 0; i < Quickshell.screens.length; i++)
            names.push(Quickshell.screens[i].name);
        _screenNames = Policy.screensFor(screen, names, screen === Policy.SCREEN_FOCUSED ? _focusedName() : "");
    }

    // "Test the alarm" of the settings page: the saved choice once, whatever
    // the moment, named "Pasta". Does nothing while an alert is on screen.
    function test() {
        if (alert.showing)
            return;
        _seed = (Date.now() % 65535) + 1;
        _aim();
        alert.test();
    }

    Connections {
        target: root.engine.pluginService ?? null
        ignoreUnknownSignals: true
        function onPluginDataChanged(pluginId) {
            if (pluginId === root.engine.pluginId)
                root._rev++;
        }
    }

    // What the alarm would sound like now, for the "only when muted" moment.
    // At the ring point, a ring of muted timers only is a muted ring too.
    // Read from the list, not from `ringing`: that binding may not be updated
    // yet when its handler below runs, and only the ring point reads this.
    readonly property var _soundState: ({
            choice: _read("sound", ""),
            volume: Sound.volumeOf(_read("volume", 80)),
            outputMuted: sound.muted() || AudioService.sink?.audio?.muted === true || !Lifecycle.audible(engine.timers),
            hasOutput: AudioService.sink !== null && AudioService.sink !== undefined
        })

    // The alert rises at each new ring (a second timer ending during the
    // first one raises it again, with the latest name); the end of every
    // ring takes it down.
    Connections {
        target: root.engine
        function onRang(ids) {
            root._seed = (Date.now() % 65535) + 1;
            // A second timer ending during the ring keeps the screens of the first
            if (!alert.showing || alert.testing)
                root._aim();
            alert.ring(true);
        }
        function onRingingChanged() {
            if (!root.engine.ringing)
                alert.dismiss();
        }
    }

    DuneAlert {
        id: alert
        kind: root.kind
        when: root.when
        soundState: root._soundState
        showOverFullscreen: root.overFullscreen
        screenNames: root._screenNames
        timerName: root.lastRinging ? root.engine.displayLabel(root.lastRinging) : root.closing ? root.engine.displayLabel(root.closing) : ""
        // The dune needs its whole rise before a test dismisses it
        testMs: root._aimedAtIsland ? 6500 : Policy.kindOf(root.kind) === "dune" ? Math.round(Motion.DURATION[Styles.drawnOf(root.style)] * 1000) + 1500 : 2500
        duneScene: DuneWindows {
            style: root.style
            // A test has no timer: same made-up name and reason as the halo test
            name: alert.testing ? "Pasta" : alert.timerName
            reason: alert.testing ? Policy.legendReason(alert.kind, "muted", { hasOutput: false }) : Policy.legendReason(alert.kind, root.when, root._soundState)
            overFullscreen: alert.showOverFullscreen
            seed: root._seed
            screenNames: root._screenNames
            ringing: !alert.peeking
            endAt: root.closing ? root.closing.endAt : 0
            island: name => root._island(name)
            sheetAlpha: Styles.sheetAlpha(root._read("pourOpacity", Styles.SHEET_DEFAULT))
            // "+1 min" on a ringing timer restarts it for that long; the ring ends and the sand goes back up
            onExtendRequested: minutes => {
                if (alert.testing)
                    alert.dismiss();
                else if (root.lastRinging)
                    root.engine.adjust(root.lastRinging.id, minutes * 60000);
            }
            onStopRequested: {
                if (alert.testing)
                    alert.dismiss();
                else
                    root.engine.dismissRinging();
            }
        }
    }
}
