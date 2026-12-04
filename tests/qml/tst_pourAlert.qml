import QtQuick
import Quickshell
import qs.Common
import "components/alert"

// needs: components/alert/PourScene.qml components/alert/shaders/pour_field.frag.qsb components/alert/shaders/pour_grains.vert.qsb components/alert/shaders/pour_grains.frag.qsb components/alert/shaders/pour_chamber.frag.qsb components/alert/PourFace.qml components/alert/PourChambers.js components/alert/PourMotion.js components/alert/SandTint.js components/daemon/PlainText.js
// stubs: qs
// layout: tree
// Offscreen test of the Island pour: the scene opens at the ring, asks the
// Island for its sheet (never narrower than the Island at rest, lower and
// narrower once the sand is out), lets its buttons be clicked once the sheet is open, stops
// its clock once the sand has settled, closes the sheet and says finished
// after the sand has gone back up. The face tells the Island its size and
// that it is ready. Run with tests/qml/run.sh; any failure prints FAIL.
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

    Item {
        width: 1280
        height: 720
        PourScene {
            id: pour
            anchors.fill: parent
            island: Qt.rect(536, 0, 208, 40)
            name: "Pasta"
            onFinished: root.over = true
        }
        // The Island's controller as the face uses it
        QtObject {
            id: ctl
            property real w: 0
            property real h: 0
            property bool ready: false
            function setPowerMenuContentWidth(v) {
                w = v;
            }
            function setDestinationContentHeight(a, v) {
                if (a === "powermenu")
                    h = v;
            }
            function markVisualsReady(a) {
                ready = a === "powermenu";
            }
            function setVisualsReady(a, v) {
                if (a === "powermenu")
                    ready = v;
            }
        }
        Loader {
            id: faceLoader
            sourceComponent: PourFace {
                scene: pour
                controller: ctl
                width: ctl.w
                height: ctl.h
            }
        }
    }

    property var steps: [function () {
            check(pour.animating && !pour.actionsLive, "at the ring: the clock runs, the buttons wait for the sheet");
            check(pour.st.level === 1 && pour.st.heap === 0, "at the ring: the sheet is full, nothing on the floor");
            // An Island wider at rest than the sheet
            const broad = Qt.createComponent(Qt.resolvedUrl("components/alert/PourScene.qml")).createObject(root, {
                island: Qt.rect(340, 0, 600, 40)
            });
            check(broad && broad.faceSize.width === 600 && broad.faceSize.height === 264, "the sheet is never narrower than the Island at rest");
            check(broad && broad.slimSize.width === 600 && broad.slimSize.height === 172, "nor once folded");
            broad?.destroy();
            check(ctl.ready && ctl.w === 432 && ctl.h === 264, "the face tells the Island the size of the open sheet and is ready");
            return true;
        }, function () {
            if (pour.st.open < 0.95)
                return false;
            check(pour.actionsLive && ctl.w === 432 && ctl.h === 264, "open: the buttons take clicks");
            check(!pour.closing, "ringing: the sheet stays open");
            return true;
        }, function () {
            if (!pour.st.still)
                return false;
            check(!pour.animating, "sand settled: the clock has stopped");
            check(pour.breathing, "sand settled: only the slow tick of the idle life runs");
            check(pour.st.heap > 0.98 && pour.st.level === 0, "all the sand is on the floor");
            pour.dismiss();
            pour.dismiss();
            check(!pour.actionsLive, "stopped: the buttons are off");
            check(pour.folded && ctl.w === 302 && ctl.h === 172, "the sand is out: the sheet is lower and narrower");
            pour.name = "";
            check(pour.shownName === "Pasta", "the stopped timer keeps its name while the sand goes back up");
            return true;
        }, function () {
            if (!root.over)
                return false;
            check(!pour.animating && !pour.breathing && pour.st.heap === 0 && pour.closing, "finished: nothing left, nothing moves, the sheet closes");
            faceLoader.active = false;
            check(!ctl.ready, "the face gone, the Island knows it");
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
