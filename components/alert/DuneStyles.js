.pragma library

// The three sand styles of the "Rising dune" alert. The saved value is the
// key; the label and the help line are what the settings row shows.
var DEFAULT = "grains";

var STYLES = [
    { value: "grains", label: "Last grains", help: "A thread of sand falls and the dune heaps up from the centre." },
    { value: "wind", label: "Wind dune", help: "The sand front crosses the screen with a crest and flying grains." },
    { value: "wave", label: "Flat wave", help: "A smooth wave of sand that springs up and bounces." }
];

// One scene file per style that can be drawn today. A style without an entry
// is known (its saved value is kept) but shows the default until its scene
// lands: the settings row greys it instead of promising it.
var SCENES = {
    "grains": "GrainsScene.qml",
    "wind": "WindScene.qml",
    "wave": "WaveScene.qml"
};

// The style whose sand leaves from a DMS Island
var POURS = "grains";

// Whether the sand of a saved style may leave from an Island (RingAlert.pours,
// which also rules the early opening): Last grains only, unless the user
// switched "Pour out of the Island" off (`allowed`, on unless saved false) or
// DMS reduces motion.
function pours(style, allowed, reduceMotion) {
    return drawnOf(style) === POURS && allowed !== false && reduceMotion !== true;
}

// The help line of the "Pour out of the Island" switch: where and when the
// sand pours, or why it does not now
function pourNote(reduceMotion, allowed) {
    if (reduceMotion === true)
        return "Reduce motion is on, so the sand does not pour out of a DMS Island: the plain dune is drawn.";
    return allowed === false
        ? "Off: the plain dune rises, and the Island does not open for the last 10 seconds."
        : "On a screen with a DMS Island on its top edge, the sand pours out of the Island, which opens halfway for the last 10 seconds.";
}

function isDrawn(value) {
    return Object.prototype.hasOwnProperty.call(SCENES, value);
}

// The style really drawn for a saved value
function drawnOf(value) {
    const key = resolve(value);
    return isDrawn(key) ? key : DEFAULT;
}

// The cards of the settings row: every style, the ones without a scene greyed
function choices() {
    return STYLES.map(s => ({
        "label": s.label,
        "value": s.value,
        "help": s.help,
        "enabled": isDrawn(s.value),
        "reason": "Not available yet"
    }));
}

// A saved value that is missing, mistyped or from a later version falls back
// to the default instead of drawing nothing (value 10: never blocked).
function resolve(value) {
    for (let i = 0; i < STYLES.length; i++)
        if (STYLES[i].value === value)
            return value;
    return DEFAULT;
}

// See-through of the open pour sheet below its top, from the saved percent.
// A missing or damaged value draws the default 95 %.
var SHEET_MIN = 40;
var SHEET_DEFAULT = 95;
function sheetAlpha(percent) {
    const n = typeof percent === "number" ? percent : NaN;
    return (n >= SHEET_MIN && n <= 100 ? n : SHEET_DEFAULT) / 100;
}
