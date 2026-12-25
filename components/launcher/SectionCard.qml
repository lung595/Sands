pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "Card.js" as Card
import qs.DCommon.Widgets as DC

// One card of the "Timers" row of the launcher, drawn by DMS for each item
// of TimerLauncher.getSectionItems() (Section.js). DMS sets launcherItem (its
// item, with what Section.js built under `data`), selected and expanded;
// implicitHeight is the height of the row, handleKey() gets the keys first
// while the card is open. The countdown is bound to the daemon here, so the
// row is never refreshed for the clock.
//
// Kinds: a timer (collapsed, or open: ExpandedTimer), a ringing timer (Enter
// stops it, a click opens it), a favourite (Enter starts it), "+N" (opens
// the 5th timer, the others below it) and "Stopped · Undo" for 5 s.
// A click on an open card, outside its controls, closes it.
Item {
    id: root

    property var launcherItem: null
    property bool selected: false
    property bool expanded: false
    // DMS's launcher controller, set by DMS like the three above (null in a
    // preview or a test without one)
    property var controller: null
    // The part of the card in view, also set by DMS: at an end of the row it
    // cuts a card down to 56 px. A DMS that does not say leaves the whole card
    property real visibleX: 0
    property real visibleWidth: width

    // Set by TimerLauncher (a preview or a test sets them by hand)
    property var daemon: null
    property var host: null
    // The Sands setting "Animate the hourglasses"
    property bool animateSetting: true
    // The DMS language (TimerLauncher passes it), else the system's
    property string lang: Qt.locale().name

    readonly property var entry: launcherItem ? (launcherItem.data || launcherItem) : ({})
    readonly property string kind: entry.kind || "timer"
    readonly property var words: Card.words(lang)
    readonly property bool use24h: SettingsData.use24HourClock !== false
    // Everything still with Reduce motion or the setting off: the sand
    // follows the level once a second, nothing else moves
    readonly property bool motion: animateSetting && !SettingsData.reduceMotion
    // ... and only while the launcher is on screen
    readonly property bool animate: motion && visible && (!Window.window || Window.window.visible)

    // A mini-card picked in "Other timers" that is not a card of the row
    property int pickedId: -1
    // (once it is gone, stopped, the card is its own timer again, still open)
    readonly property int timerId: pickedId >= 0 && daemon && daemon.find(pickedId) ? pickedId : (entry.timerId !== undefined ? entry.timerId : -1)
    readonly property var timer: daemon && timerId >= 0 ? daemon.find(timerId) : null
    readonly property string tstate: kind === "stopped" ? "stopped" : (timer ? timer.state : "")
    readonly property bool ringing: tstate === "ringing"
    readonly property bool open: (expanded || localOpen) && (kind === "timer" || kind === "more") && !!timer
    // Without DMS's controller (a test, a preview), a ringing card opens here
    property bool localOpen: false
    readonly property real now: daemon ? daemon.now : 0

    readonly property int collapsedHeight: 64
    // The hourglass: its height closed, its place in the open card
    readonly property real closedGlass: 42
    readonly property rect openGlass: narrow ? Qt.rect(-Theme.spacingXS, 0, 0, 76) : Qt.rect(0, Theme.spacingXL, 0, 112)
    // The height of this card once open, and the open card of the row when
    // it is another one: its neighbours are as tall as it (DMS draws each
    // card's surface at the height the card reports)
    readonly property real openHeight: Theme.spacingM * 2 + 4 + expandedLoader.height
    readonly property var openSibling: host && host.openCard && host.openCard !== root ? host.openCard : null
    readonly property bool tall: !open && openSibling !== null && openSibling.openHeight > collapsedHeight
    // DMS widens an opening card frame by frame. Until it is done the open
    // layout is the one the last open card ended with, else it would go
    // through the narrow one on its way, and the row through its height
    readonly property bool narrow: widening.running && host ? !!host.narrowRow : card.width - Theme.spacingM * 2 < 400
    onNarrowChanged: _keepNarrow()
    function _keepNarrow() {
        if (root.open && !widening.running && root.host && "narrowRow" in root.host)
            root.host.narrowRow = root.narrow;
    }
    Timer {
        id: widening
        interval: Theme.expressiveDurations.expressiveDefaultSpatial
        onRunningChanged: root._keepNarrow()
    }

    // What the card draws: "" closed, "tall" next to an open card, "open".
    // Set after DMS has told every card which one is open, so a card going
    // from one to the other never passes through the third
    property string shape: ""
    readonly property string _shape: open ? "open" : (tall ? "tall" : "")
    on_ShapeChanged: Qt.callLater(root._reshape)
    // The hourglass glides to its new place with DMS's own resize, the new
    // content fades in. Closing, DMS cuts the surface at once: no glide
    property bool _glide: false
    function _reshape() {
        if (root.shape === root._shape)
            return;
        root._glide = root._shape !== "" && !SettingsData.reduceMotion;
        root.shape = root._shape;
        fadeIn.complete();
        if (SettingsData.reduceMotion)
            return;
        fadeIn.target = root.shape === "open" ? expandedLoader : (root.shape === "tall" ? tallBody : collapsed);
        fadeIn.restart();
    }
    NumberAnimation {
        id: fadeIn
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveCurves.expressiveEffects
    }
    // DMS's DAnim, only while the card opens or stands next to an open one
    component Glide: Behavior {
        enabled: root._glide
        NumberAnimation {
            duration: Theme.expressiveDurations.expressiveDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.expressiveCurves.expressiveDefaultSpatial
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: kind === "stopped" ? (entry.name + " · " + words.stopped) : (timer ? Card.title(timer, now) : (entry.name || ""))

    implicitWidth: 180
    // The natural height, at once: DMS animates the row and the card's width
    implicitHeight: open ? openHeight : (tall ? openSibling.openHeight : collapsedHeight)

    onExpandedChanged: {
        if (!expanded) {
            pickedId = -1;
            localOpen = false;
        }
    }
    onOpenChanged: {
        if (open && !SettingsData.reduceMotion)
            widening.restart();
        _hold();
    }
    onTimerIdChanged: {
        if (pickedId >= 0 && timerId !== pickedId)
            Qt.callLater(root._dropPicked);
        if (host && host.openNext === timerId)
            Qt.callLater(root._openNext);
    }
    // The timer a favourite just started opens. Checked again here: while the
    // row changes, DMS hands its item to a card that is about to leave too
    function _openNext() {
        if (timerId < 0 || host.openNext !== timerId)
            return;
        host.openNext = -1;
        openTimer(timerId);
    }
    function _dropPicked() {
        if (pickedId >= 0 && !(daemon && daemon.find(pickedId)))
            pickedId = -1;
    }

    // ---- what the card does ---------------------------------------------

    function _hold() {
        if (root.host && root.host.holdCard)
            root.host.holdCard(root, root.open || hover.hovered);
        if (root.host && "openCard" in root.host) {
            if (root.open)
                root.host.openCard = root;
            else if (root.host.openCard === root)
                root.host.openCard = null;
        }
    }

    // Moves DMS's selection to the card `itemId`, as its own click does, so
    // Enter and the border follow the open card
    function _select(c, itemId) {
        const i = (c.flatModel || []).findIndex(e => e && !e.isHeader && e.item && e.item.id === itemId);
        if (i >= 0 && typeof c.selectIndex === "function")
            c.selectIndex(i);
    }

    // Opens this card, or the card of timer `id` when it is one of the row
    function openTimer(id) {
        const c = root.controller;
        const prefix = Card.idPrefix(root.launcherItem ? root.launcherItem.id : "", root.entry.id);
        const key = prefix + "timer:" + id;
        if (c && id !== root.entry.timerId && (c.sections || []).some(s => (s.items || []).some(i => i.id === key))) {
            _select(c, key);
            c.expandedItemId = key;
            return;
        }
        root.pickedId = id === root.entry.timerId ? -1 : id;
        if (c && root.launcherItem)
            _select(c, root.launcherItem.id);
        if (!root.expanded) {
            if (c && root.launcherItem)
                c.expandedItemId = root.launcherItem.id;
            else
                root.localOpen = true;
        }
    }

    function collapse() {
        const ex = expandedLoader.item as ExpandedTimer;
        if (ex)
            ex.endRename(true);
        if (root.controller && root.expanded)
            root.controller.collapseExpanded();
        root.localOpen = false;
        root.pickedId = -1;
    }

    // Stop: no question, the card says "Stopped · Undo" for 5 s
    function stop(id) {
        if (root.daemon)
            root.daemon.remove(id);
    }

    function undo() {
        if (root.daemon && root.entry.timerId !== undefined)
            root.daemon.undoRemove(root.entry.timerId);
    }

    function snooze(minutes) {
        if (!root.timer)
            return;
        const svc = root.daemon.pluginService;
        if (svc && svc.savePluginData)
            svc.savePluginData("smartTimer", "snoozeLast", minutes);
        root.daemon.adjust(root.timer.id, minutes * 60000);
    }

    function _setting(key, fallback) {
        return root.daemon && typeof root.daemon.setting === "function" ? root.daemon.setting(key, fallback) : fallback;
    }

    // Space in the empty search field, on a closed card that DMS does not
    // open itself: true when used here
    function _space(held) {
        if (!root.ringing && root.kind !== "favourite" && root.kind !== "stopped")
            return false;
        if (held)
            return true;
        if (root.ringing)
            root.openTimer(root.entry.timerId);
        else if (root.kind === "stopped")
            root.undo();
        else if (root.host && root.host.startAndOpen)
            root.host.startAndOpen(root.entry);
        return true;
    }

    // Keys DMS hands over while the card is open: true when used here.
    // Tab goes into the controls, F2 renames, Enter stops a ringing timer;
    // else Escape, Enter, arrows and letters are DMS's (collapse, move, search).
    function handleKey(event) {
        const ex = expandedLoader.item as ExpandedTimer;
        if (!root.open && event.key === Qt.Key_Space)
            return root._space(event.isAutoRepeat);
        if (!root.open || !ex)
            return false;
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            return ex.focusControl(event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier) ? 1 : -1);
        const key = event.key === Qt.Key_F2 ? "F2" : (event.key === Qt.Key_Space ? "Space" : (event.key === Qt.Key_Return || event.key === Qt.Key_Enter ? "Enter" : ""));
        const action = Card.keyAction(key, ex.renaming ? "name" : (ex.controlFocused() ? "controls" : ""), root.tstate);
        if (action === "rename") {
            ex.startRename();
            return true;
        }
        if (action === "pause") {
            ex.togglePause();
            return true;
        }
        if (action === "stop") {
            root.stop(root.timer.id);
            return true;
        }
        return false;
    }

    // Stopped, then the launcher closed before the undo window ended: a
    // toast tells it, with the command that brings the timer back
    Component.onDestruction: {
        if (root.kind === "stopped" && root.entry.at && Date.now() - root.entry.at < 4500 && typeof ToastService !== "undefined" && ToastService.showInfo)
            ToastService.showInfo(Card.stoppedToast(root.entry.name || "", root.lang), "", Card.UNDO_COMMAND);
        if (root.host && root.host.holdCard)
            root.host.holdCard(root, false);
        if (root.host && root.host.openCard === root)
            root.host.openCard = null;
    }

    HoverHandler {
        id: hover
        onHoveredChanged: root._hold()
    }

    // An open card keeps its clicks: DMS's own click under it would run the
    // item, which stops a ringing timer. A click outside the controls closes
    // the card, except the one that validated a name being typed.
    MouseArea {
        id: openBody
        objectName: "openBody"
        anchors.fill: parent
        enabled: root.open
        property bool keepOpen: false
        onPressed: keepOpen = root._validating
        onClicked: if (!keepOpen)
            root.collapse()
    }

    // ---- drawing --------------------------------------------------------

    Rectangle {
        id: card
        // A closed card lays itself out in the part in view
        x: 2 + (root.open ? 0 : root.visibleX)
        y: 2
        width: (root.open ? parent.width : root.visibleWidth) - 4
        // Down to a small item: the hourglass or the undo button, no text
        readonly property bool small: !root.open && width < 100
        height: (root.open || root.tall ? parent.height : Math.min(parent.height, root.collapsedHeight)) - 4
        radius: Theme.cornerRadius
        clip: true
        // The launcher draws the card surface and the selection ring
        color: "transparent"
        opacity: root.kind === "favourite" ? 0.72 : 1

        // One soft pulse when it starts ringing, then still
        Rectangle {
            id: pulse
            anchors.fill: parent
            radius: parent.radius
            color: Theme.error
            opacity: 0
            SequentialAnimation {
                id: pulseAnim
                objectName: "pulse"
                NumberAnimation {
                    target: pulse
                    property: "opacity"
                    to: 0.22
                    duration: 450
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: pulse
                    property: "opacity"
                    to: 0
                    duration: 900
                    easing.type: Easing.InOutCubic
                }
            }
        }

        // -- collapsed: a timer, a favourite, a ringing one ---------------
        Item {
            id: collapsed
            visible: !root.open && !root.tall && root.kind !== "more" && root.kind !== "stopped"
            x: Theme.spacingS
            width: parent.width - Theme.spacingS * 2
            height: root.collapsedHeight - 4

            Column {
                visible: !card.small
                anchors.left: parent.left
                anchors.leftMargin: Math.round(root.closedGlass * 0.88) + Theme.spacingS
                anchors.right: parent.right
                anchors.rightMargin: (root.ringing ? stopBtn.width : 0) + Theme.spacingXS
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // "Pâtes", em dash, "12:34": the name gives way, never the time
                Item {
                    width: parent.width
                    height: timeLbl.implicitHeight
                    StyledText {
                        id: nameLbl
                        objectName: "nameLabel"
                        width: Math.min(implicitWidth, parent.width - timeLbl.implicitWidth)
                        text: root.kind === "favourite" ? (root.entry.name || "") : (root.timer ? root.daemon.displayLabel(root.timer) + Card.SEP : "")
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: root.ringing ? Theme.error : Theme.surfaceText
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                    StyledText {
                        id: timeLbl
                        objectName: "timeLabel"
                        anchors.left: nameLbl.right
                        text: root.kind === "favourite" ? "" : Card.clock(root.timer, root.now)
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        font.features: {
                            "tnum": 1
                        }
                        color: root.ringing ? Theme.error : (root.tstate === "paused" ? Theme.surfaceVariantText : Theme.surfaceText)
                        wrapMode: Text.NoWrap
                    }
                }

                Line2 {}
            }
        }

        // -- next to an open card: hourglass on top, text at the foot -------
        Item {
            id: tallBody
            objectName: "tallBody"
            visible: root.tall && root.kind !== "more" && root.kind !== "stopped"
            x: Theme.spacingM
            y: Theme.spacingM
            width: parent.width - Theme.spacingM * 2
            height: parent.height - Theme.spacingM * 2

            Column {
                visible: !card.small
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                StyledText {
                    width: parent.width
                    text: root.kind === "favourite" ? (root.entry.name || "") : (root.timer ? root.daemon.displayLabel(root.timer) : "")
                    font.pixelSize: Theme.fontSizeMedium
                    color: root.ringing ? Theme.error : Theme.surfaceVariantText
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
                StyledText {
                    text: root.kind === "favourite" ? Card.shortDuration(root.entry.ms) : Card.clock(root.timer, root.now)
                    font.pixelSize: Math.round(Theme.fontSizeXLarge * 1.2)
                    font.weight: Font.DemiBold
                    font.features: {
                        "tnum": 1
                    }
                    color: timeLbl.color
                    wrapMode: Text.NoWrap
                }
                Line2 {
                    visible: root.kind !== "favourite"
                }
            }
        }

        // Closed and ringing: a click opens the card (Enter stops it, DMS's
        // side), the button stops it without opening
        MouseArea {
            visible: root.ringing && !root.open
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openTimer(root.entry.timerId)
            CardButton {
                id: stopBtn
                objectName: "stopButton"
                visible: !card.small
                anchors.right: parent.right
                anchors.rightMargin: Theme.spacingS
                y: (root.collapsedHeight - 4 - height) / 2
                filled: true
                accent: Theme.error
                iconName: "stop"
                tooltip: root.words.stop
                onClicked: if (root.timer)
                    root.stop(root.timer.id)
            }
        }

        // -- "+N": the hidden timers ----------------------------------------
        Row {
            visible: root.kind === "more" && !root.open
            anchors.centerIn: parent
            spacing: Theme.spacingXS
            DC.DIcon {
                visible: !card.small
                anchors.verticalCenter: parent.verticalCenter
                name: "hourglass_empty"
                size: Theme.iconSize
                color: Theme.surfaceVariantText
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.entry.name || ""
                font.pixelSize: Theme.fontSizeXLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
            }
        }

        // -- Stopped · Undo -------------------------------------------------
        Item {
            visible: root.kind === "stopped"
            x: Theme.spacingM
            width: parent.width - Theme.spacingM * 2
            height: root.collapsedHeight - 4

            Row {
                visible: !card.small
                anchors.left: parent.left
                anchors.right: undoChip.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXS
                clip: true
                DC.DIcon {
                    id: stoppedIcon
                    anchors.verticalCenter: parent.verticalCenter
                    name: "timer_off"
                    size: 18
                    color: Theme.surfaceVariantText
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - stoppedIcon.width - parent.spacing)
                    text: (root.entry.name || "") + " · " + root.words.stopped
                    font.pixelSize: Theme.fontSizeMedium
                    color: Theme.surfaceVariantText
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
            }
            Rectangle {
                id: undoChip
                objectName: "undoChip"
                anchors.right: parent.right
                anchors.rightMargin: card.small ? (parent.width - width) / 2 : 0
                anchors.verticalCenter: parent.verticalCenter
                // At DMS's narrowest card the icon alone: the name keeps its room, and
                // the end of the row, cut down to a card's last 56 px, shows it whole
                readonly property bool iconOnly: card.width < 196
                width: iconOnly ? height : undoRow.implicitWidth + Theme.spacingM * 2
                height: 32
                radius: 16
                color: undoMouse.containsMouse ? Qt.lighter(Theme.primary, 1.08) : Theme.primary
                Accessible.role: Accessible.Button
                Accessible.name: root.words.undo
                Row {
                    id: undoRow
                    anchors.centerIn: parent
                    spacing: 4
                    DC.DIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "undo"
                        size: 16
                        color: Theme.primaryText
                    }
                    StyledText {
                        visible: !undoChip.iconOnly
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.words.undo
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                        color: Theme.primaryText
                    }
                }
                MouseArea {
                    id: undoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.undo()
                }
            }
        }

        // -- open -----------------------------------------------------------
        Loader {
            id: expandedLoader
            objectName: "expandedLoader"
            active: root.open
            x: Theme.spacingM
            y: Theme.spacingM
            // Not under the wide layout's own width while DMS widens the card
            width: Math.max(root.narrow ? 0 : 400, parent.width - Theme.spacingM * 2)
            height: implicitHeight
            sourceComponent: ExpandedTimer {
                narrow: root.narrow
                glassBox: root.openGlass
                daemon: root.daemon
                timer: root.timer
                words: root.words
                use24h: root.use24h
                animate: root.animate
                noticeMinutes: Card.noticeMinutes(root.timer, root._setting("noticeMinutes", undefined))
                snoozeRaw: root._setting("snooze", null)
                snoozeLast: Number(root._setting("snoozeLast", 0)) || 0
                onCollapse: root.collapse()
                onPicked: id => root.openTimer(id)
                onStopRequested: id => root.stop(id)
                onSnoozed: m => root.snooze(m)
            }
        }

        // The hourglass, the same one closed, next to an open card and open.
        // At the left edge, so DMS's small end item still shows it whole
        MiniGlass {
            objectName: "cardGlass"
            readonly property bool wide: root.shape === "open"
            visible: root.kind !== "stopped" && (root.kind !== "more" || root.open)
            // It shrinks and centres in the last pixels of a card leaving the row
            x: wide ? expandedLoader.x + root.openGlass.x : Math.min(Theme.spacingS, (card.width - width) / 2)
            y: wide ? expandedLoader.y + root.openGlass.y : (root.shape === "tall" ? Theme.spacingM : (root.collapsedHeight - 4 - height) / 2)
            size: wide ? root.openGlass.height : Math.max(0, Math.min(root.shape === "tall" ? 56 : root.closedGlass, card.width / 0.88))
            daemon: root.daemon
            timer: root.kind === "favourite" ? null : root.timer
            animate: root.animate && visible
            accent: root.daemon && root.timer && root.daemon.colorFor ? root.daemon.colorFor(root.timer) : Theme.primary
            Glide on x {}
            Glide on y {}
            Glide on size {}
        }
    }

    // Sees every press on an open card first, then lets it go on to what is
    // under it. While a name is typed, a press anywhere else validates it.
    MouseArea {
        anchors.fill: parent
        z: 10
        readonly property var ex: expandedLoader.item as ExpandedTimer
        enabled: !!ex
        onPressed: mouse => {
            const f = ex.nameInput;
            const p = mapToItem(f, mouse.x, mouse.y);
            root._validating = ex.renaming && (p.x < 0 || p.y < 0 || p.x > f.width || p.y > f.height);
            if (root._validating)
                ex.endRename(true);
            mouse.accepted = false;
        }
    }

    // True when the last press on the open card validated a name
    property bool _validating: false

    // Second line of a card: when it ends (or the pause, or a favourite's
    // duration), then the steps of a plan
    component Line2: Row {
        spacing: 3
        height: 16
        DC.DIcon {
            objectName: "line2Icon"
            anchors.verticalCenter: parent.verticalCenter
            name: root.kind === "favourite" ? "timer" : (root.tstate === "paused" ? "pause" : "alarm")
            size: 14
            color: Theme.surfaceVariantText
        }
        StyledText {
            objectName: "line2Text"
            anchors.verticalCenter: parent.verticalCenter
            text: root.kind === "favourite" ? Card.shortDuration(root.entry.ms) : Card.endText(root.timer, root.use24h)
            font.pixelSize: Theme.fontSizeSmall
            font.features: {
                "tnum": 1
            }
            color: Theme.surfaceVariantText
        }
        // A plan: one dot per step, the done ones filled
        Repeater {
            model: Card.planDots(root.timer ? root.timer.plan : null)
            Rectangle {
                required property bool modelData
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 6
                radius: 3
                color: modelData ? Theme.primary : "transparent"
                border.width: 1
                border.color: Theme.primary
            }
        }
    }

    function _pulse() {
        if (root.ringing && root.motion)
            pulseAnim.restart();
    }
    onRingingChanged: _pulse()
    Component.onCompleted: _pulse()
}
