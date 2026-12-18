pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

// Small segmented pill: pick one of `options`.
Rectangle {
    id: control
    required property var options
    property int current: 0
    signal picked(int index)

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 26
    radius: height / 2
    color: PoniTheme.card
    border.width: 1
    border.color: PoniTheme.ghostBorder

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 1
        Repeater {
            model: control.options
            delegate: Button {
                id: segment
                required property string modelData
                required property int index
                readonly property bool active: control.current === index
                implicitHeight: control.height - 4
                implicitWidth: label.implicitWidth + 14
                padding: 0
                hoverEnabled: true
                Accessible.name: modelData
                Accessible.checked: active
                onClicked: control.picked(index)
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                background: Rectangle {
                    radius: height / 2
                    color: segment.active || segment.hovered ? PoniTheme.cardElevated : "transparent"
                    border.width: segment.visualFocus ? 2 : 0
                    border.color: PoniTheme.emerald
                }
                contentItem: Text {
                    id: label
                    text: segment.modelData
                    color: segment.active ? PoniTheme.emerald : PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: segment.active ? Font.Bold : Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
