import QtQuick
import qs.Common

AnchoredPopup {
    id: root

    required property string text

    Text {
        text: root.text
        textFormat: Text.PlainText
        color: Theme.text
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize
        // A long tooltip wraps at the cap; a short one must not be padded
        // out to it, so the width only binds once the cap is exceeded.
        width: Math.min(implicitWidth, Theme.tooltipMaxWidth)
        wrapMode: Text.WordWrap
    }
}
