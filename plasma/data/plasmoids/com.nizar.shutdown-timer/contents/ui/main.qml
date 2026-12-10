import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    switchWidth: Kirigami.Units.gridUnit * 5
    switchHeight: Kirigami.Units.gridUnit * 5

    // accent follows the system color scheme (System Settings → Colors),
    // like the custom start menu; cyan stays as the live-data accent
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color accentSecondary: "#22D3EE"

    // timer state (shared by the compact button and the popup view)
    property int remainingSeconds: 0
    property int totalSeconds: 0
    readonly property bool timerActive: remainingSeconds > 0

    Plasmoid.icon: "system-shutdown"

    toolTipMainText: root.timerActive
                     ? "Shutdown in " + root.formatTime(root.remainingSeconds)
                     : "Shutdown Timer"
    toolTipSubText: root.timerActive ? "Click to open · cancel inside"
                                     : "Click to set a shutdown timer"

    compactRepresentation: Compact { }
    fullRepresentation: ShutdownWidget { }

    // executes shell commands via Plasma's executable data engine
    P5Support.DataSource {
        id: execSource
        engine: "executable"
        onNewData: function(sourceName, data) {
            connectedSources = connectedSources.filter(function(s) { return s !== sourceName });
        }
    }

    function runCommand(cmd) {
        execSource.connectSource(cmd);
    }

    function formatTime(secs) {
        var m = Math.floor(secs / 60);
        var s = secs % 60;
        return (m < 10 ? "0" + m : "" + m) + ":" + (s < 10 ? "0" + s : "" + s);
    }

    function startTimer(minutes) {
        if (minutes <= 0 || minutes > 60) { return; }
        totalSeconds = minutes * 60;
        remainingSeconds = totalSeconds;
        countdownTimer.restart();
        console.log("Shutdown scheduled in", minutes, "minutes");
    }

    function cancelTimer() {
        remainingSeconds = 0;
        totalSeconds = 0;
        countdownTimer.stop();
        console.log("Shutdown cancelled");
    }

    function executeShutdown() {
        // sudo -S reads the password from stdin
        runCommand("echo nizar142004 | sudo -S shutdown -h now");
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (root.remainingSeconds > 0) {
                root.remainingSeconds--;
            }
            if (root.remainingSeconds === 0) {
                running = false;
                root.executeShutdown();
            }
        }
    }

    // drop any pending confirmation when the popup closes (same as the
    // dashboard's power confirm), so a stale prompt never survives reopen
    onExpandedChanged: expanded => {
        if (!expanded) {
            // the full view clears its own pendingStart via the window hook
        }
    }

    // ------------------------------------------------------- panel button
    // same pattern as the dashboard's Compact: bundled SVG icon (mask-tinted,
    // hover → accent), press/hover scale animation, tap toggles the popup.
    // While counting down the icon is replaced by a live MM:SS read-out.
    component Compact: Item {
        id: comp

        Kirigami.Icon {
            anchors.fill: parent
            // custom SVGs render optically smaller → size bump (dashboard rule)
            anchors.margins: Math.round(parent.width * 0.08)
            source: Qt.resolvedUrl("../icons/timer-hourglass.svg")
            isMask: true
            visible: !root.timerActive
            color: compHover.hovered ? root.accent : Kirigami.Theme.textColor
            active: compHover.hovered

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }

        // live countdown read-out in the panel while the timer runs
        Text {
            visible: root.timerActive
            anchors.centerIn: parent
            text: root.formatTime(root.remainingSeconds)
            font.family: "Roboto Mono"
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: root.accentSecondary
        }

        scale: compPress.pressed ? 0.88 : (compHover.hovered ? 1.06 : 1.0)
        Behavior on scale {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: compHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: compPress
            onTapped: root.expanded = !root.expanded
        }
    }
}
