import QtQuick
import QtQuick.Window
import qs.Common
import "../../components/alert"

// Offscreen render of the Island pour from a made-up timer and a stand-in Island.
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

    // A stand-in for the DMS Island: it grows to the size the face asks for
    Rectangle {
        id: island
        x: (win.width - width) / 2
        y: 8
        z: 1
        width: scene.closing ? 208 : scene.faceSize.width
        height: scene.closing ? 40 : scene.faceSize.height
        radius: Math.min(Theme.cornerRadius * 2, height / 2)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.75)
        Behavior on width {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
        PourFace {
            anchors.horizontalCenter: parent.horizontalCenter
            width: scene.faceSize.width
            height: scene.faceSize.height
            scene: scene
            liveWidth: island.width
            liveHeight: island.height
            islandColor: Theme.surface
            islandAlpha: 0.75
            radius: island.radius
        }
    }

    PourScene {
        id: scene
        anchors.fill: parent
        island: Qt.rect(island.x, island.y, island.width, island.height)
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
