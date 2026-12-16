pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.Common
import qs.Ui

Rectangle {
    id: root

    required property var notification
    property bool showActions: true

    signal dismissed
    signal activated

    readonly property int horizontalPadding: 12
    readonly property int verticalPadding: 10
    readonly property int iconSize: 40
    readonly property string icon: {
        if (notification.image !== "")
            return notification.image;
        // a file url is allowed here too, and is not something a theme can look up
        return notification.appIcon.startsWith("file:") ? notification.appIcon : Quickshell.iconPath(notification.appIcon, true);
    }
    readonly property bool hasIcon: icon !== ""

    readonly property color accentColor: {
        if (notification.urgency === NotificationUrgency.Critical)
            return Theme.urgent;
        if (notification.urgency === NotificationUrgency.Low)
            return Theme.low;
        return Theme.accent;
    }

    implicitWidth: Theme.notificationWidth
    implicitHeight: Math.min(layout.implicitHeight + verticalPadding * 2, Theme.notificationMaxHeight)
    color: Theme.background
    border.width: Theme.notificationBorder
    border.color: accentColor
    radius: Theme.radius
    clip: true

    Row {
        id: layout

        x: root.horizontalPadding
        y: root.verticalPadding
        width: parent.width - root.horizontalPadding * 2
        spacing: 12

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.hasIcon
            source: root.icon
            implicitSize: root.iconSize
        }

        Column {
            width: parent.width - (root.hasIcon ? root.iconSize + parent.spacing : 0)
            spacing: 2

            PopupText {
                width: parent.width
                text: root.notification.summary
                font.weight: Theme.emphasisWeight
                elide: Text.ElideRight
            }

            PopupText {
                width: parent.width
                visible: root.notification.body !== ""
                text: root.notification.body
                // Bodies arrive with the small html subset the spec allows,
                // which is what StyledText understands.
                textFormat: Text.StyledText
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            // No wrapper to collapse it: a Column skips a child that is not
            // visible, and the padding is what holds it off the body above.
            Row {
                id: actions

                // "default" is what activating the body invokes, it is not meant to be
                // drawn, and it usually carries no label at all. Anything else without
                // a label has nothing to render either.
                readonly property var shown: root.notification.actions.filter(a => a.identifier !== "default" && a.text)

                visible: root.showActions && actions.shown.length > 0
                topPadding: 6
                spacing: 8

                Repeater {
                    model: actions.shown

                    Rectangle {
                        id: action

                        required property var modelData

                        implicitWidth: actionLabel.implicitWidth + 16
                        implicitHeight: actionLabel.implicitHeight + 8
                        color: actionMouse.containsMouse ? Theme.hover : "transparent"
                        border.width: 1
                        border.color: Theme.border
                        radius: Theme.popupRadius

                        PopupText {
                            id: actionLabel

                            anchors.centerIn: parent
                            text: action.modelData.text
                            font.pointSize: Theme.popupFontSize - 1
                        }

                        MouseArea {
                            id: actionMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                action.modelData.invoke();
                                root.activated();
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // Sits under the action buttons so those keep their own clicks.
        z: -1

        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.dismissed();
                return;
            }

            const fallback = root.notification.actions.find(a => a.identifier === "default");
            if (fallback)
                fallback.invoke();
            root.activated();
        }
    }
}
