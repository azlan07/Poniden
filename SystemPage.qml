pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes

ColumnLayout {
    id: page
    required property QtObject metrics
    required property bool monitoring
    readonly property var stats: metrics.view
    property bool ipCopied: false
    spacing: 9

    function rate(bytes) {
        return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + " MB/s"
                                : (bytes / 1024).toFixed(1) + " KB/s"
    }

    readonly property int uptimeMinutes: stats.uptime ?? 0
    readonly property int uptimeDays: Math.floor(uptimeMinutes / 1440)
    readonly property string uptimeText: (uptimeDays ? uptimeDays + "h " : "")
        + Math.floor(uptimeMinutes % 1440 / 60) + "j " + (uptimeMinutes % 60) + "m"

    onMonitoringChanged: { if (monitoring) metrics.resetSample() }

    Timer {
        interval: 1500
        running: page.monitoring
        repeat: true
        onTriggered: page.metrics.refresh()
    }

    Timer {
        id: copyReset
        interval: 1500
        onTriggered: page.ipCopied = false
    }

    // TOP SUB-HEADER: Live /proc & /sys · 1,5 dtk | Linux Kernel · Uptime
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        RowLayout {
            spacing: 6
            Rectangle { width: 6; height: 6; radius: 3; color: PoniTheme.emerald }
            Text {
                text: "Live /proc & /sys · 1,5 dtk"
                color: PoniTheme.emerald
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        Item { Layout.fillWidth: true }

        Text {
            text: "Linux " + (page.stats.kernel ?? "—") + " · Uptime " + page.uptimeText
            color: PoniTheme.muted
            font.family: PoniTheme.fontMono
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    // 4-COLUMN KPI GRID: CPU | RAM | DISK / | SUHU CPU
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 10

        // 1. CPU
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            radius: PoniTheme.radiusMd
            color: cpuHover.hovered ? PoniTheme.cardElevated : PoniTheme.card
            border.width: 1
            border.color: cpuHover.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
            HoverHandler { id: cpuHover }
            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                Text {
                    text: "CPU · " + (page.stats.threads ?? 0) + " Thread"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Text {
                    text: !page.stats.sampled ? "—" : (page.stats.cpu ?? 0) + "%"
                    color: PoniTheme.emerald
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }
                Item { Layout.fillHeight: true }
                PoniProgress {
                    Layout.fillWidth: true
                    implicitHeight: 5
                    to: 100
                    value: page.stats.cpu ?? 0
                    accentColor: PoniTheme.emerald
                }
            }
        }

        // 2. RAM
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            radius: PoniTheme.radiusMd
            color: ramHover.hovered ? PoniTheme.cardElevated : PoniTheme.card
            border.width: 1
            border.color: ramHover.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
            HoverHandler { id: ramHover }
            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                Text {
                    text: "RAM · GiB"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Text {
                    text: (page.stats.memory ?? 0) + "%"
                    color: PoniTheme.sky
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }
                Item { Layout.fillHeight: true }
                Text {
                    Layout.fillWidth: true
                    text: (page.stats.memoryUsed ?? 0).toFixed(1) + " / " + (page.stats.memoryTotal ?? 0).toFixed(1) + " GiB"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
                PoniProgress {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    to: 100
                    value: page.stats.memory ?? 0
                    accentColor: PoniTheme.sky
                }
            }
        }

        // 3. Disk /
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            radius: PoniTheme.radiusMd
            color: diskHover.hovered ? PoniTheme.cardElevated : PoniTheme.card
            border.width: 1
            border.color: diskHover.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
            HoverHandler { id: diskHover }
            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                Text {
                    text: "Disk /"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Text {
                    text: (page.stats.disk ?? 0) + "%"
                    color: PoniTheme.text
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }
                Item { Layout.fillHeight: true }
                Text {
                    Layout.fillWidth: true
                    text: (page.stats.diskFree ?? 0).toFixed(0) + " GiB kosong"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
                PoniProgress {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    to: 100
                    value: page.stats.disk ?? 0
                    accentColor: PoniTheme.text
                }
            }
        }

        // 4. Suhu CPU
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            radius: PoniTheme.radiusMd
            color: tempHover.hovered ? PoniTheme.cardElevated : PoniTheme.card
            border.width: 1
            border.color: tempHover.hovered ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
            HoverHandler { id: tempHover }
            Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                Text {
                    text: "Suhu CPU"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Text {
                    text: page.stats.temperature == null ? "—" : page.stats.temperature + "°C"
                    color: page.stats.temperature != null && page.stats.temperature >= 85 ? PoniTheme.crimson : PoniTheme.amber
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }
                Item { Layout.fillHeight: true }
                Text {
                    Layout.fillWidth: true
                    text: "hwmon · " + (page.stats.sensorName || "sensor")
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }
    }

    // BOTTOM CONNECTIVITY (WI-FI + IP + SPEED) & DEVICE CARD
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 62
        radius: PoniTheme.radiusDefault
        color: PoniTheme.card
        border.width: 1
        border.color: PoniTheme.ghostBorder

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 7
            anchors.bottomMargin: 7
            spacing: 5

            // Row 1: Wi-Fi SSID/Signal | Current IP (click to copy) | Download / Upload
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // Wi-Fi Badge
                RowLayout {
                    spacing: 6

                    Shape {
                        Layout.preferredWidth: 15
                        Layout.preferredHeight: 13
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: page.stats.wifiConnected ? PoniTheme.emerald : PoniTheme.subtle
                            strokeWidth: 1.5
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: "M 1.5 5 Q 7.5 0.5 13.5 5 M 3.8 7.8 Q 7.5 4.8 11.2 7.8" }
                        }
                        ShapePath {
                            strokeWidth: -1
                            fillColor: page.stats.wifiConnected ? PoniTheme.emerald : PoniTheme.subtle
                            PathAngleArc { centerX: 7.5; centerY: 11; radiusX: 1.6; radiusY: 1.6; startAngle: 0; sweepAngle: 360 }
                        }
                    }

                    Text {
                        objectName: "wifiStatusText"
                        Layout.maximumWidth: 170
                        text: (page.stats.wifiSsid || "Tidak terhubung")
                            + (page.stats.wifiSignal != null ? (" · " + page.stats.wifiSignal + "%") : "")
                        textFormat: Text.PlainText
                        color: page.stats.wifiConnected ? PoniTheme.text : PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: !!page.stats.wifiBand
                        text: page.stats.wifiBand || ""
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 10
                    }
                }

                // IP Badge (Click to Copy!)
                Rectangle {
                    objectName: "ipBadge"
                    Layout.preferredWidth: ipRow.implicitWidth + 14
                    Layout.preferredHeight: 21
                    radius: 10.5
                    color: page.ipCopied ? PoniTheme.emeraldTint
                        : ipArea.containsMouse ? PoniTheme.cardHover : PoniTheme.cardElevated
                    border.width: 1
                    border.color: page.ipCopied ? PoniTheme.emerald : PoniTheme.ghostBorder
                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

                    MouseArea {
                        id: ipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !!(page.stats.localIp)
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            page.metrics.copyText(page.stats.localIp)
                            page.ipCopied = true
                            copyReset.restart()
                        }
                    }

                    ToolTip.visible: ipArea.containsMouse && !!(page.stats.localIp)
                    ToolTip.text: "Klik untuk menyalin IP lokal"

                    Row {
                        id: ipRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            text: page.ipCopied ? "Tersalin" : "IP"
                            color: page.ipCopied ? PoniTheme.emerald : PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: page.stats.localIp || "—"
                            color: page.ipCopied ? PoniTheme.emeraldBright : PoniTheme.text
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Live Download / Upload Speed
                RowLayout {
                    spacing: 12
                    Text {
                        text: !page.stats.networkAvailable ? "Offline"
                            : !page.stats.sampled ? "↓ …"
                            : "↓ " + page.rate(page.stats.down)
                        color: PoniTheme.sky
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: !!page.stats.networkAvailable && !!page.stats.sampled
                        text: "↑ " + page.rate(page.stats.up)
                        color: PoniTheme.emerald
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: PoniTheme.ghostBorder }

            // Row 2: Device & Processor Info + Interface Name
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: page.metrics.deviceName + " · " + page.metrics.processorName
                    textFormat: Text.PlainText
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }

                Text {
                    visible: !!page.stats.wifiIface
                    text: page.stats.wifiIface || ""
                    color: PoniTheme.subtle
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 10
                }
            }
        }
    }
}
