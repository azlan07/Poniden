pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: page
    required property QtObject service
    property string selected: ""
    property bool loading: false
    spacing: 10

    function select(noteId, content) {
        loading = true
        selected = noteId
        editor.text = content
        editor.cursorPosition = content.length
        loading = false
    }

    Dialog {
        id: confirm
        anchors.centerIn: page
        modal: true
        padding: 16
        background: Rectangle {
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.crimson
        }
        header: Text {
            text: "Hapus catatan ini?"
            color: PoniTheme.text
            font.family: PoniTheme.fontDisplay
            font.pixelSize: 15
            font.weight: Font.Bold
            leftPadding: 16
            topPadding: 14
        }
        contentItem: Text {
            text: "Catatan yang dihapus tidak bisa dikembalikan."
            color: PoniTheme.muted
            font.family: PoniTheme.fontBody
            font.pixelSize: 12
        }
        footer: RowLayout {
            spacing: 8
            Item { Layout.fillWidth: true }
            PoniButton {
                text: "Batal"
                variant: "subtle"
                onClicked: confirm.reject()
            }
            PoniButton {
                text: "Hapus"
                variant: "danger"
                onClicked: confirm.accept()
            }
        }
        onAccepted: {
            const noteId = page.selected
            page.select("", "")
            page.service.removeNote(noteId)
        }
    }

    // TOP HEADER ROW (Workroom 09: Tersimpan otomatis + Catatan Baru + Delete)
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: page.selected !== "" ? "Tersimpan otomatis" : "Plain text · Auto-sort"
            color: page.selected !== "" ? PoniTheme.emerald : PoniTheme.muted
            font.family: PoniTheme.fontBody
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Item { Layout.fillWidth: true }

        PoniButton {
            text: "+ Catatan Baru"
            variant: "subtle"
            implicitHeight: 28
            onClicked: {
                page.select(page.service.newNote(), "")
                editor.forceActiveFocus()
            }
        }

        PoniButton {
            variant: "danger"
            circular: true
            implicitHeight: 28
            iconSize: 13
            icon.source: "icons/x.svg"
            enabled: page.selected !== ""
            ToolTip.visible: hovered
            ToolTip.text: "Hapus catatan"
            Accessible.name: "Hapus catatan terpilih"
            onClicked: confirm.open()
        }
    }

    // MAIN 12-COLUMN SPLIT: SIDEBAR LIST (5) + AUTO-SAVE EDITOR (7)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12

        // Sidebar List (Sorted Newest Top, 2px left emerald accent bar on active)
        Rectangle {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            Text {
                anchors.centerIn: parent
                visible: page.service.notes.length === 0
                text: "Belum ada catatan"
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 12
            }

            ListView {
                id: noteList
                anchors.fill: parent
                anchors.margins: 8
                visible: page.service.notes.length > 0
                clip: true
                spacing: 4
                model: page.service.notes
                ScrollBar.vertical: ScrollBar {}

                delegate: Rectangle {
                    id: noteRow
                    required property var modelData
                    readonly property bool isCurrent: modelData.id === page.selected
                    width: noteList.width - 4
                    height: 44
                    radius: PoniTheme.radiusDefault
                    color: isCurrent ? PoniTheme.cardElevated
                        : noteHover.containsMouse ? Qt.rgba(PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, 0.04)
                        : "transparent"

                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

                    // 2px Left Emerald Accent Bar on Active Note (Workroom 09)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 7
                        anchors.bottomMargin: 7
                        width: 3
                        radius: 1.5
                        color: PoniTheme.emerald
                        opacity: noteRow.isCurrent ? 1 : 0
                        Behavior on opacity { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: PoniTheme.durationState } }
                    }

                    MouseArea {
                        id: noteHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.select(noteRow.modelData.id, page.service.noteText(noteRow.modelData.id))
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        anchors.topMargin: 6
                        anchors.bottomMargin: 6
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: noteRow.modelData.title
                            textFormat: Text.PlainText
                            color: noteRow.isCurrent ? PoniTheme.text : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: noteRow.isCurrent ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: (noteRow.modelData.lines || 0) + " baris"
                            color: PoniTheme.subtle
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }

        // Plain-Text Auto-Save Editor Card
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: editor.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorderStrong

            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    TextArea {
                        id: editor
                        enabled: page.selected !== ""
                        placeholderText: enabled ? "Tulis catatan… (baris pertama menjadi judul)" : "Pilih catatan di kiri atau klik + Catatan Baru"
                        Accessible.name: "Isi catatan"
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        color: PoniTheme.text
                        placeholderTextColor: PoniTheme.muted
                        selectionColor: PoniTheme.accent
                        selectedTextColor: PoniTheme.accentText
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 13
                        background: null
                        onTextChanged: {
                            if (!page.loading && page.selected)
                                page.service.saveNote(page.selected, text)
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: PoniTheme.ghostBorder
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Baris pertama = judul otomatis"
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: page.selected !== "" ? "Auto-saved" : "Siap"
                        color: page.selected !== "" ? PoniTheme.emerald : PoniTheme.subtle
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
