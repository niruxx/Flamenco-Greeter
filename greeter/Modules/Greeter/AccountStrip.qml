import QtQuick
import qs.Services
import qs.Widgets

Item {
    id: strip
    signal openMenu()
    signal selected()

    Repeater {
        model: [-1, 0, 1]
        delegate: Item {
            id: slot
            required property int modelData
            readonly property bool current: modelData === 0
            readonly property int count: Greeter.users.length
            readonly property int accountIndex: (Greeter.userIndex + modelData + count) % Math.max(1, count)
            readonly property var account: Greeter.users[accountIndex]
            readonly property bool other: modelData === 1 && count < 3
            visible: current || (GreeterConfig.userList && (modelData === 1 || count > 1))
            width: 116
            height: 136
            x: (strip.width - width) / 2 + modelData * 116
            opacity: current ? 1 : 0.76

            GreeterAvatar {
                id: portrait
                anchors.horizontalCenter: parent.horizontalCenter
                y: 46 - size / 2
                size: slot.current ? 86 : 62
                radius: size * 0.32
                name: slot.other ? "+" : slot.account?.name ?? ""
                source: slot.other ? "" : Greeter.avatarFor(slot.account)
                color: slot.current ? "#e2ccff" : "#cec1dd"
                foreground: "#3d205e"
                Rectangle {
                    visible: slot.current
                    anchors.fill: parent
                    anchors.margins: -3
                    radius: 31
                    color: "transparent"
                    border.width: 2
                    border.color: "#c79aff"
                }
                Rectangle {
                    visible: slot.current
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 24
                    height: 24
                    radius: 12
                    color: "#d1adff"
                    border.color: "#56357b"
                    GreeterIcon { anchors.centerIn: parent; icon: "check"; size: 14; color: "#32164d" }
                }
            }
            Column {
                width: parent.width
                y: portrait.y + portrait.height + 7
                spacing: 2
                FText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: slot.other ? "Other user…" : slot.account?.realName || slot.account?.name || ""
                    font.pixelSize: slot.current ? 14 : 12
                    font.weight: Font.Medium
                    color: "#f7efff"
                }
                FText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: slot.other ? "" : "@" + (slot.account?.name ?? "")
                    font.pixelSize: slot.current ? 11 : 10
                    color: "#d6f7efff"
                }
            }
            MouseArea {
                anchors.fill: parent
                enabled: GreeterConfig.userList
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (slot.current) {
                        strip.openMenu()
                    } else if (slot.other) {
                        Greeter.selectManual()
                    } else {
                        Greeter.selectUser(slot.accountIndex)
                        strip.selected()
                    }
                }
            }
        }
    }
}
