pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes

ColumnLayout {
    id: page
    required property QtObject service
    required property var activity
    required property string remaining

    spacing: 12

    readonly property real progressVal: activity.focusTotal > 0
        ? Math.max(0, Math.min(1, (activity.focusTotal - activity.remaining) / activity.focusTotal))
        : 0

    // TOP ROW: PHASE SEGMENTED PILL + DAILY SESSIONS COUNT (Workroom 06)
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Rectangle {
            Layout.preferredWidth: segRow.implicitWidth + 8
            Layout.preferredHeight: 30
            radius: 15
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            Row {
                id: segRow
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: ["Fokus", "Jeda Pendek", "Jeda Panjang"]
                    delegate: Button {
                        id: phaseBtn
                        required property int index
                        required property string modelData
                        readonly property bool active: page.activity.phaseIndex === index
                        implicitHeight: 24
                        implicitWidth: pTxt.implicitWidth + 20
                        hoverEnabled: true
                        onClicked: { if (!active) page.service.selectPhase(index) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }

                        background: Rectangle {
                            radius: 12
                            color: phaseBtn.active ? PoniTheme.cardElevated
                                : phaseBtn.hovered ? Qt.rgba(PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, 0.05)
                                : "transparent"
                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        }
                        contentItem: Text {
                            id: pTxt
                            text: phaseBtn.modelData
                            color: phaseBtn.active ? PoniTheme.emerald : phaseBtn.hovered ? PoniTheme.text : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: phaseBtn.active ? Font.DemiBold : Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        }
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            Layout.preferredWidth: sesiTxt.implicitWidth + 16
            Layout.preferredHeight: 26
            radius: 13
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder
            Text {
                id: sesiTxt
                anchors.centerIn: parent
                text: "Sesi: " + page.activity.sessionsToday
                color: PoniTheme.muted
                font.family: PoniTheme.fontMono
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }

    // MAIN 12-COL ROW: RING TIMER (5) + DURATION & VOLUME CARD (7)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 16

        // Left: 96x96 Circular Ring with Countdown Inside + 4 Round Dots + Action Pills
        RowLayout {
            Layout.preferredWidth: 274
            Layout.fillHeight: true
            spacing: 14

            Item {
                Layout.preferredWidth: 96
                Layout.preferredHeight: 96
                Layout.alignment: Qt.AlignVCenter

                PoniRing {
                    anchors.fill: parent
                    strokeWidth: 6.5
                    progress: page.progressVal
                    accentColor: page.activity.phaseIndex === 0 ? PoniTheme.emerald : PoniTheme.sky
                    trackColor: PoniTheme.cardElevated
                }

                Text {
                    anchors.centerIn: parent
                    text: page.remaining
                    color: PoniTheme.text
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 19
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                Row {
                    spacing: 6
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            readonly property bool done: index < page.activity.completedRounds
                            readonly property bool activeRound: index === page.activity.completedRounds && page.activity.running
                            width: 10; height: 10; radius: 5
                            color: done ? PoniTheme.emerald : activeRound ? PoniTheme.amber : PoniTheme.cardElevated
                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: 180 } }
                        }
                    }
                }

                Text {
                    text: "Ronde " + page.activity.round + " dari 4"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }

                RowLayout {
                    spacing: 6
                    PoniButton {
                        text: page.activity.running ? "Jeda" : "Mulai"
                        variant: "primary"
                        implicitHeight: 30
                        leftPadding: 14; rightPadding: 14
                        onClicked: page.service.focusAction("toggle")
                    }
                    PoniButton {
                        text: "Reset"
                        variant: "subtle"
                        implicitHeight: 30
                        leftPadding: 11; rightPadding: 11
                        onClicked: page.service.focusAction("reset")
                    }
                    PoniButton {
                        text: "»"
                        variant: "ghost"
                        circular: true
                        implicitHeight: 30
                        ToolTip.visible: hovered
                        ToolTip.text: "Lewati fase"
                        Accessible.name: "Lewati fase"
                        onClicked: page.service.focusAction("skip")
                    }
                }
            }
        }

        // Right: Duration Steppers + Amber Alarm Volume Slider Card
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Focus Duration Tile
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68
                        radius: PoniTheme.radiusDefault
                        color: PoniTheme.bg
                        border.width: 1
                        border.color: PoniTheme.ghostBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "Fokus"
                                    color: PoniTheme.muted
                                    font.family: PoniTheme.fontBody
                                    font.pixelSize: 11
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: page.activity.focusMinutes + " mnt"
                                    color: PoniTheme.text
                                    font.family: PoniTheme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                            PoniSpin {
                                id: focusMinutes
                                Layout.fillWidth: true
                                implicitHeight: 28
                                from: 1; to: 120; value: page.activity.focusMinutes
                                enabled: !page.activity.running
                                Accessible.name: "Menit fokus"
                                onValueModified: page.service.setFocus(value, rest.value)
                            }
                        }
                    }

                    // Break Duration Tile
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68
                        radius: PoniTheme.radiusDefault
                        color: PoniTheme.bg
                        border.width: 1
                        border.color: PoniTheme.ghostBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "Jeda"
                                    color: PoniTheme.muted
                                    font.family: PoniTheme.fontBody
                                    font.pixelSize: 11
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: page.activity.breakMinutes + " / " + (page.activity.breakMinutes * 3) + " mnt"
                                    color: PoniTheme.text
                                    font.family: PoniTheme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                            PoniSpin {
                                id: rest
                                Layout.fillWidth: true
                                implicitHeight: 28
                                from: 1; to: 60; value: page.activity.breakMinutes
                                enabled: !page.activity.running
                                Accessible.name: "Menit istirahat"
                                onValueModified: page.service.setFocus(focusMinutes.value, value)
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                // Amber Alarm Volume Slider (Workroom 06)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Shape {
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillColor: PoniTheme.amber
                            PathSvg { path: "M 2 7 H 6 L 10 3 V 15 L 6 11 H 2 Z" }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: PoniTheme.amber
                            strokeWidth: 1.5
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: "M 13 6 Q 15.5 9 13 12 M 15 4 Q 18.5 9 15 14" }
                        }
                    }

                    PoniSlider {
                        objectName: "focusVolume"
                        Layout.fillWidth: true
                        accentColor: PoniTheme.amber
                        from: 0; to: 100; stepSize: 5
                        value: page.activity.focusVolume
                        Accessible.name: "Volume alarm dalam persen"
                        onMoved: page.service.setAlertVolume("focus", Math.round(value))
                    }

                    Text {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: page.activity.focusVolume + "%"
                        color: PoniTheme.text
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
