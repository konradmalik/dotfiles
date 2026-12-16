pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Config
import qs.Ui

BarItem {
    id: root

    readonly property real level: Brightness.level

    active: Env.hasBacklight
    text: Theme.glyph(Theme.brightnessIcons, level)
    tooltip: "Brightness " + Math.round(level * 100) + "%"

    onLeftClicked: root.popupOpen = !root.popupOpen
    onScrolledUp: Brightness.set(root.level + 0.05)
    onScrolledDown: Brightness.set(root.level - 0.05)

    popup: BarPopup {
        anchorItem: root

        Column {
            width: Theme.popupWidth
            spacing: Theme.popupPadding

            PopupText {
                width: parent.width
                text: Math.round(root.level * 100) + "%"
                horizontalAlignment: Text.AlignHCenter
            }

            Slider {
                width: parent.width
                value: root.level

                onMoved: value => Brightness.set(value)
            }
        }
    }
}
