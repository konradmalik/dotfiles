pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Config
import qs.Ui

BarItem {
    id: root

    readonly property color dotColor: {
        if (Tailnet.backendState === "Running")
            return Theme.text;
        if (Tailnet.backendState === "NeedsLogin")
            return Theme.warning;
        return Theme.muted;
    }

    active: Env.hasTailscale
    tooltip: "Tailscale: " + Tailnet.backendState + "\n" + Tailnet.host + " (" + Tailnet.address + ")"

    onLeftClicked: Cmd.run(Env.tailscaleToggle)
    onRightClicked: Cmd.run(Env.tailscaleCopyIp)

    // The nine-dot mark, four of them solid drawing the "t": the middle row and
    // the dot below it, as in the official logo. No font carries it, so it is
    // drawn rather than set as a glyph.
    Grid {
        anchors.verticalCenter: parent.verticalCenter
        columns: 3
        spacing: Math.round(Theme.fontSize * 0.16)

        Repeater {
            model: 9

            Rectangle {
                required property int index

                readonly property bool solid: [3, 4, 5, 7].includes(index)

                width: Math.round(Theme.fontSize * 0.4)
                height: width
                radius: width / 2
                color: root.dotColor
                opacity: solid ? 1 : 0.35
            }
        }
    }
}
