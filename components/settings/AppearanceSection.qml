import QtQuick
import qs.Common
import "Variants.js" as Variants

// The "Appearance" section: the looks of the panel. Each list is read live
// by the daemon, so a choice shows the next time the panel draws.
Column {
    width: parent.width
    spacing: Theme.spacingM

    ChoiceRow {
        settingKey: "hourglassStyle"
        label: "Hourglass"
        description: "Only the hourglass changes: sand, freeze and flip stay the same"
        options: [
            {
                label: "Classic",
                value: "classic"
            },
            {
                // A nod to Steven Universe
                label: "Glass of Time",
                value: "glassOfTime"
            }
        ]
        defaultValue: "classic"
    }

    // The choices and their names come from Variants.js, which the views clean with
    ChoiceRow {
        settingKey: "journalLook"
        label: "Time journal"
        description: "The This week screen of the panel: layers in a glass, or one bar per name"
        options: Variants.VARIANTS.journal
        defaultValue: "strata"
    }

    ChoiceRow {
        settingKey: "favouritesLook"
        label: "Favourites"
        description: "The most started timers in the panel: a glass each, or one line each"
        options: Variants.VARIANTS.favourites
        defaultValue: "glasses"
    }
}
