import QtQuick
import QtQuick.Window
import qs.Common
import "../../components/alert"

// Offscreen render of the Island pour from a made-up timer and a made-up Island.
// Usage: QT_QPA_PLATFORM=offscreen qml-qt6 -I imports pour.qml -- [light] <out.png> <grab s> <ring s> [stop s]
// Times are seconds after the sheet starts to open: the ring ("0" opens it
// ringing at once), the optional stop, and the moment of the picture.
Window {
    id: win

    readonly property var args: Qt.application.arguments
    readonly property int at: args.findIndex(a => a.slice(-4) === ".png")
    readonly property real grabS: parseFloat(args[at + 1])
    readonly property real ringS: parseFloat(args[at + 2])
    readonly property real stopS: args.length > at + 3 ? parseFloat(args[at + 3]) : -1

    width: 1920
    height: 1080
    visible: true
    color: Theme.surfaceContainerHigh

    PourScene {
        id: scene
        anchors.fill: parent
        island: Qt.rect(width / 2 - 104, 8, 208, 40)
        name: "Pasta"
        ringing: win.ringS <= 0
        endAt: Date.now() + win.ringS * 1000
        onFinished: console.warn("finished")
    }

    Timer {
        interval: Math.max(1, win.ringS * 1000)
        running: win.ringS > 0
        onTriggered: scene.ringing = true
    }
    Timer {
        interval: Math.max(1, win.stopS * 1000)
        running: win.stopS >= 0
        onTriggered: scene.dismiss()
    }
    Timer {
        interval: win.grabS * 1000
        running: true
        onTriggered: win.contentItem.grabToImage(r => {
            r.saveToFile(win.args[win.at]);
            Qt.quit();
        })
    }
}
