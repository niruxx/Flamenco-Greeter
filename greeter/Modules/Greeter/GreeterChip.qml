import QtQuick
import qs.Commons
import qs.Widgets

Rectangle {
    id: chip
    property string icon: ""
    property alias label: caption.text
    property bool interactive: false
    property bool action: interactive
    signal activated()

    implicitWidth: contents.width + (interactive ? 32 : 23)
    implicitHeight: interactive ? 48 : 34
    radius: height / 2
    color: interactive ? "#423d55" : "#e6191622"
    Row {
        id: contents
        anchors.centerIn: parent
        spacing: 5
        GreeterIcon {
            visible: chip.icon !== ""
            icon: chip.icon
            fill: 1
            size: chip.interactive ? 19 : 17
            color: caption.color
            anchors.verticalCenter: parent.verticalCenter
        }
        FText {
            id: caption
            width: Math.min(implicitWidth, 145)
            elide: Text.ElideRight
            font.pixelSize: chip.interactive ? 15 : 14
            font.weight: Font.Medium
            color: "#f0eefb"
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    StateLayer {
        disabled: !chip.interactive
        onClicked: chip.activated()
    }
}
