import QtQuick
import qs.Common
import qs.Services
import "TimeParser.js" as TP
import "Timers.js" as Timers
import "Guide.js" as Guide
import "components/alert"
import "components/daemon"
import "components/daemon/History.js" as History
import "components/daemon/Lifecycle.js" as Lifecycle
import "components/daemon/Notifications.js" as Notifications
import "components/daemon/Retired.js" as Retired
import "components/daemon/Snooze.js" as Snooze
import "components/launcher/Section.js" as Section

// Timer engine, instantiated once. The bar and the launcher
// reach it through PluginService.pluginDaemonInstances["smartTimer"].
//
// A running timer does not store a remaining time but its end time
// (endAt): nothing drifts, and a DMS restart finds it exactly where it
// was. Every change replaces the `timers` array (QML bindings update) and
// is saved in the plugin state.
//
// This file owns the timer list, its actions and the clock. The rest has one
// file each in components/daemon/: TimerStore (persistence), AlarmSound
// (every sound), TimerNotifier (end notification), TimerIpc (the `dms ipc`
// commands), and the pure rules in the .js files next to them.
Item {
    id: root
    // Look of the panel's hourglass: "classic" or "glassOfTime"
    readonly property string hourglassStyle: SettingsData.pluginSettings["smartTimer"]?.hourglassStyle || "classic"
    // Looks of the panel's time journal and favourites, read the same way; raw
    // values, which the views clean (Variants.js). "" is the default look.
    readonly property string journalLook: SettingsData.pluginSettings["smartTimer"]?.journalLook || ""
    readonly property string favouritesLook: SettingsData.pluginSettings["smartTimer"]?.favouritesLook || ""

    property string pluginId: "smartTimer"
    property var pluginService: null

    // { id, label, kind: "duration"|"at", total, endAt, remaining,
    //   state: "running"|"paused"|"ringing", finishedAt, hue, muted }
    // Replaced only when the set or a timer changes (an action, a ring),
    // never by the clock: its `timersChanged` signal is what the launcher
    // section listens to (at most a few times per action, not every second).
    property var timers: []
    property real now: Date.now()

    // Set by the launcher when DMS asks for the Timers row (getSectionItems):
    // only a DMS with live sections does.
    property bool liveSections: false

    // Refreshes the Timers row of an open launcher, once DMS has asked for it.
    // An older DMS declares the same refresh signal but would run the open
    // search again: it is never called there. Never on the clock.
    onTimersChanged: Section.requestUpdate(PluginService, pluginId, liveSections)

    // Display order, see Lifecycle.sortTimers. Does not depend on the clock
    // (the order of end times does not change over time): recomputed only
    // when the list changes.
    readonly property var sorted: Lifecycle.sortTimers(timers)
    readonly property var primary: sorted.length > 0 ? sorted[0] : null
    readonly property int count: timers.length
    readonly property bool hasTimers: timers.length > 0
    readonly property bool ringing: timers.some(t => t.state === "ringing")
    // The pill shakes its bell only while a sound really plays, not for a muted ring
    readonly property bool soundActive: alarm.active

    // Timers stopped less than UNDO_MS ago, which undoRemove can bring back:
    // [{ timer, at }], oldest first. Memory only: a restart forgets them.
    // `removedChanged` tells the launcher when its "Stopped · Undo" card
    // comes and goes.
    property var removed: []

    // Durations used before, most frequent and recent first:
    // [{ ms, label, uses, last }]. Feeds a bare "timer" in the launcher.
    property var recents: []

    // Emitted when a timer starts or restarts: the pill then briefly
    // shows its name ("dynamic island" effect).
    signal timerStarted(int id)
    // Emitted once per timer when "2 min left" arrives (see NoticeRunner)
    signal noticeDue(int id)
    // Emitted once per clock step (or at startup) with the ids of the timers
    // that have just started ringing, latest last: the visual alert rises
    // again for each one. A timer that ended too long ago (see settle) is
    // not in it.
    signal rang(var ids)
    // The history file changed (a ring was kept, or it was erased)
    signal historyChanged
    // Opens/closes the panel on the active screen (keyboard shortcut, IPC).
    signal panelRequested(string screenName)

    property int _nextId: 1

    function setting(key, fallback) {
        return pluginService ? pluginService.loadPluginData(pluginId, key, fallback) : fallback;
    }

    function use24h() {
        return SettingsData.use24HourClock !== false;
    }

    // ------------------------------------------------------------------
    // Queries
    // ------------------------------------------------------------------

    // The pure logic lives in Timers.js (tested with gjs); these read the
    // daemon's clock for it
    function remainingOf(t, n) {
        return Timers.remainingOf(t, n === undefined ? now : n);
    }

    function progressOf(t) {
        return Timers.progressOf(t, now);
    }

    function find(id) {
        return timers.find(t => t.id === id) || null;
    }

    function displayLabel(t) {
        return Timers.displayLabel(t);
    }

    // ------------------------------------------------------------------
    // Sound (see AlarmSound.qml)
    // ------------------------------------------------------------------

    function soundPath(choice, custom) {
        return alarm.soundPath(choice, custom);
    }

    function previewSound(path) {
        alarm.preview(path);
    }

    function ringLimitMs() {
        return alarm.ringLimitMs();
    }

    // Ids of the rings the alarm sound plays for (_announce), read by _commit
    property var _soundIds: []
    function silence() {
        alarm.silence();
    }

    // ------------------------------------------------------------------
    // Actions
    // ------------------------------------------------------------------

    // Commits only when `fn` really changed the timer: no save and no
    // `timersChanged` for pausing a paused timer
    function _update(id, fn) {
        let changed = false;
        const list = timers.map(t => {
            if (t.id !== id)
                return t;
            const copy = Object.assign({}, t);
            fn(copy);
            changed = JSON.stringify(copy) !== JSON.stringify(t);
            return copy;
        });
        if (changed)
            _commit(list);
        return changed;
    }

    function _commit(list) {
        timers = list;
        now = Date.now();
        store.saveTimers(list, _nextId);
        // Nothing left that should be heard (stopped, or only muted rings);
        // only the timers that started the sound count, not an older Done one
        if (!Lifecycle.audible(list, _soundIds))
            silence();
        notifier.sync(list);
        _schedule();
    }

    function _remember(ms, label) {
        const list = Timers.remember(recents, ms, label, Date.now());
        recents = list;
        store.saveRecents(list);
    }

    // Hard limits: a script or a typo can't fill the disk or the bar.
    readonly property int maxTimers: 50
    readonly property string guideUrl: Guide.URL
    // The settings page presses and observes it (and its `clipboard`)
    readonly property alias report: reportService

    // The note the open panel shows ({ title, hint, anchor }, see Guide.js),
    // null when there is none
    property var note: null
    // Panels currently on screen; a note needs one, otherwise it is a toast
    property var _panels: []
    readonly property bool panelOpen: _panels.length > 0

    // Called by each panel when it shows or hides
    function panelShown(panel, on) {
        const rest = _panels.filter(p => p !== panel);
        _panels = on ? rest.concat([panel]) : rest;
        // A closed panel forgets its note: it would be stale when reopened
        if (!panelOpen)
            note = null;
    }

    // Says why something did not happen and what to do, with a link to the
    // guide section (value 10: never refuse silently). In the panel when it
    // is open, otherwise as a DMS toast. The link opens only on click.
    function explain(n) {
        if (panelOpen)
            note = n;
        else if (typeof ToastService !== "undefined")
            ToastService.showError(Guide.toastText(n), guideUrl + "#" + n.anchor);
    }

    function start(ms, label, kind, at, remember) {
        return startMany(ms, label, kind, at, 1, remember);
    }

    // « 4x 1h »: `count` timers of the same duration, saved in a single
    // write and remembered once in the recents, not four times.
    // Returns the first id, or -1 when nothing was started; how many
    // actually started, and why not, are kept for the IPC answer.
    property int lastStarted: 0
    property var lastRefusal: null
    function startMany(ms, label, kind, at, count, remember) {
        // An alarm's `ms` was computed when the query was typed: measure it
        // again, so a time that has passed since is refused, not started
        // with a negative total
        if (kind === "at" && at)
            ms = at - Date.now();
        ms = Math.round(ms);
        lastStarted = 0;
        if (!(ms >= 1000) || ms > TP.MAX_MS) {
            lastRefusal = Guide.rangeNote();
            explain(lastRefusal);
            return -1;
        }
        const wanted = kind === "at" ? 1 : Math.max(1, Math.min(TP.MAX_COUNT, Math.round(count || 1)));
        const n = Math.min(wanted, maxTimers - timers.length);
        lastStarted = Math.max(0, n);
        if (n <= 0) {
            lastRefusal = Guide.fullNote(maxTimers);
            explain(lastRefusal);
            return -1;
        }
        if (n < wanted)
            explain(Guide.partialNote(n, wanted, maxTimers));
        const t0 = Date.now();
        let list = timers;
        const ids = [];
        for (let i = 0; i < n; i++) {
            const t = Lifecycle.make(_nextId++, ms, label, kind, at, t0, TP.MAX_LABEL);
            t.hue = Timers.freeHue(list, hueCount);
            list = list.concat([t]);
            ids.push(t.id);
        }
        _commit(list);
        if (kind !== "at" && remember !== false)
            _remember(ms, (label || "").trim());
        ids.forEach(id => timerStarted(id));
        return ids[0];
    }

    // Each timer has its own color (sand, ring, list): the first
    // takes the accent color, the next ones neighboring hues. The first
    // free hue is reused, so colors stay stable.
    readonly property int hueCount: 6

    function colorFor(t) {
        const base = Theme.primary;
        const idx = t && t.hue !== undefined ? t.hue : 0;
        if (idx === 0)
            return base;
        const shifts = [0, 0.5, 0.17, 0.66, 0.33, 0.83];
        const h = (Math.max(0, base.hslHue) + shifts[idx % shifts.length]) % 1;
        return Qt.hsla(h, Math.max(0.45, base.hslSaturation), Math.min(0.78, Math.max(0.55, base.hslLightness)), 1);
    }

    // Same syntax as the launcher: startText("12 min pâtes").
    function startText(text) {
        const res = TP.parse(text, Date.now(), {
            keyword: true
        });
        if (res.length === 0)
            return null;
        // Understood but refused (out of range, no room left): r.started is 0
        const r = res[0];
        startMany(r.ms, r.label, r.kind, r.at, r.count);
        r.started = lastStarted;
        return r;
    }

    function pause(id) {
        const t0 = Date.now();
        return _update(id, t => Lifecycle.pause(t, t0));
    }

    function resume(id) {
        const t0 = Date.now();
        return _update(id, t => Lifecycle.resume(t, t0));
    }

    // Every running timer paused, or every paused one resumed, in one save;
    // returns how many changed
    function pauseAll() {
        const r = Lifecycle.pauseAll(timers, Date.now());
        if (r.changed > 0)
            _commit(r.list);
        return r.changed;
    }

    function resumeAll() {
        const r = Lifecycle.resumeAll(timers, Date.now());
        if (r.changed > 0)
            _commit(r.list);
        return r.changed;
    }

    // New name for timer `id`: emoji dropped, cut to MAX_LABEL. Refused
    // (false) when nothing is left or the timer is unknown.
    function rename(id, label) {
        const name = Timers.stripEmoji(label, TP.MAX_LABEL);
        if (name === "" || !find(id))
            return false;
        _update(id, t => t.label = name);
        return true;
    }

    // Sound on or off for this timer alone (saved with it). A muted timer
    // still rings: dune and notification, no sound. Muting the one that
    // sounds now silences it.
    function toggleMute(id) {
        return _update(id, t => {
            if (t.muted)
                delete t.muted;
            else
                t.muted = true;
        });
    }

    function toggle(id) {
        const t = find(id);
        if (!t)
            return false;
        if (t.state === "running")
            return pause(id);
        if (t.state === "paused")
            return resume(id);
        return dismiss(id);
    }

    // Adds (or removes) time. On a ringing timer: restarts it for
    // that duration ("+1 min" = repeat). Taking time off stops at 0:10.
    // Returns false when nothing changed (unknown id, already at 0:10,
    // over the maximum).
    function adjust(id, deltaMs) {
        const t0 = Date.now();
        let ok = false;
        return _update(id, t => {
            ok = Lifecycle.adjust(t, t0, deltaMs, TP.MAX_MS);
        }) && ok;
    }

    function restart(id) {
        const t0 = Date.now();
        Qt.callLater(() => root.timerStarted(id));
        return _update(id, t => Lifecycle.restart(t, t0));
    }

    // Stops timer `id`. A running or paused one can be brought back for
    // UNDO_MS with undoRemove (the "Stopped · Undo" card, `ipc undo`).
    function remove(id) {
        const r = Lifecycle.takeOut(timers, removed, id, Date.now());
        if (r.list)
            _commit(r.list);
        _keepRemoved(r.kept);
        return r.list !== null;
    }

    // Brings back timer `id` (-1: the last one stopped) as it was, its hue
    // changed only if a newer timer took it. False when too late.
    function undoRemove(id) {
        const r = Lifecycle.putBack(timers, removed, id, Date.now(), maxTimers);
        if (r.list) {
            const back = r.list[r.list.length - 1];
            const rest = r.list.slice(0, -1);
            if (rest.some(t => t.hue === back.hue))
                r.list[r.list.length - 1] = Object.assign({}, back, {
                    hue: Timers.freeHue(rest, hueCount)
                });
            _commit(r.list);
        }
        _keepRemoved(r.kept);
        return r.list !== null;
    }

    function _keepRemoved(kept) {
        if (kept.length === 0 && removed.length === 0)
            return;
        removed = kept;
        if (kept.length > 0) {
            undoWindow.interval = Math.max(10, kept[0].at + Lifecycle.UNDO_MS - Date.now());
            undoWindow.restart();
        } else {
            undoWindow.stop();
        }
    }

    function dismiss(id) {
        return remove(id);
    }

    function dismissRinging() {
        const list = timers.filter(t => t.state !== "ringing");
        if (list.length !== timers.length)
            _commit(list);
        silence();
    }

    function clear() {
        _commit([]);
    }

    // ------------------------------------------------------------------
    // Clock
    // ------------------------------------------------------------------

    function _tick() {
        const t0 = Date.now();
        now = t0;
        // Much later than planned: the machine slept, the ones that ended
        // meanwhile follow the "finished during sleep" rule
        const woke = _due > 0 && t0 - _due > Lifecycle.WAKE_GAP_MS;
        const r = Lifecycle.settle(timers, t0, woke ? wakeThresholdMs() : Infinity);
        // Subtle ticking during the last 10 seconds (optional), never for a muted timer
        if (r.fired.length === 0 && setting("tick", false) && !alarm.muted() && Lifecycle.inFinalSeconds(r.list.filter(t => !t.muted), t0))
            alarm.playTick();
        if (r.fired.length > 0) {
            _commit(r.list);
            _announce(r.fired, []);
        }
    }

    // "Ring a timer that finished during sleep if it is less than N min old"
    function wakeThresholdMs() {
        return Lifecycle.wakeMinutes(setting("wakeRingMinutes", Lifecycle.WAKE_DEFAULT)) * 60000;
    }

    // What follows a ring: only the timers in `fired` (just ended) and `again`
    // (ids still ringing from before a restart), never the ones already
    // handled. A fresh one sounds (unless muted), raises the dune and is
    // notified, unless the dune pours from the Island; a stale one gets a quiet note. Each one in `fired` gets its
    // journal line, once.
    function _announce(fired, again) {
        const fresh = fired.filter(f => !f.stale).map(f => f.id).concat(again);
        const rung = timers.filter(t => fresh.indexOf(t.id) >= 0 && t.state === "ringing");
        // A muted timer rings without sound
        if (Lifecycle.audible(rung)) {
            _soundIds = (alarm.active ? _soundIds : []).concat(rung.filter(t => !t.muted).map(t => t.id));
            alarm.startRinging();
        }
        fired.forEach(f => _keep(f.timer));
        fired.filter(f => f.stale).forEach(f => {
            if (setting("notify", false))
                notifier.tell(Notifications.staleCommand(displayLabel(f.timer), f.timer.finishedAt, use24h()));
        });
        if (rung.length > 0)
            // Latest last (sortTimers puts the latest ring first)
            rang(Lifecycle.sortTimers(rung).reverse().map(t => t.id));
        // After `rang`, so the alert has opened: the sand's sheet in the Island has
        // the same buttons, and a notification would take the Island from it
        if (!ringAlert.inIsland)
            rung.forEach(t => _notify(t));
    }

    // A timer that rings is kept in the private history; stopping or removing
    // one never reaches this. Written once, at the ring, never while it runs.
    function _keep(t) {
        // The name as typed, not the on-screen capital: History groups exact names
        history.append(History.fromTimer(Timers.savedName(t), t.finishedAt, t.total, t.snoozed ? "snooze" : (t.kind === "at" ? "at" : "")));
        historyChanged();
    }

    // Read side for the views, computed on demand only (one file read each):
    // `done` gets [{ name, ms }] for the local week holding `now`, longest first
    function historyThisWeek(done) {
        history.load(h => done(History.thisWeek(h, new Date())));
    }

    // `done` gets the most started names, more than the 3 shown because the
    // views drop the unnamed ones: [{ name, count, ms }]
    function historyFavourites(done) {
        history.load(h => done(History.favourites(h, History.FAVOURITES_MAX)));
    }

    // Empties the history (the settings "erase" action)
    function eraseHistory() {
        history.erase();
        historyChanged();
    }

    function _notify(t) {
        if (setting("notify", false))
            notifier.show(t, displayLabel(t), Notifications.body(t, use24h()));
    }

    // Wake-up aligned on the next change of the displayed second (≈ once
    // per second), and no wake-up at all when everything is paused.
    function _schedule() {
        const t0 = Date.now();
        const next = Lifecycle.nextDelay(timers, t0);
        if (next < 0) {
            ticker.stop();
            _due = 0;
            return;
        }
        ticker.interval = Math.max(8, next + 4);
        _due = t0 + ticker.interval;
        ticker.restart();
    }

    // When the planned tick should come (epoch ms), 0 when none is planned
    property real _due: 0

    // Forgets the stopped timers once their undo time is over
    Timer {
        id: undoWindow
        repeat: false
        onTriggered: root._keepRemoved(Lifecycle.pruneRemoved(root.removed, Date.now()))
    }

    Timer {
        id: ticker
        repeat: false
        onTriggered: {
            root._tick();
            root._schedule();
        }
    }

    TimerStore {
        id: store
        pluginService: root.pluginService
        pluginId: root.pluginId
    }

    HistoryStore {
        id: history
    }

    // DMS deletes nothing at uninstall: if our manifest is gone when the daemon
    // unloads, the history file and its folder go with it (value 12).
    HistorySweep {
        manifest: Qt.resolvedUrl("plugin.json")
        dir: history.dir
        path: history.path
    }

    AlarmSound {
        id: alarm
        engine: root
    }

    TimerNotifier {
        id: notifier
        onStopRequested: id => root.dismiss(id)
        onSnoozeRequested: id => root.adjust(id, Snooze.toMs(Snooze.DEFAULT_MINUTES))
    }

    // The anonymous report: built only when asked (button or `dms ipc call`)
    ReportService {
        id: reportService
        engine: root
    }

    TimerIpc {
        engine: root
        report: reportService
    }

    // Silent for now: the views listen to `noticeDue` in their own stories
    NoticeRunner {
        timers: root.timers
        // Read with every change of the list (the settings are not observable here)
        minutes: root.timers ? root.setting("noticeMinutes", undefined) : undefined
        onNoticeDue: id => root.noticeDue(id)
    }

    RingAlert {
        id: ringAlert
        engine: root
        sound: alarm
    }

    // Read by the settings page (Edge halo card, "Test the alarm")
    readonly property bool haloAvailable: ringAlert.haloAvailable
    readonly property bool alertShowing: ringAlert.showing

    // Shows the saved visual alert once; the sound is the caller's (previewSound)
    function testAlert() {
        ringAlert.test();
    }

    // ------------------------------------------------------------------
    // Startup
    // ------------------------------------------------------------------

    Component.onCompleted: {
        if (!pluginService)
            return;
        store.ensureLauncherDefault();
        if (store.dropRetiredSettings() && typeof ToastService !== "undefined")
            ToastService.showToast(Retired.toastText(Qt.locale().name), ToastService.levelInfo);

        const saved = store.read();
        const t0 = Date.now();
        const state = Lifecycle.restore(saved.timers, saved.nextId, t0, wakeThresholdMs());
        _nextId = state.nextId;
        recents = Timers.rankRecents(saved.recents, t0);
        store.loaded = true;
        timers = state.list;
        now = t0;
        // Saved as ringing at once: a second restart must not journal or
        // announce them again
        if (state.fired.length > 0)
            store.saveTimers(state.list, _nextId);
        _schedule();
        // Once every part is ready and the views can listen (rang)
        Qt.callLater(() => root._announce(state.fired, state.again));
    }

    Component.onDestruction: {
        ticker.stop();
        alarm.shutdown();
    }
}
