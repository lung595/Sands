.pragma library

// The settings page as data: the sections in order and every setting filed
// under one. The view draws this table and the search indexes it; renaming or
// moving a section is a one-line change here. Pure, no state, no side effect.
// Tested by tests/settings-sections.test.js.
//
// A setting is { key, section, label, help, words[], default?, anchor?, level?, cost?, pending? }:
//   anchor   key of the row to highlight while this one is hidden by the current state
//   words    search synonyms, English and French
//   level    battery level when the setting has a real cost: "high" | "some" | "light"
//   cost     one line saying what the cost is (set with `level`)
//   pending  the feature is not merged yet: the view hides it until the flag is dropped

// Order is the order of the rail. A section without a visible setting is hidden.
var SECTIONS = [
    { "id": "start", "label": "Getting started" },
    { "id": "timers", "label": "Timers" },
    { "id": "launcher", "label": "Launcher" },
    { "id": "focus", "label": "Focus & chains" },
    { "id": "appearance", "label": "Appearance" },
    { "id": "effects", "label": "Effects & battery" },
    { "id": "bar", "label": "Bar" },
    { "id": "desktop", "label": "Desktop" },
    { "id": "alerts", "label": "Alerts & sounds" },
    { "id": "history", "label": "History" },
    { "id": "help", "label": "Help" }
];

var SETTINGS = [
    // Getting started: a read-only entry, so the section exists and "add widget" finds it
    { "key": "gettingStarted", "section": "start", "label": "Getting started",
      "help": "Add the Sands widget to a bar, then type a duration in the launcher",
      "words": ["start", "tutorial", "first", "widget", "bar", "add", "pill", "install", "setup", "how", "démarrer", "tuto", "tutoriel", "premiers pas", "ajouter", "barre", "commencer", "comment"] },

    // Timers: nothing shown yet, so the section stays out of the rail
    { "key": "snooze", "section": "timers", "label": "Snooze choices", "pending": true,
      "help": "The delays offered when a timer rings",
      "words": ["postpone", "delay", "répéter", "reporter", "rappel"] },
    { "key": "noticeBefore", "section": "timers", "label": "Notice before the end", "pending": true,
      "help": "A quiet heads-up before a long timer ends",
      "words": ["warning", "reminder", "heads-up", "préavis", "avertissement", "avant la fin"] },

    // Launcher: what it answers when you type, then the Timers row of
    // Super+Space (a DMS with live sections)
    { "key": "noTrigger", "section": "launcher", "label": "Automatic detection", "default": true,
      "help": "Understands “timer 20 min”, “25m pasta” or “at 6pm” without a prefix",
      "words": ["launcher", "prefix", "detect", "lanceur", "détection", "automatique", "préfixe"] },
    { "key": "trigger", "section": "launcher", "label": "Prefix", "default": "timer", "anchor": "noTrigger",
      "help": "The word to type first when automatic detection is off",
      "words": ["trigger", "keyword", "mot", "déclencheur", "préfixe"] },
    { "key": "launcherSection", "section": "launcher", "label": "Timers in the launcher", "default": true,
      "help": "A row of your timers at the top of Super+Space, on a DMS with live launcher sections",
      "words": ["launcher", "spotlight", "super space", "row", "section", "cards", "pinned", "lanceur", "rangée", "cartes", "épinglé", "minuteurs", "afficher"] },
    { "key": "launcherSectionDuringSearch", "section": "launcher", "label": "While searching", "default": true, "anchor": "launcherSection",
      "help": "The row stays above the results while you type",
      "words": ["search", "typing", "query", "results", "recherche", "taper", "résultats", "pendant"] },
    { "key": "launcherSectionFavourites", "section": "launcher", "label": "Favourites in the row", "default": true, "anchor": "launcherSection",
      "help": "Your most started timers fill the free places",
      "words": ["favorites", "most started", "free", "favoris", "plus lancés", "places libres"] },
    { "key": "launcherAnimate", "section": "launcher", "label": "Animate the sand", "default": true, "anchor": "launcherSection",
      "help": "The sand of the row falls while the launcher is open",
      "level": "light", "cost": "Redraws the sand while the launcher is open",
      "words": ["animation", "motion", "hourglasses", "flow", "freeze", "animer", "sabliers", "sable", "mouvement", "couler", "figer"] },

    // Appearance
    { "key": "hourglassStyle", "section": "appearance", "label": "Hourglass", "default": "classic",
      "help": "Only the hourglass changes: sand, freeze and flip stay the same",
      "words": ["glass of time", "sablier", "classic", "classique", "sand", "sable"] },
    { "key": "journalLook", "section": "appearance", "label": "Time journal", "default": "strata",
      "help": "The This week screen of the panel: Strata, layers in a glass, or Threads, one bar per name",
      "words": ["week", "strata", "threads", "look", "view", "bars", "layers", "semaine", "strates", "fils", "barres", "vue", "apparence"] },
    { "key": "favouritesLook", "section": "appearance", "label": "Favourites", "default": "glasses",
      "help": "The most started timers in the panel: Three glasses or Rows",
      "words": ["favorites", "pinned", "most started", "glasses", "rows", "look", "view", "tiles", "favoris", "épinglés", "verres", "lignes", "vue", "apparence"] },

    // Alerts and sounds, in page order: the test, then on screen, sound, special cases
    { "key": "testAlarm", "section": "alerts", "label": "Test the alarm",
      "help": "Plays the sound and the visual alert once",
      "words": ["try", "preview", "play", "essayer", "tester", "alarme", "sonnerie"] },
    { "key": "alertKind", "section": "alerts", "label": "Visual alert", "default": "dune",
      "help": "Drawn on screen when a timer ends: Rising dune, Edge halo or None",
      "words": ["flash", "alerte", "visuelle", "fin", "dune", "halo", "edge", "bord", "none", "aucune"] },
    { "key": "duneStyle", "section": "alerts", "label": "Rising dune style", "default": "grains", "anchor": "alertKind",
      "help": "How the sand comes up: Last grains, Wind dune or Flat wave",
      "words": ["grains", "wind", "wave", "vent", "vague", "sable", "sand"] },
    { "key": "pourFromIsland", "section": "alerts", "label": "Pour out of the Island", "default": true, "anchor": "alertKind",
      "help": "With Last grains, a DMS Island on the top edge of the screen opens at the ring and the sand leaves from it",
      "words": ["island", "pour", "top edge", "île", "verser", "couler", "îlot"] },
    { "key": "pourOpacity", "section": "alerts", "label": "Sheet opacity", "default": 95, "anchor": "alertKind",
      "help": "The open sheet keeps the Island's look at the top, then turns this solid above the sand",
      "words": ["opacity", "transparency", "see-through", "glass", "blur", "opacité", "transparence", "flou", "feuille"] },
    { "key": "pourBehindWindows", "section": "alerts", "label": "Sand behind windows", "default": false, "anchor": "alertKind",
      "help": "The sand pours behind your windows instead of over them; the Island and its buttons stay on top",
      "words": ["behind", "under", "windows", "front", "layer", "derrière", "dessous", "fenêtres", "devant", "couche"] },
    { "key": "alertScreen", "section": "alerts", "label": "Show on", "default": "all", "anchor": "alertKind",
      "help": "All screens, the active screen or one screen by name",
      "words": ["screen", "screens", "monitor", "display", "output", "active", "focused", "all screens", "écran", "écrans", "moniteur", "affichage", "sortie", "actif", "tous les écrans"] },
    { "key": "alertWhen", "section": "alerts", "label": "Show the visual alert", "default": "always", "anchor": "alertKind",
      "help": "Every time, or only when the alarm cannot be heard",
      "words": ["muted", "always", "every time", "sound off", "muet", "toujours", "chaque fois", "quand"] },
    { "key": "duneOverFullscreen", "section": "alerts", "label": "Show above full screen", "default": false, "anchor": "alertKind",
      "help": "The dune also rises over a full-screen window",
      "words": ["fullscreen", "video", "game", "overlay", "plein écran", "par-dessus", "vidéo", "jeu"] },
    { "key": "notify", "section": "alerts", "label": "Notification when done", "default": false,
      "help": "With “Stop” and “+5 min” buttons: handy in fullscreen, when the bar is hidden. Not sent when the sand pours from the Island, which has the same buttons",
      "words": ["notification", "popup", "alert", "notifier", "plein écran", "fullscreen"] },
    { "key": "sound", "section": "alerts", "label": "Sound", "default": "default",
      "help": "Loops when a timer reaches zero; Play sound lets you hear it",
      "words": ["alarm", "ring", "tone", "play", "listen", "preview", "son", "sonnerie", "alarme", "écouter", "jouer"] },
    { "key": "customSound", "section": "alerts", "label": "Sound file", "default": "", "anchor": "sound",
      "help": "Full path to an .oga, .ogg, .wav, .mp3 or .flac file",
      "words": ["custom", "file", "path", "fichier", "chemin", "personnalisé"] },
    { "key": "volume", "section": "alerts", "label": "Volume", "default": 80,
      "help": "How loud the alarm rings",
      "words": ["loud", "level", "volume sonore", "niveau", "fort"] },
    { "key": "rampUp", "section": "alerts", "label": "Gentle alarm", "default": true,
      "help": "Starts softly, then rises to the chosen volume",
      "words": ["fade", "soft", "progressive", "doux", "progressif", "crescendo"] },
    { "key": "ringDuration", "section": "alerts", "label": "Alarm duration", "default": 60,
      "help": "The sound stops by itself after this delay; the pill keeps pulsing until you stop it",
      "words": ["length", "stop", "durée", "arrêt", "sonnerie"] },
    { "key": "tick", "section": "alerts", "label": "Final countdown ticks", "default": false,
      "help": "A soft tick on each of the last 10 seconds",
      "level": "light", "cost": "Plays a sound on each of the last 10 seconds",
      "words": ["countdown", "beep", "compte à rebours", "tic", "tac", "secondes"] },
    { "key": "respectDnd", "section": "alerts", "label": "Respect Do Not Disturb", "default": true,
      "help": "In Do Not Disturb, no sound: the pill still pulses",
      "words": ["dnd", "silent", "quiet", "mute", "ne pas déranger", "silence", "muet"] },
    { "key": "wakeRingMinutes", "section": "alerts", "label": "Ring after sleep", "default": "5",
      "help": "A timer that ended during sleep still rings if it ended less than this long ago",
      "words": ["sleep", "suspend", "wake", "away", "late", "veille", "réveil", "absence", "retard"] },

    // History
    { "key": "eraseHistory", "section": "history", "label": "Erase history",
      "help": "Empties the journal and the favourites at once; the file stays on this machine",
      "words": ["clear", "delete", "journal", "favourites", "privacy", "data", "effacer", "historique", "supprimer", "vider", "favoris"] },

    // Help: a read-only entry, so the section exists and search finds the examples
    { "key": "examples", "section": "help", "label": "Examples and commands",
      "help": "What the launcher understands and the dms ipc calls",
      "words": ["example", "ipc", "command", "cli", "syntax", "exemple", "commande", "aide", "help"] },
    { "key": "report", "section": "help", "label": "Anonymous report",
      "help": "Copy a report of versions, states and error codes to paste in a GitHub issue",
      "words": ["bug", "issue", "diagnostic", "debug", "log", "problem", "rapport", "problème", "signaler"] }
];

// The battery levels a setting may declare, for the view and the tests
var LEVELS = ["high", "some", "light"];

function _visible(s) {
    return !s.pending;
}

// The settings the view may draw (pending ones are held back)
function visibleSettings() {
    return SETTINGS.filter(_visible);
}

// The sections that have at least one visible setting, in table order
function visibleSections() {
    const used = {};
    for (const s of visibleSettings())
        used[s.section] = true;
    return SECTIONS.filter(x => used[x.id]);
}

// The settings of one section, in table order
function settingsOf(sectionId) {
    return visibleSettings().filter(s => s.section === sectionId);
}

// The section id a setting key is filed under, "" when unknown
function sectionOf(key) {
    const s = SETTINGS.find(x => x.key === key);
    return s ? s.section : "";
}

// The next visible section for the keyboard. Stops at the end (no wrap);
// an unknown id starts from the first section.
function nextSection(sectionId) {
    const ids = visibleSections().map(x => x.id);
    if (ids.length === 0)
        return "";
    const at = ids.indexOf(sectionId);
    if (at < 0)
        return ids[0];
    return ids[Math.min(ids.length - 1, at + 1)];
}
