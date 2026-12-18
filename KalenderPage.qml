pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "HijriCalendar.js" as Hijri
import "HariBesar.js" as Days

RowLayout {
    id: page
    required property QtObject service
    required property date now
    spacing: 14

    // Composer for the user's own marks; empty start means closed.
    property string draftStart: ""
    property string draftEnd: ""
    property int draftKind: 0 // 0 = kegiatan (date range), 1 = acara (one day, reminder)
    readonly property bool composing: draftStart !== ""
    readonly property var marks: service.marks

    function marksOn(iso) {
        return marks.filter(m => m.start <= iso && iso <= m.end)
    }

    function shortDate(iso) {
        const p = iso.split("-")
        return Hijri.formatGregShort({ year: +p[0], month: +p[1], day: +p[2] })
    }

    function markLabel(mark) {
        // The year is written once when both ends share it.
        const first = mark.start.slice(0, 4) === mark.end.slice(0, 4) ? shortDate(mark.start).replace(/ \d{4}$/, "") : shortDate(mark.start)
        const range = mark.start === mark.end ? shortDate(mark.start) : first + " – " + shortDate(mark.end)
        const days = Math.round((new Date(mark.start) - new Date(Days.iso(todayG))) / 86400000)
        const when = Days.iso(todayG) > mark.end ? "lewat"
            : days > 0 ? days + " hari lagi" : "hari ini"
        return range + (mark.time ? " · " + mark.time : "") + " · " + kindName(mark.kind) + " · " + when
    }

    function kindName(kind) {
        return kind === "kegiatan" ? "Kegiatan" : kind === "acara" ? "Acara" : kind
    }

    function addDays(iso, days) {
        const p = iso.split("-")
        return Days.iso(Hijri.jdnToGregorian(Hijri.gregorianToJdn(+p[0], +p[1], +p[2]) + days))
    }

    // Stepper on the composer's "Dari" (start) or "Sampai" date; the range never turns inside out.
    function stepDraft(start, days) {
        if (start) {
            draftStart = addDays(draftStart, days)
            if (draftKind === 1 || draftEnd < draftStart) draftEnd = draftStart
        } else {
            const next = addDays(draftEnd, days)
            if (next >= draftStart) draftEnd = next
        }
        const p = (start ? draftStart : draftEnd).split("-")
        selected = start ? draftStart : draftEnd
        viewYear = +p[0]
        viewMonth = +p[1] - 1
    }

    function openComposer() {
        draftStart = selected
        draftEnd = selected
        draftKind = 0
        markTitle.text = ""
        markTime.text = "08:00"
        tab = 0
        Qt.callLater(() => markTitle.forceActiveFocus())
    }

    function pick(iso) {
        selected = iso
        tab = 0
        if (!composing) return
        if (draftKind === 0 && iso >= draftStart) draftEnd = iso
        else { draftStart = iso; draftEnd = iso }
    }

    function saveMark() {
        if (service.addMark(draftStart, draftEnd, markTitle.text, draftKind === 0 ? "kegiatan" : "acara", markTime.text))
            draftStart = ""
    }

    property bool hijriMode: false
    property int tab: 0 // 0 = this month, 1 = Islamic days, 2 = guide
    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth() // 0..11
    property int viewHYear: today.year
    property int viewHMonth: today.month
    property string selected: Days.iso(todayG)
    property string openEvent: ""

    readonly property var todayG: ({ year: now.getFullYear(), month: now.getMonth() + 1, day: now.getDate() })
    readonly property var today: Hijri.gregorianToHijri(todayG.year, todayG.month, todayG.day)

    readonly property var cells: {
        const list = []
        const first = hijriMode ? Hijri.hijriToJdn(viewHYear, viewHMonth, 1)
                                : Hijri.gregorianToJdn(viewYear, viewMonth + 1, 1)
        const length = hijriMode ? Hijri.hijriMonthLength(viewHYear, viewHMonth)
                                 : new Date(viewYear, viewMonth + 1, 0).getDate()
        const offset = (first + 1) % 7 // Sunday = 0
        const count = Math.ceil((offset + length) / 7) * 7
        for (let i = 0; i < count; ++i) {
            const jd = first - offset + i
            const g = Hijri.jdnToGregorian(jd)
            const h = Hijri.jdnToHijri(jd)
            const key = Days.iso(g)
            const holiday = Days.HOLIDAYS[key]
            list.push({
                iso: key, g: g, h: h,
                inMonth: i >= offset && i < offset + length,
                sunday: i % 7 === 0,
                holiday: !!holiday && !holiday.cuti,
                cuti: !!holiday && holiday.cuti,
                islamic: Days.eventsOn(h).length > 0,
                events: Days.dayEvents(g),
                myActivity: marksOn(key).some(m => m.kind === "kegiatan"),
                myEvent: marksOn(key).some(m => m.kind === "acara")
            })
        }
        return list
    }

    readonly property var monthRows: {
        const rows = []
        const inMonth = cells.filter(c => c.inMonth)
        for (const mark of marks) {
            if (mark.start <= inMonth[inMonth.length - 1].iso && mark.end >= inMonth[0].iso)
                rows.push({ iso: mark.start, label: markLabel(mark), name: mark.title, kind: mark.kind, markId: mark.id })
        }
        for (const cell of cells) {
            if (!cell.inMonth) continue
            for (const event of cell.events)
                rows.push({ iso: cell.iso, label: Hijri.formatGregShort(cell.g) + " · " + event.kind, name: event.name, kind: event.kind, markId: "" })
        }
        return rows
    }

    readonly property var selectedDate: {
        const parts = selected.split("-")
        return { year: +parts[0], month: +parts[1], day: +parts[2] }
    }
    readonly property var selectedHijri: Hijri.gregorianToHijri(selectedDate.year, selectedDate.month, selectedDate.day)
    readonly property string selectedSource: Hijri.monthSource(selectedHijri.year, selectedHijri.month)

    function kindColor(kind) {
        return kind === "Libur nasional" ? PoniTheme.crimsonSoft
            : kind === "Cuti bersama" ? PoniTheme.amber
            : kind === "kegiatan" || kind === "acara" ? PoniTheme.sky : PoniTheme.emerald
    }

    function shiftMonth(delta) {
        if (hijriMode) {
            const n = viewHYear * 12 + viewHMonth - 1 + delta
            viewHYear = Math.floor(n / 12)
            viewHMonth = n % 12 + 1
        } else {
            const d = new Date(viewYear, viewMonth + delta, 1)
            viewYear = d.getFullYear()
            viewMonth = d.getMonth()
        }
    }

    function show(g) {
        const h = Hijri.gregorianToHijri(g.year, g.month, g.day)
        selected = Days.iso(g)
        viewYear = g.year
        viewMonth = g.month - 1
        viewHYear = h.year
        viewHMonth = h.month
    }

    // LEFT: month grid
    ColumnLayout {
        Layout.preferredWidth: 360
        Layout.maximumWidth: 360
        Layout.fillHeight: true
        spacing: 3

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                Layout.fillWidth: true
                text: page.hijriMode
                    ? Hijri.HIJRI_MONTHS[page.viewHMonth - 1] + " " + page.viewHYear
                    : new Date(page.viewYear, page.viewMonth, 1).toLocaleString(Qt.locale("id_ID"), "MMMM yyyy")
                color: PoniTheme.text
                font.family: PoniTheme.fontDisplay
                font.pixelSize: 13
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            PoniButton {
                variant: "ghost"; circular: true; implicitHeight: 26
                text: "‹"; font.pixelSize: 15
                Accessible.name: "Bulan sebelumnya"
                onClicked: page.shiftMonth(-1)
            }
            PoniButton {
                implicitHeight: 24
                text: "Hari ini"
                onClicked: page.show(page.todayG)
            }
            PoniButton {
                variant: "ghost"; circular: true; implicitHeight: 26
                text: "›"; font.pixelSize: 15
                Accessible.name: "Bulan berikutnya"
                onClicked: page.shiftMonth(1)
            }
            PoniSegmented {
                options: ["Masehi", "Hijriah"]
                current: page.hijriMode ? 1 : 0
                onPicked: index => {
                    page.hijriMode = index === 1
                    page.show(page.selectedDate)
                }
            }
        }

        Row {
            Layout.fillWidth: true
            Repeater {
                model: ["Min", "Sen", "Sel", "Rab", "Kam", "Jum", "Sab"]
                delegate: Text {
                    required property string modelData
                    required property int index
                    width: 360 / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: index === 0 ? PoniTheme.crimsonSoft : PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            uniformCellWidths: true
            uniformCellHeights: true
            columnSpacing: 2
            rowSpacing: 2

            Repeater {
                model: page.cells
                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    readonly property bool isToday: modelData.iso === Days.iso(page.todayG)
                    readonly property bool isSelected: modelData.iso === page.selected
                    readonly property color ink: isToday ? PoniTheme.accentText
                        : !modelData.inMonth ? PoniTheme.subtle
                        : modelData.holiday || modelData.sunday ? PoniTheme.crimsonSoft
                        : modelData.cuti ? PoniTheme.amber
                        : modelData.myActivity ? PoniTheme.sky : PoniTheme.text
                    readonly property bool inDraft: page.composing && modelData.iso >= page.draftStart && modelData.iso <= page.draftEnd
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: isToday ? PoniTheme.accent
                        : !modelData.inMonth ? "transparent"
                        : inDraft ? Qt.alpha(PoniTheme.sky, 0.4)
                        : modelData.myActivity ? Qt.alpha(PoniTheme.sky, 0.28)
                        : modelData.holiday ? PoniTheme.crimsonTint
                        : tap.hovered ? PoniTheme.cardElevated : PoniTheme.card
                    border.width: isSelected ? 2 : 0
                    border.color: isToday ? PoniTheme.text : PoniTheme.emerald

                    Row {
                        anchors.centerIn: parent
                        spacing: 3
                        Text {
                            text: page.hijriMode ? cell.modelData.h.day : cell.modelData.g.day
                            color: cell.ink
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.baseline: parent.children[0].baseline
                            text: page.hijriMode ? cell.modelData.g.day : cell.modelData.h.day
                            color: cell.isToday ? PoniTheme.accentText : PoniTheme.muted
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 10
                        }
                    }
                    Rectangle {
                        visible: cell.modelData.islamic
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 3
                        width: 5; height: 5; radius: 2.5
                        color: cell.isToday ? PoniTheme.accentText : PoniTheme.emerald
                    }
                    // Own event: blue bar along the bottom.
                    Rectangle {
                        visible: cell.modelData.myEvent
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        width: 14; height: 3; radius: 1.5
                        color: cell.isToday ? PoniTheme.accentText : PoniTheme.sky
                    }
                    PoniTap {
                        id: tap
                        anchors.fill: parent
                        radius: cell.radius
                        Accessible.name: Hijri.formatGregShort(cell.modelData.g) + ", " + Hijri.formatHijri(cell.modelData.h)
                            + cell.modelData.events.map(e => ", " + e.name).join("")
                            + page.marksOn(cell.modelData.iso).map(m => ", " + m.title).join("")
                        onClicked: page.pick(cell.modelData.iso)
                    }
                }
            }
        }
    }

    // RIGHT: selected date, events, Islamic days, explanation
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 5

        PoniSegmented {
            Layout.alignment: Qt.AlignHCenter
            options: ["Bulan ini", "Hari besar Islam", "Penjelasan"]
            current: page.tab
            onPicked: index => page.tab = index
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: selectedColumn.implicitHeight + 10
            visible: page.tab === 0 && !page.composing
            radius: PoniTheme.radiusDefault
            color: PoniTheme.cardElevated
            Column {
                id: selectedColumn
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                width: parent.width - 92
                Text {
                    width: parent.width
                    text: Hijri.formatGregShort(page.selectedDate) + " ⇄ " + Hijri.formatHijri(page.selectedHijri)
                    color: PoniTheme.text
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: page.selectedSource ? "Tanggal Hijriah: " + page.selectedSource : "Tanggal Hijriah: perkiraan (hisab)"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 10
                }
                Repeater {
                    model: page.marksOn(page.selected)
                        .map(m => ({ kind: m.kind, name: m.title + (m.time ? " · " + m.time : "") }))
                        .concat(Days.dayEvents(page.selectedDate))
                    delegate: Text {
                        required property var modelData
                        width: selectedColumn.width
                        text: page.kindName(modelData.kind) + ": " + modelData.name
                        color: page.kindColor(modelData.kind)
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
            PoniButton {
                objectName: "addMark"
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 26
                text: "+ Tandai"
                variant: "primary"
                onClicked: page.openComposer()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: page.tab === 0 && page.composing
            spacing: 6

            PoniSegmented {
                options: ["Kegiatan", "Acara + pengingat"]
                current: page.draftKind
                onPicked: index => {
                    page.draftKind = index
                    if (index === 1) page.draftEnd = page.draftStart
                }
            }
            RowLayout {
                spacing: 2
                Repeater {
                    model: page.draftKind === 0 ? ["Dari", "Sampai"] : ["Tanggal"]
                    delegate: RowLayout {
                        id: dateField
                        required property string modelData
                        required property int index
                        readonly property string value: index === 0 ? page.draftStart : page.draftEnd
                        spacing: 2
                        Text {
                            Layout.leftMargin: dateField.index ? 8 : 0
                            text: dateField.modelData
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                        }
                        PoniButton {
                            circular: true; implicitHeight: 24
                            text: "‹"; Accessible.name: dateField.modelData + " mundur satu hari"
                            autoRepeat: true
                            onClicked: page.stepDraft(dateField.index === 0, -1)
                        }
                        Text {
                            Layout.preferredWidth: 46
                            horizontalAlignment: Text.AlignHCenter
                            text: dateField.value ? page.shortDate(dateField.value).replace(/ \d{4}$/, "") : ""
                            color: PoniTheme.text
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                        PoniButton {
                            circular: true; implicitHeight: 24
                            text: "›"; Accessible.name: dateField.modelData + " maju satu hari"
                            autoRepeat: true
                            onClicked: page.stepDraft(dateField.index === 0, 1)
                        }
                    }
                }
            }
            TextField {
                id: markTitle
                objectName: "markTitle"
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                leftPadding: 10
                placeholderText: page.draftKind === 0 ? "Isi kegiatan, mis. KKN di desa" : "Nama acara, mis. Rapat"
                Accessible.name: page.draftKind === 0 ? "Isi kegiatan" : "Nama acara"
                maximumLength: 80
                selectByMouse: true
                color: PoniTheme.text
                placeholderTextColor: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 12
                background: Rectangle {
                    radius: PoniTheme.radiusDefault
                    color: PoniTheme.cardElevated
                    border.width: markTitle.activeFocus ? 2 : 1
                    border.color: markTitle.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorder
                }
                onAccepted: page.saveMark()
            }
            RowLayout {
                visible: page.draftKind === 1
                spacing: 8
                Text {
                    text: "Ingatkan jam"
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 11
                }
                TextField {
                    id: markTime
                    objectName: "markTime"
                    Layout.preferredWidth: 76
                    horizontalAlignment: TextInput.AlignHCenter
                    Layout.preferredHeight: 30
                    onActiveFocusChanged: { if (activeFocus) selectAll() }
                    placeholderText: "HH:MM"
                    Accessible.name: "Jam pengingat"
                    maximumLength: 5
                    validator: RegularExpressionValidator {
                        regularExpression: /^([01]?[0-9]|2[0-3])?(:[0-5]?[0-9]?)?$/
                    }
                    color: PoniTheme.text
                    placeholderTextColor: PoniTheme.muted
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 12
                    background: Rectangle {
                        radius: PoniTheme.radiusDefault
                        color: PoniTheme.cardElevated
                        border.width: markTime.activeFocus ? 2 : 1
                        border.color: markTime.activeFocus ? PoniTheme.emerald : PoniTheme.ghostBorder
                    }
                    onAccepted: page.saveMark()
                }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                PoniButton {
                    text: "Batal"
                    variant: "ghost"
                    implicitHeight: 28
                    onClicked: page.draftStart = ""
                }
                PoniButton {
                    objectName: "saveMark"
                    text: "Simpan"
                    variant: "primary"
                    implicitHeight: 28
                    enabled: markTitle.text.trim() !== "" && (page.draftKind === 0
                        || markTime.text === "" || /^([01]?[0-9]|2[0-3]):[0-5][0-9]$/.test(markTime.text))
                    onClicked: page.saveMark()
                }
            }
        }

        ListView {
            id: monthList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: page.tab === 0 && !page.composing
            clip: true
            spacing: 2
            model: page.monthRows
            ScrollBar.vertical: ScrollBar {}
            delegate: Item {
                id: monthRow
                required property var modelData
                width: monthList.width - 8
                height: 30
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: monthRow.modelData.markId !== "" ? 56 : 0
                    spacing: 8
                    Rectangle { implicitWidth: 4; implicitHeight: 20; radius: 2; color: page.kindColor(monthRow.modelData.kind) }
                    Column {
                        Layout.fillWidth: true
                        Text {
                            width: parent.width
                            text: monthRow.modelData.name
                            color: PoniTheme.text
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: monthRow.modelData.label
                            color: PoniTheme.muted
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 10
                        }
                    }
                }
                PoniTap {
                    anchors.fill: parent
                    radius: 8
                    Accessible.name: monthRow.modelData.name + ", " + monthRow.modelData.label
                    onClicked: page.selected = monthRow.modelData.iso
                }
                PoniButton {
                    property bool armed: false
                    objectName: "removeMark"
                    visible: monthRow.modelData.markId !== ""
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 24
                    circular: !armed
                    variant: armed ? "danger" : "ghost"
                    text: armed ? "Hapus?" : ""
                    iconSize: 11
                    icon.source: armed ? "" : "icons/x.svg"
                    Accessible.name: (armed ? "Konfirmasi hapus " : "Hapus ") + monthRow.modelData.name
                    onClicked: {
                        if (armed) page.service.removeMark(monthRow.modelData.markId)
                        else armed = true
                    }
                    Timer { running: parent.armed; interval: 3000; onTriggered: parent.armed = false }
                }
            }
            Text {
                anchors.centerIn: parent
                width: parent.width - 16
                visible: monthList.count === 0
                text: "Tidak ada libur, hari besar, atau acara di bulan ini."
                color: PoniTheme.muted
                font.family: PoniTheme.fontBody
                font.pixelSize: 11
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Text {
            Layout.fillWidth: true
            visible: page.tab === 0 && Days.YEARS.indexOf(page.selectedDate.year) < 0
            text: "Data libur resmi hanya tersedia untuk " + Days.YEARS.join(" dan ") + "."
            color: PoniTheme.amber
            font.family: PoniTheme.fontBody
            font.pixelSize: 10
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: page.tab === 1
            PoniButton {
                variant: "ghost"; circular: true; implicitHeight: 24
                text: "‹"; Accessible.name: "Tahun Hijriah sebelumnya"
                onClicked: page.viewHYear -= 1
            }
            Text {
                text: page.viewHYear + " H"
                color: PoniTheme.text
                font.family: PoniTheme.fontDisplay
                font.pixelSize: 12
                font.weight: Font.Bold
            }
            PoniButton {
                variant: "ghost"; circular: true; implicitHeight: 24
                text: "›"; Accessible.name: "Tahun Hijriah berikutnya"
                onClicked: page.viewHYear += 1
            }
        }

        ListView {
            id: islamicList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: page.tab === 1
            clip: true
            spacing: 3
            model: Days.islamicYear(page.viewHYear)
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                id: islamicRow
                required property var modelData
                readonly property bool open: page.openEvent === modelData.name
                width: islamicList.width - 8
                height: body.implicitHeight + 8
                radius: 8
                color: open ? PoniTheme.cardElevated : PoniTheme.card
                Column {
                    id: body
                    x: 8; y: 4
                    width: parent.width - 16
                    Text {
                        width: parent.width
                        text: islamicRow.modelData.name
                        color: PoniTheme.text
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: islamicRow.modelData.hijri + " · " + Hijri.formatGregShort(islamicRow.modelData.date)
                            + " · " + (islamicRow.modelData.source || "perkiraan")
                        color: PoniTheme.muted
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        visible: islamicRow.open
                        text: islamicRow.modelData.info
                        color: PoniTheme.text
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
                PoniTap {
                    anchors.fill: parent
                    radius: 8
                    Accessible.name: islamicRow.modelData.name + ", " + islamicRow.modelData.hijri
                    onClicked: {
                        const opening = !islamicRow.open
                        page.openEvent = opening ? islamicRow.modelData.name : ""
                        if (opening) {
                            const g = islamicRow.modelData.date
                            page.selected = islamicRow.modelData.iso
                            page.viewYear = g.year
                            page.viewMonth = g.month - 1
                            page.viewHMonth = Hijri.gregorianToHijri(g.year, g.month, g.day).month
                        }
                    }
                }
            }
        }

        Flickable {
            id: guide
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: page.tab === 2
            clip: true
            contentHeight: guideColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            Keys.onUpPressed: contentY = Math.max(0, contentY - 40)
            Keys.onDownPressed: contentY = Math.max(0, Math.min(contentHeight - height, contentY + 40))
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
            Column {
                id: guideColumn
                width: guide.width - 14
                spacing: 9
                Repeater {
                    model: Days.GUIDE
                    delegate: Column {
                        id: section
                        required property var modelData
                        width: guideColumn.width
                        spacing: 2
                        Text {
                            width: parent.width
                            text: section.modelData[0]
                            color: PoniTheme.emerald
                            font.family: PoniTheme.fontDisplay
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width
                            text: section.modelData[1]
                            color: PoniTheme.text
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 11
                            lineHeight: 1.15
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
