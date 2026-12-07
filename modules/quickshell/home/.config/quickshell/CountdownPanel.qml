import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// Sets the countdown, opened by "timer" in the launcher or a click on the
// bar's countdown: for how long, and when it started if not this very moment.
// Behaves like the calendar: Esc or a click anywhere else closes, Enter starts.
PanelWindow {
    id: root

    readonly property bool open: Countdown.editing
    // What the start field was filled with: left as is, it keeps the exact
    // start, which the minutes it shows would lose.
    property string shownStart: ""

    // Empty is now, to the second, so "5m" runs a full five minutes.
    readonly property var startMs: startField.text.trim() === "" ? Countdown.now
        : startField.text === shownStart ? Countdown.start
        : Countdown.parseStart(startField.text)
    readonly property var minutes: Countdown.parseDuration(durationField.text)
    readonly property bool valid: startMs !== null && minutes !== null

    function submit() {
        if (!valid)
            return;
        Countdown.set(startField.text.trim() === "" ? Date.now() : startMs, minutes);
        Countdown.editing = false;
    }

    onOpenChanged: {
        if (!open)
            return;
        const set = Countdown.end > 0;
        shownStart = set ? Countdown.clockText(Countdown.start) : "";
        startField.text = shownStart;
        durationField.text = Countdown.hm(set ? Math.round((Countdown.end - Countdown.start) / 60000) : 30);
        durationField.input.forceActiveFocus();
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped while closed, taking no input, like the calendar.
    mask: open ? null : passThrough
    readonly property Region passThrough: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ws-timer"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Covers the bar too, so clicking the countdown again closes it.
    MouseArea {
        anchors.fill: parent
        onClicked: Countdown.editing = false
    }

    component Field: Rectangle {
        property alias text: input.text
        property alias input: input
        property string label
        property string placeholder
        // Tab and Shift+Tab both go here: there are only two fields.
        property Item next

        width: 240
        height: 38
        radius: 10
        color: Theme.bg
        border { width: 1; color: input.activeFocus ? Theme.accent : Theme.highlight }

        Text {
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            text: parent.label
            color: Theme.subtext
            font { family: Theme.font; pointSize: 10 }
        }

        TextInput {
            id: input
            anchors { left: parent.left; right: parent.right; leftMargin: 96; rightMargin: 12; verticalCenter: parent.verticalCenter }
            color: Theme.text
            selectionColor: Theme.alpha(Theme.accent, 0.35)
            selectedTextColor: Theme.text
            selectByMouse: true
            font { family: Theme.font; pointSize: 13; bold: true }
            KeyNavigation.tab: next?.input ?? null
            KeyNavigation.backtab: next?.input ?? null
            onActiveFocusChanged: if (activeFocus) selectAll()

            Text {
                visible: input.text === ""
                text: placeholder
                color: Theme.muted
                font: input.font
            }
        }
    }

    component Button: Rectangle {
        id: button
        property string text
        property color tint: Theme.accent
        signal clicked

        width: caption.implicitWidth + 28
        height: 32
        radius: 8
        opacity: enabled ? 1 : 0.4
        color: area.containsMouse ? Theme.alpha(tint, 0.25) : Theme.alpha(tint, 0.14)
        border { width: 1; color: tint }

        Text {
            id: caption
            anchors.centerIn: parent
            text: button.text
            color: button.tint
            font { family: Theme.font; pointSize: 10; bold: true }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    Rectangle {
        id: panel
        readonly property int pad: 16

        visible: root.open
        anchors {
            right: parent.right; bottom: parent.bottom
            rightMargin: Theme.gap; bottomMargin: Theme.barHeight + 2 * Theme.gap
        }
        width: content.width + 2 * pad
        height: content.height + 2 * pad
        radius: 16
        color: Theme.bgDark
        border { width: 1; color: Theme.alpha(Theme.accent, 0.28) }

        // Swallows clicks so they don't reach the closing area.
        MouseArea { anchors.fill: parent }

        Column {
            id: content
            x: panel.pad
            y: panel.pad
            spacing: 12

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape)
                    Countdown.editing = false;
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    root.submit();
                else
                    return;
                event.accepted = true;
            }

            Text {
                text: "\u{F051F}  Timer"
                color: Theme.text
                font { family: Theme.font; pointSize: 12; bold: true }
            }

            Field {
                id: startField
                label: "Start"
                placeholder: "now"
                next: durationField
            }

            Field {
                id: durationField
                label: "Duration"
                next: startField
            }

            // How the fields were read, so "8 30" is seen to mean 8 h 30 min
            // before it starts.
            Text {
                width: startField.width
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                font { family: Theme.font; pointSize: 10 }
                color: Theme.subtext
                text: root.startMs === null ? `<font color="${Theme.red}">Start: a time like 8 30</font>`
                    : root.minutes === null ? `<font color="${Theme.red}">Duration: 5 (min), 8 30, 2h</font>`
                    : `${Countdown.durationText(root.minutes)}  ·  until <b><font color="${Theme.text}">`
                        + `${Countdown.clockText(root.startMs + root.minutes * 60000)}</font></b>`
            }

            Row {
                spacing: 8

                Button {
                    text: Countdown.end > 0 ? "Update" : "Start"
                    enabled: root.valid
                    onClicked: root.submit()
                }

                Button {
                    visible: Countdown.end > 0
                    text: "Stop timer"
                    tint: Theme.red
                    onClicked: {
                        Countdown.clear();
                        Countdown.editing = false;
                    }
                }
            }
        }
    }
}
