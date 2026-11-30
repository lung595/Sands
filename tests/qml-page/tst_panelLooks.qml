import QtQuick
import QtTest
import "../../scripts/preview/mock"
import "../../components"
import "../../components/settings"

// The two looks of the panel, from the settings row to the view: the lists of
// "Appearance" save "journalLook" and "favouritesLook", and the panel hands the
// daemon's values to the journal and the favourites while it is open.
// Run: tests/qml-page/run.sh
Item {
    id: root
    width: 404
    height: 900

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

        AppearanceSection {
            id: section
        }
    }

    TimerPanelContent {
        id: panel
        y: 400
        width: 340
        daemon: fake
    }

    TestCase {
        name: "PanelLooks"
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
        function row(key) {
            return find(section, c => c.settingKey === key);
        }
        function dropdown(key) {
            return find(row(key), c => c.dropdownWidth !== undefined && c.options !== undefined);
        }

        function test_rowsSaveTheChoice() {
            tryCompare(row("journalLook"), "ready", true);
            compare(row("journalLook").label, "Time journal");
            compare(row("favouritesLook").label, "Favourites");
            compare(dropdown("journalLook").options, ["Strata", "Threads"]);
            compare(dropdown("favouritesLook").options, ["Three glasses", "Rows"]);
            compare([dropdown("journalLook").currentValue, dropdown("favouritesLook").currentValue], ["Strata", "Three glasses"]);
            // Nothing is written until a choice is made
            compare(Object.keys(host.saved).length, 0);
            dropdown("journalLook").valueChanged("Threads");
            dropdown("favouritesLook").valueChanged("Rows");
            compare([host.saved.journalLook, host.saved.favouritesLook], ["threads", "rows"]);
            dropdown("journalLook").valueChanged("Strata");
            dropdown("favouritesLook").valueChanged("Three glasses");
            compare([host.saved.journalLook, host.saved.favouritesLook], ["strata", "glasses"]);
            wait(50);
            verify(row("hourglassStyle").y < row("journalLook").y && row("journalLook").y < row("favouritesLook").y, "hourglass, journal, favourites");
        }

        function test_panelFollowsTheDaemon() {
            const fav = find(panel, c => c.lookKey !== undefined && c.pins !== undefined);
            verify(fav !== null, "the favourites are in the panel");
            compare(fav.look, "glasses", "nothing saved: the default look");
            fake.favouritesLook = "rows";
            compare(fav.look, "rows", "a saved look shows without reopening the panel");
            fake.favouritesLook = "nope";
            compare(fav.look, "glasses", "a damaged value is the default");
            fake.favouritesLook = "";

            fake.journalLook = "threads";
            panel.journalOpen = true;
            const journal = find(panel, c => c.cleanLook !== undefined);
            verify(journal !== null, "the journal is built once open");
            compare(journal.cleanLook, "threads");
            fake.journalLook = "";
            compare(journal.cleanLook, "strata", "back to the default, live");
            panel.journalOpen = false;
        }
    }
}
