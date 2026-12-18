pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes
import "HijriCalendar.js" as Hijri

RowLayout {
    id: page
    required property QtObject service
    required property var activity
    required property var tasks
    required property date now

    spacing: 12

    property bool composerOpen: false
    property int editIndex: -1
    property bool manageMode: false
    // Calendar modes: 0 = Perbandingan (M⇄H), 1 = Hijriah (H), 2 = Masehi (M)
    property int calMode: 0
    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth() // 0..11

    readonly property var todayHijri: Hijri.gregorianToHijri(now.getFullYear(), now.getMonth() + 1, now.getDate())
    property int viewHYear: todayHijri.year
    property int viewHMonth: todayHijri.month // 1..12

    // Selected date for live Masehi ⇄ Hijriah comparison readout
    property int selectedGYear: now.getFullYear()
    property int selectedGMonth: now.getMonth() + 1
    property int selectedGDay: now.getDate()
    readonly property var selectedHijri: Hijri.gregorianToHijri(selectedGYear, selectedGMonth, selectedGDay)
    readonly property string comparisonText: Hijri.formatGregShort({
        year: selectedGYear, month: selectedGMonth, day: selectedGDay
    }) + "  ⇄  " + Hijri.formatHijri(selectedHijri)

    readonly property int totalCount: tasks ? tasks.length : 0
    readonly property int completedCount: tasks ? tasks.reduce((c, t) => c + (t.done ? 1 : 0), 0) : 0

    readonly property var taskDayMap: {
        const map = {}
        const list = page.tasks || []
        for (let i = 0; i < list.length; ++i) {
            const t = list[i]
            if (t.dueDay) {
                if (!map[t.dueDay])
                    map[t.dueDay] = { pending: false, done: false }
                if (t.done) map[t.dueDay].done = true
                else map[t.dueDay].pending = true
            }
        }
        return map
    }

    readonly property string calendarTitle: calMode === 1
        ? (Hijri.HIJRI_MONTHS[viewHMonth - 1] + " " + viewHYear + " H")
        : new Date(viewYear, viewMonth, 1).toLocaleString(Qt.locale("id_ID"), "MMM yyyy")

    readonly property string calendarSubtitle: calMode === 1
        ? Hijri.gregorianSpanForHijriMonth(viewHYear, viewHMonth)
        : Hijri.hijriSpanForGregorianMonth(viewYear, viewMonth)

    readonly property var calendarCells: {
        const cells = []
        const todayY = page.now.getFullYear()
        const todayM = page.now.getMonth() + 1
        const todayD = page.now.getDate()
        const map = page.taskDayMap

        if (page.calMode === 1) {
            // Pure Hijriah month grid
            const startJdn = Hijri.hijriToJdn(page.viewHYear, page.viewHMonth, 1)
            const gFirst = Hijri.jdnToGregorian(startJdn)
            const firstDow = new Date(gFirst.year, gFirst.month - 1, gFirst.day).getDay()
            const gridStartJdn = startJdn - firstDow
            const cellCount = Math.max(35, Math.ceil((firstDow + Hijri.hijriMonthLength(page.viewHYear, page.viewHMonth)) / 7) * 7)
            for (let i = 0; i < cellCount; ++i) {
                const jd = gridStartJdn + i
                const h = Hijri.jdnToHijri(jd)
                const g = Hijri.jdnToGregorian(jd)
                const inMonth = h.month === page.viewHMonth && h.year === page.viewHYear
                const isToday = g.year === todayY && g.month === todayM && g.day === todayD
                const isSel = g.year === page.selectedGYear && g.month === page.selectedGMonth && g.day === page.selectedGDay
                const iso = g.year + "-" + String(g.month).padStart(2, "0") + "-" + String(g.day).padStart(2, "0")
                const m = map[iso]
                cells.push({
                    primaryDay: h.day,
                    secondaryDay: g.day,
                    gYear: g.year, gMonth: g.month, gDay: g.day,
                    inMonth: inMonth,
                    isToday: isToday,
                    isSelected: isSel,
                    hasPending: !!m?.pending,
                    hasDone: !!m?.done
                })
            }
            return cells
        }

        // Gregorian or M⇄H Comparison month grid
        const first = new Date(page.viewYear, page.viewMonth, 1)
        const startOffset = first.getDay()
        const startDate = new Date(page.viewYear, page.viewMonth, 1 - startOffset)
        const monthDays = new Date(page.viewYear, page.viewMonth + 1, 0).getDate()
        const cellCount = Math.max(35, Math.ceil((startOffset + monthDays) / 7) * 7)
        for (let i = 0; i < cellCount; ++i) {
            const cur = new Date(startDate.getFullYear(), startDate.getMonth(), startDate.getDate() + i)
            const gy = cur.getFullYear()
            const gm = cur.getMonth() + 1
            const gd = cur.getDate()
            const h = Hijri.gregorianToHijri(gy, gm, gd)
            const inMonth = cur.getMonth() === page.viewMonth
            const isToday = gy === todayY && gm === todayM && gd === todayD
            const isSel = gy === page.selectedGYear && gm === page.selectedGMonth && gd === page.selectedGDay
            const iso = gy + "-" + String(gm).padStart(2, "0") + "-" + String(gd).padStart(2, "0")
            const m = map[iso]
            cells.push({
                primaryDay: gd,
                secondaryDay: h.day,
                gYear: gy, gMonth: gm, gDay: gd,
                inMonth: inMonth,
                isToday: isToday,
                isSelected: isSel,
                hasPending: !!m?.pending,
                hasDone: !!m?.done
            })
        }
        return cells
    }

    function openAddComposer() {
        editIndex = -1
        taskTitleInput.text = ""
        taskDueInput.text = ""
        manageMode = false
        composerOpen = true
        Qt.callLater(() => taskTitleInput.forceActiveFocus())
    }

    function openEditComposer(task) {
        editIndex = task.index
        taskTitleInput.text = task.title
        taskDueInput.text = ""
        composerOpen = true
        Qt.callLater(() => taskTitleInput.forceActiveFocus())
    }

    function submitComposer() {
        if (!saveTaskBtn.enabled) return
        let ok = false
        if (editIndex >= 0)
            ok = service.updateTask(editIndex, taskTitleInput.text, taskDueInput.text)
        else
            ok = service.addTask(taskTitleInput.text, taskDueInput.text)
        if (ok) {
            taskTitleInput.clear()
            taskDueInput.clear()
            editIndex = -1
            composerOpen = false
        }
    }

    function shiftMonth(delta) {
        if (calMode === 1) {
            let m = viewHMonth + delta
            let y = viewHYear
            if (m < 1) { m = 12; y -= 1 }
            else if (m > 12) { m = 1; y += 1 }
            viewHMonth = m
            viewHYear = y
        } else {
            const d = new Date(viewYear, viewMonth + delta, 1)
            viewYear = d.getFullYear()
            viewMonth = d.getMonth()
        }
    }

    // COLUMN 1: METRIC COUNTER + PILL ACTIONS
    ColumnLayout {
        Layout.preferredWidth: 168
        Layout.maximumWidth: 172
        Layout.fillWidth: false
        Layout.fillHeight: true
        spacing: 14

        Item { Layout.fillHeight: true }

        ColumnLayout {
            spacing: 4

            RowLayout {
                spacing: 10

                Text {
                    text: page.completedCount + "/" + page.totalCount
                    color: PoniTheme.text
                    font.family: PoniTheme.fontDisplay
                    font.pixelSize: 36
                    font.weight: Font.Bold
                }

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 16
                    color: PoniTheme.emeraldTint
                    border.width: 1
                    border.color: Qt.rgba(0.13, 0.77, 0.37, 0.35)

                    Shape {
                        anchors.centerIn: parent
                        width: 15; height: 15
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: PoniTheme.emerald
                            strokeWidth: 1.6
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            PathSvg { path: "M 2.5 4.5 H 12.5 V 12.5 H 2.5 Z M 2.5 7.5 H 12.5 M 5 2 V 4.5 M 10 2 V 4.5" }
                        }
                    }
                }
            }

            Text {
                text: "Tugas Selesai"
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 12
            }
        }

        RowLayout {
            spacing: 6

            PoniButton {
                objectName: "addTaskToggle"
                text: "+ Tambah"
                variant: page.composerOpen && page.editIndex < 0 ? "primary" : "subtle"
                implicitHeight: 30
                leftPadding: 10; rightPadding: 10
                onClicked: {
                    if (page.composerOpen && page.editIndex < 0)
                        page.composerOpen = false
                    else
                        page.openAddComposer()
                }
            }

            PoniButton {
                objectName: "editTaskToggle"
                text: page.manageMode ? "Selesai" : "Edit"
                variant: page.manageMode ? "primary" : "subtle"
                implicitHeight: 30
                leftPadding: 10; rightPadding: 10
                enabled: page.totalCount > 0 || page.manageMode
                onClicked: {
                    page.composerOpen = false
                    page.manageMode = !page.manageMode
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    // COLUMN 2: INTERACTIVE TASK LIST CARD OR INLINE COMPOSER
    Rectangle {
        Layout.fillWidth: true
        Layout.minimumWidth: 220
        Layout.preferredWidth: 256
        Layout.fillHeight: true
        radius: PoniTheme.radiusMd
        color: PoniTheme.card
        border.width: 1
        border.color: PoniTheme.ghostBorder

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            visible: page.composerOpen

            Text {
                text: page.editIndex >= 0 ? "Edit tugas" : "Tambah tugas baru"
                color: PoniTheme.text
                font.family: PoniTheme.fontDisplay
                font.pixelSize: 14
                font.weight: Font.Bold
            }

            TextField {
                id: taskTitleInput
                objectName: "taskTitle"
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                leftPadding: 12; rightPadding: 12
                placeholderText: "Nama tugas…"
                Accessible.name: "Tugas baru"
                maximumLength: 160
                selectByMouse: true
                color: PoniTheme.text
                placeholderTextColor: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 13
                background: Rectangle {
                    radius: PoniTheme.radiusDefault
                    color: PoniTheme.cardElevated
                    border.color: taskTitleInput.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorder
                    border.width: taskTitleInput.activeFocus ? 2 : 1
                }
                onAccepted: page.submitComposer()
            }

            TextField {
                id: taskDueInput
                objectName: "taskDue"
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                leftPadding: 12; rightPadding: 12
                placeholderText: page.editIndex >= 0 ? "Ubah pengingat (menit, ops.)" : "Pengingat (menit, ops. 1–10080)"
                Accessible.name: "Pengingat dalam menit, opsional"
                maximumLength: 5
                inputMethodHints: Qt.ImhDigitsOnly
                validator: RegularExpressionValidator { regularExpression: /^[0-9]{0,5}$/ }
                color: PoniTheme.text
                placeholderTextColor: PoniTheme.muted
                font.family: PoniTheme.fontMono
                font.pixelSize: 12
                background: Rectangle {
                    radius: PoniTheme.radiusDefault
                    color: PoniTheme.cardElevated
                    border.color: taskDueInput.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorder
                    border.width: taskDueInput.activeFocus ? 2 : 1
                }
                onAccepted: page.submitComposer()
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                PoniButton {
                    text: "Batal"
                    variant: "ghost"
                    implicitHeight: 30
                    onClicked: { page.composerOpen = false; page.editIndex = -1 }
                }
                PoniButton {
                    id: saveTaskBtn
                    objectName: "addTask"
                    text: page.editIndex >= 0 ? "Simpan" : "Tambah"
                    variant: "primary"
                    implicitHeight: 30
                    enabled: taskTitleInput.text.trim().length > 0
                        && (!taskDueInput.text || (taskDueInput.acceptableInput
                            && Number(taskDueInput.text) >= 1 && Number(taskDueInput.text) <= 10080))
                    onClicked: page.submitComposer()
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 6
            visible: !page.composerOpen && page.totalCount === 0

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Daftar tugas kosong"
                color: PoniTheme.text
                font.family: PoniTheme.fontBody
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Tekan + Tambah untuk mulai mencatat."
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
            }
        }

        ListView {
            id: taskList
            anchors.fill: parent
            anchors.margins: 8
            visible: !page.composerOpen && page.totalCount > 0
            clip: true
            spacing: 4
            model: page.tasks
            ScrollBar.vertical: ScrollBar {}

            delegate: Rectangle {
                id: row
                required property var modelData
                width: taskList.width - 4
                height: modelData.when !== "" ? 46 : 38
                radius: PoniTheme.radiusDefault
                color: modelData.done ? PoniTheme.emeraldTint
                    : rowOver.hovered ? PoniTheme.cardElevated : "transparent"
                scale: PoniTheme.motionEnabled && rowHover.pressed ? 0.985 : 1.0

                Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: PoniTheme.durationState } }
                Behavior on scale { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                // Stays true over child buttons, unlike MouseArea.containsMouse.
                HoverHandler { id: rowOver }

                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (page.manageMode)
                            page.openEditComposer(row.modelData)
                        else
                            page.service.markTask(row.modelData.index, !row.modelData.done)
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 10

                    Item {
                        objectName: "taskDone"
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18

                        Rectangle {
                            anchors.fill: parent
                            radius: 9
                            color: row.modelData.done ? PoniTheme.sky : "transparent"
                            border.width: row.modelData.done ? 0 : 2
                            border.color: row.modelData.when !== "" ? PoniTheme.amber : PoniTheme.muted
                        }

                        Shape {
                            anchors.centerIn: parent
                            width: 12; height: 12
                            visible: row.modelData.done
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: PoniTheme.bg
                                strokeWidth: 2
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 2.5 6.2 L 5 8.8 L 9.8 3.5" }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.strikeout: row.modelData.done
                            color: row.modelData.done ? PoniTheme.muted : PoniTheme.text
                        }
                        Text {
                            visible: row.modelData.when !== ""
                            text: row.modelData.when
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 10
                        }
                    }

                    PoniButton {
                        objectName: "deleteTask"
                        visible: page.manageMode || rowOver.hovered
                        variant: page.manageMode ? "danger" : "ghost"
                        circular: true
                        implicitHeight: 24
                        iconSize: 12
                        icon.source: "icons/x.svg"
                        Accessible.name: "Hapus " + row.modelData.title
                        ToolTip.visible: hovered
                        ToolTip.text: "Hapus tugas"
                        onClicked: page.service.removeTask(row.modelData.index)
                    }
                }
            }
        }
    }

    // COLUMN 3: HIJRIAH + MASEHI COMPARISON CALENDAR
    ColumnLayout {
        Layout.preferredWidth: 248
        Layout.maximumWidth: 252
        Layout.fillWidth: false
        Layout.fillHeight: true
        spacing: 4

        // Header Row: Month Title + Prev/Next + Mode Toggle (M⇄H | H | M)
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: page.calendarTitle
                    color: PoniTheme.text
                    font.family: PoniTheme.fontDisplay
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: page.calendarSubtitle
                    color: page.calMode === 1 ? PoniTheme.sky : PoniTheme.emerald
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            Row {
                spacing: 1
                PoniButton {
                    variant: "ghost"
                    circular: true
                    implicitHeight: 20
                    text: "‹"
                    font.pixelSize: 13
                    Accessible.name: "Bulan sebelumnya"
                    onClicked: page.shiftMonth(-1)
                }
                PoniButton {
                    variant: "ghost"
                    circular: true
                    implicitHeight: 20
                    text: "›"
                    font.pixelSize: 13
                    Accessible.name: "Bulan berikutnya"
                    onClicked: page.shiftMonth(1)
                }
            }

            // Segmented Pill: M⇄H | H | M
            Rectangle {
                Layout.preferredWidth: modeRow.implicitWidth + 6
                Layout.preferredHeight: 22
                radius: 11
                color: PoniTheme.card
                border.width: 1
                border.color: PoniTheme.ghostBorder

                Row {
                    id: modeRow
                    anchors.centerIn: parent
                    spacing: 1

                    Repeater {
                        model: ["M⇄H", "H", "M"]
                        delegate: Button {
                            id: modeBtn
                            required property string modelData
                            required property int index
                            readonly property bool active: page.calMode === index
                            implicitHeight: 16
                            implicitWidth: modeTxt.implicitWidth + 10
                            hoverEnabled: true
                            onClicked: page.calMode = index
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            background: Rectangle {
                                radius: 8
                                color: modeBtn.active ? PoniTheme.cardElevated : "transparent"
                            }
                            contentItem: Text {
                                id: modeTxt
                                text: modeBtn.modelData
                                color: modeBtn.active ? PoniTheme.emerald : PoniTheme.muted
                                font.family: PoniTheme.fontBody
                                font.pixelSize: 10
                                font.weight: modeBtn.active ? Font.Bold : Font.Medium
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }
            }
        }

        // Weekday Headers
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            uniformCellWidths: true

            Repeater {
                model: ["M", "S", "S", "R", "K", "J", "S"]
                delegate: Text {
                    required property string modelData
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }
        }

        // Interactive Dual/Single Calendar Grid (click any date to compare Masehi ⇄ Hijriah!)
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            uniformCellWidths: true
            rowSpacing: 1

            Repeater {
                model: page.calendarCells
                delegate: Rectangle {
                    id: dayCell
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 24
                    radius: 8
                    color: modelData.isToday ? PoniTheme.emerald
                        : modelData.isSelected ? PoniTheme.cardElevated
                        : cellHover.containsMouse ? PoniTheme.card : "transparent"
                    border.width: modelData.isSelected && !modelData.isToday ? 1 : 0
                    border.color: PoniTheme.emerald

                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: 100 } }

                    MouseArea {
                        id: cellHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            page.selectedGYear = dayCell.modelData.gYear
                            page.selectedGMonth = dayCell.modelData.gMonth
                            page.selectedGDay = dayCell.modelData.gDay
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: -1

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dayCell.modelData.primaryDay
                            color: dayCell.modelData.isToday ? PoniTheme.accentText
                                : dayCell.modelData.inMonth ? PoniTheme.text : PoniTheme.subtle
                            font.family: PoniTheme.fontBody
                            font.pixelSize: page.calMode === 0 ? 10 : 11
                            font.weight: dayCell.modelData.isToday || dayCell.modelData.isSelected ? Font.Bold : Font.Medium
                        }

                        // Secondary Hijriah/Masehi numeral in Comparison mode (M⇄H)
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: page.calMode === 0
                            text: dayCell.modelData.secondaryDay
                            color: dayCell.modelData.isToday ? PoniTheme.accentText
                                : dayCell.modelData.inMonth ? PoniTheme.emerald : PoniTheme.subtle
                            opacity: dayCell.modelData.isToday ? 0.85 : 0.9
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 8
                            font.weight: Font.Medium
                        }
                    }

                    // Event dots (top-right corner in dual mode so they never crowd numerals)
                    Row {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 2
                        spacing: 1.5
                        visible: dayCell.modelData.hasDone || dayCell.modelData.hasPending

                        Rectangle {
                            visible: dayCell.modelData.hasDone
                            width: 3; height: 3; radius: 1.5
                            color: PoniTheme.sky
                        }
                        Rectangle {
                            visible: dayCell.modelData.hasPending
                            width: 3; height: 3; radius: 1.5
                            color: PoniTheme.amber
                        }
                    }
                }
            }
        }

        // Live Masehi ⇄ Hijriah Comparison Readout Pill
        Rectangle {
            objectName: "hijriComparisonBar"
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            radius: 12
            color: PoniTheme.card
            border.width: 1
            border.color: PoniTheme.ghostBorder

            Text {
                anchors.centerIn: parent
                width: parent.width - 14
                horizontalAlignment: Text.AlignHCenter
                text: page.comparisonText
                color: PoniTheme.text
                font.family: PoniTheme.fontMono
                font.pixelSize: 10
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }
}
