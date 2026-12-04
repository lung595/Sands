import QtQuick
import "DuneMotion.js" as Motion

// Option B "Wind dune": the same matte sand as Last grains, blown in from the
// left edge. The front, its travelling crest and the hopping grains come from
// the state DuneMotion gives for the current step; no thread falls, and the
// loose grains ride the sand, so the last ones slide down the steep face.
// Nothing here draws by itself: one frame per state handed by the band.
GrainsScene {

    duneState: Motion.posed("wind")
    thread: false
    grainsRide: true

    // A 1 px lit edge along the windward slope, up to the crest, once the
    // dune has its final shape (from 1.5 s). It stays out of the caption band.
    // Drawn by the sand shader, over the loose grains; this only sets how strong it is.
    ridge: duneState.done ? 1 : Motion.smooth((duneState.step / Motion.STEP_HZ - 1.5) / 0.4)
}
