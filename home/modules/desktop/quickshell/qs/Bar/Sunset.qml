import QtQuick
import qs.Common
import qs.Ui

BarItem {
    readonly property var icons: ({
            inactive: "󰱥",
            filtered: "󰖔",
            identity: "󰖙",
            active: "󰔎",
            failed: "󰀦"
        })

    text: icons[NightLight.status] ?? icons.failed
    color: NightLight.status === "filtered" ? Theme.accentAlt : Theme.text
    tooltip: {
        switch (NightLight.status) {
        case "filtered":
            return "Night light on, " + NightLight.temperature + "K";
        case "identity":
            return "Night light off";
        default:
            return "hyprsunset is " + NightLight.unitState;
        }
    }

    onLeftClicked: NightLight.toggle()
}
