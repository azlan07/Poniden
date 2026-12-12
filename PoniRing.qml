import QtQuick
import QtQuick.Shapes

Item {
    id: ring
    property real progress: 0.0
    property color accentColor: PoniTheme.emerald
    property color trackColor: PoniTheme.cardHover
    property real strokeWidth: 2.8

    implicitWidth: 20
    implicitHeight: 20
    width: implicitWidth
    height: implicitHeight

    readonly property real targetProgress: Math.max(0, Math.min(1, progress))
    property real animatedProgress: targetProgress
    Behavior on animatedProgress {
        enabled: PoniTheme.motionEnabled && ring.visible
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }
    readonly property real displayProgress: animatedProgress > 0 ? Math.max(0.05, animatedProgress) : 0
    readonly property real radiusVal: Math.max(2, (Math.min(width, height) - strokeWidth) / 2)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.trackColor
            strokeWidth: ring.strokeWidth
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radiusVal
                radiusY: ring.radiusVal
                startAngle: -90
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.displayProgress > 0 ? ring.accentColor : "transparent"
            strokeWidth: ring.strokeWidth
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radiusVal
                radiusY: ring.radiusVal
                startAngle: -90
                sweepAngle: ring.displayProgress * 360
            }
        }
    }
}
