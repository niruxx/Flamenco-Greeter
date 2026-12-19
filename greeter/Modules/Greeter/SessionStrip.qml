import QtQuick
import qs.Widgets
import qs.Services

Rectangle {
    id: strip
    signal openMenu()
    signal selected()
    radius: height / 2
    color: "#20ffffff"
    border.color: "#30ffffff"
    Row {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        FIcon { icon: "desktop_windows"; size: 14; color: "#ffede6" }
        FText {
            width: strip.width - shortcuts.width - 60
            text: "Session: " + (Greeter.session?.name ?? "Default")
            elide: Text.ElideRight
            font.pixelSize: 10
            color: "#ffede6"
        }
        FIcon { icon: "expand_more"; size: 14; color: "#ffede6" }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: strip.openMenu()
    }
    Row {
        id: shortcuts
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Repeater {
            model: Greeter.sessions.slice(0, 3)
            delegate: Rectangle {
                required property int index
                required property var modelData
                width: label.width + 13
                height: 18
                radius: 9
                border.color: "#30ffffff"
                color: index === Greeter.sessionIndex ? "#35ffffff" : "#10000000"
                FText {
                    id: label
                    anchors.centerIn: parent
                    text: parent.modelData.name
                    width: Math.min(implicitWidth, 44)
                    elide: Text.ElideRight
                    font.pixelSize: 9
                    color: "#ffede6"
                }
                StateLayer {
                    onClicked: {
                        Greeter.selectSession(index)
                        strip.selected()
                    }
                }
            }
        }
        FIcon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Greeter.session?.type === "x11" ? "tv" : "language"
            size: 16
            color: "#ddffffff"
        }
    }
}
