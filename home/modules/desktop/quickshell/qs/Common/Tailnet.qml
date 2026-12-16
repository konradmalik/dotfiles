pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Config

Singleton {
    id: root

    property string backendState: "NoState"
    property string host: "?"
    property string address: "no address"

    Process {
        id: poll

        // Reading the status needs no operator bit; tailscaled hands every local
        // user read-only access. The cli exits non-zero in some states while
        // still printing usable json, so only the json is trusted.
        command: [Env.tailscale, "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                const status = Cmd.json(this.text, {});
                root.backendState = status.BackendState ?? "NoState";
                root.host = status.Self?.HostName ?? "?";
                root.address = status.TailscaleIPs?.[0] ?? "no address";
            }
        }
    }

    // The ipn bus is read for its noise alone: a line off it only means
    // "something moved, ask again", so the pretty-printed notification never
    // has to be parsed. --initial makes every connection say it once, which is
    // both the first read and what makes a reconnect catch up on whatever
    // changed while the watch was gone.
    Process {
        id: watch

        running: Env.hasTailscale
        command: [Env.tailscale, "debug", "watch-ipn", "--initial"]
        // A dead watch usually means a dead tailscaled, which says nothing on
        // its way out, so the last known state would otherwise stand.
        onRunningChanged: if (!watch.running)
            settle.restart()
        stdout: SplitParser {
            onRead: settle.restart()
        }
    }

    // One transition arrives as a burst of notifications, and the status is
    // worth reading once it has landed rather than once per line.
    Timer {
        id: settle

        interval: 200
        onTriggered: poll.running = true
    }

    // tailscaled going away takes the watch with it, and it is the only thing
    // keeping this off a timer.
    Timer {
        id: reconnect

        interval: 5000
        running: Env.hasTailscale && !watch.running
        onTriggered: watch.running = true
    }
}
