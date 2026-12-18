import QtQuick
import QtQuick.Controls.Basic

Switch {
    id: control
    implicitHeight: 28
    hoverEnabled: true
    font.family: PoniTheme.fontBody
    font.pixelSize: 12
    font.weight: Font.Medium

    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

    indicator: Rectangle {
        implicitWidth: 40
        implicitHeight: 22
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: height / 2
        color: !control.enabled ? PoniTheme.card
            : control.checked ? PoniTheme.accent
            : control.hovered ? PoniTheme.cardHover : PoniTheme.cardElevated
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? PoniTheme.emeraldBright
            : control.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder

        Behavior on color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: PoniTheme.durationState; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: PoniTheme.durationState }
        }

        Rectangle {
            x: control.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: control.down ? 18 : 16
            height: 16
            radius: 8
            color: control.checked ? PoniTheme.accentText : (control.enabled ? PoniTheme.text : PoniTheme.muted)

            Behavior on x {
                enabled: PoniTheme.motionEnabled
                NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 0.7 }
            }
            Behavior on width {
                enabled: PoniTheme.motionEnabled
                NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
            }
        }
    }

    contentItem: Text {
        leftPadding: control.indicator.width + (control.text !== "" ? 10 : 0)
        text: control.text
        font: control.font
        color: control.enabled ? PoniTheme.text : PoniTheme.subtle
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
