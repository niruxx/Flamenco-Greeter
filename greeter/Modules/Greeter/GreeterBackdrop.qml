import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Services
import qs.Widgets

// What's behind the login card on one screen: a color, a picture, or a live
// wallpaper (video or GIF) playing over its still, then blurred and dimmed.
// Which one comes from Greeter.backdrop(): Flamenco Shell's Lock & Login
// settings, or the selected user's synced desktop wallpaper.
Item {
    id: root

    property string screenName: ""
    readonly property var b: Greeter.backdrop(screenName)
    readonly property int fill: ({
        fit: Image.PreserveAspectFit, stretch: Image.Stretch, center: Image.Pad, tile: Image.Tile
    })[b.fill] ?? Image.PreserveAspectCrop
    readonly property size imageSize: fill === Image.Pad || fill === Image.Tile
        ? Qt.size(-1, -1) : Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    readonly property bool liveVideo: b.live !== "" && Greeter.isVideo(b.live)

    readonly property bool fallback: !b.color && (showB ? wallB.status : wallA.status) !== Image.Ready
    readonly property real backgroundBlur: !still && !b.live && !b.color ? 0.12 : b.blur

    // the still cross-fades when it changes (another user's theme, Apply in the shell)
    readonly property string still: b.still
    property bool showB: false
    onStillChanged: {
        if (showB)
            wallA.source = Paths.toUrl(still);
        else
            wallB.source = Paths.toUrl(still);
        showB = !showB;
    }

    // Keep the surface opaque even if a poster is unavailable or letterboxed.
    Rectangle { anchors.fill: parent; color: Theme.bg }

    Item {
        id: content
        anchors.fill: parent
        visible: root.backgroundBlur === 0 || GraphicsInfo.api === GraphicsInfo.Software
        layer.enabled: !visible

        Image {
            anchors.fill: parent
            source: root.fallback ? "dusk.svg" : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        }
        Rectangle {
            anchors.fill: parent
            visible: root.b.color !== ""
            color: root.b.color || Theme.bg
        }
        Image {
            id: wallA
            anchors.fill: parent
            fillMode: root.fill
            asynchronous: true
            sourceSize: root.imageSize
            source: Paths.toUrl(root.still)
            opacity: root.showB ? 0 : 1
            Behavior on opacity { Anim { duration: Theme.durXl } }
        }
        Image {
            id: wallB
            anchors.fill: parent
            fillMode: root.fill
            asynchronous: true
            sourceSize: root.imageSize
            opacity: root.showB ? 1 : 0
            Behavior on opacity { Anim { duration: Theme.durXl } }
        }

        // live: the video fades in over its still once it's actually playing
        Loader {
            id: video
            anchors.fill: parent
            active: root.liveVideo
            source: active ? "GreeterLiveVideo.qml" : ""
            opacity: item?.started ? 1 : 0
            Behavior on opacity { Anim { duration: Theme.durLong } }
            onLoaded: {
                item.url = Qt.binding(() => Paths.toUrl(root.b.live));
                item.speed = Qt.binding(() => root.b.speed);
                item.fillMode = Qt.binding(() => root.fill);
            }
        }
        Loader {
            anchors.fill: parent
            active: Greeter.ext(root.b.live) === "gif"
            sourceComponent: AnimatedImage {
                source: Greeter.ext(root.b.live) === "gif" ? Paths.toUrl(root.b.live) : ""
                fillMode: root.fill
                speed: root.b.speed
                playing: true
            }
        }
    }

    MultiEffect {
        visible: !content.visible
        anchors.fill: parent
        source: content
        blurEnabled: blur > 0
        blurMax: 64
        blur: root.backgroundBlur
        brightness: -0.18 * blur
        saturation: -0.1 * blur
        // a little larger while blurred, so the blur's soft edge stays off screen
        scale: 1 + 0.06 * blur
    }
    Rectangle {
        anchors.fill: parent
        color: "#09090e"
        opacity: root.fallback ? 0 : Math.max(0.32, root.b.dim)
    }
    Rectangle {
        anchors.fill: parent
        visible: Quickshell.env("FLAMENCO_BIRI_TINT") === "1"
        color: Theme.accent
        opacity: 0.09
    }
}
