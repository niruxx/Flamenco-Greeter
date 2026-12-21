import QtQuick
import Quickshell.Io
import qs.Services
import qs.Commons

Column {
    id: status
    spacing: 10
    property string network: ""
    property string volume: ""
    readonly property string layout: {
        const locale = Qt.inputMethod.locale.name
        return locale === "C" ? (Settings.data.keyboard.layout.split(",")[0] || "us").toUpperCase()
                              : locale.split("_").pop()
    }
    Process {
        id: wifi
        command: ["nmcli", "-t", "-e", "no", "-f", "ACTIVE,SSID", "dev", "wifi", "list", "--rescan", "no"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: status.network = (text.split("\n").find(line => line.startsWith("yes:")) || "").slice(4)
        }
    }
    Process {
        id: audio
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/Volume: ([0-9.]+)/)
                status.volume = !match ? "" : text.includes("MUTED") ? "Muted" : Math.round(Number(match[1]) * 100) + "%"
            }
        }
    }
    Timer {
        interval: 10000
        triggeredOnStart: true
        repeat: true
        running: status.visible
        onTriggered: { wifi.running = true; audio.running = true; bluetooth.running = true }
    }
    MouseArea {
        anchors.right: parent.right
        width: indicators.width
        height: indicators.height
        cursorShape: Qt.PointingHandCursor
        onClicked: status.expanded = !status.expanded
        Row {
            id: indicators
            spacing: 10
            GreeterChip { visible: status.network !== ""; icon: "wifi"; label: status.network }
            GreeterChip {
                visible: GreeterPower.hasBattery
                icon: "battery_full"
                label: GreeterPower.percent + "%" + (GreeterPower.charging ? " • AC" : "")
            }
            GreeterChip { visible: status.volume !== ""; icon: "volume_up"; label: status.volume }
            GreeterChip { icon: "keyboard"; label: status.layout }
        }
    }
    Row {
        visible: status.expanded
        anchors.right: parent.right
        spacing: 10
        GreeterChip { visible: bluetooth.powered; icon: "bluetooth"; label: "Bluetooth" }
        GreeterChip {
            icon: "accessibility_new"
            label: status.highContrast ? "Standard contrast" : "Accessibility"
            interactive: true
            onActivated: status.highContrast = !status.highContrast
        }
    }
    property bool expanded: false
    property bool highContrast: false
    Process {
        id: bluetooth
        property bool powered: false
        command: ["bluetoothctl", "show"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: bluetooth.powered = text.includes("Powered: yes")
        }
    }
}
