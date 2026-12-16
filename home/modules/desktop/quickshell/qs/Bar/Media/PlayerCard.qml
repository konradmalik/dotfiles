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

    readonly property var appIcons: ({
            spotify: "",
            firefox: "",
            discord: "󰙯",
            mpv: ""
        })

    function appIcon(identity) {
        const name = (identity ?? "").toLowerCase();
        for (const key in root.appIcons)
            if (name.includes(key))
                return root.appIcons[key];
        return "";
    }

    width: parent.width
    spacing: 2

    // The app, with the meter hung off the left of its centred name. The
    // padding is reserved on both sides so the name stays centred either way.
    PopupGlyph {
        id: label

        width: parent.width
        leftPadding: meter.width + 6
        rightPadding: leftPadding
        text: [root.appIcon(root.player.identity), root.player.identity].filter(p => p).join(" ")
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: root.playing ? Theme.accent : Theme.muted
        font.pointSize: Theme.popupLabelFontSize

        Meter {
            id: meter

            x: (label.width - label.contentWidth) / 2 - width - 6
            anchors.verticalCenter: parent.verticalCenter
            visible: root.playing
        }
    }

    PopupText {
        width: parent.width
        text: root.player.trackTitle || "Nothing playing"
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.weight: Theme.emphasisWeight
    }

    PopupText {
        width: parent.width
        visible: text !== ""
        text: root.player.trackArtist ?? ""
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: Theme.muted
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
