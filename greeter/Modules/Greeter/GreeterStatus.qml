import QtQuick
import Quickshell.Io
import qs.Services

Column {
    id: status
    spacing: 8
    property string network: ""
    property string volume: ""
    property string layout: Qt.inputMethod.locale.name.split("_").pop()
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
    Row {
        anchors.right: parent.right
        spacing: 8
        GreeterChip { visible: status.network !== ""; icon: "wifi"; label: status.network }
        GreeterChip {
            visible: GreeterPower.hasBattery
            icon: "battery_full"
            label: GreeterPower.percent + "%" + (GreeterPower.charging ? " • AC" : "")
        }
        GreeterChip { visible: status.volume !== ""; icon: "volume_up"; label: "Output: " + status.volume }
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        GreeterChip { visible: status.layout !== "C"; icon: "keyboard"; label: "Layout: " + status.layout }
        GreeterChip { visible: bluetooth.powered; icon: "bluetooth"; label: "Bluetooth" }
        GreeterChip {
            icon: "accessibility_new"
            label: status.highContrast ? "Standard contrast" : "Accessibility"
            interactive: true
            onActivated: status.highContrast = !status.highContrast
        }
    }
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
