// DuneStyles.js tests — run with: gjs tests/dune-styles.test.js
// The three values, their texts, and the fallback of a bad saved value.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done, dir } = imports.harness;
const S = load("components/alert/DuneStyles.js");

eq(S.STYLES.map(s => s.value), ["grains", "wind", "wave"], "three values in order");
eq(S.STYLES.map(s => s.label), ["Last grains", "Wind dune", "Flat wave"], "labels");
eq(S.STYLES.every(s => s.help.length > 0 && !/[—–]/.test(s.help + s.label)), true, "one help line each, no em dash");
eq(S.DEFAULT, "grains", "default is grains");
for (const v of ["grains", "wind", "wave"]) eq(S.resolve(v), v, "keeps " + v);
for (const v of [undefined, null, "", "Wave", "sand", 3]) eq(S.resolve(v), "grains", "falls back from " + String(v));
for (const [v, a] of [[90, 0.9], [40, 0.4], [100, 1], [undefined, 0.95], [39, 0.95], [101, 0.95], ["70", 0.95], [NaN, 0.95]]) eq(S.sheetAlpha(v), a, "sheet see-through from " + String(v));

// Which styles have a scene today, and what the settings cards say about the others
const GLib = imports.gi.GLib;
for (const [k, file] of Object.entries(S.SCENES)) {
    eq(S.STYLES.some(s => s.value === k), true, "a scene belongs to a known style: " + k);
    eq(GLib.file_test(dir + "/components/alert/" + file, GLib.FileTest.EXISTS), true, "the scene file exists: " + file);
}
eq(S.isDrawn(S.DEFAULT), true, "the default style has its scene");
eq([S.isDrawn("nope"), S.isDrawn("toString"), S.isDrawn(undefined)], [false, false, false], "unknown values have no scene");
for (const s of S.STYLES)
    eq(S.drawnOf(s.value), S.isDrawn(s.value) ? s.value : S.DEFAULT, "what is drawn for " + s.value);
eq(S.drawnOf("nope"), "grains", "a bad value draws the default");
eq(S.STYLES.map(s => S.isDrawn(s.value)), [true, true, true], "the three styles have their scene");
// The Island pour: the style it comes with, and the line the settings show for it
eq([S.POURS, S.isDrawn(S.POURS)], ["grains", true], "Last grains is the style that pours");
eq(S.STYLES.every(s => !/Island/.test(s.help)), true, "the cards stay one short line: the Island has its own row");
// pours(style, allowed, reduceMotion): on unless the switch was saved off
eq([S.pours("grains", true, false), S.pours("grains", undefined, false), S.pours("grains", null, undefined)], [true, true, true], "Last grains pours, also with nothing saved");
eq([S.pours("grains", false, false), S.pours("grains", true, true), S.pours("grains", false, true)], [false, false, false], "not when switched off, not under Reduce motion");
eq([S.pours("wind", true, false), S.pours("wave", true, false), S.pours("nope", true, false)], [false, false, true], "only the style drawn as Last grains pours");
const ring = imports.harness.read("components/alert/RingAlert.qml");
eq(/readonly property bool pours: Policy\.kindOf\(kind\) === "dune" && Styles\.pours\(style, _read\("pourFromIsland", true\), SettingsData\.reduceMotion\)/.test(ring), true, "RingAlert.pours follows the saved switch");
eq(/readonly property bool inIsland: alert\.showing && _aimedAtIsland/.test(ring), true, "RingAlert.inIsland is the alert on screen in the Island");
const daemon = imports.harness.read("TimerDaemon.qml");
eq(/rang\(Lifecycle\.sortTimers\(rung\)[^\n]*\n(\s*\/\/[^\n]*\n)*\s*if \(!ringAlert\.inIsland\)\n\s*rung\.forEach\(t => _notify\(t\)\)/.test(daemon), true, "the daemon notifies after `rang`, and not when the sand pours from the Island");
eq((daemon.match(/_notify\(t\)/g) || []).length, 2, "the ring notification is sent from one place (and its function)");
eq((ring.match(/if \(!pours /g) || []).length, 1, "the Island is not read when the sand does not pour");
eq([/Island/.test(S.pourNote(false, true)), /top edge/.test(S.pourNote(false, true)), /at the ring/.test(S.pourNote(false, true))], [true, true, true], "the line says where and when the sand pours");
eq([/^Off: the plain dune/.test(S.pourNote(false, false)), /does not open/.test(S.pourNote(false, false))], [true, true], "switched off, it says what happens instead");
eq([/Reduce motion is on/.test(S.pourNote(true, true)), S.pourNote(true, false), S.pourNote(undefined, undefined)], [true, S.pourNote(true, true), S.pourNote(false, true)], "under Reduce motion it says why the plain dune is drawn, whatever the switch");
eq([S.pourNote(false, true), S.pourNote(false, false), S.pourNote(true, true)].some(t => /[—–]/.test(t)), false, "no em dash");
const cards = S.choices();
eq(cards.map(c => c.value), S.STYLES.map(s => s.value), "one card per style, same order");
eq(cards.map(c => c.enabled), S.STYLES.map(s => S.isDrawn(s.value)), "only a style with a scene can be picked");
eq(cards.every(c => c.label && c.help && c.reason === "Not available yet"), true, "every card has its texts and the reason shown when greyed");
done();
