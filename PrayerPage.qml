pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts
import "HijriCalendar.js" as Hijri

ColumnLayout {
    id: page
    required property QtObject service
    required property var activity
    required property date now
    spacing: 10

    readonly property var todayHijri: Hijri.gregorianToHijri(now.getFullYear(), now.getMonth() + 1, now.getDate())
    readonly property string hijriDateLabel: Hijri.formatHijri(todayHijri)

    // TOP ROW (City NOAA badge | Hijriah Date | Azan Toggle | Azan Volume Slider)
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            Layout.preferredWidth: badgeTxt.implicitWidth + 14
            Layout.preferredHeight: 26
            radius: 13
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            Text {
                id: badgeTxt
                anchors.centerIn: parent
                text: page.activity.city + " · " + page.hijriDateLabel
                color: PoniTheme.emerald
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        PoniToggle {
            id: alerts
            text: "Azan"
            checked: page.activity.prayerAlerts
            onToggled: page.service.setPrayer(page.activity.city, checked)
        }

        Item { Layout.fillWidth: true }

        RowLayout {
            spacing: 8
            Text {
                text: "Vol"
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
            }
            PoniSlider {
                objectName: "prayerVolume"
                Layout.preferredWidth: 104
                accentColor: PoniTheme.emerald
                from: 0; to: 100; stepSize: 5
                value: page.activity.prayerVolume
                Accessible.name: "Volume azan dalam persen"
                onMoved: page.service.setAlertVolume("prayer", Math.round(value))
            }
            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: page.activity.prayerVolume + "%"
                color: PoniTheme.text
                font.family: PoniTheme.fontMono
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }

    // MAIN 12-COLUMN ROW: NEXT PRAYER + MOSQUE SKETCH (5) | 5 PRAYER CARDS (7)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 262
            Layout.fillHeight: true
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorderStrong
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            text: "Berikutnya"
                            color: PoniTheme.emerald
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: page.activity.nextPrayer
                            color: PoniTheme.text
                            font.family: PoniTheme.fontDisplay
                            font.pixelSize: 22
                            font.weight: Font.Bold
                        }

                        Text {
                            text: (page.activity.nextPrayerTime || "") + " · " + (page.activity.nextPrayerCountdown || "")
                            color: PoniTheme.emerald
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    ColorImage {
                        objectName: "mosqueSketch"
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: 42
                        source: "art/mosque.svg"
                        sourceSize: Qt.size(144, 52)
                        fillMode: Image.PreserveAspectFit
                        color: PoniTheme.emerald
                        Accessible.ignored: true
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Azan Mekkah 5 waktu · klik kartu untuk uji"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }

        // 5 Prayer Time Cards (click any card to preview its dedicated Makkah Adhan!)
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Repeater {
                model: page.activity.prayers
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool isNext: page.activity.nextPrayer === modelData.name
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: PoniTheme.radiusDefault
                    color: isNext ? PoniTheme.emeraldTint
                        : cardArea.containsMouse ? PoniTheme.cardElevated : PoniTheme.card
                    border.width: 1
                    border.color: isNext ? PoniTheme.emerald
                        : cardArea.containsMouse ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
                    scale: PoniTheme.motionEnabled && cardArea.pressed ? 0.96 : 1.0

                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                    Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                    Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 90 } }

                    MouseArea {
                        id: cardArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.service.previewPrayer(card.modelData.name)
                    }

                    ToolTip.visible: cardArea.containsMouse
                    ToolTip.text: "Klik untuk pratinjau Azan " + card.modelData.name + " Mekkah"

                    Column {
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.modelData.name
                            color: card.isNext ? PoniTheme.emerald : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: card.isNext ? Font.DemiBold : Font.Medium
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.modelData.time
                            color: PoniTheme.text
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 14
                            font.weight: Font.Bold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "▶"
                            color: card.isNext ? PoniTheme.emerald : PoniTheme.muted
                            font.pixelSize: 9
                            opacity: cardArea.containsMouse ? 1 : 0.35
                            Behavior on opacity { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: PoniTheme.durationState } }
                        }
                    }
                }
            }
        }
    }

    // BOTTOM 7 INDONESIAN CITY PILLS
    RowLayout {
        Layout.fillWidth: true
        spacing: 5

        Repeater {
            model: page.activity.cities
            delegate: PoniButton {
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: 26
                leftPadding: 8; rightPadding: 8
                font.pixelSize: 11
                text: modelData
                variant: page.activity.city === modelData ? "primary" : "subtle"
                onClicked: page.service.setPrayer(modelData, alerts.checked)
            }
        }
    }
}
