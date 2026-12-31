pragma Singleton
import Quickshell

// Fallback only. The Nix module overwrites this file with the values for the
// host being built; it is checked in so that qmlls can resolve qs.Config, and
// so that `quickshell -p qs` runs straight from the working tree. It describes
// a laptop, because every host this shell is built for is one -- with these
// false, a working-tree run silently hides the items gated on them.
Singleton {
    readonly property var colors: ({
            base00: "#1f1f28",
            base01: "#16161d",
            base02: "#223249",
            base03: "#54546d",
            base04: "#727169",
            base05: "#dcd7ba",
            base06: "#c8c093",
            base07: "#717c7c",
            base08: "#c34043",
            base09: "#ffa066",
            base0A: "#c0a36e",
            base0B: "#76946a",
            base0C: "#6a9589",
            base0D: "#7e9cd8",
            base0E: "#957fb8",
            base0F: "#d27e99"
        })

    // generic families, which fontconfig resolves to what stylix set as default
    readonly property string fontFamily: "monospace"
    readonly property int fontSize: 10
    readonly property string popupFontFamily: "sans-serif"
    readonly property int popupFontSize: 11

    readonly property bool hasBattery: true
    readonly property bool hasBacklight: true
    readonly property bool hasTailscale: true
    readonly property bool hasPowerProfiles: true
    readonly property bool hasMonitorProfiles: true

    readonly property int nightTemperature: 4000

    readonly property bool watchFiles: true

    readonly property string distro: "NixOS"

    readonly property list<string> terminalArgv: ["alacritty", "--class", "quickshell-tui", "-e", "/bin/sh", "-c"]
    readonly property list<string> tailscaleToggle: ["true"]
    readonly property list<string> tailscaleCopyIp: ["true"]
    readonly property list<string> cameraWatch: ["true"]
    readonly property list<string> cameraPlugWatch: ["true"]
    readonly property list<string> cameraUsers: ["true"]

    readonly property string monitorPanel: "eDP-1"
    readonly property list<string> monitorProfiles: ["default", "docked", "mirror"]
    readonly property string monitorStateFile: "hyprland-monitor-profile"
    readonly property string monitors: "monitors"

    readonly property string systemMonitor: "btop"
    readonly property string mixer: "wiremix"
    readonly property string wifiTui: "wifitui"
    readonly property string bluetoothTui: "bluetui"

    readonly property string systemctl: "systemctl"
    readonly property string journalctl: "journalctl"
    readonly property string systemdRun: "systemd-run"
    readonly property string loginctl: "loginctl"
    readonly property string hyprctl: "hyprctl"
    readonly property string ip: "ip"
    readonly property string brightnessctl: "brightnessctl"
    readonly property string tailscale: "tailscale"
}
