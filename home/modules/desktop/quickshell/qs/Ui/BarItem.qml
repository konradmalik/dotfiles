pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Common

Item {
    id: root

    default property alias content: row.data
    property alias layoutDirection: row.layoutDirection

    property string text: ""
    property string tooltip: ""
    property color color: Theme.text
    // Filled behind the item, for states that have to read as a warning rather
    // than as one more glyph in the row.
    property color background: "transparent"
    property int padding: Theme.itemPadding
    property int spacing: 4
    property bool bold: false
    property bool underline: false
    property bool active: true

    // A BarPopup, built while popupOpen is set. A tooltip must not stack on top
    // of it.
    property Component popup: null
    property bool popupOpen: false

    readonly property bool hovered: mouse.containsMouse
    readonly property bool tooltipArmed: hovered && tooltip !== "" && !popupOpen

    signal leftClicked
    signal rightClicked
    signal middleClicked
    signal scrolledUp
    signal scrolledDown

    readonly property bool hasContent: text !== "" || row.children.length > 1

    implicitWidth: visible ? row.implicitWidth + padding * 2 : 0
    implicitHeight: Theme.barHeight
    visible: active && hasContent

    component Highlight: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.highlightHeight
        radius: Theme.radius
    }

    Highlight {
        visible: root.background.a > 0
        color: root.background
    }

    Highlight {
        color: Theme.hover
        opacity: mouse.containsMouse ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Rectangle {
        visible: root.underline
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height + Theme.highlightHeight) / 2) - height - 2
        width: row.width
        height: 2
        radius: 1
        color: root.color
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: root.spacing

        Text {
            id: label

            // Text narrower than its height gets a square slot with its ink centred in it.
            //
            // Everything here is measured from the ink and the line height;
            // measuring from width (which follows implicitWidth, and includes leftPadding) is a binding loop.
            readonly property bool square: ink.tightBoundingRect.width < height

            anchors.verticalCenter: parent.verticalCenter
            width: square ? height : implicitWidth
            leftPadding: square ? Math.round((height - ink.tightBoundingRect.width) / 2 - ink.tightBoundingRect.x) : 0
            visible: root.text !== ""
            text: root.text
            textFormat: Text.PlainText
            color: root.color
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.bold: root.bold

            TextMetrics {
                id: ink

                font: label.font
                text: root.text
            }
        }
    }

    WheelArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: event => {
            if (event.button === Qt.LeftButton)
                root.leftClicked();
            else if (event.button === Qt.RightButton)
                root.rightClicked();
            else if (event.button === Qt.MiddleButton)
                root.middleClicked();
        }

        onStepped: direction => {
            if (direction > 0)
                root.scrolledUp();
            else
                root.scrolledDown();
        }
    }

    Timer {
        id: hoverDelay

        interval: 400
        onTriggered: tooltipLoader.active = true
    }

    onTooltipArmedChanged: {
        if (root.tooltipArmed)
            hoverDelay.restart();
        else {
            hoverDelay.stop();
            tooltipLoader.active = false;
        }
    }

    LazyLoader {
        id: tooltipLoader

        active: false

        Tooltip {
            anchorItem: root
            text: root.tooltip
        }
    }

    // An item can go away under its own popup, a media player quitting for one,
    // and would otherwise come back with it still open.
    onVisibleChanged: if (!visible)
        popupOpen = false

    LazyLoader {
        active: root.popupOpen
        component: root.popup
    }
}
