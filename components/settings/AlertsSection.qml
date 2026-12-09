import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import "../../Guide.js" as Guide
import "../alert/AlertPolicy.js" as AlertPolicy
import "../alert/DuneStyles.js" as DuneStyles
import "../daemon/Lifecycle.js" as Lifecycle
import "../"
import "../Press.js" as Press

// The "Alerts & sounds" section: the test button, then three groups. On
// screen (the visual alert and the notification), Sound (which one, how loud,
// for how long) and Special cases (Do Not Disturb, after sleep). The visual
// alert itself lives in the daemon (RingAlert): this section only saves the
// choices and asks for a test.
Column {
    id: root

    // [{label, value}] sounds to pick from, and the daemon that plays a preview
    required property var soundOptions
    required property var daemon

    // The screens plugged in now ({ name, model }); follows a screen plugged or unplugged
    property var screens: Quickshell.screens ?? []

    width: parent.width
    spacing: Theme.spacingM

    // Without a daemon nothing says otherwise: the card stays usable
    readonly property bool haloAvailable: !root.daemon || root.daemon.haloAvailable !== false

    // First, so the choices below can be tried without scrolling back
    TestAlarmRow {
        ready: root.daemon !== null && root.daemon.alertShowing !== true
        onTestRequested: {
            root.daemon.previewSound(root.daemon.soundPath(soundSetting.value, customSetting.value));
            root.daemon.testAlert();
        }
    }

    GroupTitle {
        text: "On screen"
    }

    CardChoice {
        id: kindSetting
        settingKey: "alertKind"
        label: "Visual alert"
        description: "Drawn on screen when a timer ends"
        defaultValue: "dune"
        options: [
            {
                "label": "Rising dune",
                "value": "dune",
                "help": "Sand rises from the bottom edge"
            },
            {
                "label": "Edge halo",
                "value": "halo",
                "help": "A rim of light around the screen",
                "enabled": root.haloAvailable,
                "reason": "Needs the Wayland layer shell"
            },
            {
                "label": "None",
                "value": "none",
                "help": "Nothing is drawn"
            }
        ]
    }

    // Why the halo card is greyed, with the mark that opens the guide on click
    Row {
        width: parent.width
        spacing: Theme.spacingS
        visible: !root.haloAvailable

        StyledText {
            width: parent.width - mark.width - parent.spacing
            text: "Edge halo needs the Wayland layer shell, which this session does not offer."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        Item {
            id: mark
            anchors.verticalCenter: parent.verticalCenter
            width: Press.TARGET
            height: Press.TARGET
            activeFocusOnTab: true
            Accessible.role: Accessible.Link
            Accessible.name: "Open the guide"
            Accessible.onPressAction: mark.open()
            function open() {
                Qt.openUrlExternally(Guide.URL + "#" + Guide.VISUAL_ANCHOR);
            }
            Keys.onPressed: event => Press.onKey(event, () => mark.open())

            FocusRing {
                border.color: Theme.primary
                visible: mark.activeFocus
            }
            GitHubMark {
                anchors.centerIn: parent
                size: Press.MARK_SIZE
                color: area.containsMouse ? Theme.primary : Theme.surfaceVariantText
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mark.open()
            }
        }
    }

    // Three styles, one card each. A style whose scene is not written yet is
    // greyed and cannot be picked; a saved one is shown as what is really drawn.
    CardChoice {
        id: styleSetting
        settingKey: "duneStyle"
        visible: kindSetting.value === "dune"
        label: "Rising dune style"
        description: "How the sand comes up"
        defaultValue: "grains"
        shown: DuneStyles.drawnOf(value)
        options: DuneStyles.choices()
    }

    // The Island pour comes with Last grains. Its help line says where and when
    // the sand pours, or why it does not now.
    SwitchRow {
        id: pourSetting
        settingKey: "pourFromIsland"
        // Not styleSetting.visible: that reads false while the section is hidden, and the row would only be placed after it opens
        visible: kindSetting.value === "dune" && styleSetting.shown === DuneStyles.POURS
        label: "Pour out of the Island"
        description: DuneStyles.pourNote(SettingsData.reduceMotion, value)
        defaultValue: true
    }

    // How solid the open sheet turns below its top, which keeps the Island's own look
    SliderSetting {
        settingKey: "pourOpacity"
        // Same rule as the switch above, for the same reason
        visible: kindSetting.value === "dune" && styleSetting.shown === DuneStyles.POURS && pourSetting.value === true
        label: "Sheet opacity"
        description: "The open sheet keeps the Island's look at the top, then turns this solid above the sand"
        defaultValue: DuneStyles.SHEET_DEFAULT
        minimum: DuneStyles.SHEET_MIN
        maximum: 100
        unit: "%"
        leftIcon: "opacity"
        rightIcon: "square"
    }

    // The sand's window under the windows (layer Bottom) or over them; the
    // Island is the bar's and stays on top either way
    SwitchRow {
        settingKey: "pourBehindWindows"
        // Same rule as the switch above, for the same reason
        visible: kindSetting.value === "dune" && styleSetting.shown === DuneStyles.POURS && pourSetting.value === true
        label: "Sand behind windows"
        description: "The sand pours behind your windows instead of over them; the Island and its buttons stay on top. A maximized window hides most of it"
        defaultValue: false
    }

    // Every screen, the one in use when the timer ends, or one screen by name.
    // A saved screen that is unplugged stays listed; the alert then goes to all.
    ChoiceRow {
        settingKey: "alertScreen"
        visible: kindSetting.value !== "none"
        label: "Show on"
        description: "Which screen the alert is drawn on. A screen that is unplugged gives all screens"
        options: AlertPolicy.screenChoices(root.screens, value)
        defaultValue: "all"
    }

    ChoiceRow {
        settingKey: "alertWhen"
        visible: kindSetting.value !== "none"
        label: "Show the visual alert"
        description: "Every time, or only when the alarm cannot be heard"
        options: [
            {
                "label": "Every time",
                "value": "always"
            },
            {
                "label": "When sound is off",
                "value": "muted"
            }
        ]
        defaultValue: "always"
    }

    SwitchRow {
        settingKey: "duneOverFullscreen"
        visible: kindSetting.value === "dune"
        label: "Show above full screen"
        description: "The dune also rises over a full-screen window, such as a video or a game"
        defaultValue: false
    }

    SwitchRow {
        settingKey: "notify"
        label: "Notification when done"
        description: "With “Stop” and “+5 min” buttons: handy in fullscreen, when the bar is hidden. Not sent when the sand pours from the Island, which has the same buttons"
        defaultValue: false
    }

    GroupTitle {
        text: "Sound"
    }

    ChoiceRow {
        id: soundSetting
        settingKey: "sound"
        label: "Sound"
        description: "Loops when a timer reaches zero"
        options: root.soundOptions
        defaultValue: "default"
    }

    StringSetting {
        id: customSetting
        visible: soundSetting.value === "custom"
        settingKey: "customSound"
        label: "Sound file"
        description: "Full path to an .oga, .ogg, .wav, .mp3 or .flac file"
        placeholder: "~/Music/alarm.mp3"
        defaultValue: ""
    }

    // The sound alone, at the volume set; "Test the alarm" adds the visual alert
    DankButton {
        objectName: "playSoundButton"
        text: "Play sound"
        iconName: "play_arrow"
        // The DMS button has no name of its own for screen readers
        Accessible.role: Accessible.Button
        Accessible.name: text
        enabled: root.daemon !== null
        onClicked: root.daemon.previewSound(root.daemon.soundPath(soundSetting.value, customSetting.value))
    }

    SliderSetting {
        settingKey: "volume"
        label: "Volume"
        defaultValue: 80
        minimum: 0
        maximum: 100
        unit: "%"
        leftIcon: "volume_down"
        rightIcon: "volume_up"
    }

    SwitchRow {
        settingKey: "rampUp"
        label: "Gentle alarm"
        description: "Starts softly, then rises to the chosen volume"
        defaultValue: true
    }

    SliderSetting {
        settingKey: "ringDuration"
        label: "Alarm duration"
        description: "The sound stops by itself after this delay; the pill keeps pulsing until you stop it"
        defaultValue: 60
        minimum: 10
        maximum: 300
        unit: "s"
    }

    SwitchRow {
        settingKey: "tick"
        label: "Final countdown ticks"
        description: "A soft tick on each of the last 10 seconds"
        level: "light"
        cost: "Plays a sound on each of the last 10 seconds"
        defaultValue: false
    }

    GroupTitle {
        text: "Special cases"
    }

    SwitchRow {
        settingKey: "respectDnd"
        label: "Respect Do Not Disturb"
        description: "In Do Not Disturb, no sound: the pill still pulses"
        defaultValue: true
    }

    // Choices 0 (never), 1, 5, 15, 60: a list of the exact choices, so what
    // is shown is always what is used
    ChoiceRow {
        settingKey: "wakeRingMinutes"
        label: "Ring after sleep"
        description: "A timer that ended during sleep still rings if it ended less than this long ago"
        defaultValue: "5"
        options: Lifecycle.WAKE_CHOICES.map(m => ({
                    label: m === 0 ? "Never" : m + " min",
                    value: String(m)
                }))
    }
}
