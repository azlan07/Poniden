import QtQuick
import QtQuick.Controls.Basic

SpinBox {
    id: spin
    editable: true
    hoverEnabled: true
    leftPadding: 26
    rightPadding: 26
    implicitHeight: 30
    font.family: PoniTheme.fontMono
    font.pixelSize: 12
    font.weight: Font.DemiBold
    palette.text: PoniTheme.text
    palette.highlight: PoniTheme.accent
    palette.highlightedText: PoniTheme.accentText

    background: Rectangle {
        radius: height / 2
        color: PoniTheme.cardElevated
        border.color: spin.activeFocus ? PoniTheme.emerald
            : spin.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
        border.width: spin.activeFocus ? 2 : 1
        Behavior on border.color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: PoniTheme.durationState }
        }
    }

    up.indicator: Rectangle {
        x: spin.width - width - 3
        y: 3
        width: spin.height - 6
        height: spin.height - 6
        radius: width / 2
        color: spin.up.pressed ? PoniTheme.cardHover : spin.up.hovered ? PoniTheme.cardHover : PoniTheme.card
        scale: spin.up.pressed && PoniTheme.motionEnabled ? 0.9 : 1.0
        Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: 100 } }
        Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 90 } }
        Text {
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: 13
            font.bold: true
            color: spin.enabled && spin.value < spin.to ? PoniTheme.text : PoniTheme.subtle
        }
    }

    down.indicator: Rectangle {
        x: 3
        y: 3
        width: spin.height - 6
        height: spin.height - 6
        radius: width / 2
        color: spin.down.pressed ? PoniTheme.cardHover : spin.down.hovered ? PoniTheme.cardHover : PoniTheme.card
        scale: spin.down.pressed && PoniTheme.motionEnabled ? 0.9 : 1.0
        Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: 100 } }
        Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 90 } }
        Text {
            anchors.centerIn: parent
            text: "−"
            font.pixelSize: 13
            font.bold: true
            color: spin.enabled && spin.value > spin.from ? PoniTheme.text : PoniTheme.subtle
        }
    }
}
