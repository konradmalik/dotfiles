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
    property int temperature: 0

    readonly property string status: unitState === "active" && filterState !== "unknown" ? filterState : unitState

    function toggle() {
        if (root.unitState !== "active")
            toggleProc.command = [Env.systemctl, "--user", "start", "hyprsunset"];
        else if (root.filterState === "filtered")
            toggleProc.command = [Env.hyprctl, "hyprsunset", "identity", "true"];
        else
            toggleProc.command = [Env.hyprctl, "hyprsunset", "temperature", String(Env.nightTemperature)];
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

        // Never ask for "profile" here: hyprsunset re-applies its matrix and logs
        // when it answers that one, and the log watch below would loop on it.
        command: ["/bin/sh", "-c", '"$0" hyprsunset identity get; "$0" hyprsunset temperature', Env.hyprctl]
        stdout: StdioCollector {
            onStreamFinished: {
                const [identity, kelvin] = this.text.trim().split(/\s+/);
                root.temperature = Number(kelvin) || 0;
                root.filterState = identity === "false" ? "filtered" : identity === "true" ? "identity" : "unknown";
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
