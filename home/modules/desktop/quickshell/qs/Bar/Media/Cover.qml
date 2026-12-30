import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.Common

ClippingRectangle {
    id: root

    required property var player
    required property int size

    width: size
    height: size
    radius: Theme.radius
    color: Theme.border

    IconImage {
        anchors.centerIn: parent
        visible: art.implicitWidth === 0
        source: Quickshell.iconPath(root.player?.desktopEntry ?? "", true)
        implicitSize: Math.round(root.size * 0.6)
    }

    Image {
        id: art

        anchors.fill: parent
        source: root.player?.trackArtUrl ?? ""
        sourceSize: Qt.size(root.size * Screen.devicePixelRatio, root.size * Screen.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }
}
