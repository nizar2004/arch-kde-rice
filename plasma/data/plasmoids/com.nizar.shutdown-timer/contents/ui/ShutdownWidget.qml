import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Shutdown Timer — full representation (popup).
//
// UI/UX language mirrors the Custom Start Menu (com.nizar.dashboard):
// neutral translucent cards tinted from Kirigami.Theme.textColor alphas,
// accent only as a tint, pill buttons with press-scale + color animations,
// a yes/no confirmation before the destructive action (same as the power
// buttons), entrance animation on every open, and 9px letterspaced section
// labels. Live data (countdown digits, blink dot, progress) uses the cyan
// secondary accent; interactive elements use the purple-blue accent.
Item {
    id: widgetRoot

    Layout.minimumWidth: Kirigami.Units.gridUnit * 16
    Layout.minimumHeight: Kirigami.Units.gridUnit * 19
    Layout.preferredWidth: Kirigami.Units.gridUnit * 16
    Layout.preferredHeight: Kirigami.Units.gridUnit * 19
    Layout.maximumWidth: Kirigami.Units.gridUnit * 16
    Layout.maximumHeight: Kirigami.Units.gridUnit * 19

    implicitWidth: Layout.preferredWidth
    implicitHeight: Layout.preferredHeight

    // pending yes/no confirmation before arming the timer
    // "" | "start"  (dashboard's pendingPower pattern)
    property string pendingStart: ""
    property int pendingMinutes: 5

    // entrance animation state (replayed on every open)
    property bool entered: false
    Timer {
        id: enterTimer
        interval: 40
        onTriggered: widgetRoot.entered = true
    }

    // watch the popup window, not the item: the item stays "visible" inside
    // a hidden window (same quirk the dashboard works around)
    readonly property var popupWindow: Window.window
    Connections {
        target: widgetRoot.popupWindow
        function onVisibleChanged() {
            var w = widgetRoot.popupWindow;
            if (w && w.visible) {
                // replay the entrance animation on every open
                widgetRoot.entered = false;
                enterTimer.restart();
            } else if (w && !w.visible) {
                // drop any pending confirmation when the popup closes
                widgetRoot.pendingStart = "";
            }
        }
    }

    function armFromInput() {
        var m = parseInt(minutesField.text);
        if (m >= 1 && m <= 60) {
            widgetRoot.pendingMinutes = m;
            widgetRoot.pendingStart = "start";
        }
    }

    function confirmPending() {
        var m = widgetRoot.pendingMinutes;
        widgetRoot.pendingStart = "";
        minutesField.text = String(m);
        root.startTimer(m);
    }

    function cancelPending() {
        widgetRoot.pendingStart = "";
    }

    // ---------------------------------------------- shared small components
    component SectionLabel: Text {
        property string label
        text: label
        font.pixelSize: 9
        font.weight: Font.DemiBold
        font.letterSpacing: 1.2
        color: Qt.alpha(Kirigami.Theme.textColor, 0.4)
    }

    // neutral card fill / accent-tinted pill button (ConfirmBtn language)
    component PillButton: Rectangle {
        id: pillBtn
        property string label
        property bool primary: false
        property string iconSource: ""
        signal tapped()

        implicitHeight: 38
        radius: 12
        color: pillBtn.primary
               ? (pillHover.hovered ? Qt.alpha(root.accent, 0.30)
                                    : Qt.alpha(root.accent, 0.16))
               : (pillHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.10)
                                    : Qt.alpha(Kirigami.Theme.textColor, 0.05))
        border.width: 1
        border.color: pillBtn.primary
                      ? Qt.alpha(root.accent, 0.35)
                      : Qt.alpha(Kirigami.Theme.textColor, 0.08)
        scale: pillTap.pressed ? 0.92 : 1.0
        Behavior on color {
            ColorAnimation { duration: 130 }
        }
        Behavior on scale {
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        Row {
            anchors.centerIn: parent
            spacing: 7

            Kirigami.Icon {
                visible: pillBtn.iconSource !== ""
                anchors.verticalCenter: parent.verticalCenter
                source: pillBtn.iconSource
                isMask: true
                implicitWidth: 15
                implicitHeight: 15
                color: pillBtn.primary ? root.accent
                                       : Qt.alpha(Kirigami.Theme.textColor, 0.85)
                opacity: 0.9
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pillBtn.label
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: pillBtn.primary ? root.accent
                                       : Qt.alpha(Kirigami.Theme.textColor, 0.85)
            }
        }

        HoverHandler {
            id: pillHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: pillTap
            onTapped: pillBtn.tapped()
        }
    }

    // quick minute chips (rail-pill language)
    component MinuteChip: Rectangle {
        id: chip
        property int mins: 5
        readonly property bool selected: parseInt(minutesField.text) === chip.mins

        implicitWidth: 34
        implicitHeight: 26
        radius: 9
        color: chip.selected
               ? Qt.alpha(root.accent, 0.20)
               : (chipHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07)
                                    : Qt.alpha(Kirigami.Theme.textColor, 0.05))
        border.width: 1
        border.color: chip.selected ? Qt.alpha(root.accent, 0.35)
                                    : Qt.alpha(Kirigami.Theme.textColor, 0.07)
        scale: chipTap.pressed ? 0.92 : 1.0
        Behavior on color {
            ColorAnimation { duration: 150 }
        }
        Behavior on scale {
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        Text {
            anchors.centerIn: parent
            text: chip.mins + "m"
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: chip.selected ? root.accent
                                 : Qt.alpha(Kirigami.Theme.textColor, 0.6)
        }

        HoverHandler {
            id: chipHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: chipTap
            onTapped: minutesField.text = String(chip.mins)
        }
    }

    // ---------------------------------------------------------------- body
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit * 0.75
        spacing: Kirigami.Units.gridUnit * 0.4

        opacity: widgetRoot.entered ? 1 : 0
        transform: Translate {
            y: widgetRoot.entered ? 0 : 18
            Behavior on y {
                NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }

        // ---------------------------------------------- header
        RowLayout {
            Layout.fillWidth: true
            spacing: 9

            Kirigami.Icon {
                source: Qt.resolvedUrl("../icons/timer-hourglass.svg")
                isMask: true
                implicitWidth: 20
                implicitHeight: 20
                color: root.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: "Shutdown Timer"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Kirigami.Theme.textColor
                }
                Text {
                    text: "Power · Scheduled shutdown"
                    font.pixelSize: 9
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.5)
                }
            }

            // live status dot (blinks while counting down)
            Rectangle {
                visible: root.timerActive
                width: 8
                height: 8
                radius: 4
                color: root.accentSecondary
                opacity: blinkTimer.blinkOn ? 1.0 : 0.15
                Behavior on opacity {
                    NumberAnimation { duration: 120 }
                }
            }
        }

        // ---------------------------------------------- COUNTDOWN section
        SectionLabel { label: "COUNTDOWN" }

        // neutral translucent card (sidebar-card style, melts into the panel)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 92
            radius: 14
            color: Qt.alpha(Kirigami.Theme.textColor, 0.05)
            border.width: 1
            border.color: root.timerActive ? Qt.alpha(root.accentSecondary, 0.35)
                                           : Qt.alpha(Kirigami.Theme.textColor, 0.08)
            Behavior on border.color {
                ColorAnimation { duration: 150 }
            }

            // idle state
            ColumnLayout {
                anchors.centerIn: parent
                visible: !root.timerActive
                spacing: 6

                Kirigami.Icon {
                    Layout.alignment: Qt.AlignHCenter
                    source: Qt.resolvedUrl("../icons/timer-hourglass.svg")
                    isMask: true
                    implicitWidth: 26
                    implicitHeight: 26
                    opacity: 0.35
                    color: Kirigami.Theme.textColor
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No timer set"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                }
            }

            // running state: big Roboto Mono countdown + target time
            ColumnLayout {
                anchors.centerIn: parent
                visible: root.timerActive
                spacing: 3

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.formatTime(root.remainingSeconds)
                    font.family: "Roboto Mono"
                    font.pixelSize: 27
                    font.weight: Font.DemiBold
                    color: root.accentSecondary
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Power off at " + Qt.formatDateTime(
                              new Date(Date.now() + root.remainingSeconds * 1000),
                              "HH:mm")
                    font.pixelSize: 10
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.55)
                }
            }

            // progress bar (BarRow language: 5px, radius 2.5, animated fill)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 8
                height: 5
                radius: 2.5
                visible: root.timerActive
                color: Qt.alpha(Kirigami.Theme.textColor, 0.1)

                Rectangle {
                    width: Math.max(0.02,
                        root.totalSeconds > 0
                            ? 1 - root.remainingSeconds / root.totalSeconds : 0) * parent.width
                    height: parent.height
                    radius: 2.5
                    color: root.accentSecondary
                    Behavior on width {
                        NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                    }
                }
            }
        }

        // ---------------------------------------------- TIMER section
        SectionLabel { label: "TIMER" }

        // yes/no confirmation (pwrConfirm language) — shown instead of the
        // input row once SET TIMER is pressed
        Rectangle {
            id: startConfirm
            visible: widgetRoot.pendingStart !== "" && !root.timerActive
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            opacity: visible ? 1 : 0
            scale: visible ? 1 : 0.94
            radius: 14
            color: Qt.alpha(Kirigami.Theme.textColor, 0.05)
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 11
                anchors.rightMargin: 8
                anchors.topMargin: 7
                anchors.bottomMargin: 7
                spacing: 8

                Kirigami.Icon {
                    source: Qt.resolvedUrl("../icons/power-symbol.svg")
                    isMask: true
                    color: root.accent
                    implicitWidth: 16
                    implicitHeight: 16
                    opacity: 0.9
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: "Shut down in " + widgetRoot.pendingMinutes + " min?"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Kirigami.Theme.textColor
                }

                // small ConfirmBtn-style yes/no buttons
                component ConfirmBtn: Rectangle {
                    id: cbtn
                    property string label
                    property bool primary: false
                    signal tapped()

                    implicitWidth: cbtn.primary ? 46 : 38
                    implicitHeight: 27
                    radius: 9
                    color: cbtn.primary
                           ? (cHover.hovered ? Qt.alpha(root.accent, 0.30)
                                             : Qt.alpha(root.accent, 0.16))
                           : (cHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.10)
                                             : Qt.alpha(Kirigami.Theme.textColor, 0.05))
                    border.width: 1
                    border.color: cbtn.primary
                                  ? Qt.alpha(root.accent, 0.35)
                                  : Qt.alpha(Kirigami.Theme.textColor, 0.08)
                    scale: cTap.pressed ? 0.92 : 1.0
                    Behavior on color {
                        ColorAnimation { duration: 130 }
                    }
                    Behavior on scale {
                        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: cbtn.label
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: cbtn.primary ? root.accent
                                            : Qt.alpha(Kirigami.Theme.textColor, 0.85)
                    }
                    HoverHandler {
                        id: cHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        id: cTap
                        onTapped: cbtn.tapped()
                    }
                }

                ConfirmBtn {
                    label: "Yes"
                    primary: true
                    onTapped: widgetRoot.confirmPending()
                }
                ConfirmBtn {
                    label: "No"
                    onTapped: widgetRoot.cancelPending()
                }
            }
        }

        // input row: quick chips + minutes field + SET TIMER button
        ColumnLayout {
            id: setupArea
            visible: widgetRoot.pendingStart === "" && !root.timerActive
            opacity: visible ? 1 : 0
            Layout.fillWidth: true
            spacing: Kirigami.Units.gridUnit * 0.4
            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                MinuteChip { mins: 5 }
                MinuteChip { mins: 10 }
                MinuteChip { mins: 15 }
                MinuteChip { mins: 30 }
                Item { Layout.fillWidth: true }

                Text {
                    text: "minutes"
                    font.pixelSize: 10
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.45)
                }
            }

            PC3.TextField {
                id: minutesField
                Layout.fillWidth: true
                text: "5"
                placeholderText: "Minutes (1-60)"
                font.pixelSize: 12
                font.family: "Roboto Mono"
                horizontalAlignment: TextInput.AlignHCenter
                inputMethodHints: Qt.ImhDigitsOnly
                validator: IntValidator { bottom: 1; top: 60 }

                onAccepted: widgetRoot.armFromInput()
                Keys.onReturnPressed: (event) => {
                    if (widgetRoot.pendingStart !== "") {
                        widgetRoot.confirmPending();
                    } else {
                        widgetRoot.armFromInput();
                    }
                    event.accepted = true;
                }
                Keys.onEscapePressed: (event) => {
                    if (widgetRoot.pendingStart !== "") {
                        widgetRoot.cancelPending();
                        event.accepted = true;
                    }
                }
            }

            PillButton {
                Layout.fillWidth: true
                label: "SET TIMER"
                primary: true
                iconSource: Qt.resolvedUrl("../icons/power-symbol.svg")
                onTapped: widgetRoot.armFromInput()
            }
        }

        // CANCEL while the timer runs (neutral pill, x icon)
        PillButton {
            id: cancelBtn
            visible: root.timerActive
            opacity: visible ? 1 : 0
            Layout.fillWidth: true
            label: "CANCEL TIMER"
            iconSource: Qt.resolvedUrl("../icons/cancel-x.svg")
            onTapped: root.cancelTimer()
        }

        Item { Layout.fillHeight: true }

        // footer hint
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.timerActive
                  ? "The PC powers off when the countdown ends"
                  : "The PC powers off when the countdown reaches zero"
            font.pixelSize: 9
            color: Qt.alpha(Kirigami.Theme.textColor, 0.4)
        }
    }

    // blinking indicator animation (live dot + card border pulse base)
    Timer {
        id: blinkTimer
        interval: 500
        repeat: true
        running: root.timerActive
        property bool blinkOn: true
        onTriggered: blinkOn = !blinkOn
    }
}
