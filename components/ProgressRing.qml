import QtQuick
import QtQuick.Shapes

// Ring that empties clockwise from twelve o'clock, rounded ends.
Item {
    id: root

    property real progress: 1
    property real thickness: 2
    property color color: "white"
    property color trackColor: "transparent"
    // Off while nobody sees the ring (locked session, screens off).
    property bool animated: true
    // Smallest step that animates. Callers pass 1.5 clock steps of their timer
    // (1500 / total), so the plain 1 s tick of a short timer is applied as is.
    property real minJump: 0.004

    implicitWidth: 16
    implicitHeight: 16

    property real _shown: progress
    // Only real jumps are animated (+1 min, restart): an invisible step
    // (< minJump) is applied as is, without repainting 20 frames.
    Behavior on _shown {
        enabled: root.animated && Math.abs(root.progress - root._shown) > root.minJump
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    readonly property real _r: Math.max(0, Math.min(width, height) / 2 - thickness / 2)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._r
                radiusY: root._r
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: root._shown > 0.001 ? root.color : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._r
                radiusY: root._r
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root._shown))
            }
        }
    }
}
