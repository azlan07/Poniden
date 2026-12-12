pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: wave
    property bool playing: false
    property color activeColor: PoniTheme.text
    property color idleColor: PoniTheme.subtle
    property int barHeight: 14

    readonly property bool compactMode: barHeight <= 13
    implicitWidth: compactMode ? 15 : 20
    implicitHeight: barHeight
    width: implicitWidth
    height: implicitHeight

    property int step: 0
    readonly property var patterns: [
        [0.45, 0.85, 1.0, 0.62, 0.75],
        [0.72, 0.45, 0.65, 1.0, 0.48],
        [0.52, 1.0, 0.48, 0.72, 0.90],
        [0.92, 0.60, 0.88, 0.46, 0.62]
    ]

    Row {
        anchors.centerIn: parent
        spacing: wave.compactMode ? 1.8 : 2.5

        Repeater {
            model: 5
            delegate: Rectangle {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: wave.compactMode ? 1.6 : 2
                height: wave.playing
                    ? Math.max(3, Math.round(wave.barHeight * wave.patterns[wave.step][index]))
                    : (wave.compactMode ? 3.5 : 5)
                radius: width / 2
                color: wave.playing ? wave.activeColor : wave.idleColor

                Behavior on height {
                    enabled: PoniTheme.motionEnabled
                    NumberAnimation { duration: 180; easing.type: Easing.InOutQuad }
                }
            }
        }
    }

    Timer {
        running: wave.visible && wave.playing && PoniTheme.motionEnabled
        repeat: true
        interval: 220
        onTriggered: wave.step = (wave.step + 1) % wave.patterns.length
    }
}
