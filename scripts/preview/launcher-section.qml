import QtQuick
import QtQuick.Window
import qs.Common
import "mock"
import "../../components/launcher"
import "../../components/launcher/Section.js" as Section

// Renders the Timers row of Spotlight (live launcher section) as DMS lays it
// out (the strip of Modals/DLauncherV2/ResultsList.qml, an M3 multi-browse
// carousel): closed, equal cards of at least 180 px; one open, it takes 2.5
// cards and the others share the rest; a card running past the end is masked
// down to a small item. DMS draws each card's surface, at the height the
// card reports, so the scene does it too.
// Made-up timers on a fixed clock. Variants:
//   one        one running timer, the whole width
//   four       4 timers and the "+N" card (6 timers)
//   ringing    a ringing card, selected, next to a running one
//   expanded   one open card next to three others, the last a small item
//   narrow     an open card sharing the row with two others
//   ringing-open  an open ringing card: Stop, snooze, restart
//   favourites no timer: the favourites alone
//   stopped    "Stopped · Undo" next to a running card
//   all        every variant above, one under the other (default)
// Usage: QT_QPA_PLATFORM=offscreen qml-qt6 -I imports launcher-section.qml -- <out.png> [variant] [light] [reduce]
Window {
    id: win
    readonly property var args: Qt.application.arguments
    readonly property int argBase: args.indexOf("--") + 1
    readonly property string out: args[argBase]
    readonly property string variant: args.length > argBase + 1 && ["light", "reduce"].indexOf(args[argBase + 1]) < 0 ? args[argBase + 1] : "all"
    readonly property var variants: variant === "all" ? ["one", "four", "ringing", "favourites", "stopped", "expanded", "narrow", "ringing-open"] : [variant]

    width: 640 + 2 * Theme.spacingM
    height: col.height + 2 * Theme.spacingM
    visible: true
    color: Theme.surface

    // DMS's LauncherMetrics: rowCardMinWidth, rowCardGap, tileGap, and
    // rowHeight + rowCardGap (the small end item); Theme.cornerRadiusXL
    readonly property real minCard: 180
    readonly property real cardGap: Theme.spacingS
    readonly property real tileGap: Theme.spacingXS
    readonly property real band: 56 + cardGap
    readonly property real cardRadius: 28

    readonly property var specs: ({
            "one": [["running", "Pâtes", 900000, 754000, 0]],
            // Typed in lower case, as from the IPC: the cards still write « Thé »
            "four": [["running", "thé", 300000, 250000, 1], ["running", "pâtes", 900000, 754000, 0], ["paused", "linge", 3600000, 1860000, 2], ["running", "four", 2700000, 1860000, 3], ["running", "Œufs", 420000, 400000, 4], ["running", "Pain", 2400000, 2200000, 5]],
            "ringing": [["ringing", "Pâtes", 600000, 0, 0], ["running", "Thé", 300000, 190000, 1]],
            "favourites": [],
            "stopped": [["running", "Thé", 300000, 190000, 1]],
            "expanded": [["running", "Pâtes", 900000, 754000, 0], ["running", "Thé", 300000, 250000, 1], ["paused", "Linge", 3600000, 1860000, 2], ["running", "Four", 2700000, 1860000, 3]],
            "narrow": [["running", "Pâtes", 900000, 754000, 0], ["running", "Thé", 300000, 250000, 1], ["paused", "Linge", 3600000, 1860000, 2]],
            "ringing-open": [["ringing", "Pâtes", 600000, 0, 0]]
        })
    readonly property var favourites: [
        {
            name: "Pâtes",
            ms: 600000,
            duration: "10 min"
        },
        {
            name: "Café",
            ms: 240000,
            duration: "4 min"
        },
        {
            name: "Linge",
            ms: 3600000,
            duration: "1 h"
        }
    ]

    Rectangle {
        id: shot
        width: win.width
        height: win.height
        color: Theme.surface

    Column {
        id: col
        x: Theme.spacingM
        y: Theme.spacingM
        spacing: Theme.spacingL

        Repeater {
            model: win.variants

            Item {
                id: scene
                required property string modelData
                width: 640
                height: strip.height
                clip: true

                // What TimerLauncher is to its cards
                QtObject {
                    id: launcher
                    property var openCard: null
                    function holdCard(card, on) {
                    }
                }

                FakeDaemon {
                    id: fake
                    Component.onCompleted: {
                        load(win.specs[scene.modelData] || []);
                        // The ringing one rang 42 s ago
                        now = base + 42000;
                    }
                }

                readonly property var items: {
                    const removed = scene.modelData === "stopped" ? [
                        {
                            timer: {
                                id: 9,
                                state: "running",
                                label: "Pâtes",
                                kind: "duration",
                                total: 600000,
                                endAt: fake.base + 300000,
                                remaining: 0,
                                finishedAt: 0
                            },
                            at: fake.base
                        }
                    ] : [];
                    return Section.build({
                        timers: fake.timers,
                        favourites: scene.modelData === "one" ? [] : win.favourites,
                        query: "",
                        trigger: "",
                        settings: {
                            section: true,
                            duringSearch: true,
                            favourites: true
                        },
                        prev: scene.modelData === "stopped" ? [
                            {
                                id: 9,
                                state: "running"
                            },
                            {
                                id: 1,
                                state: "running"
                            }
                        ] : [],
                        removed: removed,
                        now: fake.base + 1000
                    }).items;
                }
                readonly property string openId: (scene.modelData === "expanded" || scene.modelData === "narrow" || scene.modelData === "ringing-open") && items.length > 0 ? items[0].id : ""
                readonly property int openIndex: items.findIndex(i => i.id === openId)
                readonly property real cardWidth: Math.floor(Math.max(width / Math.max(1, items.length), win.minCard))
                readonly property real openWidth: Math.floor(Math.max(cardWidth, Math.min(2.5 * win.minCard, width - 2 * win.band)))
                readonly property real restWidth: Math.floor(Math.max(win.minCard, (width - openWidth) / Math.max(1, items.length - 1)))

                // DMS's keyline, the strip at its start: one card past the
                // end shrinks into the small item
                function keyline(x) {
                    const end = width - win.band * Math.max(0, Math.min(1, (strip.width - width) / cardWidth));
                    return Math.max(0, Math.min(width, x > end ? end + (x - end) * win.band / cardWidth : x));
                }

                Row {
                    id: strip
                    height: {
                        let h = 0;
                        for (let i = 0; i < cards.count; i++)
                            h = Math.max(h, cards.itemAt(i) ? cards.itemAt(i).card.implicitHeight : 0);
                        return h + win.tileGap;
                    }
                    Repeater {
                        id: cards
                        model: scene.items
                        Item {
                            id: slot
                            required property var modelData
                            required property int index
                            readonly property alias card: card
                            readonly property real maskX: scene.keyline(x)
                            readonly property real maskWidth: scene.keyline(x + width) - maskX
                            width: index === scene.openIndex ? scene.openWidth : (scene.openIndex < 0 ? scene.cardWidth : scene.restWidth)
                            height: strip.height

                            // The surface and the selection ring are DMS's
                            Rectangle {
                                x: slot.maskX - slot.x + win.cardGap / 2
                                y: win.tileGap / 2
                                width: Math.max(0, slot.maskWidth - win.cardGap)
                                height: Math.min(slot.height, card.implicitHeight + win.tileGap) - win.tileGap
                                visible: width > 0
                                radius: win.cardRadius
                                color: Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: card.selected ? Theme.primary : Theme.outlineVariant
                                clip: true

                                SectionCard {
                                    id: card
                                    width: slot.width - win.cardGap
                                    height: parent.height
                                    daemon: fake
                                    host: launcher
                                    lang: "fr"
                                    launcherItem: ({
                                            id: "live:smartTimer:" + slot.modelData.id,
                                            name: slot.modelData.name,
                                            data: slot.modelData
                                        })
                                    selected: slot.index === 0 && scene.modelData !== "favourites"
                                    expanded: slot.modelData.id === scene.openId
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    }

    Timer {
        interval: 600
        running: true
        onTriggered: shot.grabToImage(r => {
            r.saveToFile(win.out);
            Qt.quit();
        })
    }
}
