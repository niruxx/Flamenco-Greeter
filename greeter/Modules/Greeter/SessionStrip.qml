import QtQuick
import qs.Widgets
import qs.Services

Rectangle {
    id: strip
    signal openMenu()
    signal selected()
    radius: 18
    color: "#292334"

    Row {
        x: 14
        height: parent.height
        spacing: 6
        GreeterIcon { height: strip.height; icon: "desktop_windows"; size: 17; color: "#d6baff" }
        FText {
            height: strip.height
            width: strip.width - shortcuts.width - 72
            text: Greeter.session?.name ?? "Default session"
            elide: Text.ElideRight
            font.pixelSize: 13
            color: "#f4ecff"
        }
        GreeterIcon { height: strip.height; icon: "expand_more"; size: 18; color: "#d6baff" }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: strip.openMenu()
    }
    Row {
        id: shortcuts
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Repeater {
            id: shortcutsCount
            model: Greeter.sessions.slice(0, 3)
            delegate: Rectangle {
                required property int index
                required property var modelData
                readonly property bool active: index === Greeter.sessionIndex
                width: Math.min(label.implicitWidth + 24, 204 / Math.max(1, shortcutsCount.count))
                height: 28
                radius: active ? 14 : 9
                color: active ? "#d7bcff" : "#40354f"
                FText {
                    id: label
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: parent.modelData.name
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: parent.active ? "#321651" : "#f4ecff"
                }
                StateLayer {
                    onClicked: {
                        Greeter.selectSession(index)
                        strip.selected()
                    }
                }
            }
        }
    }
}
