import QtQuick
import qs.Commons
import QtQuick.Shapes
import qs.Services

// Rounded, single-stroke numerals in a 78 by 102 design grid.
Row {
    id: clock
    property string time: Time.hours + ":" + Time.minutes
    readonly property var paths: [
        "M39 16 Q15 16 15 44 V58 Q15 86 39 86 Q63 86 63 58 V44 Q63 16 39 16 Z",
        "M16 32 L32 16 H40 V86",
        "M16 19 Q62 7 60 34 C60 51 16 60 16 86 L62 86",
        "M17 18 Q61 9 60 33 Q60 50 36 50 Q62 50 62 69 Q62 92 16 84",
        "M56 86 V16 H51 L16 66 H69",
        "M60 16 H19 V48 Q62 40 62 66 Q62 92 16 84",
        "M55 16 Q16 15 16 61 C16 96 62 94 62 66 Q62 39 18 54",
        "M16 16 H62 L29 86",
        "M39 16 C10 16 10 50 39 50 C70 50 70 86 39 86 C8 86 8 50 39 50 C68 50 68 16 39 16",
        "M23 86 Q62 87 62 41 C62 6 16 8 16 36 Q16 63 60 48"
    ]
    spacing: 9
    Repeater {
        model: clock.time.length
        Shape {
            required property int index
            property string digit: clock.time[index]
            width: digit === ":" ? 32 : digit === "1" ? 55 : 78
            height: 102
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.text
                fillColor: "transparent"
                strokeWidth: digit === "8" || digit === "6" || digit === "9" ? 25 : 30
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: digit === ":" ? "M16 30 h0.1 M16 81 h0.1" : clock.paths[Number(digit)] || "" }
            }
            Text {
                visible: digit !== ":" && isNaN(Number(digit))
                text: digit
                color: Theme.text
                font.pixelSize: 88
            }
        }
    }
}
