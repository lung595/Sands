import QtQuick
import Quickshell
import qs.Common
import "components/alert"

// needs: components/alert/DuneAlert.qml components/alert/HaloScene.qml components/alert/HaloRim.qml components/alert/HaloMotion.js components/alert/AlertPolicy.js components/alert/PourScene.qml components/alert/PourMotion.js components/alert/SandTint.js components/daemon/PlainText.js
// stubs: qs
// layout: tree
// Offscreen test of the Island pour: the host opens its scene ahead of the
// ring (peek) under the same rules as a ring and the ring keeps that scene;
// the scene itself opens, lets its buttons be clicked only once ringing, stops
// its clock once the sand has settled, and says finished after the sand has
// gone back up. Run with tests/qml/run.sh; any failure prints FAIL.
ShellRoot {
    id: root

    property bool failed: false
    property int stage: 0
    property bool over: false

    function check(ok, what) {
        if (!ok) {
            failed = true;
            console.warn("FAIL " + what);
        }
    }

    DuneAlert {
        id: host
        layerShell: true
        windowed: false
        kind: "dune"
        duneScene: Item {
            readonly property bool ringing: !host.peeking
            signal finished
            function dismiss() {
                finished();
            }
        }
    }

    Item {
        width: 1280
        height: 720
        PourScene {
            id: pour
            anchors.fill: parent
            island: Qt.rect(536, 0, 208, 40)
            name: "Pasta"
            endAt: Date.now() + 400
            onFinished: root.over = true
        }
    }

    property var steps: [function () {
            host.kind = "none";
            host.peek();
            check(!host.showing, "no alert chosen: no peek");
            host.kind = "dune";
            host.fullscreen = true;
            host.peek();
            check(!host.showing, "full screen: no peek");
            host.fullscreen = false;
            host.peek();
            check(host.showing && host.peeking && host.scene.ringing === false, "peek opens the scene, not ringing yet");
            const before = host.scene;
            host.ring(true);
            check(host.showing && !host.peeking && host.scene === before && before.ringing, "the ring keeps the scene opened by the peek");
            host.dismiss();
            check(!host.showing && !host.peeking, "dismissed");
            host.peek();
            host.dismiss();
            check(!host.showing && !host.peeking, "a peek that never rings is dismissed too");
            host.peek();
            host.fullscreen = true;
            host.ring(true);
            check(!host.showing, "a ring that no longer applies closes the peek");

            check(pour.animating && !pour.actionsLive, "last seconds: the clock runs, the buttons are off");
            return true;
        }, function () {
            if (pour.st.half < 0.9)
                return false;
            check(pour.sheetW > 300 && pour.sheetH > 90 && pour.st.open === 0, "half open before the ring");
            pour.ringing = true;
            return true;
        }, function () {
            if (pour.st.open < 0.95)
                return false;
            check(pour.actionsLive && pour.sheetW > 600, "ringing: open, the buttons take clicks");
            check(pour.sheetW <= pour.width, "the sheet fits the screen");
            return true;
        }, function () {
            if (!pour.st.still)
                return false;
            check(!pour.animating, "sand settled: the clock has stopped");
            check(pour.st.heap > 0.98 && pour.st.level === 0, "all the sand is on the floor");
            pour.dismiss();
            pour.dismiss();
            check(!pour.actionsLive, "stopped: the buttons are off");
            pour.name = "";
            check(pour.shownName === "Pasta", "the stopped timer keeps its name while the sand goes back up");
            return true;
        }, function () {
            if (!root.over)
                return false;
            check(!pour.animating && pour.st.heap === 0 && pour.sheetOpacity === 0, "finished: nothing left, nothing moves");
            console.warn(root.failed ? "FAIL" : "qml PASS");
            Qt.exit(root.failed ? 1 : 0);
            return true;
        }]

    Timer {
        interval: 50
        running: true
        repeat: true
        onTriggered: {
            if (root.stage < root.steps.length && root.steps[root.stage]())
                root.stage++;
        }
    }
}
