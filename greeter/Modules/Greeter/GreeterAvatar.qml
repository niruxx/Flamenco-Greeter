import QtQuick
import Quickshell.Widgets
import qs.Commons
import qs.Widgets

// Rounded profile picture with a Material person fallback.
Rectangle {
    id: root

    property string source: ""
    property string name: ""
    property color foreground: Theme.onAccentContainer
    property int size: 96

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: Theme.accentContainer

    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software

    FText {
        anchors.centerIn: parent
        visible: root.software
        text: (root.name || "?").charAt(0).toUpperCase()
        font.pixelSize: root.size * 0.44
        color: root.foreground
    }

    GreeterIcon {
        anchors.centerIn: parent
        visible: !root.software && img.status !== Image.Ready
        icon: "person"
        fill: 1
        size: root.size * 0.65
        color: root.foreground
    }

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: root.border.width + 3
        radius: root.radius - 4
        color: "transparent"
        visible: !root.software && img.status === Image.Ready
        Image {
            id: img
            anchors.fill: parent
            source: Paths.toUrl(root.source)
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            asynchronous: true
        }
    }
}
