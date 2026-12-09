import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DC

// Round icon button. `filled`: accent color (the primary action).
Rectangle {
    id: root

    property string iconName: ""
    property bool filled: false
    property color accent: Theme.primary
    property color accentText: Theme.onPrimary
    property int size: 48
    property string tooltip: ""

    signal clicked

    width: size
    height: size
    radius: size / 2
    color: {
        if (filled)
            return mouse.pressed ? Qt.darker(accent, 1.12) : (mouse.containsMouse ? Qt.lighter(accent, 1.08) : accent);
        return mouse.pressed ? Theme.surfaceContainerHighest : (mouse.containsMouse ? Theme.withAlpha(Theme.surfaceContainerHighest, 0.8) : Theme.surfaceContainerHigh);
    }
    scale: mouse.pressed && !SettingsData.reduceMotion ? 0.94 : 1
    opacity: enabled ? 1 : 0.35

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    DC.DIcon {
        anchors.centerIn: parent
        name: root.iconName
        size: Math.round(root.size * 0.46)
        filled: root.filled
        color: root.filled ? root.accentText : Theme.surfaceText
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            tip.hide();
            root.clicked();
        }
        onContainsMouseChanged: if (!containsMouse) tip.hide()
    }

    DankTooltipV2 {
        id: tip
    }

    Timer {
        interval: 600
        running: mouse.containsMouse && root.tooltip !== ""
        onTriggered: tip.show(root.tooltip, root, 0, 0, "bottom")
    }
}
