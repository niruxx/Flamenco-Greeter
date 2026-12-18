import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.Commons
import qs.Widgets

Rectangle {
    id: media
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    width: 356
    height: 152
    radius: 28
    color: Theme.alpha(Theme.surfaceHigh, 0.96)

    ClippingRectangle {
        x: 16; y: 16
        width: 120; height: 120
        radius: 16
        color: Theme.accentContainer
        FIcon { anchors.centerIn: parent; icon: "music_note"; color: Theme.onAccentContainer; size: 36 }
        Image {
            anchors.fill: parent
            source: media.player?.trackArtUrl ?? ""
            sourceSize: Qt.size(256, 256)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        x: 152; y: 16
        width: 184
        spacing: 4
        FText {
            width: parent.width
            elide: Text.ElideRight
            text: media.player?.trackTitle || media.player?.identity || ""
            font.pixelSize: 16
            font.weight: Font.Medium
        }
        FText {
            width: parent.width
            elide: Text.ElideRight
            text: media.player?.trackArtist || media.player?.identity || ""
            color: Theme.textDim
            font.pixelSize: 14
        }
        Item {
            width: parent.width
            height: 18
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 5; radius: 3
                color: Theme.surfaceHighest
                Rectangle {
                    height: parent.height; radius: 3
                    color: Theme.accent
                    width: media.player?.length > 0 ? parent.width * Math.min(1, Math.max(0, media.player.position / media.player.length)) : 0
                }
            }
        }
        Timer {
            running: media.visible && !!media.player?.isPlaying
            interval: 1000
            repeat: true
            onTriggered: media.player?.positionChanged()
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Repeater {
                model: ["skip_previous", media.player?.isPlaying ? "pause" : "play_arrow", "skip_next"]
                Rectangle {
                    id: button
                    required property string modelData
                    required property int index
                    width: index === 1 ? 64 : 48
                    height: 48
                    radius: index === 1 && media.player?.isPlaying ? 16 : 24
                    color: index === 1 ? Theme.accent : "transparent"
                    FIcon {
                        anchors.centerIn: parent
                        icon: button.modelData
                        size: 24
                        fill: 1
                        color: button.index === 1 ? Theme.onAccent : Theme.text
                    }
                    StateLayer {
                        onClicked: {
                            if (button.index === 0) media.player?.previous()
                            else if (button.index === 1) media.player?.togglePlaying()
                            else media.player?.next()
                        }
                    }
                }
            }
        }
    }
}
