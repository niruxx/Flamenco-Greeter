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

    implicitWidth: contents.width + (action ? 32 : 24)
    implicitHeight: action ? 48 : 34
    radius: height / 2
    color: action ? Theme.accentContainer : Theme.alpha(Theme.surfaceHigh, 0.9)
    Row {
        id: contents
        anchors.centerIn: parent
        spacing: action ? 8 : 6
        FIcon {
            visible: chip.icon !== ""
            icon: chip.icon
            size: chip.action ? 20 : 17
            color: caption.color
            anchors.verticalCenter: parent.verticalCenter
        }
        FText {
            id: caption
            width: Math.min(implicitWidth, 145)
            elide: Text.ElideRight
            font.pixelSize: chip.action ? 14 : 13
            font.weight: Font.Medium
            color: chip.action ? Theme.onAccentContainer : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    StateLayer {
        disabled: !chip.interactive
        onClicked: chip.activated()
    }
}
