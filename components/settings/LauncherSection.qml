import QtQuick
import qs.Common
import qs.Modules.Plugins

// The "Launcher" section: what the launcher answers when you type, then the
// Timers row at the top of Super+Space. The row needs a DMS with live sections;
// elsewhere its switches change nothing, which the first one says.
Column {
    width: parent.width
    spacing: Theme.spacingM

    SwitchRow {
        id: noTriggerSetting
        settingKey: "noTrigger"
        label: "Automatic detection"
        description: "Understands “timer 20 min”, “25m pasta” or “at 6pm” without a prefix. Off: type the prefix below first."
        defaultValue: true
    }

    StringSetting {
        visible: !noTriggerSetting.value
        settingKey: "trigger"
        label: "Prefix"
        description: "Example with “timer”: “timer 20 min”"
        placeholder: "timer"
        defaultValue: "timer"
    }

    SwitchRow {
        id: sectionSetting
        settingKey: "launcherSection"
        label: "Timers in the launcher"
        description: "A row of your timers at the top of Super+Space. Only on a DMS with live launcher sections; elsewhere nothing changes."
        defaultValue: true
    }

    SwitchRow {
        visible: sectionSetting.value
        settingKey: "launcherSectionDuringSearch"
        label: "While searching"
        description: "The row stays above the results while you type"
        defaultValue: true
    }

    SwitchRow {
        visible: sectionSetting.value
        settingKey: "launcherSectionFavourites"
        label: "Favourites in the row"
        description: "Your most started timers fill the free places"
        defaultValue: true
    }

    // Only the cards of the row have sand: without the row there is nothing to animate
    SwitchRow {
        visible: sectionSetting.value
        settingKey: "launcherAnimate"
        label: "Animate the sand"
        description: "The sand of the row falls while the launcher is open"
        level: "light"
        cost: "Redraws the sand while the launcher is open"
        defaultValue: true
    }
}
