pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: mediaView
    required property QtObject service
    required property var player
    required property string track
    required property string artist
    required property bool playing
    required property bool audioPlaying
    required property bool seekable
    property int fxMode: 0

    readonly property bool musicActive: playing || (audioPlaying && track !== "")

    function formatTime(us) {
        const seconds = Math.max(0, Math.floor((us || 0) / 1000000))
        return Math.floor(seconds / 60).toString().padStart(2, "0") + ":"
            + (seconds % 60).toString().padStart(2, "0")
    }

    // Clipped stage hosting the ambient animation strictly when music is playing
    Rectangle {
        anchors.fill: parent
        radius: PoniTheme.radiusMd
        color: PoniTheme.card
        border.width: 1
        border.color: mediaView.musicActive ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
        clip: true

        Behavior on border.color {
            enabled: PoniTheme.motionEnabled
            ColorAnimation { duration: 220 }
        }

        // Live Ambient Visualizer (Listrik / Kode / Hujan) — ONLY active while music runs!
        MediaVisualizer {
            objectName: "mediaVisualizer"
            anchors.fill: parent
            active: mediaView.musicActive
            mode: mediaView.fxMode
        }

        // Subtle readability scrim over visualizer so title, scrubber, and buttons stay razor-sharp
        Rectangle {
            anchors.fill: parent
            color: PoniTheme.bg
            opacity: mediaView.musicActive ? (PoniTheme.isLight ? 0.55 : 0.42) : 0
            Behavior on opacity {
                enabled: PoniTheme.motionEnabled
                NumberAnimation { duration: 280 }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Track Info Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 74
                    Layout.preferredHeight: 74
                    radius: PoniTheme.radiusMd
                    color: PoniTheme.cardElevated
                    border.width: 1
                    border.color: PoniTheme.ghostBorderStrong
                    clip: true

                    Item {
                        anchors.fill: parent
                        visible: cover.status !== Image.Ready

                        Rectangle {
                            anchors.fill: parent
                            radius: PoniTheme.radiusMd
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#1B2A4A" }
                                GradientStop { position: 1.0; color: "#0B4CA8" }
                            }
                        }
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: Qt.rgba(0.67, 0.78, 1.0, 0.25)
                                strokeWidth: 1.2
                                PathSvg { path: "M 0 14 H 74 M 0 26 H 74 M 0 38 H 74 M 0 50 H 74 M 0 62 H 74" }
                            }
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: PoniTheme.sky
                                strokeWidth: 2
                                PathAngleArc { centerX: 28; centerY: 44; radiusX: 19; radiusY: 19; startAngle: 0; sweepAngle: 360 }
                            }
                            ShapePath {
                                fillColor: "#2563EB"
                                strokeWidth: -1
                                PathAngleArc { centerX: 28; centerY: 44; radiusX: 11; radiusY: 11; startAngle: 0; sweepAngle: 360 }
                            }
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: Qt.rgba(1, 1, 1, 0.85)
                                strokeWidth: 2
                                PathSvg { path: "M 52 0 L 18 74" }
                            }
                        }
                    }

                    Image {
                        id: cover
                        anchors.fill: parent
                        source: mediaView.player?.artUrl || ""
                        sourceSize.width: 148
                        sourceSize.height: 148
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    // Status + Subtle FX Mode Switcher (Listrik | Kode | Hujan)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: mediaView.musicActive ? PoniTheme.emerald : PoniTheme.muted
                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        }
                        Text {
                            text: mediaView.musicActive ? "SEDANG DIPUTAR"
                                : mediaView.track ? "DIJEDA" : "TIDAK ADA MEDIA"
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                            color: mediaView.musicActive ? PoniTheme.emerald : PoniTheme.muted
                        }

                        Item { Layout.fillWidth: true }

                        // Compact Ambient FX Selector Pill
                        Rectangle {
                            Layout.preferredWidth: fxRow.implicitWidth + 6
                            Layout.preferredHeight: 22
                            radius: 11
                            color: Qt.rgba(PoniTheme.bg.r, PoniTheme.bg.g, PoniTheme.bg.b, 0.72)
                            border.width: 1
                            border.color: PoniTheme.ghostBorder

                            Row {
                                id: fxRow
                                anchors.centerIn: parent
                                spacing: 2

                                Repeater {
                                    model: ["Listrik", "Kode", "Hujan"]
                                    delegate: Button {
                                        id: fxBtn
                                        required property string modelData
                                        required property int index
                                        readonly property bool active: mediaView.fxMode === index
                                        implicitHeight: 18
                                        implicitWidth: fxTxt.implicitWidth + 12
                                        hoverEnabled: true
                                        onClicked: mediaView.service.setDisplayModel("media_fx", index)
                                        HoverHandler { cursorShape: Qt.PointingHandCursor }

                                        background: Rectangle {
                                            radius: 9
                                            color: fxBtn.active ? PoniTheme.cardElevated
                                                : fxBtn.hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                                            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                                        }
                                        contentItem: Text {
                                            id: fxTxt
                                            text: fxBtn.modelData
                                            color: fxBtn.active
                                                ? (fxBtn.index === 1 ? PoniTheme.emeraldBright : PoniTheme.isLight ? PoniTheme.sky : PoniTheme.skySoft)
                                                : fxBtn.hovered ? PoniTheme.text : PoniTheme.muted
                                            font.family: PoniTheme.fontBody
                                            font.pixelSize: 10
                                            font.weight: fxBtn.active ? Font.DemiBold : Font.Medium
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: mediaView.track || "Belum ada musik"
                        color: PoniTheme.text
                        font.family: PoniTheme.fontDisplay
                        font.pixelSize: 19
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: mediaView.artist || (mediaView.track ? "Pemutar media aktif" : "Putar lagu di aplikasi media untuk mulai")
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 12
                    }
                }
            }

            // Scrubber Bar Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: mediaView.formatTime(mediaView.player?.position ?? 0)
                    color: PoniTheme.text
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                PoniSlider {
                    id: timeline
                    Layout.fillWidth: true
                    Accessible.name: "Posisi lagu"
                    accentColor: PoniTheme.text
                    enabled: mediaView.seekable
                    live: false
                    to: mediaView.player?.length > 0 ? mediaView.player.length : 1
                    value: mediaView.player?.position ?? 0
                    onMoved: {
                        if (!pressed && mediaView.seekable)
                            mediaView.player.position = Math.round(value)
                    }
                    onPressedChanged: {
                        if (!pressed && mediaView.seekable)
                            mediaView.player.position = Math.round(from + position * (to - from))
                    }
                }

                Text {
                    text: "−" + mediaView.formatTime(Math.max(0, (mediaView.player?.length ?? 0) - (mediaView.player?.position ?? 0)))
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }

            // Playback Transport Controls Row
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: 24

                Item { Layout.fillWidth: true }

                Button {
                    id: prevBtn
                    implicitWidth: 36
                    implicitHeight: 36
                    padding: 0
                    hoverEnabled: true
                    enabled: !!mediaView.player?.canGoPrevious
                    Accessible.name: "Lagu sebelumnya"
                    onClicked: mediaView.player.Previous()
                    HoverHandler { cursorShape: prevBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                    background: Rectangle {
                        radius: 18
                        color: prevBtn.down ? PoniTheme.cardHover : prevBtn.hovered ? PoniTheme.cardElevated : "transparent"
                        border.width: prevBtn.visualFocus ? 2 : 0
                        border.color: PoniTheme.emerald
                        scale: !PoniTheme.motionEnabled || !prevBtn.enabled ? 1.0 : prevBtn.down ? 0.90 : prevBtn.hovered ? 1.06 : 1.0
                        Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                    contentItem: Item {
                        Shape {
                            anchors.centerIn: parent
                            width: 19; height: 19
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeWidth: -1
                                fillColor: prevBtn.enabled ? PoniTheme.text : PoniTheme.subtle
                                PathSvg { path: "M 3 5 H 5 V 14 H 3 Z M 15 5 L 7.5 9.5 L 15 14 Z" }
                            }
                        }
                    }
                }

                Button {
                    id: playBtn
                    implicitWidth: 42
                    implicitHeight: 42
                    padding: 0
                    hoverEnabled: true
                    enabled: mediaView.playing ? !!mediaView.player?.canPause : !!mediaView.player?.canPlay
                    Accessible.name: mediaView.playing ? "Jeda" : "Putar"
                    onClicked: mediaView.player.PlayPause()
                    HoverHandler { cursorShape: playBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                    background: Rectangle {
                        radius: 21
                        color: !playBtn.enabled ? PoniTheme.card
                            : playBtn.down ? PoniTheme.cardHover
                            : playBtn.hovered ? PoniTheme.cardHover : PoniTheme.cardElevated
                        border.width: playBtn.visualFocus ? 2 : 1
                        border.color: playBtn.visualFocus ? PoniTheme.emerald : PoniTheme.ghostBorderStrong
                        scale: !PoniTheme.motionEnabled || !playBtn.enabled ? 1.0 : playBtn.down ? 0.92 : playBtn.hovered ? 1.06 : 1.0
                        Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                    contentItem: Item {
                        Shape {
                            anchors.centerIn: parent
                            width: 20; height: 20
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeWidth: -1
                                fillColor: playBtn.enabled ? PoniTheme.text : PoniTheme.subtle
                                PathSvg {
                                    path: mediaView.playing
                                        ? "M 5.5 3.5 H 8.8 V 16.5 H 5.5 Z M 11.2 3.5 H 14.5 V 16.5 H 11.2 Z"
                                        : "M 6.5 3.5 L 16.5 10 L 6.5 16.5 Z"
                                }
                            }
                        }
                    }
                }

                Button {
                    id: nextBtn
                    implicitWidth: 36
                    implicitHeight: 36
                    padding: 0
                    hoverEnabled: true
                    enabled: !!mediaView.player?.canGoNext
                    Accessible.name: "Lagu berikutnya"
                    onClicked: mediaView.player.Next()
                    HoverHandler { cursorShape: nextBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                    background: Rectangle {
                        radius: 18
                        color: nextBtn.down ? PoniTheme.cardHover : nextBtn.hovered ? PoniTheme.cardElevated : "transparent"
                        border.width: nextBtn.visualFocus ? 2 : 0
                        border.color: PoniTheme.emerald
                        scale: !PoniTheme.motionEnabled || !nextBtn.enabled ? 1.0 : nextBtn.down ? 0.90 : nextBtn.hovered ? 1.06 : 1.0
                        Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                        Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                    contentItem: Item {
                        Shape {
                            anchors.centerIn: parent
                            width: 19; height: 19
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeWidth: -1
                                fillColor: nextBtn.enabled ? PoniTheme.text : PoniTheme.subtle
                                PathSvg { path: "M 4 5 L 11.5 9.5 L 4 14 Z M 14 5 H 16 V 14 H 14 Z" }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }
}
