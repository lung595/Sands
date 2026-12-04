import QtQuick
import Quickshell
import qs.Common
// Registers the folder's types (PourScene, DuneBand...) for the createComponent below
import "components/alert"

// needs: components/alert/DuneWindows.qml components/alert/DuneBand.qml components/alert/GrainsScene.qml components/alert/WindScene.qml components/alert/WaveScene.qml components/alert/PourScene.qml components/alert/shaders/pour_field.frag.qsb components/alert/shaders/pour_grains.vert.qsb components/alert/shaders/pour_grains.frag.qsb components/alert/shaders/wave_body.vert.qsb components/alert/shaders/wave_body.frag.qsb components/alert/PourFace.qml components/alert/PourChambers.js components/alert/AlertPolicy.js components/alert/PourMotion.js components/alert/DuneMotion.js components/alert/DuneStyles.js components/alert/SandTint.js components/daemon/PlainText.js components/alert/shaders/dune_sand.frag.qsb components/alert/shaders/pour_chamber.frag.qsb
// stubs: qs
// layout: tree
// The real alert windows compile. The daemon tests swap them for a mock;
// offscreen there is no layer shell, so the one error allowed is the missing
// PanelWindow backend, which comes after the file itself has compiled.
// Run with tests/qml/run.sh; any failure prints FAIL.
ShellRoot {
    Component.onCompleted: {
        const c = Qt.createComponent(Qt.resolvedUrl("components/alert/DuneWindows.qml"));
        const errors = c.status === Component.Ready ? [] : c.errorString().split("\n").filter(l => l.trim() && !l.includes("No PanelWindow backend loaded"));
        console.warn(errors.length ? "FAIL DuneWindows does not compile: " + errors.join(" | ") : "qml PASS");
        // Later: Quickshell connects its exit handler after onCompleted
        Qt.callLater(() => Qt.exit(errors.length ? 1 : 0));
    }
}
