pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Shapes

ColumnLayout {
    id: page
    required property QtObject service
    required property var files
    spacing: 10

    FileDialog {
        id: chooser
        title: "Pilih file untuk Shelf"
        fileMode: FileDialog.OpenFiles
        onAccepted: page.service.addFiles(selectedFiles.map(url => url.toString()))
    }

    // TOP ROW (Workroom 07: count + Tambah File + Bersihkan)
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: page.files.length + " referensi lokal"
            color: PoniTheme.muted
            font.family: PoniTheme.fontBody
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Item { Layout.fillWidth: true }

        PoniButton {
            text: "+ Tambah File"
            variant: "subtle"
            implicitHeight: 28
            onClicked: chooser.open()
        }

        PoniButton {
            property bool armed: false
            text: armed ? "Yakin kosongkan?" : "Bersihkan"
            variant: armed ? "danger" : "ghost"
            implicitHeight: 28
            enabled: page.files.length > 0
            onClicked: {
                if (armed) page.service.clearFiles()
                armed = !armed
            }
            Timer { running: parent.armed; interval: 3000; onTriggered: parent.armed = false }
        }
    }

    // EMPTY DROP ZONE STATE
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: page.files.length === 0
        radius: PoniTheme.radiusMd
        color: PoniTheme.card
        border.width: 1
        border.color: PoniTheme.ghostBorder

        Column {
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 40; height: 40; radius: 20
                color: PoniTheme.cardElevated
                border.width: 1
                border.color: PoniTheme.ghostBorderStrong
                ColorImage {
                    anchors.centerIn: parent
                    source: "icons/folder-open.svg"
                    sourceSize: Qt.size(18, 18)
                    color: PoniTheme.sky
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Seret file atau folder langsung ke notch"
                color: PoniTheme.text
                font.family: PoniTheme.fontBody
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Zero-copy referensi lokal · Klik untuk buka atau tarik ke aplikasi lain."
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
            }
        }
    }

    // 3-COLUMN FILE CARD GRID (Workroom 07)
    GridView {
        id: fileGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: page.files.length > 0
        clip: true
        cellWidth: Math.floor(width / 3)
        cellHeight: 96
        model: page.files
        ScrollBar.vertical: ScrollBar {}

        delegate: Item {
            id: cell
            required property var modelData
            width: fileGrid.cellWidth
            height: fileGrid.cellHeight

            Rectangle {
                id: card
                anchors.fill: parent
                anchors.margins: 4
                radius: PoniTheme.radiusMd
                color: cardOver.hovered && cell.modelData.exists ? PoniTheme.cardElevated : PoniTheme.card
                border.width: 1
                border.color: !cell.modelData.exists ? PoniTheme.crimson
                    : cardOver.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
                scale: PoniTheme.motionEnabled && cardArea.pressed && cell.modelData.exists ? 0.97 : 1.0

                Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                HoverHandler { id: cardOver }

                PoniTap {
                    id: cardArea
                    Accessible.name: "Buka " + cell.modelData.name
                    radius: card.radius
                    anchors.fill: parent
                    enabled: cell.modelData.exists
                    onClicked: page.service.openFile(cell.modelData.url)
                }

                DragHandler {
                    target: null
                    enabled: cell.modelData.exists
                    onActiveChanged: {
                        if (active)
                            Qt.callLater(page.service.dragFile, card, cell.modelData.url)
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ColorImage {
                            source: "icons/folder-open.svg"
                            sourceSize: Qt.size(18, 18)
                            color: !cell.modelData.exists ? PoniTheme.crimsonSoft
                                : cell.modelData.isDir ? PoniTheme.emerald : PoniTheme.sky
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: !cell.modelData.exists
                            text: "Hilang"
                            color: PoniTheme.crimsonSoft
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        // Subtle drag grip or hover remove button
                        PoniButton {
                            visible: cardOver.hovered || !cell.modelData.exists
                            variant: !cell.modelData.exists ? "danger" : "ghost"
                            circular: true
                            implicitHeight: 22
                            iconSize: 11
                            icon.source: "icons/x.svg"
                            Accessible.name: "Keluarkan " + cell.modelData.name + " dari Shelf"
                            onClicked: page.service.removeFile(cell.modelData.url)
                        }
                    }

                    Item { Layout.fillHeight: true }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: cell.modelData.name
                            textFormat: Text.PlainText
                            color: cell.modelData.exists ? PoniTheme.text : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.strikeout: !cell.modelData.exists
                            elide: Text.ElideMiddle
                        }

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: cell.modelData.exists
                                ? ((cell.modelData.parentDir || "") + (cell.modelData.sizeLabel ? " · " + cell.modelData.sizeLabel : ""))
                                : "File dipindah/dihapus"
                            color: cell.modelData.exists ? PoniTheme.muted : PoniTheme.crimsonSoft
                            font.family: cell.modelData.exists ? PoniTheme.fontMono : PoniTheme.fontBody
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }
}
