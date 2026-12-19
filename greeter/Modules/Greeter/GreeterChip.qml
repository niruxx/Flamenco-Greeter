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

    implicitWidth: contents.width + 20
    implicitHeight: 28
    radius: height / 2
    color: "#20fff5ef"
    border.color: "#30fff5ef"
    Row {
        id: contents
        anchors.centerIn: parent
        spacing: 5
        FIcon {
            visible: chip.icon !== ""
            icon: chip.icon
            size: 14
            color: caption.color
            anchors.verticalCenter: parent.verticalCenter
        }
        FText {
            id: caption
            width: Math.min(implicitWidth, 145)
            elide: Text.ElideRight
            font.pixelSize: 10
            font.weight: Font.Medium
            color: "#fff0e8"
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    StateLayer {
        disabled: !chip.interactive
        onClicked: chip.activated()
    }
}
