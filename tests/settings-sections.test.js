// Sections.js tests — run with: gjs tests/settings-sections.test.js (from the plugin root)
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, read: file, eq, done } = imports.harness;
const S = load("components/settings/Sections.js");
const L = load("components/settings/SectionLogos.js");

// The rows live in the section files next to the page
const sectionFile = n => file("components/settings/" + n + "Section.qml");
const qml = ["Launcher", "Appearance", "Alerts"].map(sectionFile).join("\n");
const keys = S.SETTINGS.map(s => s.key);

// Every key of the settings page is in the table, once, with its default
const existing = ["trigger", "noTrigger", "launcherSection", "launcherSectionDuringSearch", "launcherSectionFavourites", "launcherAnimate", "hourglassStyle", "journalLook", "favouritesLook", "alertKind", "alertScreen", "duneStyle", "pourFromIsland", "duneOverFullscreen", "alertWhen", "sound", "customSound", "volume", "rampUp", "ringDuration", "wakeRingMinutes", "tick", "notify", "respectDnd"];
for (const k of existing)
    eq(keys.filter(x => x === k).length, 1, "key present once: " + k);
eq(new Set(keys).size, keys.length, "no key is listed twice");
// Defaults are read from the QML page (defaultValue next to each settingKey) so a drift fails here
const qmlDefault = k => {
    const block = qml.split(/settingKey:/).find(x => x.trim().startsWith('"' + k + '"'));
    const m = block && block.match(/defaultValue:\s*([^\n]+)/);
    return m ? JSON.parse(m[1].trim()) : undefined;
};
for (const k of existing)
    eq(S.SETTINGS.find(s => s.key === k).default, qmlDefault(k), "default unchanged: " + k);

// Label, level and cost live twice (table and row; the table help is a shorter search line, so it is not compared): a drift fails here
const qmlField = (k, f) => {
    const block = qml.split(/settingKey:/).find(x => x.trim().startsWith('"' + k + '"'));
    const m = block && block.match(new RegExp("\\n\\s*" + f + ':\\s*"((?:[^"\\\\]|\\\\.)*)"'));
    return m ? m[1] : undefined;
};
for (const k of existing) {
    const t = S.SETTINGS.find(s => s.key === k);
    eq(qmlField(k, "label"), t.label, "label matches the row: " + k);
    eq(qmlField(k, "level") || undefined, t.level, "level matches the row: " + k);
    eq(qmlField(k, "cost") || undefined, t.cost, "cost matches the row: " + k);
}

// A settingKey added to the QML without a table entry fails here
const inQml = [...qml.matchAll(/settingKey:\s*"(\w+)"/g)].map(m => m[1]);
eq(inQml.length > 0, true, "the QML page has setting keys");
eq(inQml.filter(k => !keys.includes(k)), [], "every QML settingKey is in the table");

// Decided: present and held back until merged
for (const k of ["snooze", "noticeBefore"])
    eq(S.SETTINGS.find(s => s.key === k).pending, true, "pending: " + k);
eq(S.visibleSettings().some(s => s.pending), false, "pending settings are not visible");

// Every setting belongs to a known section, has words
const ids = S.SECTIONS.map(s => s.id);
eq(S.SETTINGS.filter(s => !ids.includes(s.section)).map(s => s.key), [], "every setting has a known section");
eq(S.SETTINGS.filter(s => !s.words.length || !s.help || !s.label).map(s => s.key), [], "label, help and words are filled");

// Section order and the hidden rule
eq(ids, ["start", "timers", "launcher", "focus", "appearance", "effects", "bar", "desktop", "alerts", "history", "help"], "section order");
eq(S.visibleSections().map(s => s.id), ["start", "launcher", "appearance", "alerts", "history", "help"], "empty sections are hidden, order kept");
// The rows of a section file come in the order of the table, so the search and the page agree
const keysIn = n => [...sectionFile(n).matchAll(/settingKey:\s*"(\w+)"/g)].map(m => m[1]);
for (const [n, id] of [["Launcher", "launcher"], ["Appearance", "appearance"], ["Alerts", "alerts"]])
    eq(keysIn(n), S.settingsOf(id).map(s => s.key).filter(k => keysIn(n).includes(k)), "rows in table order: " + id);

// Appearance: the hourglass, then the two looks of the panel. Their choices and defaults are the ones of
// Variants.js, the daemon reads the saved keys live and the panel hands them to its views
const V = load("components/settings/Variants.js");
eq(S.settingsOf("appearance").map(s => s.key), ["hourglassStyle", "journalLook", "favouritesLook"], "appearance settings in page order");
eq([S.SETTINGS.find(s => s.key === "journalLook").default, S.SETTINGS.find(s => s.key === "favouritesLook").default], [V.defaultOf("journal"), V.defaultOf("favourites")], "the defaults are the ones the views fall back to");
eq((sectionFile("Appearance").match(/options: Variants\.VARIANTS\.(journal|favourites)\n/g) || []).length, 2, "the lists show the choices of Variants.js");
eq(keys.includes("lookPreset"), false, "the pending Look preset is gone: its mix is these rows");
const daemonQml = file("TimerDaemon.qml");
for (const k of ["journalLook", "favouritesLook"])
    eq(daemonQml.includes('readonly property string ' + k + ': SettingsData.pluginSettings["smartTimer"]?.' + k + ' || ""'), true, "the daemon reads the saved " + k + " live, like the hourglass style");
const panel = file("components/TimerPanelContent.qml");
eq([/property string journalLook: daemon \? \(daemon\.journalLook \?\? ""\) : ""/.test(panel), /look: pop\.journalLook/.test(panel), /lookKey: pop\.d \? \(pop\.d\.favouritesLook \?\? ""\) : ""/.test(panel)], [true, true, true], "the panel hands both looks to its views");

// Helpers
eq(S.sectionOf("volume"), "alerts", "section of a key");
// The section that holds Erase history is named after what it holds
eq([S.sectionOf("eraseHistory"), S.SECTIONS.find(s => s.id === "history").label, S.SECTIONS.some(s => /advanced/i.test(s.id + s.label))], ["history", "History", false], "History, not Advanced");
eq(S.sectionOf("nope"), "", "unknown key has no section");
eq(S.settingsOf("timers").map(s => s.key), [], "settings of a section, pending held back");
eq(S.nextSection("start"), "launcher", "start of the list: the page opens on the launcher");
eq(S.nextSection("launcher"), "appearance", "second section");
eq(S.nextSection("help"), "help", "end of the list");
eq(S.nextSection("bogus"), "start", "unknown section starts at the first");
eq(["light", "high", "some"].map(l => S.visibleSettings().filter(s => s.level === l).map(s => s.key)), [["launcherAnimate", "tick"], [], []], "costly settings by level");
eq(S.SETTINGS.filter(s => s.level && (!s.cost || !S.LEVELS.includes(s.level))).length, 0, "a level always comes with a cost note");
// The Launcher section: what is typed (detection, prefix), then the four switches of the Timers row, all on by default
eq(S.settingsOf("launcher").map(s => s.key), ["noTrigger", "trigger", "launcherSection", "launcherSectionDuringSearch", "launcherSectionFavourites", "launcherAnimate"], "launcher settings in page order");
eq(S.settingsOf("launcher").map(s => s.default), [true, "timer", true, true, true, true], "launcher settings on by default");
eq(S.SETTINGS.filter(s => s.anchor === "launcherSection").map(s => s.key), ["launcherSectionDuringSearch", "launcherSectionFavourites", "launcherAnimate"], "the row switches hide behind the main one");
eq((sectionFile("Launcher").match(/visible: sectionSetting\.value/g) || []).length, 3, "the page hides the three of them with the row");
// The launcher reads the same keys the page saves
const launcher = file("TimerLauncher.qml");
eq(["launcherSection", "launcherSectionDuringSearch", "launcherSectionFavourites"].filter(k => !launcher.includes('_flag("' + k + '")')), [], "the launcher reads every row switch");
// Every section of the rail has its drawn logo
for (const sec of S.SECTIONS)
    eq(L.pathFor(sec.id) !== "", true, "logo drawn for " + sec.id);
eq(L.pathFor("bogus"), "", "unknown id draws nothing");

// Getting started opens while the widget is in no bar (Placement.js, read from SettingsData.barConfigs)
const Pl = load("components/settings/Placement.js");
eq(Pl.inBar([{ id: "default", rightWidgets: ["smartTimer", "systemTray"] }], "smartTimer"), true, "a bare id in a section counts");
eq(Pl.inBar([{ leftWidgets: [{ id: "smartTimer", enabled: true }] }], "smartTimer"), true, "an object entry counts");
eq(Pl.inBar([{ centerWidgets: [{ id: "smartTimer", enabled: false }] }], "smartTimer"), false, "a switched-off entry does not count");
eq(Pl.inBar([{ enabled: false, centerWidgets: ["smartTimer"] }], "smartTimer"), false, "a disabled bar does not count");
eq(Pl.inBar([{ futureWidgets: ["smartTimer"] }], "smartTimer"), true, "any *Widgets section counts");
eq(Pl.inBar([{ rightWidgets: ["clock"], island: "smartTimer" }], "smartTimer"), false, "only widget sections are read");
eq([Pl.inBar(undefined, "smartTimer"), Pl.inBar([], "smartTimer"), Pl.inBar("smartTimer", "smartTimer")], [false, false, false], "no bars, no widget");

// Visual alert rows: visible, filed under Alerts & sounds, with
// the keys the daemon reads (RingAlert.qml) and the defaults of the pure rules
const P = load("components/alert/AlertPolicy.js");
const D = load("components/alert/DuneStyles.js");
const alertKeys = ["testAlarm", "alertKind", "duneStyle", "pourFromIsland", "pourOpacity", "pourBehindWindows", "alertScreen", "alertWhen", "duneOverFullscreen", "notify"];
eq(S.settingsOf("alerts").map(s => s.key).slice(0, 10), alertKeys, "the test, then what shows on screen, in page order");
eq(S.settingsOf("alerts").map(s => s.key).slice(10), ["sound", "customSound", "volume", "rampUp", "ringDuration", "tick", "respectDnd", "wakeRingMinutes"], "then the sound, then the special cases");
// The three groups of the section, in order, with the test button above them
const alertsQml = sectionFile("Alerts");
const at = t => alertsQml.indexOf(t);
eq(['TestAlarmRow {', 'text: "On screen"', 'settingKey: "alertKind"', 'settingKey: "notify"', 'text: "Sound"', 'settingKey: "sound"', 'settingKey: "tick"', 'text: "Special cases"', 'settingKey: "respectDnd"', 'settingKey: "wakeRingMinutes"'].map(at).every((p, i, all) => p >= 0 && (i === 0 || p > all[i - 1])), true, "test button, On screen, Sound, Special cases");
const ring = file("components/alert/RingAlert.qml");
const read = [...ring.matchAll(/_read\("(\w+)"/g)].map(m => m[1]);
eq(["alertKind", "alertScreen", "duneStyle", "pourFromIsland", "pourOpacity", "pourBehindWindows", "duneOverFullscreen", "alertWhen"].filter(k => !read.includes(k)), [], "every saved alert key is read by the daemon");
eq(read.filter(k => !keys.includes(k)), [], "the daemon reads no alert key the page does not have");
const def = k => S.SETTINGS.find(s => s.key === k).default;
eq([def("alertKind"), def("alertWhen"), def("duneStyle"), def("duneOverFullscreen"), def("pourFromIsland"), def("pourOpacity")], [P.DEFAULT_KIND, P.DEFAULT_WHEN, D.DEFAULT, false, true, D.SHEET_DEFAULT], "defaults are the ones of AlertPolicy and DuneStyles");
eq(def("alertWhen"), "always", "the alert shows every time by default (owner's choice)");
// The screen of the alert: all by default, the same word as the pure rule, and the
// choice reaches the dune and the halo, for a ring and for a test
eq([def("alertScreen"), P.DEFAULT_SCREEN], ["all", "all"], "the alert shows on every screen by default, as before the setting");
const src = n => file("components/alert/" + n);
eq(/model: Policy\.pickScreens\(Quickshell\.screens, root\.screenNames\)/.test(src("HaloWindows.qml")), true, "HaloWindows.qml draws on the chosen screens only");
// The dune splits the chosen screens in two: the band, and the pour where an Island can pour
eq((src("DuneWindows.qml").match(/model: Array\.prototype\.filter\.call\(Policy\.pickScreens\(Quickshell\.screens, root\.screenNames\), /g) || []).length, 2, "DuneWindows.qml draws on the chosen screens only, band or pour");
eq((ring.match(/screenNames: root\._screenNames/g) || []).length, 2, "the wiring hands the chosen screens to the halo host and to the dune");
eq(/screenNames: root\.screenNames/.test(src("DuneAlert.qml")), true, "the host hands them to the halo");
eq(/property: "screenNames"/.test(src("HaloScene.qml")), true, "the halo scene hands them to its windows");
eq((ring.match(/_aim\(\);/g) || []).length, 2, "the screens are chosen at the ring point and at a test");
eq(keys.includes("visualAlert"), false, "the pending placeholder row is replaced");
eq(/DuneAlert\s*\{/.test(qml), false, "the page holds no alert host of its own: the test goes through the daemon");
eq(/daemon\.testAlert\(\)/.test(qml), true, "Test the alarm asks the daemon");
done();
