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

    implicitWidth: contents.width + (interactive ? 30 : 20)
    implicitHeight: interactive ? 38 : 30
    radius: height / 2
    color: "#ed251d32"
    border.color: "#555f5075"
    Row {
        id: contents
        anchors.centerIn: parent
        spacing: 5
        GreeterIcon {
            visible: chip.icon !== ""
            icon: chip.icon
            size: chip.interactive ? 18 : 15
            color: caption.color
            anchors.verticalCenter: parent.verticalCenter
        }
        FText {
            id: caption
            width: Math.min(implicitWidth, 145)
            elide: Text.ElideRight
            font.pixelSize: chip.interactive ? 12 : 11
            font.weight: Font.Medium
            color: "#f5ecff"
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    StateLayer {
        disabled: !chip.interactive
        onClicked: chip.activated()
    }
}
