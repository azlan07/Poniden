import QtQuick
import QtQuick.Controls.Basic

Slider {
    id: control
    property color accentColor: PoniTheme.emerald
    property color trackColor: PoniTheme.cardElevated
    implicitHeight: 22
    hoverEnabled: true

    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

    background: Rectangle {
        x: control.leftPadding
        y: (control.height - height) / 2
        width: control.availableWidth
        height: 6
        radius: 3
        color: control.trackColor

        Rectangle {
            width: Math.max(0, parent.width * control.visualPosition)
            height: parent.height
            radius: 3
            color: control.enabled ? control.accentColor : PoniTheme.subtle

            Behavior on color {
                enabled: PoniTheme.motionEnabled
                ColorAnimation { duration: PoniTheme.durationState }
            }
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: (control.height - height) / 2
        width: control.pressed ? 16 : control.hovered || control.visualFocus ? 14 : 11
        height: width
        radius: width / 2
        color: PoniTheme.text
        border.width: control.visualFocus ? 2 : 1.5
        border.color: control.visualFocus ? PoniTheme.emerald : control.accentColor
        opacity: control.enabled ? 1 : 0.4

        Behavior on width {
            enabled: PoniTheme.motionEnabled
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }
    }
}
