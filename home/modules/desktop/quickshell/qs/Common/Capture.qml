pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Config

// Who is using the microphone, the camera and the screen. All three are driven
// by events rather than polled: pipewire announces its own nodes, hyprland
// announces screencopy clients, and the camera watcher blocks on inotify.
//
// Here rather than in the bar, because screencasts are counted from their start
// and stop events: a bar that appears halfway through one never saw it start.
Singleton {
    id: root

    // A node pipewire types as a stream reading from an audio source is an app
    // recording. Masking rather than comparing, because the type is a bitfield
    // and only these three bits say "capturing audio".
    readonly property var micStreams: Pipewire.nodes.values.filter(n => (n.type & PwNodeType.AudioInStream) === PwNodeType.AudioInStream)

    // Whoever is holding /dev/video*, already formatted. Empty means the
    // camera is idle.
    property string cameraUsers: ""

    // One hyprland screencast session reports 1 when it starts and 0 when it
    // stops, so concurrent sharers are counted. Clamped, because the shell can
    // start while something is already capturing and see only the closing 0.
    property int castDepth: 0

    // What hyprland says is being copied: a monitor or a window. It is not the
    // client doing the copying -- that is not in the event.
    property string castTarget: ""

    readonly property bool cameraActive: cameraHold.output
    readonly property bool castActive: castHold.output

    // The camera and screencast signals both drop out while the thing they
    // describe is still going: hyprland reports frames rather than sessions and
    // gives up 500ms after the last one, so sharing a screen that nobody is
    // touching flaps, and a camera app opens and closes the device several
    // times while it works out what it wants. Holding each on past its last
    // sighting turns that into one steady indicator. The microphone needs no
    // such thing -- a pipewire capture node is simply there or not.
    component Hold: Timer {
        required property bool input

        readonly property bool output: input || running

        interval: 2000

        onInputChanged: {
            if (input)
                stop();
            else
                restart();
        }
    }

    // Node properties, and so the application name, are only filled in for
    // nodes something is holding open.
    PwObjectTracker {
        objects: root.micStreams
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            // v1 carries the state and v2 the same state plus what is being
            // copied, and both are emitted together, so only one may be counted.
            if (event.name === "screencast") {
                // "<state>,<owner>"; state is 1 while a client is copying
                const starting = event.parse(2)[0] === "1";
                root.castDepth = Math.max(0, root.castDepth + (starting ? 1 : -1));
            } else if (event.name === "screencastv2") {
                // "<state>,<owner>,<name>", eg "1,monitor,eDP-1"
                const parts = event.parse(3);
                if (parts[0] === "1")
                    root.castTarget = parts[1] + " " + parts[2];
            }
        }
    }

    Hold {
        id: cameraHold

        input: root.cameraUsers !== ""
    }

    // Longer than the camera's, because a shared screen can sit untouched for
    // seconds and hyprland will call that "not shared". Missing a live share
    // matters more than an icon that lingers after a one-off grab.
    Hold {
        id: castHold

        interval: 5000
        input: root.castDepth > 0
    }

    Process {
        id: cameraWatcher

        running: true
        command: Env.cameraWatch

        // Without a watch the last answer would stand for good, so ask again.
        onRunningChanged: if (!cameraWatcher.running)
            cameraSettle.restart()

        stdout: SplitParser {
            onRead: cameraSettle.restart()
        }
    }

    Process {
        running: true
        command: Env.cameraPlugWatch

        stdout: SplitParser {
            onRead: plugSettle.restart()
        }
    }

    Timer {
        id: plugSettle

        interval: 500
        onTriggered: {
            cameraWatcher.running = false;
            cameraWatcher.running = true;
            cameraSettle.restart();
        }
    }

    Timer {
        id: cameraSettle

        interval: 100
        running: true
        onTriggered: cameraUsersProc.running = true
    }

    Process {
        id: cameraUsersProc

        command: Env.cameraUsers
        stdout: StdioCollector {
            onStreamFinished: root.cameraUsers = this.text.trim()
        }
    }
}
