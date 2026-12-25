import QtQuick
import qs.Common
import qs.Services
import "TimeParser.js" as TP
import "Preview.js" as Preview
import "Guide.js" as Guide
import "components/launcher/Section.js" as Section
import "components/favourites/Pins.js" as Pins
import "diagnostics/Log.js" as Log
import "components/launcher"

// Launcher provider. No prefix by default: it only answers when the
// input looks like a duration (« timer 20 min », « 1h30 pâtes », « à 18h »),
// and stays invisible for every other search.
Item {
    id: root

    property var pluginService: null
    property string pluginId: "smartTimer"

    signal itemsChanged

    readonly property var daemon: PluginService.pluginDaemonInstances[pluginId] ?? null
    readonly property bool use24h: SettingsData.use24HourClock !== false

    // ------------------------------------------------------------------
    // The "Timers" row of Spotlight (DMS live sections, "launcherSection"
    // in plugin.json). A DMS without that API never reads any of this.
    // ------------------------------------------------------------------

    readonly property string sectionTitle: Section.header(_lang(), daemon ? daemon.count : 0)
    readonly property string sectionIcon: "timer"
    readonly property real sectionPriority: 1.5
    readonly property Component sectionCard: cardComponent
    // A card sets this while it is open or under the pointer: the row then
    // keeps its order (Section.order)
    property bool holdOrder: false
    // The open card of the row, set by it: its neighbours take its height
    property var openCard: null
    // A ringing card can be opened by the arrows and the wheel only then
    readonly property bool rowOpen: openCard !== null
    onRowOpenChanged: Section.requestUpdate(PluginService, pluginId, daemon ? daemon.liveSections : false)
    // Whether the last open card ended up too narrow for the wide layout
    property bool narrowRow: false
    // The timer Space just started from a favourite: its card opens as it comes
    property int openNext: -1
    function startAndOpen(item) {
        const p = JSON.parse(item.action.slice(item.action.indexOf(":") + 1));
        openNext = daemon ? daemon.startMany(p.ms, p.label, p.kind, p.at, p.count) : -1;
    }
    // The order of the last answer, kept so the cards do not move for nothing
    property var _order: []
    // Pins.pins() of the history, read when the history changes, not per query
    property var _favourites: []
    property bool _warnedNoDaemon: false

    function _lang() {
        if (typeof I18n !== "undefined" && I18n._lang)
            return I18n._lang;
        return Qt.locale().name;
    }

    function _flag(key) {
        return pluginService ? pluginService.loadPluginData(pluginId, key, true) !== false : true;
    }

    function getSectionItems(query) {
        const d = daemon;
        // Only a DMS with live sections calls this: from now on the daemon may
        // ask it to refresh the row
        if (d && !d.liveSections) {
            d.liveSections = true;
            favouritesReload.restart();
        }
        if (!d) {
            // The section cannot show anything without the timer service: said once
            if (!_warnedNoDaemon) {
                _warnedNoDaemon = true;
                Log.event("SND-W012", {
                    surface: "launcher"
                });
            }
            return [];
        }
        const r = Section.build({
            timers: d.timers,
            favourites: _favourites,
            query: query,
            trigger: PluginService.getPluginTrigger(pluginId) || "",
            settings: {
                section: _flag("launcherSection"),
                duringSearch: _flag("launcherSectionDuringSearch"),
                favourites: _flag("launcherSectionFavourites")
            },
            prev: _order,
            hold: holdOrder,
            rowOpen: rowOpen,
            removed: d.removed || [],
            now: Date.now()
        });
        _order = r.order;
        return r.items;
    }

    function _reloadFavourites() {
        const d = daemon;
        // Without live sections nothing ever reads the favourites
        if (!d || !d.liveSections || !d.historyFavourites || !_flag("launcherSectionFavourites"))
            return;
        d.historyFavourites(list => {
            const next = Pins.pins(list);
            if (JSON.stringify(next) === JSON.stringify(root._favourites))
                return;
            root._favourites = next;
            Section.requestUpdate(PluginService, root.pluginId, d.liveSections);
        });
    }

    // Only a ring or an erase changes the history: the favourites are read
    // again then, not on every action on a timer
    Connections {
        target: root.daemon
        ignoreUnknownSignals: true
        function onHistoryChanged() {
            favouritesReload.restart();
        }
        // The "Stopped · Undo" card comes and goes with the undo window
        function onRemovedChanged() {
            Section.requestUpdate(PluginService, root.pluginId, root.daemon.liveSections);
        }
    }

    Timer {
        id: favouritesReload
        interval: 500
        onTriggered: root._reloadFavourites()
    }

    onDaemonChanged: if (daemon)
        favouritesReload.restart()

    // The cards open or under the pointer: while there is one, the row
    // keeps its order
    property var _holders: []
    function holdCard(card, on) {
        const rest = _holders.filter(c => c !== card);
        _holders = on ? rest.concat([card]) : rest;
        holdOrder = _holders.length > 0;
    }

    Component {
        id: cardComponent
        SectionCard {
            daemon: root.daemon
            host: root
            animateSetting: root._flag("launcherAnimate")
            lang: root._lang()
        }
    }

    function _usesTrigger() {
        const t = PluginService.getPluginTrigger(pluginId);
        return !!(t && t.trim() !== "");
    }

    function getItems(query) {
        const q = (query || "").trim();
        const withTrigger = _usesTrigger();

        // Trigger alone ("timer"): running timers, or an example.
        if (q === "" || /^(timer|minuteur|minuterie|countdown)$/i.test(q)) {
            if (q === "" && !withTrigger)
                return [];
            return _activeItems();
        }

        // « timer stop »: cancel straight away, or choose which one.
        if (_isCancelQuery(q, withTrigger))
            return _cancelItems();

        // Too long to be a timer: say so instead of freezing the shell (value 10)
        if (TP.tooLong(q))
            return withTrigger ? [
                {
                    name: "Too long for a timer",
                    icon: "material:help",
                    comment: "Keep it under " + TP.MAX_INPUT + " characters, like \u201c12 min pasta\u201d · Enter: open the guide",
                    action: "guide:syntax",
                    categories: ["Minuteur"]
                }
            ] : [];
        const now = Date.now();
        const results = TP.parse(q, now, {
            keyword: withTrigger
        });
        // Nothing understood: say so and point to the syntax (value 10),
        // but only when the query was meant for Sands.
        if (results.length === 0 && (withTrigger || Section.COMMAND_WORDS.test(q)))
            return [
                {
                    name: "No duration found in \u201c" + q + "\u201d",
                    icon: "material:help",
                    comment: (Preview.hintOf(results) || "Try \u201c12 min pasta\u201d or \u201cat 6pm\u201d") + " · Enter: open the guide",
                    action: "guide:syntax",
                    categories: ["Minuteur"]
                }
            ];
        return results.map(r => _startItem(r, now));
    }

    // « timer stop », « stop timer », « cancel timer », « annuler minuteur »:
    // the keyword is required, so a plain « stop » search stays untouched.
    function _isCancelQuery(q, withTrigger) {
        const kw = "timers?|minuteurs?|minuteries?|alarms?|alarmes?";
        const verb = "stop|cancel|annuler?|arreter?|arrêter?|supprimer?|delete";
        // With a prefix set in the settings, DMS strips « timer » before we see it.
        if (withTrigger && new RegExp("^(?:" + verb + ")$", "i").test(q))
            return true;
        return new RegExp("^(?:(?:" + kw + ")\\s+(?:" + verb + ")|(?:" + verb + ")\\s+(?:" + kw + "))$", "i").test(q);
    }

    // One timer: a single entry, Enter cancels it. Several: one entry
    // per timer (the one ringing or ending first is on top), and « all ».
    function _cancelItems() {
        const d = daemon;
        if (!d || !d.hasTimers)
            return [];
        const items = d.sorted.map(t => ({
                    name: "Cancel " + d.displayLabel(t) + " \u2014 " + TP.formatClock(d.remainingOf(t)),
                    icon: "material:timer_off",
                    comment: d.count > 1 ? "Enter: cancel this timer" : "Enter: cancel",
                    action: "cancel:" + t.id,
                    categories: ["Minuteur"]
                }));
        if (d.count > 1)
            items.push({
                name: "Cancel all " + d.count + " timers",
                icon: "material:delete_sweep",
                comment: "Enter: cancel everything",
                action: "cancelAll:",
                categories: ["Minuteur"]
            });
        return items;
    }

    function _startItem(r, now) {
        const name = Preview.previewLine(r, now, use24h);
        const comment = Preview.ringsLine(r, now, use24h);
        return {
            name: name,
            icon: r.kind === "at" ? "material:alarm" : "material:timer",
            comment: comment,
            action: "start:" + JSON.stringify({
                ms: r.ms,
                // As typed: History groups exact names (Timers.savedName);
                // the screen adds the capital (Timers.displayLabel)
                label: r.label,
                kind: r.kind,
                at: r.at || 0,
                count: r.count || 1
            }),
            categories: ["Minuteur"]
        };
    }

    // Bare "timer": your usual durations (Enter = the first one), then
    // a few classics, then the running timers.
    function _activeItems() {
        const d = daemon;
        const now = Date.now();
        const items = [];
        const seen = {};

        const recents = d ? d.recents.slice(0, 4) : [];
        recents.forEach(r => {
            seen[(r.label || "") + "|" + r.ms] = true;
            const it = _startItem({
                kind: "duration",
                ms: r.ms,
                label: r.label || ""
            }, now);
            it.icon = "material:history";
            items.push(it);
        });

        [5, 10, 25].forEach(mn => {
            if (items.length >= 7 || seen["|" + mn * 60000])
                return;
            items.push(_startItem({
                kind: "duration",
                ms: mn * 60000,
                label: ""
            }, now));
        });

        if (d && d.hasTimers) {
            d.sorted.forEach(t => {
                const state = t.state === "paused" ? "Paused" : (t.state === "ringing" ? "Done" : "Rings at " + TP.formatTimeOfDay(t.endAt, use24h));
                const verb = t.state === "running" ? "Enter: pause" : (t.state === "paused" ? "Enter: resume" : "Enter: stop");
                items.push({
                    name: d.displayLabel(t) + " \u2014 " + TP.formatClock(d.remainingOf(t)),
                    icon: t.state === "ringing" ? "material:alarm" : (t.state === "paused" ? "material:pause_circle" : "material:timelapse"),
                    comment: "Running · " + state + " · " + verb,
                    action: "toggle:" + t.id,
                    categories: ["Minuteur"]
                });
            });
        }
        return items;
    }

    function executeItem(item) {
        if (!item?.action)
            return;
        const sep = item.action.indexOf(":");
        const type = item.action.substring(0, sep);
        const data = item.action.substring(sep + 1);
        if (type === "guide") {
            // Opens in the browser on request only; the plugin itself
            // makes no network access.
            Qt.openUrlExternally(Guide.URL + "#" + data);
            return;
        }
        const d = daemon;
        if (!d) {
            if (typeof ToastService !== "undefined")
                ToastService.showError("Timer", "The timer service isn't running");
            return;
        }
        switch (type) {
        case "start":
            {
                const p = JSON.parse(data);
                d.startMany(p.ms, p.label, p.kind, p.at, p.count);
                break;
            }
        case "cancel":
        case "stop":
            d.remove(parseInt(data));
            break;
        case "cancelAll":
            d.clear();
            break;
        case "toggle":
            d.toggle(parseInt(data));
            break;
        case "undo":
            d.undoRemove(parseInt(data));
            break;
        }
    }
}
