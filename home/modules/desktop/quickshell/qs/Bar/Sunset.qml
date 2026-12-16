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
    tooltip: {
        switch (NightLight.status) {
        case "filtered":
            return "blue light filter on";
        case "identity":
            return "blue light filter off (hyprsunset idle)";
        default:
            return "hyprsunset is " + NightLight.unitState;
        }
    }

    onLeftClicked: NightLight.toggle()
}
