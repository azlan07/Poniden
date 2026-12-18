import QtQuick
import QtQuick.Controls.Basic

// Click surface for cards and rows that is also a real button: Tab focus, Space/Enter, screen readers.
AbstractButton {
    id: tap
    property real radius: PoniTheme.radiusDefault
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.onPressAction: tap.clicked()
    Keys.onReturnPressed: tap.clicked()
    Keys.onEnterPressed: tap.clicked()
    HoverHandler { cursorShape: tap.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
    background: Rectangle {
        color: "transparent"
        radius: tap.radius
        border.width: tap.visualFocus ? 2 : 0
        border.color: PoniTheme.emerald
    }
}
