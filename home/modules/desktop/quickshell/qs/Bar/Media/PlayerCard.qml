pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.Mpris
import qs.Common
import qs.Ui

// One player's block in the media popup, top to bottom: which app it is, what
// it is playing, the transport buttons, then progress and volume for players
// that report them.
Column {
    id: root

    required property var player

    readonly property bool playing: player.playbackState === MprisPlaybackState.Playing

    width: parent.width
    spacing: 2

    Row {
        width: parent.width
        spacing: 10

        Cover {
            id: cover

            player: root.player
            size: 64
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - cover.width - parent.spacing
            spacing: 2

            PopupGlyph {
                id: label

                width: parent.width
                rightPadding: meter.width + 6
                text: root.player.identity
                elide: Text.ElideRight
                color: root.playing ? Theme.accent : Theme.muted
                font.pointSize: Theme.popupLabelFontSize

                Meter {
                    id: meter

                    x: label.contentWidth + 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.playing
                }
            }

            PopupText {
                width: parent.width
                text: root.player.trackTitle || "Nothing playing"
                elide: Text.ElideRight
                font.weight: Theme.emphasisWeight
            }

            PopupText {
                width: parent.width
                visible: text !== ""
                text: root.player.trackArtist ?? ""
                elide: Text.ElideRight
                color: Theme.muted
            }
        }
    }

    Item {
        width: parent.width
        height: 6
    }

    Transport {
        player: root.player
    }

    Column {
        width: parent.width
        topPadding: 6
        spacing: 2
        visible: progress.available || volume.available

        Progress {
            id: progress

            player: root.player
        }

        Row {
            id: volume

            readonly property bool available: root.player.volumeSupported && root.player.canControl

            width: parent.width
            spacing: 8
            visible: available

            PopupGlyph {
                id: volumeIcon

                anchors.verticalCenter: parent.verticalCenter
                text: root.player.volume > 0 ? "󰕾" : "󰖁"
                color: Theme.muted
            }

            Slider {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - volumeIcon.width - parent.spacing
                value: root.player.volume

                onMoved: value => root.player.volume = value
            }
        }
    }
}
