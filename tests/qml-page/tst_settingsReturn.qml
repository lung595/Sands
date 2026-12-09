pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import qs.Services
import "../../scripts/preview/mock"

// DMS reloads the whole plugin at every saved setting (Sands is a launcher): its
// Loader drops the settings page and builds it again. The new page comes back to
// the section and the scroll of the old one, not to the top of the first section.
// Run: tests/qml-page/run.sh
Item {
    id: root
    width: 404
    height: 400

    // One store for every page, like the DMS settings file
    property var store: ({})

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: loader.height
        clip: true

        Loader {
            id: loader
            width: 404
            active: false
            sourceComponent: SettingsCase {
                id: settingsCase
                pageWidth: 404
                preset: root.store
                // The save of a row unloads the plugin at once, as DMS does, and loads it back a moment later
                Component.onCompleted: settingsCase.page.settingChanged.connect(() => {
                    loader.active = false;
                    reload.start();
                })
            }
        }
    }

    Timer {
        id: reload
        interval: 30
        onTriggered: loader.active = true
    }

    TestCase {
        name: "SettingsReturn"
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
        function page() {
            return find(loader.item, c => c.objectName === "settingsPage");
        }

        function init() {
            loader.active = true;
            wait(50);
        }
        function cleanup() {
            loader.active = false;
            PluginService.keepsState = false;
            PluginService._state = {};
            root.store = {};
        }

        function test_clickReturnsToSectionAndScroll() {
            PluginService.keepsState = true;
            page().open("alerts", "");
            wait(50);
            const row = find(page(), c => c.settingKey === "notify" && c.visible);
            const y = Math.round(row.mapToItem(flick.contentItem, 0, 0).y - 100);
            verify(y > 200, "the row is well down the page: " + y);
            flick.contentY = y;
            // The stand-in switch has no mouse area: it says what the DMS one says on a click
            const toggle = find(row, c => c.checked !== undefined && c.toggled !== undefined);
            toggle.toggled(!toggle.checked);
            compare(root.store.notify, false, "the click saved");
            tryVerify(() => loader.status === Loader.Ready && page() !== null);
            compare(page().section, "alerts");
            tryCompare(flick, "contentY", y);
        }

        function test_withoutStateOpensAsBefore() {
            verify(page().section === "start" || page().section === "launcher", page().section);
        }
    }
}
