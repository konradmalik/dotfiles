pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Config

// hyprsunset and its filter, read in one place so that toggling it from one
// screen's bar shows on all of them.
Singleton {
    id: root

    property string unitState: "inactive"
    property string filterState: "unknown"

    readonly property string status: unitState === "active" && filterState !== "unknown" ? filterState : unitState

    function toggle() {
        toggleProc.command = [Env.systemctl, "--user", root.unitState === "active" ? "stop" : "start", "hyprsunset"];
        toggleProc.running = true;
    }

    Process {
        id: toggleProc

        // Not onExited: its QProcess::ExitStatus parameter is not a type QML can
        // resolve, and running already goes false the moment the process ends.
        onRunningChanged: if (!toggleProc.running)
            poll.running = true
    }

    Process {
        id: poll

        // systemctl exits non-zero for every state but active, so the status
        // has to be read off stdout rather than the exit code.
        command: [Env.systemctl, "--user", "is-active", "hyprsunset"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.unitState = this.text.trim() || "unknown";
                if (root.unitState !== "active")
                    root.filterState = "unknown";
                else
                    filter.running = true;
            }
        }
    }

    Process {
        id: filter

        command: [Env.hyprctl, "hyprsunset", "identity", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const reply = this.text.trim();
                root.filterState = reply === "false" ? "filtered" : reply === "true" ? "identity" : "unknown";
            }
        }
    }

    // The unit counts as active before hyprsunset is listening, so the first
    // question after a start usually goes unanswered.
    Timer {
        interval: 1000
        running: root.unitState === "active" && root.filterState === "unknown"
        repeat: true
        onTriggered: filter.running = true
    }

    // hyprsunset announces nothing, but it logs every change it makes, scheduled
    // or asked for, and systemd logs its starts and stops next to them. A line
    // only means "something moved, ask again"; asking logs nothing itself.
    Process {
        id: watch

        running: true
        command: [Env.journalctl, "--user", "-u", "hyprsunset", "-f", "-n", "1", "-o", "cat"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
    }

    // Running from the start, because an empty journal has no line to offer.
    Timer {
        id: settle

        interval: 200
        running: true
        onTriggered: poll.running = true
    }

    Timer {
        interval: 5000
        running: !watch.running
        onTriggered: watch.running = true
    }
}
