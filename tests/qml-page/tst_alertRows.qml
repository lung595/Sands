import QtQuick
import QtTest
import "../../scripts/preview/mock"
import "../../components/settings"
import "../../components/settings/Sections.js" as Sections
import qs.Common

// The visual alert rows of "Alerts & sounds" with real clicks: the three kind
// cards, the screen list ("Show on"), the dune style cards (each of the three styles can be picked), the
// full-screen switch, the moment, "Test the alarm", which asks the daemon, and
// the "Ring after sleep" choices.
// Run: tests/qml-page/run.sh
Item {
    id: root
    width: 404
    height: 1600

    readonly property var twoScreens: [
        {
            "name": "DP-2",
            "model": "Wide 27"
        },
        {
            "name": "HDMI-A-1",
            "model": ""
        }
    ]

    FakeDaemon {
        id: fake
    }

    // Stands for the DMS settings host: an in-memory store
    Item {
        id: host
        width: parent.width
        property var saved: ({})
        function loadValue(key, fallback) {
            return key in saved ? saved[key] : fallback;
        }
        function saveValue(key, value) {
            const next = Object.assign({}, saved);
            next[key] = value;
            saved = next;
        }

        AlertsSection {
            id: section
            daemon: fake
            // Two screens, as on a desk with a second monitor
            screens: root.twoScreens
            soundOptions: [
                {
                    "label": "Hourglass",
                    "value": "default"
                }
            ]
        }
    }

    // A second page whose store already holds another style than the default
    Item {
        id: oldHost
        width: parent.width
        y: 1700
        visible: false
        function loadValue(key, fallback) {
            return key === "duneStyle" ? "wind" : fallback;
        }
        function saveValue(key, value) {
        }

        AlertsSection {
            id: oldSection
            daemon: null
            soundOptions: []
        }
    }

    TestCase {
        name: "AlertRows"
        when: windowShown

        function find(item, pred) {
            for (const c of item.children) {
                if (pred(c))
                    return c;
                const hit = find(c, pred);
                if (hit)
                    return hit;
            }
            return null;
        }
        function row(key, from) {
            return find(from || section, c => c.settingKey === key);
        }
        function card(key, value, from) {
            return find(row(key, from), c => c.objectName === "card-" + value);
        }
        function click(item) {
            // Cards are rebuilt when their options change: let the Flow place them first
            wait(30);
            mouseClick(item, item.width / 2, item.height / 2);
        }

        function init() {
            // Rows read the store one tick after they are built
            tryCompare(row("alertKind"), "ready", true);
            row("alertKind").value = "dune";
            row("duneStyle").value = "grains";
            row("alertScreen").value = "all";
            row("sound").value = "default";
            row("pourFromIsland").value = true;
            section.screens = root.twoScreens;
            fake.haloAvailable = true;
            fake.alertShowing = false;
            fake.alertTests = 0;
            fake.previews = [];
        }

        function dropdown(key) {
            return find(row(key), c => c.dropdownWidth !== undefined && c.options !== undefined);
        }

        function test_screenRowDefaultsToAllScreens() {
            const r = row("alertScreen");
            compare(r.label, "Show on");
            compare(r.defaultValue, "all");
            compare(r.value, "all");
            verify(r.visible && r.height > 0);
            compare(dropdown("alertScreen").currentValue, "All screens");
            compare(dropdown("alertScreen").options, ["All screens", "Active screen", "Wide 27 (DP-2)", "HDMI-A-1"]);
            // The look first (kind, style), then where and when
            wait(50);
            verify(r.y > row("duneStyle").y && r.y < row("alertWhen").y);
        }

        // Every row sits on the page in the order of the table, under its group title
        function test_rowsFollowTheTable() {
            row("sound").value = "custom";
            // The column places its rows one tick after one shows or hides
            wait(50);
            const keys = Sections.settingsOf("alerts").map(s => s.key);
            const ys = keys.map(k => row(k).mapToItem(section, 0, 0).y);
            for (let i = 1; i < keys.length; i++)
                verify(ys[i] > ys[i - 1], keys[i] + " comes after " + keys[i - 1]);
            const title = t => find(section, c => c.text === t && c.Accessible.role === Accessible.Heading);
            const groups = [["On screen", "alertKind"], ["Sound", "sound"], ["Special cases", "respectDnd"]];
            let last = row("testAlarm").y;
            for (const g of groups) {
                verify(title(g[0]) !== null, g[0] + " has its title");
                verify(title(g[0]).y > last && title(g[0]).y < row(g[1]).y, g[0] + " sits above " + g[1]);
                last = row(g[1]).y;
            }
        }

        function test_screenRowSavesTheChoice() {
            const d = dropdown("alertScreen");
            d.valueChanged("Active screen");
            compare(host.saved.alertScreen, "focused");
            compare(d.currentValue, "Active screen");
            d.valueChanged("Wide 27 (DP-2)");
            compare(host.saved.alertScreen, "DP-2");
            d.valueChanged("HDMI-A-1");
            compare(host.saved.alertScreen, "HDMI-A-1");
            d.valueChanged("All screens");
            compare(host.saved.alertScreen, "all");
        }

        function test_screenRowFollowsThePluggedScreens() {
            const d = dropdown("alertScreen");
            d.valueChanged("HDMI-A-1");
            // The saved screen is unplugged: still shown, marked, nothing rewritten
            section.screens = [root.twoScreens[0]];
            compare(d.options, ["All screens", "Active screen", "Wide 27 (DP-2)", "HDMI-A-1 (not connected)"]);
            compare(d.currentValue, "HDMI-A-1 (not connected)");
            compare(host.saved.alertScreen, "HDMI-A-1");
            // Plugged again
            section.screens = root.twoScreens;
            compare(d.options, ["All screens", "Active screen", "Wide 27 (DP-2)", "HDMI-A-1"]);
            compare(d.currentValue, "HDMI-A-1");
            // A third screen arrives while the page is open
            section.screens = root.twoScreens.concat([
                {
                    "name": "eDP-1",
                    "model": "Laptop"
                }
            ]);
            compare(d.options.length, 5);
            compare(d.options[4], "Laptop (eDP-1)");
            // No screen list at all
            section.screens = [];
            compare(d.options, ["All screens", "Active screen", "HDMI-A-1 (not connected)"]);
        }

        function test_screenRowHiddenForNone() {
            click(card("alertKind", "halo"));
            verify(row("alertScreen").visible);
            click(card("alertKind", "none"));
            verify(!row("alertScreen").visible);
            click(card("alertKind", "dune"));
            verify(row("alertScreen").visible);
        }

        function test_screenRowHasNoLongDash() {
            const r = row("alertScreen");
            const texts = [r.label, r.description].concat(dropdown("alertScreen").options);
            for (const t of texts)
                verify(String(t).indexOf("\u2014") < 0, t);
        }

        function test_defaults() {
            compare(row("alertKind").defaultValue, "dune");
            compare(row("duneStyle").defaultValue, "grains");
            compare(row("alertWhen").defaultValue, "always");
            compare(row("duneOverFullscreen").defaultValue, false);
            verify(card("alertKind", "dune").selected);
            verify(card("duneStyle", "grains").selected);
            for (const k of ["alertKind", "alertScreen", "duneStyle", "pourFromIsland", "duneOverFullscreen", "alertWhen", "testAlarm"])
                verify(row(k).visible && row(k).height > 0, k + " is shown");
        }

        // "Ring after sleep": exactly the choices Never, 1, 5, 15 and 60 min,
        // default 5; what the list shows is what is saved (and used)
        function test_sleepChoicesSaveWhatTheyShow() {
            const s = row("wakeRingMinutes");
            verify(s !== null && s.visible, "the sleep row is shown");
            compare(s.defaultValue, "5");
            const d = dropdown("wakeRingMinutes");
            compare(d.options, ["Never", "1 min", "5 min", "15 min", "60 min"]);
            compare(d.currentValue, "5 min");
            const seen = [];
            for (const label of ["15 min", "Never", "1 min", "60 min", "5 min"]) {
                d.valueChanged(label);
                seen.push([host.saved.wakeRingMinutes, d.currentValue]);
            }
            compare(seen, [["15", "15 min"], ["0", "Never"], ["1", "1 min"], ["60", "60 min"], ["5", "5 min"]]);
        }

        function test_kindCardsSaveUnderTheDaemonKey() {
            click(card("alertKind", "halo"));
            compare(host.saved.alertKind, "halo");
            verify(card("alertKind", "halo").selected);
            // The dune rows leave with the dune; the moment stays
            verify(!row("duneStyle").visible);
            verify(!row("duneOverFullscreen").visible);
            verify(row("alertWhen").visible);
            click(card("alertKind", "none"));
            compare(host.saved.alertKind, "none");
            verify(!row("alertWhen").visible);
            verify(row("testAlarm").visible);
            click(card("alertKind", "dune"));
            compare(host.saved.alertKind, "dune");
            verify(row("duneStyle").visible);
        }

        function test_everyStyleCanBePicked() {
            for (const v of ["wind", "wave", "grains"]) {
                const c = card("duneStyle", v);
                verify(c.usable, v + " can be picked");
                compare(c.opacity, 1);
                verify(find(c, t => t.text === "Not available yet") === null, v + " has no greyed note");
                click(c);
                compare(row("duneStyle").value, v);
                compare(host.saved.duneStyle, v);
                verify(c.selected);
            }
        }

        // "Pour out of the Island": on by default, shown with Rising dune and
        // Last grains only; its help line says where and when, what Off does, and
        // why not under Reduce motion
        function test_pourSwitchComesWithLastGrains() {
            const sw = row("pourFromIsland");
            compare(sw.label, "Pour out of the Island");
            compare(sw.defaultValue, true);
            compare(sw.value, true);
            verify(sw.visible && sw.height > 0);
            verify(sw.description.indexOf("Island") >= 0 && sw.description.indexOf("last 10 seconds") >= 0, sw.description);
            wait(50);
            verify(sw.y > row("duneStyle").y && sw.y < row("alertScreen").y, "right under the style cards");
            sw.value = false;
            compare(host.saved.pourFromIsland, false);
            verify(sw.description.indexOf("Off: the plain dune") === 0, sw.description);
            SettingsData.reduceMotion = true;
            verify(sw.visible && sw.description.indexOf("Reduce motion is on") === 0, sw.description);
            SettingsData.reduceMotion = false;
            sw.value = true;
            compare(host.saved.pourFromIsland, true);
            click(card("duneStyle", "wind"));
            verify(!sw.visible, "another style does not pour");
            click(card("duneStyle", "grains"));
            verify(sw.visible);
            click(card("alertKind", "halo"));
            verify(!sw.visible, "nor does the halo");
            click(card("alertKind", "dune"));
            verify(sw.visible);
        }

        // "Sheet opacity": 95 % by default, under the pour switch, gone with it
        function test_sheetOpacityFollowsThePourSwitch() {
            const sl = row("pourOpacity");
            compare(sl.label, "Sheet opacity");
            compare(sl.defaultValue, 95);
            compare(sl.minimum, 40);
            wait(50);
            verify(sl.visible && sl.y > row("pourFromIsland").y && sl.y < row("alertScreen").y, "right under the pour switch");
            row("pourFromIsland").value = false;
            verify(!sl.visible, "no pour, no sheet");
            row("pourFromIsland").value = true;
            verify(sl.visible);
        }

        function test_savedStyleShowsItsOwnCard() {
            tryCompare(row("duneStyle", oldSection), "ready", true);
            compare(row("duneStyle", oldSection).value, "wind");
            verify(card("duneStyle", "wind", oldSection).selected);
            verify(!card("duneStyle", "grains", oldSection).selected);
        }

        function test_fullScreenSwitchSaves() {
            const sw = row("duneOverFullscreen");
            sw.value = true;
            compare(host.saved.duneOverFullscreen, true);
            sw.value = false;
            compare(host.saved.duneOverFullscreen, false);
        }

        function test_momentSaves() {
            row("alertWhen").value = "muted";
            compare(host.saved.alertWhen, "muted");
            row("alertWhen").value = "always";
            compare(host.saved.alertWhen, "always");
        }

        function test_testTheAlarmAsksTheDaemon() {
            const button = find(row("testAlarm"), c => c.objectName === "testAlarmButton");
            verify(button.enabled);
            click(button);
            compare(fake.alertTests, 1);
            compare(fake.previews, ["default"]);
            // Held while an alert is on screen
            fake.alertShowing = true;
            verify(!button.enabled);
            click(button);
            compare(fake.alertTests, 1);
            fake.alertShowing = false;
            verify(button.enabled);
        }

        // "Play sound": the chosen sound alone, never the visual alert
        function test_playSoundPlaysOnlyTheSound() {
            const button = find(section, c => c.objectName === "playSoundButton");
            compare(button.text, "Play sound");
            compare(button.Accessible.name, "Play sound");
            compare(button.Accessible.role, Accessible.Button);
            wait(50);
            verify(button.y > row("sound").y && button.y < row("volume").y, "under the sound list");
            verify(button.enabled);
            click(button);
            compare(fake.previews, ["default"]);
            compare(fake.alertTests, 0);
            verify(!find(oldSection, c => c.objectName === "playSoundButton").enabled, "needs the daemon");
            verify(find(section, c => c.text === "Preview") === null, "no button named Preview is left");
        }

        function test_testTheAlarmNeedsTheDaemon() {
            const button = find(row("testAlarm", oldSection), c => c.objectName === "testAlarmButton");
            verify(!button.enabled);
        }

        function test_haloGreyedWithoutLayerShell() {
            fake.haloAvailable = false;
            const c = card("alertKind", "halo");
            verify(!c.usable);
            verify(find(section, t => t.text !== undefined && String(t.text).indexOf("Wayland layer shell, which") >= 0).visible);
            click(c);
            compare(row("alertKind").value, "dune");
            fake.haloAvailable = true;
            verify(card("alertKind", "halo").usable);
        }
    }
}
