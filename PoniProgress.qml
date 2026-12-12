import QtQuick
import QtQuick.Controls.Basic

ProgressBar {
    id: bar
    property color accentColor: PoniTheme.emerald
    property color trackColor: PoniTheme.cardElevated
    implicitHeight: 6

    background: Rectangle {
        implicitHeight: bar.implicitHeight
        radius: height / 2
        color: bar.trackColor
        Behavior on color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: 160 }
        }
    }
    contentItem: Item {
        Rectangle {
            width: Math.max(0, parent.width * bar.visualPosition)
            height: parent.height
            x: bar.mirrored ? parent.width - width : 0
            radius: height / 2
            color: bar.accentColor

            Behavior on width {
                enabled: PoniTheme.motionEnabled
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                enabled: PoniTheme.motionEnabled
                ColorAnimation { duration: 160 }
            }
        }
    }
}
