import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

Button {
    id: button
    // Variants: "subtle" (default NotchOS pill), "primary" (accent), "ghost" (transparent), "danger" (crimson)
    property string variant: "subtle"
    property bool circular: false
    property int iconSize: 16
    property color iconTint: "transparent"

    implicitHeight: circular ? 30 : 32
    implicitWidth: circular ? implicitHeight : Math.max(36, contentRow.implicitWidth + leftPadding + rightPadding)
    leftPadding: circular ? 0 : 12
    rightPadding: circular ? 0 : 12
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true

    font.family: PoniTheme.fontBody
    font.pixelSize: 12
    font.weight: Font.Medium

    readonly property bool isActive: button.checked || button.highlighted
    readonly property color resolvedBg: {
        if (!button.enabled)
            return variant === "ghost" ? "transparent" : PoniTheme.bg
        if (variant === "primary")
            return button.down ? Qt.darker(PoniTheme.accent, 1.15)
                : button.hovered ? Qt.lighter(PoniTheme.accent, 1.08) : PoniTheme.accent
        if (variant === "danger")
            return button.down ? Qt.darker(PoniTheme.crimson, 1.15)
                : button.hovered ? PoniTheme.crimson : PoniTheme.crimsonTint
        if (variant === "ghost")
            return button.down ? PoniTheme.cardHover : (isActive || button.hovered) ? PoniTheme.cardElevated : "transparent"
        if (isActive)
            return button.down ? PoniTheme.cardHover : PoniTheme.cardHover
        return button.down ? PoniTheme.cardHover : button.hovered ? PoniTheme.cardHover : PoniTheme.cardElevated
    }
    readonly property color resolvedFg: {
        if (!button.enabled)
            return PoniTheme.subtle
        if (variant === "primary")
            return PoniTheme.accentText
        if (variant === "danger")
            return button.hovered || button.down ? "#FAFAFA" : PoniTheme.crimsonSoft
        if (variant === "ghost" && !isActive && !button.hovered)
            return PoniTheme.muted
        return PoniTheme.text
    }

    HoverHandler { cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

    contentItem: Item {
        implicitWidth: contentRow.implicitWidth
        implicitHeight: contentRow.implicitHeight

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: (button.icon.source.toString() !== "" && button.text !== "") ? 6 : 0

            ColorImage {
                anchors.verticalCenter: parent.verticalCenter
                source: button.icon.source
                visible: source.toString() !== ""
                color: button.iconTint.a > 0 ? button.iconTint : button.resolvedFg
                sourceSize: Qt.size(button.iconSize, button.iconSize)
                Behavior on color {
                    enabled: PoniTheme.motionEnabled
                    ColorAnimation { duration: PoniTheme.durationState }
                }
            }
            Text {
                id: caption
                anchors.verticalCenter: parent.verticalCenter
                visible: button.text !== ""
                text: button.text
                font: button.font
                color: button.resolvedFg
                elide: Text.ElideRight
                Behavior on color {
                    enabled: PoniTheme.motionEnabled
                    ColorAnimation { duration: PoniTheme.durationState }
                }
            }
        }
    }

    background: Rectangle {
        radius: height / 2
        color: button.resolvedBg
        border.width: button.visualFocus ? 2
            : (button.variant === "subtle" || button.variant === "danger" || !button.enabled ? PoniTheme.borderScale : 0)
        border.color: button.visualFocus ? PoniTheme.emerald
            : button.variant === "danger" ? PoniTheme.crimson
            : (button.hovered || button.isActive) ? PoniTheme.ghostBorderStrong
            : PoniTheme.ghostBorder
        scale: !PoniTheme.motionEnabled || !button.enabled ? 1.0
            : button.down ? 0.95
            : button.hovered ? 1.02 : 1.0

        Behavior on color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: PoniTheme.durationState; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: PoniTheme.durationState; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: PoniTheme.motionEnabled
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }
    }
}
