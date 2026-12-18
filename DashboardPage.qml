pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts
import QtQuick.Shapes

StackLayout {
    id: home
    required property QtObject dashboard
    required property QtObject metrics
    required property var activity
    required property var tasks
    required property date now
    signal openTodo()

    readonly property var location: dashboard.view
    readonly property var stats: metrics.view
    readonly property var search: dashboard.citySearch
    readonly property int layoutMode: activity.homeLayout ?? 0 // 0=Ringkas, 1=2 Kartu, 2=Cuaca Utama
    readonly property bool weatherHero: layoutMode === 2
    readonly property bool twoCards: layoutMode === 1
    currentIndex: 0

    readonly property var weekDays: {
        const d = new Date(home.now.getFullYear(), home.now.getMonth(), home.now.getDate())
        const dow = (d.getDay() + 6) % 7
        const monday = new Date(d.getFullYear(), d.getMonth(), d.getDate() - dow)
        const taskMap = {}
        const list = home.tasks || []
        for (let i = 0; i < list.length; ++i) {
            const t = list[i]
            if (t.dueDay) {
                if (!taskMap[t.dueDay])
                    taskMap[t.dueDay] = { pending: false, done: false }
                if (t.done) taskMap[t.dueDay].done = true
                else taskMap[t.dueDay].pending = true
            }
        }
        const out = []
        const labels = ["S", "S", "R", "K", "J", "S", "M"]
        for (let i = 0; i < 7; ++i) {
            const cur = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + i)
            const iso = cur.getFullYear() + "-"
                + String(cur.getMonth() + 1).padStart(2, "0") + "-"
                + String(cur.getDate()).padStart(2, "0")
            const isToday = cur.getFullYear() === d.getFullYear()
                && cur.getMonth() === d.getMonth()
                && cur.getDate() === d.getDate()
            const marks = taskMap[iso] || null
            out.push({
                label: labels[i],
                day: cur.getDate(),
                isToday: isToday,
                dotColor: marks
                    ? (marks.pending ? PoniTheme.amber : PoniTheme.sky)
                    : (isToday && (home.activity.tasksTotal || 0) > 0 ? PoniTheme.emerald : "transparent")
            })
        }
        return out
    }

    readonly property int activeTaskCount: Math.max(0, (activity.tasksTotal || 0) - (activity.tasksDone || 0))
    readonly property string nextTaskSummary: {
        const list = home.tasks || []
        for (let i = 0; i < list.length; ++i) {
            if (!list[i].done)
                return list[i].when ? ("Berikutnya: " + list[i].title + " · " + list[i].dueTime)
                    : ("Berikutnya: " + list[i].title)
        }
        return (home.activity.tasksTotal || 0) > 0 ? "Semua tugas selesai" : "Klik untuk tambah tugas"
    }

    Component.onCompleted: {
        dashboard.open(activity.city)
        metrics.refresh()
    }
    Component.onDestruction: dashboard?.cancelSearch()

    function openSearch() {
        cityQuery.clear()
        currentIndex = 1
        dashboard.searchCities("")
        Qt.callLater(() => cityQuery.forceActiveFocus())
    }

    function back() {
        currentIndex = 0
        dashboard.cancelSearch()
        cityButton.forceActiveFocus()
    }

    function chooseCity(index) {
        if (dashboard.selectSearchResult(index)) {
            currentIndex = 0
            cityButton.forceActiveFocus()
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: home.visible && home.currentIndex === 0
        onTriggered: home.dashboard.refresh()
    }

    // VIEW 0: WIDGETS HUB (Supports 3 layouts: 0=Ringkas, 1=2 Kartu, 2=Cuaca Utama)
    GridLayout {
        columns: home.weatherHero ? 1 : 2
        columnSpacing: 12
        rowSpacing: 10

        // CARD 1: SKY-GRADIENT WEATHER TILE (Always crisp high-contrast white on deep blue)
        Rectangle {
            objectName: "homeWeather"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: home.weatherHero ? 148 : 1
            radius: PoniTheme.radiusMd
            border.width: 1
            border.color: weatherHover.hovered ? Qt.rgba(0.67, 0.78, 1.0, 0.35) : PoniTheme.ghostBorder
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#141418" }
                GradientStop { position: 0.62; color: "#11244A" }
                GradientStop { position: 1.0; color: "#0B4CA8" }
            }

            HoverHandler { id: weatherHover }
            Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: home.weatherHero ? 14 : 16
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: home.now.toLocaleString(Qt.locale("id_ID"), "MMM d")
                            color: "#FAFAFA"
                            font.family: PoniTheme.fontDisplay
                            font.pixelSize: 20
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: home.location.city + (home.location.approximate ? " · IP" : "")
                            textFormat: Text.PlainText
                            color: "#AAC7FF"
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                    }

                    // Inline City & IP Pills
                    RowLayout {
                        spacing: 5
                        visible: home.weatherHero

                        PoniButton {
                            text: "Pilih kota"
                            implicitHeight: 26
                            leftPadding: 10; rightPadding: 10
                            font.pixelSize: 11
                            onClicked: home.openSearch()
                        }
                        PoniButton {
                            implicitHeight: 26
                            circular: true
                            iconSize: 13
                            icon.source: "icons/map-pin.svg"
                            Accessible.name: "Deteksi perkiraan lokasi lewat IP"
                            ToolTip.visible: hovered
                            ToolTip.text: "Deteksi kota lewat IP (ipapi.co)"
                            enabled: !home.location.locating
                            onClicked: home.dashboard.detect()
                        }
                    }

                    // Dynamic Weather Vector Glyph
                    Item {
                        id: glyph
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 44
                        readonly property int code: home.location.weatherCode ?? -1
                        readonly property bool isClear: code === 0
                        readonly property bool isRainy: (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || code >= 95

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            antialiasing: true

                            ShapePath {
                                strokeWidth: -1
                                fillColor: "#FF9F0A"
                                PathAngleArc {
                                    centerX: glyph.isClear ? 24 : 20
                                    centerY: glyph.isClear ? 20 : 16
                                    radiusX: glyph.isClear ? 11 : 8
                                    radiusY: glyph.isClear ? 11 : 8
                                    startAngle: 0; sweepAngle: 360
                                }
                            }
                            ShapePath {
                                strokeWidth: -1
                                fillColor: glyph.isClear ? "transparent" : "#F3F4F6"
                                PathSvg { path: "M 17 33 H 34 A 7 7 0 0 0 35.4 19.14 A 9 9 0 0 0 18 21 A 6 6 0 0 0 17 33 Z" }
                            }
                            ShapePath {
                                strokeWidth: 2
                                strokeColor: glyph.isRainy ? "#AAC7FF" : "transparent"
                                capStyle: ShapePath.RoundCap
                                fillColor: "transparent"
                                PathSvg { path: "M 18 37 L 16 41 M 25 37 L 23 41 M 32 37 L 30 41" }
                            }
                        }
                    }
                }

                // Inline City & IP Pills (non-hero layouts)
                RowLayout {
                    spacing: 6
                    visible: !home.weatherHero

                    PoniButton {
                        id: cityButton
                        objectName: "citySearchButton"
                        text: "Pilih kota"
                        implicitHeight: 26
                        leftPadding: 10; rightPadding: 10
                        font.pixelSize: 11
                        onClicked: home.openSearch()
                    }
                    PoniButton {
                        implicitHeight: 26
                        circular: true
                        iconSize: 13
                        icon.source: "icons/map-pin.svg"
                        Accessible.name: "Deteksi perkiraan lokasi lewat IP"
                        ToolTip.visible: hovered
                        ToolTip.text: "Deteksi kota lewat IP (ipapi.co)"
                        enabled: !home.location.locating
                        onClicked: home.dashboard.detect()
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: home.now.toLocaleString(Qt.locale("id_ID"), "dddd")
                            color: "#FAFAFA"
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.fillWidth: true
                            text: home.location.locationStatus || home.location.weatherStatus || home.location.condition || "Cuaca belum tersedia"
                            color: "#AAC7FF"
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignRight | Qt.AlignBottom
                        spacing: 1

                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: home.location.temperature == null ? "—°" : home.location.temperature + "°"
                            color: "#FAFAFA"
                            font.family: PoniTheme.fontDisplay
                            font.pixelSize: home.weatherHero ? 36 : 30
                            font.weight: Font.Bold
                        }
                        Text {
                            Layout.alignment: Qt.AlignRight
                            visible: home.location.tempHigh != null && home.location.tempLow != null
                            text: "H " + (home.location.tempHigh ?? "—") + "°  L " + (home.location.tempLow ?? "—") + "°"
                            color: "#AAC7FF"
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }

        // CARD 2: THIS WEEK + TASK SUMMARY + DEVICE SUMMARY (adapts smoothly across all 3 layouts)
        Rectangle {
            objectName: "homeDevice"
            Layout.fillWidth: true
            Layout.fillHeight: !home.weatherHero
            Layout.preferredWidth: 1
            Layout.preferredHeight: home.weatherHero ? 68 : 1
            radius: PoniTheme.radiusMd
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            // Compact horizontal bar when Weather Hero layout is active
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 14
                visible: home.weatherHero

                Rectangle {
                    Layout.preferredHeight: 48
                    Layout.preferredWidth: heroTaskRow.implicitWidth + 16
                    radius: PoniTheme.radiusDefault
                    color: heroTaskArea.containsMouse ? PoniTheme.cardElevated : "transparent"
                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }

                    MouseArea {
                        id: heroTaskArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: home.openTodo()
                    }

                    RowLayout {
                        id: heroTaskRow
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 10
                        Rectangle { width: 8; height: 8; radius: 4; color: PoniTheme.emerald }
                        ColumnLayout {
                            spacing: 1
                            Text {
                                text: home.activeTaskCount > 0 ? home.activeTaskCount + " tugas aktif" : "Semua tugas selesai"
                                color: PoniTheme.text
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.maximumWidth: 230
                                text: home.nextTaskSummary
                                textFormat: Text.PlainText
                                color: PoniTheme.muted
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle { Layout.fillHeight: true; Layout.topMargin: 14; Layout.bottomMargin: 14; Layout.preferredWidth: 1; color: PoniTheme.ghostBorder }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    ColorImage {
                        source: "icons/laptop-minimal.svg"
                        sourceSize: Qt.size(16, 16)
                        color: PoniTheme.muted
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: home.metrics.deviceName
                            textFormat: Text.PlainText
                            color: PoniTheme.text
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            text: (home.stats.memoryTotal ?? 0).toFixed(0) + "G RAM · "
                                + (home.stats.diskFree ?? 0).toFixed(0) + "G kosong"
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // Full card layout for Ringkas (0) and 2 Kartu (1)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10
                visible: !home.weatherHero

                // THIS WEEK 7-day strip (hidden only in 2 Kartu device-focus mode? Keep it compact or show Device Specs in 2 Kartu!)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: !home.twoCards

                    Text {
                        text: "MINGGU INI"
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 7
                        uniformCellWidths: true
                        rowSpacing: 4

                        Repeater {
                            model: home.weekDays
                            delegate: Text {
                                required property var modelData
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.label
                                color: PoniTheme.muted
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        Repeater {
                            model: home.weekDays
                            delegate: Column {
                                required property var modelData
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 3

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 24; height: 24; radius: 12
                                    color: modelData.isToday ? PoniTheme.sky : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.day
                                        color: modelData.isToday ? "#FAFAFA" : PoniTheme.text
                                        font.family: PoniTheme.fontBody
                                        font.pixelSize: 12
                                        font.weight: modelData.isToday ? Font.Bold : Font.Medium
                                    }
                                }
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 4; height: 4; radius: 2
                                    color: modelData.dotColor
                                }
                            }
                        }
                    }
                }

                // Expanded Device Specs Header (visible in 2 Kartu layout)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: home.twoCards

                    Text {
                        text: "PERANGKAT"
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }
                    Text {
                        Layout.fillWidth: true
                        text: home.metrics.deviceName
                        textFormat: Text.PlainText
                        color: PoniTheme.text
                        font.family: PoniTheme.fontDisplay
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: home.metrics.processorName
                        textFormat: Text.PlainText
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                // Interactive Today Task Summary Pill
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: PoniTheme.radiusDefault
                    color: taskSummaryArea.containsMouse ? PoniTheme.cardElevated : Qt.rgba(PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, 0.03)
                    border.width: 1
                    border.color: taskSummaryArea.containsMouse ? PoniTheme.ghostBorderStrong : PoniTheme.ghostBorder
                    scale: PoniTheme.motionEnabled && taskSummaryArea.pressed ? 0.985 : 1.0

                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                    Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                    Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 90 } }

                    MouseArea {
                        id: taskSummaryArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: home.openTodo()
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        Rectangle { width: 8; height: 8; radius: 4; color: PoniTheme.emerald }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: home.activeTaskCount > 0
                                    ? home.activeTaskCount + " tugas aktif"
                                    : (home.activity.tasksTotal > 0 ? "Semua tugas selesai" : "Belum ada tugas")
                                color: PoniTheme.text
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: home.nextTaskSummary
                                textFormat: Text.PlainText
                                color: PoniTheme.muted
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: PoniTheme.ghostBorder }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColorImage {
                        source: "icons/laptop-minimal.svg"
                        sourceSize: Qt.size(15, 15)
                        color: PoniTheme.muted
                    }
                    Text {
                        Layout.fillWidth: true
                        text: home.twoCards ? ((home.stats.memoryTotal ?? 0).toFixed(1) + " GiB RAM") : home.metrics.deviceName
                        textFormat: Text.PlainText
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        text: home.twoCards
                            ? ((home.stats.diskFree ?? 0).toFixed(1) + " GiB disk kosong")
                            : ((home.stats.memoryTotal ?? 0).toFixed(0) + "G RAM · " + (home.stats.diskFree ?? 0).toFixed(0) + "G kosong")
                        color: PoniTheme.subtle
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // VIEW 1: CITY SEARCH SUB-VIEW
    ColumnLayout {
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Pilih kota cuaca"
                color: PoniTheme.text
                font.family: PoniTheme.fontDisplay
                font.pixelSize: 16
                font.weight: Font.Bold
                Accessible.role: Accessible.Heading
            }
            Item { Layout.fillWidth: true }
            PoniButton {
                text: "Kembali"
                variant: "subtle"
                implicitHeight: 28
                onClicked: home.back()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: cityQuery
                objectName: "cityQuery"
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                leftPadding: 14; rightPadding: 14
                placeholderText: "Cari nama kota (Open-Meteo)…"
                Accessible.name: "Nama kota"
                maximumLength: 80
                selectByMouse: true
                color: PoniTheme.text
                placeholderTextColor: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 13
                background: Rectangle {
                    radius: 17
                    color: PoniTheme.card
                    border.color: cityQuery.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorderStrong
                    border.width: cityQuery.activeFocus ? 2 : 1
                    Behavior on border.color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                }
                onAccepted: { if (searchButton.enabled) home.dashboard.searchCities(text) }
                // Keep the window's Escape shortcut from closing the whole panel.
                Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
                Keys.onDownPressed: { if (results.count > 0) results.forceActiveFocus() }
                Keys.onEscapePressed: home.back()
            }

            PoniButton {
                id: searchButton
                objectName: "submitCitySearch"
                text: "Cari"
                variant: "primary"
                implicitHeight: 34
                enabled: cityQuery.text.trim().length >= 2
                onClicked: home.dashboard.searchCities(cityQuery.text)
            }
        }

        Text {
            Layout.fillWidth: true
            text: home.search.status
            visible: text !== ""
            color: PoniTheme.muted
            font.family: PoniTheme.fontBody
            font.pixelSize: 11
            Accessible.role: Accessible.StaticText
        }

        ListView {
            id: results
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: home.search.results
            keyNavigationEnabled: true
            Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
            Keys.onReturnPressed: home.chooseCity(currentIndex)
            Keys.onEnterPressed: home.chooseCity(currentIndex)
            Keys.onEscapePressed: home.back()
            ScrollBar.vertical: ScrollBar {}

            delegate: ItemDelegate {
                id: option
                objectName: "citySearchResult"
                required property var modelData
                required property int index
                width: results.width - 8
                height: 36
                leftPadding: 14; rightPadding: 14
                highlighted: ListView.isCurrentItem && results.activeFocus
                Accessible.name: modelData.city + " " + modelData.region
                onClicked: home.chooseCity(index)
                HoverHandler { cursorShape: Qt.PointingHandCursor }

                contentItem: RowLayout {
                    spacing: 10
                    Text {
                        Layout.fillWidth: true
                        text: option.modelData.city
                        textFormat: Text.PlainText
                        color: PoniTheme.text
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.maximumWidth: results.width / 2
                        text: option.modelData.region
                        textFormat: Text.PlainText
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
                background: Rectangle {
                    radius: PoniTheme.radiusDefault
                    color: option.down || option.highlighted ? PoniTheme.cardHover
                        : option.hovered ? PoniTheme.cardElevated : PoniTheme.card
                    border.color: option.highlighted ? PoniTheme.emerald : PoniTheme.ghostBorder
                    border.width: option.highlighted ? 1.5 : 1
                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                }
            }
        }
    }
}
