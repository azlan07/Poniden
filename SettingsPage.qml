pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property QtObject service
    readonly property var preferences: service.view
    spacing: 10

    // TOP SUB-BAR (Segmented Tampilan | Perilaku + Poniden v0.3.1)
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            Layout.preferredWidth: tabRow.implicitWidth + 8
            Layout.preferredHeight: 30
            radius: 15
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: ["Tampilan", "Perilaku"]
                    delegate: Button {
                        id: secBtn
                        required property string modelData
                        required property int index
                        readonly property bool active: sections.currentIndex === index
                        implicitHeight: 24
                        implicitWidth: secTxt.implicitWidth + 24
                        hoverEnabled: true
                        onClicked: sections.currentIndex = index
                        HoverHandler { cursorShape: Qt.PointingHandCursor }

                        background: Rectangle {
                            radius: 12
                            color: secBtn.active ? PoniTheme.cardElevated
                                : secBtn.hovered ? Qt.rgba(PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, 0.05)
                                : "transparent"
                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        }
                        contentItem: Text {
                            id: secTxt
                            text: secBtn.modelData
                            color: secBtn.active ? PoniTheme.text : secBtn.hovered ? PoniTheme.text : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: secBtn.active ? Font.DemiBold : Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        Text {
            objectName: "versionLabel"
            text: "Poniden v0.3.1"
            color: PoniTheme.emerald
            font.family: PoniTheme.fontMono
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    StackLayout {
        id: sections
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: 0

        // SECTION 0: TAMPILAN (Layout Beranda, 4 Gaya Mata Stitch, Ukuran Mata + Live Preview, 4 Tema)
        RowLayout {
            spacing: 12

            // LEFT CARD: Layout Beranda + Tampilan Mata Stitch
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1.4
                radius: PoniTheme.radiusMd
                color: PoniTheme.card
                border.width: 1
                border.color: PoniTheme.ghostBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 9

                    // Row 1: Layout Beranda
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            Layout.preferredWidth: 92
                            text: "Layout Beranda"
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: ["Ringkas", "2 Kartu", "Cuaca"]
                                delegate: PoniButton {
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    implicitHeight: 27
                                    leftPadding: 8; rightPadding: 8
                                    font.pixelSize: 11
                                    text: modelData
                                    variant: page.preferences.homeLayout === index ? "primary" : "subtle"
                                    onClicked: page.service.setDisplayModel("home_layout", index)
                                }
                            }
                        }
                    }

                    // Row 2: 4 Gaya Mata Stitch (NotchOS, Biasa, Kucing, Buas)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            Layout.preferredWidth: 92
                            text: "Gaya Mata"
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Repeater {
                                model: ["NotchOS", "Biasa", "Kucing", "Buas"]
                                delegate: PoniButton {
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    implicitHeight: 27
                                    leftPadding: 6; rightPadding: 6
                                    font.pixelSize: 11
                                    text: modelData
                                    variant: page.preferences.eyeStyle === index ? "primary" : "subtle"
                                    onClicked: page.service.setDisplayModel("eye_style", index)
                                }
                            }
                        }
                    }

                    // Row 3: Tampilan & Ukuran Mata (replaces removed Outline Notch)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            Layout.preferredWidth: 92
                            text: "Ukuran Mata"
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: ["Kecil", "Normal", "Besar"]
                                delegate: PoniButton {
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    implicitHeight: 27
                                    leftPadding: 8; rightPadding: 8
                                    font.pixelSize: 11
                                    text: modelData
                                    enabled: page.preferences.showEyes
                                    variant: (page.preferences.eyeSize ?? 1) === index ? "primary" : "subtle"
                                    onClicked: page.service.setDisplayModel("eye_size", index)
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Interactive Live Capsule Preview (click to blink!)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        radius: 18
                        color: PoniTheme.bg
                        border.width: 1
                        border.color: previewArea.containsMouse ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
                        Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

                        MouseArea {
                            id: previewArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: previewEyes.triggerBlink()
                        }

                        PoniEyes {
                            id: previewEyes
                            anchors.centerIn: parent
                            showEyes: page.preferences.showEyes
                            playingAudio: false
                            styleIndex: page.preferences.eyeStyle
                            sizeIndex: page.preferences.eyeSize ?? 1
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !page.preferences.showEyes
                            text: "Mata dimatikan · aktifkan di tab Perilaku"
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: page.preferences.showEyes
                            text: "Klik untuk kedip"
                            color: PoniTheme.subtle
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                            opacity: previewArea.containsMouse ? 1 : 0.5
                            Behavior on opacity { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: PoniTheme.durationState } }
                        }
                    }
                }
            }

            // RIGHT CARD: 4 TEMA WARNA (Klasik, Terang, Gelap, Brutal)
            Rectangle {
                Layout.preferredWidth: 236
                Layout.fillHeight: true
                radius: PoniTheme.radiusMd
                color: PoniTheme.card
                border.width: 1
                border.color: PoniTheme.ghostBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: "TEMA WARNA"
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.7
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: PoniTheme.palettes
                            delegate: Button {
                                id: themeTile
                                required property var modelData
                                required property int index
                                readonly property bool active: page.preferences.theme === index
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                hoverEnabled: true
                                Accessible.name: "Tema " + modelData.name
                                onClicked: page.service.setTheme(index)
                                HoverHandler { cursorShape: Qt.PointingHandCursor }

                                background: Rectangle {
                                    radius: PoniTheme.radiusDefault
                                    color: themeTile.modelData.bg
                                    border.width: themeTile.active ? 2 : 1
                                    border.color: themeTile.active ? PoniTheme.emerald
                                        : themeTile.hovered ? PoniTheme.ghostBorderStrong
                                        : themeTile.modelData.cardHover
                                    scale: !PoniTheme.motionEnabled ? 1.0 : themeTile.down ? 0.96 : themeTile.hovered ? 1.02 : 1.0
                                    Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                                    Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                                }

                                contentItem: ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Row {
                                        Layout.alignment: Qt.AlignHCenter
                                        spacing: 4
                                        Rectangle { width: 10; height: 10; radius: 5; color: themeTile.modelData.accent }
                                        Rectangle { width: 10; height: 10; radius: 5; color: themeTile.modelData.sky }
                                        Rectangle { width: 10; height: 10; radius: 5; color: themeTile.modelData.amber }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: themeTile.modelData.name
                                        color: themeTile.modelData.text
                                        font.family: PoniTheme.fontBody
                                        font.pixelSize: 12
                                        font.weight: themeTile.active ? Font.Bold : Font.Medium
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // SECTION 1: PERILAKU & AKSESIBILITAS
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
                spacing: 8

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    uniformCellWidths: true
                    columnSpacing: 16
                    rowSpacing: 8

                    PoniToggle {
                        Layout.fillWidth: true
                        text: "Sembunyikan saat fullscreen"
                        checked: page.preferences.hideFullscreen
                        onToggled: page.service.hideFullscreen(checked)
                    }
                    PoniToggle {
                        Layout.fillWidth: true
                        text: "Notch lebih kecil"
                        checked: page.preferences.smallNotch
                        onToggled: page.service.setAppearance("small_notch", checked)
                    }
                    PoniToggle {
                        Layout.fillWidth: true
                        text: "Tampilkan mata saat idle"
                        checked: page.preferences.showEyes
                        onToggled: page.service.setAppearance("show_eyes", checked)
                    }
                    PoniToggle {
                        Layout.fillWidth: true
                        text: "Tampilkan baterai saat hover"
                        checked: page.preferences.showBattery
                        onToggled: page.service.setAppearance("show_battery", checked)
                    }
                    PoniToggle {
                        Layout.fillWidth: true
                        text: "Animasi transisi notch"
                        checked: page.preferences.animateNotch
                        onToggled: page.service.setAppearance("animate_notch", checked)
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: PoniTheme.ghostBorder }

                Text {
                    text: "Animasi otomatis menghormati preferensi Qt ReducedMotion & KDE AnimationDurationFactor."
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                }
            }
        }
    }
}
