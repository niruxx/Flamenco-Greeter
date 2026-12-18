import QtQuick
import QtMultimedia

// A live (video) wallpaper, looping and muted. Its own file, loaded by URL
// (like Flamenco Shell's LiveVideo), so without Qt Multimedia only this fails
// and the login screen keeps showing the video's still.
Item {
    id: root

    property string url
    property real speed: 1
    property int fillMode: Image.PreserveAspectCrop
    // the first frame is up, so it can fade in over the still
    property bool started: false

    // Position can advance before the decoder produces a usable picture.
    Connections {
        target: out.videoSink
        function onVideoFrameChanged() {
            root.started = player.hasVideo && out.sourceRect.width > 0 && player.error === MediaPlayer.NoError;
        }
    }

    MediaPlayer {
        id: player
        source: root.url
        loops: MediaPlayer.Infinite
        playbackRate: Math.max(0.25, Math.min(2, root.speed))
        videoOutput: out
        // The loader assigns the URL after construction. Wait until the
        // player has received that source before requesting playback.
        onSourceChanged: {
            root.started = false;
            if (source.toString())
                play();
        }
        onErrorOccurred: (error, errorString) => {
            root.started = false;
            console.warn("[Greeter] live wallpaper:", errorString, root.url);
        }
    }
    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: root.fillMode === Image.Stretch ? VideoOutput.Stretch : root.fillMode === Image.PreserveAspectFit ? VideoOutput.PreserveAspectFit : VideoOutput.PreserveAspectCrop
    }
}
