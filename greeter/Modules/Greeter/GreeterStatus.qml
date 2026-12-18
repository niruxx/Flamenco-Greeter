import QtQuick
import Quickshell.Io
import qs.Services

Row {
    id: status
    spacing: 10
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
        onTriggered: { wifi.running = true; audio.running = true }
    }
    GreeterChip { visible: status.network !== ""; icon: "wifi"; label: status.network }
    GreeterChip {
        visible: GreeterPower.hasBattery
        icon: "battery_full"
        label: GreeterPower.percent + "%" + (GreeterPower.charging ? " • Charging" : "")
    }
    GreeterChip { visible: status.volume !== ""; icon: "volume_up"; label: status.volume }
    GreeterChip { visible: status.layout !== "C"; icon: "keyboard"; label: status.layout }
}
