import QtQuick
import Quickshell
import qs.Common

// A framed panel hanging centred under a bar item. A real wayland popup,
// because the bar is a layer surface only as tall as the bar itself and would
// clip anything drawn inside it.
PopupWindow {
    id: root

    default property alias content: body.data
    required property Item anchorItem

    visible: true
    anchor.item: anchorItem
    // The anchor is the item's whole width rather than a point at its corner,
    // so the popup hangs centred under the thing that opened it instead of
    // starting at its left edge.
    anchor.rect.y: anchorItem.height
    anchor.rect.width: anchorItem.width
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.adjustment: PopupAdjustment.SlideX

    implicitWidth: frame.implicitWidth
    implicitHeight: frame.implicitHeight
    color: "transparent"

    Rectangle {
        id: frame

        implicitWidth: body.implicitWidth + Theme.popupPadding * 2
        implicitHeight: body.implicitHeight + Theme.popupPadding * 2
        color: Theme.background
        border.width: 1
        border.color: Theme.border
        radius: Theme.popupRadius

        // Content has to carry its own width: this tracks childrenRect, so a
        // child sizing itself to the parent would be a loop.
        Item {
            id: body

            x: Theme.popupPadding
            y: Theme.popupPadding
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
            width: implicitWidth
            height: implicitHeight
        }
    }
}
