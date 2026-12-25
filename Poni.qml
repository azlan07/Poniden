pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.layershell as LayerShell
import org.kde.plasma.private.mpris as Media
import org.kde.plasma.private.volume as Audio
import org.kde.taskmanager as Tasks

Window {
    id: island
    required property string brand
    required property QtObject service
    required property QtObject metrics
    required property QtObject dashboard
    property bool motionEnabled: true
    property string fontDisplay: "sans-serif"
    property string fontBody: "sans-serif"
    property string fontMono: "monospace"

    readonly property bool animate: motionEnabled && activity.animateNotch
        && Qt.styleHints.accessibility.motionPreference !== Qt.ReducedMotion

    Binding { target: PoniTheme; property: "motionEnabled"; value: island.animate }
    Binding { target: PoniTheme; property: "index"; value: island.activity.theme }
    Binding { target: PoniTheme; property: "fontDisplay"; value: island.fontDisplay }
    Binding { target: PoniTheme; property: "fontBody"; value: island.fontBody }
    Binding { target: PoniTheme; property: "fontMono"; value: island.fontMono }

    title: brand
    // The software renderer leaves faded pixels behind when the notch shrinks. A new clear colour
    // (still fully transparent) makes it repaint the whole surface once.
    property bool repaintFlip: false
    color: repaintFlip ? "#00000001" : "#00000000"
    Timer { id: repaint; interval: PoniTheme.durationEnter + 80; onTriggered: island.repaintFlip = !island.repaintFlip }
    palette.window: PoniTheme.bg
    palette.windowText: PoniTheme.text
    palette.base: PoniTheme.card
    palette.text: PoniTheme.text
    palette.placeholderText: PoniTheme.muted
    palette.button: PoniTheme.cardElevated
    palette.buttonText: PoniTheme.text
    palette.mid: PoniTheme.cardHover
    palette.highlight: PoniTheme.accent
    palette.highlightedText: PoniTheme.accentText

    flags: Qt.FramelessWindowHint
    // Keep the surface as small as what it shows: a screen-sized one costs ~20 MB of buffers.
    // It only covers the screen while the bubble is dragged or flying to its place.
    width: !floating ? 780 : roaming ? screen.width : popup ? 780 : bubbleSize + 2 * bubbleMargin
    height: !floating ? 368 : roaming ? screen.height : popup ? 368 : bubbleSize + 2 * bubbleMargin
    visible: ready && (alerting || !(activity.fullscreenMode === 1 && fullscreenDetected))

    LayerShell.Window.anchors: !floating ? LayerShell.Window.AnchorTop
        : roaming ? LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
            | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
        : LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft
    LayerShell.Window.margins.left: surfaceX
    LayerShell.Window.margins.top: surfaceY
    // KWin stacks fullscreen windows above LayerTop.
    LayerShell.Window.layer: alerting || fullscreenDetected ? LayerShell.Window.LayerOverlay : LayerShell.Window.LayerTop
    LayerShell.Window.exclusionZone: -1
    // Alerts must not take the keyboard from the app being typed in.
    LayerShell.Window.keyboardInteractivity: expanded
        ? LayerShell.Window.KeyboardInteractivityOnDemand
        : LayerShell.Window.KeyboardInteractivityNone

    property bool ready: false
    property bool pinned: false
    property bool fullscreenDetected: false
    // The new layer only takes effect with the next frame, so draw one now.
    onFullscreenDetectedChanged: repaintFlip = !repaintFlip
    readonly property bool floating: !alerting
        && (!!activity.bubbleMode || (activity.fullscreenMode === 2 && fullscreenDetected))
    // Bubble centre; negative means "not placed yet" (right edge, upper third).
    property real bubbleX: activity.bubbleX ?? -1
    property real bubbleY: activity.bubbleY ?? -1
    property bool dragging: false
    property real flight: 0 // 1 = at the notch, 0 = at the bubble's own place
    readonly property bool roaming: dragging || flight > 0
    // Stays true until the closing panel has shrunk back into the bubble.
    readonly property bool popup: floating && (expanded || notch.width > bubbleSize)
    readonly property int bubbleSize: 58
    readonly property int bubbleMargin: 9 // room for the shadow and the attention ring
    readonly property int bubbleReach: bubbleSize / 2 + bubbleMargin
    // Bubble centre in screen coordinates, clamped so it can never be lost off screen.
    readonly property real centerX: bubbleX < 0 ? screen.width - bubbleReach - 8
        : Math.max(bubbleReach, Math.min(screen.width - bubbleReach, bubbleX))
    readonly property real centerY: bubbleY < 0 ? screen.height / 3
        : Math.max(bubbleReach, Math.min(screen.height - bubbleReach, bubbleY))
    readonly property int surfaceX: !floating || roaming ? 0
        : popup ? Math.max(0, Math.min(screen.width - 780, centerX - 390))
        : centerX - bubbleReach
    readonly property int surfaceY: !floating || roaming ? 0
        : popup ? Math.max(0, Math.min(screen.height - 368, centerY - bubbleSize / 2))
        : centerY - bubbleReach

    // Turning into a bubble: it flies from the notch to its place, so it is easy to spot.
    onFloatingChanged: {
        if (floating && !expanded && ready && animate) fly.restart()
        else { fly.stop(); flight = 0 }
    }
    NumberAnimation {
        id: fly
        target: island
        property: "flight"
        from: 1
        to: 0
        duration: 620
        easing.type: Easing.InOutCubic
        onFinished: attention.restart()
    }
    // Two soft rings around the bubble once it has landed.
    property real attentionRing: 0
    onAttentionRingChanged: repaintFlip = !repaintFlip
    NumberAnimation { id: attention; target: island; property: "attentionRing"; from: 0; to: 1; duration: 850; loops: 2; easing.type: Easing.OutCubic }

    property string alertTitle: ""
    property string alertMessage: ""
    readonly property bool alerting: alertTitle.length > 0
    property bool alertWarning: false // yellow instead of red
    readonly property color alertColor: !alertWarning ? PoniTheme.crimson : PoniTheme.isLight ? "#CA8A04" : "#FACC15"
    signal dismissAlert()
    property int page: 0
    property int previousPage: 0
    property date now: new Date()
    readonly property var activity: service.view
    readonly property var pages: [
        { label: "Widgets", shortLabel: "Beranda", icon: "house", width: 680 },
        { label: "Media", shortLabel: "Media", icon: "audio-lines", width: 600 },
        { label: "Fokus", shortLabel: "Fokus", icon: "timer", width: 680 },
        { label: "Shelf", shortLabel: "Shelf", icon: "folder-open", width: 680 },
        { label: "TodoList", shortLabel: "To-do", icon: "list-todo", width: 740 },
        { label: "Salat", shortLabel: "Salat", icon: "moon", width: 720 },
        { label: "Catatan", shortLabel: "Catatan", icon: "notebook-pen", width: 700 },
        { label: "Sistem", shortLabel: "Sistem", icon: "laptop-minimal", width: 740 },
        { label: "Kalender", shortLabel: "Kalender", icon: "calendar", width: 720 }
    ]
    readonly property int settingsIndex: pages.length
    readonly property int expandedWidth: page < pages.length ? pages[page].width : 720
    readonly property real focusProgress: activity.focusTotal > 0
        ? Math.max(0, Math.min(1, (activity.focusTotal - activity.remaining) / activity.focusTotal))
        : 0
    readonly property real batteryProgress: (activity.batteryPercent ?? -1) >= 0
        ? (activity.batteryPercent / 100.0) : -1
    readonly property color batteryRingColor: batteryProgress < 0 ? PoniTheme.muted
        : batteryProgress <= 0.2 ? PoniTheme.crimson
        : batteryProgress <= 0.4 ? PoniTheme.amber
        : PoniTheme.emerald
    readonly property real earScale: expanded ? 1.0 : (compact || alerting ? 0.8 : 0.7)
    readonly property bool idleFace: visible && !floating && !alerting && !compact && !expanded && !liveStatus && !dropping
    readonly property string liveLabel: activity.running ? "Fokus" : activity.nextTask ? "To-do" : ""
    readonly property string liveStatus: activity.running ? elapsed(activity.remaining * 1000000)
        : activity.nextTask ? elapsed(activity.nextTask * 1000000) : ""
    readonly property bool dropping: fileDrop.containsDrag
    readonly property bool expanded: pinned && !alerting
    readonly property bool showClock: visible && (compact || expanded)
    readonly property bool compact: !floating && !alerting && !expanded && hover.hovered
    readonly property var player: media.currentPlayer
    readonly property string track: player?.track || ""
    readonly property string artist: player?.artist || ""
    readonly property bool playing: player?.playbackStatus === Media.PlaybackStatus.Playing
    property bool audioPlaying: false
    readonly property bool seekable: !!player?.canSeek && player.length > 0

    readonly property color resolvedOutlineColor: {
        if (alerting) return alertColor
        if (dropping) return PoniTheme.emerald
        if (floating) return Qt.alpha(PoniTheme.muted, 0.7)
        return PoniTheme.shellBorder
    }
    readonly property real resolvedOutlineWidth: {
        if (dropping) return 2
        if (alerting) return 1.5
        if (floating) return expanded ? 1.5 : 0 // the bubble draws its own ring
        return PoniTheme.shellBorder === Qt.rgba(0, 0, 0, 0) ? 0 : PoniTheme.borderScale
    }

    function openHome() {
        page = 0
        pinned = true
    }

    function openPage(index) {
        if (index >= 0 && index <= settingsIndex) {
            page = index
            pinned = true
        }
    }

    function updateAudio() {
        for (let i = 0; i < audioStreams.count; ++i) {
            if (audioStreams.objectAt(i)?.sounding) {
                audioPlaying = true
                return
            }
        }
        audioPlaying = false
    }

    function updateClock() {
        now = new Date()
        clockTick.interval = 60000 - now.getSeconds() * 1000 - now.getMilliseconds()
        clockTick.restart()
    }

    onShowClockChanged: {
        if (showClock) updateClock()
        else clockTick.stop()
    }

    function elapsed(us) {
        const seconds = Math.max(0, Math.floor(us / 1000000))
        return Math.floor(seconds / 60).toString().padStart(2, "0") + ":"
            + (seconds % 60).toString().padStart(2, "0")
    }

    function updateFullscreen() {
        for (let i = 0; i < fullscreenWindows.count; ++i) {
            if (fullscreenWindows.objectAt(i)?.blocksNotch) {
                fullscreenDetected = true
                return
            }
        }
        // The open popup may take focus from a maximized window; do not jump away mid-use.
        if (expanded && activity.fullscreenMode === 2) return
        fullscreenDetected = false
    }

    // KWin does not hand the keyboard back when the panel closes; give it to the window used before.
    property var previousWindow: null
    onExpandedChanged: {
        if (expanded) {
            if (animate) fadeIn.restart()
            previousWindow = tasks.activeTask.valid ? tasks.makePersistentModelIndex(tasks.activeTask.row) : null
        } else {
            refocus.restart()
            Qt.callLater(updateFullscreen)
        }
    }
    Timer {
        id: refocus
        interval: 80
        onTriggered: {
            // Leave it alone if the user already clicked into another window.
            if (!island.expanded && island.previousWindow && island.previousWindow.valid && !tasks.activeTask.valid)
                tasks.requestActivate(island.previousWindow)
        }
    }

    onCompactChanged: { if (compact) service.refreshBattery() }
    onActiveChanged: {
        if (!active && expanded && !hover.hovered)
            leaveDelay.restart()
    }

    Shortcut {
        sequence: "Escape"
        enabled: island.expanded
        onActivated: island.pinned = false
    }

    Media.Mpris2Model { id: media }
    Audio.SinkInputModel { id: playbackStreams }
    Instantiator {
        id: audioStreams
        model: playbackStreams
        delegate: QtObject {
            required property var model
            readonly property var stream: model.PulseObject
            readonly property var output: Audio.Server.defaultSink
            readonly property bool sounding: !!stream && !stream.corked && !stream.muted && stream.volume > 0
                && (!output || stream.deviceIndex !== output.index || (!output.muted && output.volume > 0))
            onSoundingChanged: Qt.callLater(island.updateAudio)
        }
        onObjectAdded: Qt.callLater(island.updateAudio)
        onObjectRemoved: Qt.callLater(island.updateAudio)
    }

    Tasks.TasksModel {
        id: tasks
        filterByCurrentVirtualDesktop: true
        filterByScreen: true
        groupMode: Tasks.TasksModel.GroupDisabled
        screenGeometry: Qt.rect(island.screen.virtualX, island.screen.virtualY,
                                island.screen.width, island.screen.height)
    }
    Instantiator {
        id: fullscreenWindows
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property bool blocksNotch: !model.IsMinimized
                && (model.IsFullScreen || (model.IsMaximized && model.IsActive))
            onBlocksNotchChanged: Qt.callLater(island.updateFullscreen)
        }
        onObjectAdded: Qt.callLater(island.updateFullscreen)
        onObjectRemoved: Qt.callLater(island.updateFullscreen)
    }

    Timer {
        interval: 1000
        running: island.visible && island.expanded && island.playing && island.page === 1
        repeat: true
        triggeredOnStart: true
        onTriggered: island.player?.updatePosition()
    }

    Timer {
        id: leaveDelay
        interval: 550
        onTriggered: {
            const editor = island.activeFocusItem
            if (island.expanded && !hover.hovered && !island.dropping
                    && !(island.active && (editor instanceof TextInput || editor instanceof TextEdit)))
                island.pinned = false
        }
    }

    Timer {
        id: clockTick
        onTriggered: { if (island.showClock) island.updateClock() }
    }

    // Left Concave Outer Fillet (scales proportionally with idle/compact/expanded height)
    Shape {
        visible: !island.floating
        anchors.top: notch.top
        anchors.right: notch.left
        anchors.rightMargin: -1
        width: 20
        height: 20
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.x: 20
            origin.y: 0
            xScale: island.earScale
            yScale: island.earScale
            Behavior on xScale { enabled: island.visible && island.animate; NumberAnimation { duration: PoniTheme.durationEnter; easing.type: Easing.OutCubic } }
            Behavior on yScale { enabled: island.visible && island.animate; NumberAnimation { duration: PoniTheme.durationEnter; easing.type: Easing.OutCubic } }
        }
        ShapePath {
            strokeWidth: -1
            fillColor: PoniTheme.bg
            PathSvg { path: "M 0 0 H 20 V 20 C 20 8.954 11.046 0 0 0 Z" }
        }
    }

    // Right Concave Outer Fillet (scales proportionally with idle/compact/expanded height)
    Shape {
        visible: !island.floating
        anchors.top: notch.top
        anchors.left: notch.right
        anchors.leftMargin: -1
        width: 20
        height: 20
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.x: 0
            origin.y: 0
            xScale: island.earScale
            yScale: island.earScale
            Behavior on xScale { enabled: island.visible && island.animate; NumberAnimation { duration: PoniTheme.durationEnter; easing.type: Easing.OutCubic } }
            Behavior on yScale { enabled: island.visible && island.animate; NumberAnimation { duration: PoniTheme.durationEnter; easing.type: Easing.OutCubic } }
        }
        ShapePath {
            strokeWidth: -1
            fillColor: PoniTheme.bg
            PathSvg { path: "M 20 0 H 0 V 20 C 0 8.954 8.954 0 20 0 Z" }
        }
    }

    // Bubble shadow: keeps it visible on light and dark wallpapers.
    Shape {
        visible: island.floating && notch.width <= island.bubbleSize
        x: notch.x - island.bubbleMargin
        y: notch.y - island.bubbleMargin
        width: 2 * island.bubbleReach
        height: width
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: island.bubbleReach; centerY: island.bubbleReach
                focalX: centerX; focalY: centerY
                centerRadius: island.bubbleReach
                GradientStop { position: 0.7; color: "#70000000" }
                GradientStop { position: 1; color: "#00000000" }
            }
            PathAngleArc {
                centerX: island.bubbleReach; centerY: island.bubbleReach
                radiusX: island.bubbleReach; radiusY: island.bubbleReach
                sweepAngle: 360
            }
        }
    }
    Rectangle {
        visible: island.floating && !island.expanded && attention.running
        anchors.centerIn: notch
        width: island.bubbleSize + 2 * island.bubbleMargin * island.attentionRing
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: bubbleEyes.accent
        opacity: 1 - island.attentionRing
    }

    // Main Hardware Capsule
    Rectangle {
        id: notch
        objectName: "notch"
        onWidthChanged: repaint.restart()
        onHeightChanged: repaint.restart()
        // The popup must cover the bubble's spot, or the pointer is "outside" and it closes itself.
        x: !island.floating ? (island.width - width) / 2
            : island.roaming ? island.centerX + (island.screen.width / 2 - island.centerX) * island.flight - width / 2
            : island.popup ? Math.max(0, Math.min(780 - width, island.centerX - island.surfaceX - width / 2))
            : island.bubbleMargin
        y: !island.floating ? 0
            : island.roaming ? island.centerY + (island.bubbleReach - island.centerY) * island.flight - height / 2
            // The popup grows out of the bubble, also when the bubble sits near the bottom edge.
            : island.popup ? Math.max(0, Math.min(348 - height, island.centerY - island.surfaceY - island.bubbleSize / 2))
            : island.bubbleMargin
        width: island.alerting ? 460
            : island.expanded ? island.expandedWidth
            : island.floating ? island.bubbleSize
            : island.compact ? (island.activity.smallNotch ? 244 : 280)
            : island.liveStatus || island.dropping ? (island.activity.smallNotch ? 228 : 264)
            : island.audioPlaying ? (island.activity.smallNotch ? 148 : 172)
            : (island.activity.smallNotch ? 112 : 136)
        height: island.alerting ? 72
            : island.expanded ? 348
            : island.floating ? island.bubbleSize
            : island.compact ? 38
            : island.liveStatus || island.dropping ? 34
            : (island.activity.smallNotch ? 26 : 30)
        color: PoniTheme.bg
        bottomLeftRadius: island.expanded ? PoniTheme.radiusXl
            : island.alerting ? 22
            : island.floating ? island.bubbleSize / 2
            : island.compact ? 18
            : 14
        bottomRightRadius: bottomLeftRadius
        topLeftRadius: island.floating ? bottomLeftRadius : 0
        topRightRadius: topLeftRadius
        antialiasing: true
        clip: true

        Behavior on color {
            enabled: island.visible && island.animate
            ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
        Behavior on width {
            enabled: island.visible && island.animate
            NumberAnimation {
                duration: island.expanded || island.alerting ? PoniTheme.durationEnter : PoniTheme.durationExit
                easing.type: island.expanded || island.alerting ? Easing.OutCubic : Easing.InOutCubic
            }
        }
        Behavior on height {
            enabled: island.visible && island.animate
            NumberAnimation {
                duration: island.expanded || island.alerting ? PoniTheme.durationEnter : PoniTheme.durationExit
                easing.type: island.expanded || island.alerting ? Easing.OutCubic : Easing.InOutCubic
            }
        }
        Behavior on bottomLeftRadius {
            enabled: island.visible && island.animate
            NumberAnimation { duration: PoniTheme.durationEnter; easing.type: Easing.OutCubic }
        }

        // Flush side+bottom outline overlay (top clipped outside y<0 so zero top hairline!)
        Rectangle {
            z: 99
            anchors.fill: parent
            anchors.topMargin: island.floating ? 0 : -4
            color: "transparent"
            topLeftRadius: notch.topLeftRadius
            topRightRadius: notch.topRightRadius
            bottomLeftRadius: notch.bottomLeftRadius
            bottomRightRadius: notch.bottomRightRadius
            border.color: island.resolvedOutlineColor
            border.width: island.resolvedOutlineWidth
            visible: island.resolvedOutlineWidth > 0

            Behavior on border.color {
                enabled: island.animate
                ColorAnimation { duration: 160 }
            }
        }

        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hovered) leaveDelay.stop()
                // Bubble popup: the surface grows under a still pointer, which Qt reports as a leave.
                // It closes by click-away, Esc or its buttons instead.
                else if (island.expanded && !island.floating) leaveDelay.restart()
            }
        }

        DropArea {
            id: fileDrop
            anchors.fill: parent
            enabled: !island.alerting
            onEntered: drag => {
                drag.accepted = !!(drag.supportedActions & Qt.CopyAction) && drag.hasUrls
                    && island.service.canDropFiles(drag.urls.map(url => url.toString()))
            }
            onDropped: drop => {
                if ((drop.supportedActions & Qt.CopyAction) && drop.hasUrls
                    && island.service.addFiles(drop.urls.map(url => url.toString()))) {
                    island.page = 3
                    island.pinned = true
                    drop.accept(Qt.CopyAction)
                }
            }
        }

        // STATE 1: COMPACT IDLE CAPSULE (Battery Ring on left ONLY when audio is playing + Eyes center + Wave right)
        RowLayout {
            objectName: "idleCluster"
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8
            opacity: island.idleFace && (island.activity.showEyes || island.audioPlaying) ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { enabled: island.animate; NumberAnimation { duration: PoniTheme.durationState } }

            // Battery Indicator Ring (shown in idle specifically when music/audio is playing!)
            PoniRing {
                objectName: "idleBatteryRing"
                visible: island.audioPlaying && island.batteryProgress >= 0
                implicitWidth: 14
                implicitHeight: 14
                strokeWidth: 2.2
                progress: island.batteryProgress >= 0 ? island.batteryProgress : 0
                accentColor: island.batteryRingColor
            }

            Item { Layout.fillWidth: true }

            PoniEyes {
                objectName: "eyes"
                visible: island.activity.showEyes
                showEyes: island.activity.showEyes
                styleIndex: island.activity.eyeStyle
                sizeIndex: island.activity.eyeSize ?? 1
                mood: island.activity.eyeMood ?? 0
            }

            Item { Layout.fillWidth: true }

            PoniWave {
                objectName: "idleAudioWave"
                visible: island.audioPlaying
                playing: island.audioPlaying
                barHeight: 12
                activeColor: island.activity.eyeStyle === 1 ? PoniTheme.sky : PoniTheme.text
            }
        }

        Text {
            anchors.centerIn: parent
            visible: island.idleFace && !island.activity.showEyes && !island.audioPlaying
            text: "poniden"
            color: PoniTheme.muted
            font.family: PoniTheme.fontDisplay
            font.weight: Font.Bold
            font.pixelSize: 12
        }

        // STATE 2: COMPACT HOVER PILL (Workroom 02 — Battery Ring + Clock + Waveform)
        RowLayout {
            id: status
            objectName: "status"
            anchors.fill: parent
            anchors.leftMargin: 15
            anchors.rightMargin: 15
            spacing: 10
            opacity: island.compact ? 1 : 0
            visible: opacity > 0 && !island.alerting && !island.expanded && !island.dropping
            Behavior on opacity { enabled: island.animate; NumberAnimation { duration: PoniTheme.durationState } }

            // Left: Battery Indicator Ring
            RowLayout {
                spacing: 6
                PoniRing {
                    visible: island.batteryProgress >= 0
                    implicitWidth: 18
                    implicitHeight: 18
                    strokeWidth: 2.5
                    progress: island.batteryProgress >= 0 ? island.batteryProgress : 0
                    accentColor: island.batteryRingColor
                }
                Text {
                    objectName: "batteryStatus"
                    visible: island.activity.showBattery && island.activity.battery !== ""
                    text: island.activity.battery
                    color: island.batteryRingColor
                    font.family: PoniTheme.fontMono
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    Accessible.name: "Baterai " + text
                }
            }

            Item { Layout.fillWidth: true }

            // Center: Tabular Clock
            Text {
                text: Qt.formatTime(island.now, "HH:mm")
                color: PoniTheme.text
                font.family: PoniTheme.fontMono
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Item { Layout.fillWidth: true }

            // Right: 5-Bar Audio Waveform
            PoniWave {
                playing: island.audioPlaying
                barHeight: 14
                activeColor: PoniTheme.text
                idleColor: PoniTheme.subtle
            }
        }

        // STATE 2B / 3: LIVE STATUS BAR (Pomodoro / To-do < 1h) OR DRAG-AND-DROP OVERLAY (Workroom 02)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 10
            visible: !island.floating && !island.alerting && !island.expanded && (island.dropping || (!island.compact && !!island.liveStatus))

            RowLayout {
                visible: !island.dropping
                spacing: 8
                Rectangle {
                    width: 8; height: 8; radius: 4
                    color: PoniTheme.amber
                }
                Text {
                    text: island.liveLabel
                    color: PoniTheme.text
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }

            RowLayout {
                visible: island.dropping
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                ColorImage {
                    source: "icons/folder-open.svg"
                    sourceSize: Qt.size(16, 16)
                    color: PoniTheme.emerald
                }
                Text {
                    text: "Lepas untuk simpan ke Shelf"
                    color: PoniTheme.text
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                Item { Layout.fillWidth: true }
            }

            Item { Layout.fillWidth: true; visible: !island.dropping }

            Text {
                visible: !island.dropping
                text: island.liveStatus
                color: PoniTheme.amber
                font.family: PoniTheme.fontMono
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        // Click collapsed/compact pill to expand
        MouseArea {
            anchors.fill: parent
            enabled: !island.floating && !island.expanded && !island.alerting
            visible: enabled
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: "Buka panel " + island.brand
            Accessible.onPressAction: island.openHome()
            onClicked: island.openHome()
        }

        // ASSISTIVE BUBBLE: eyes in a coloured ring; drag to move, click to open the popup.
        Item {
            objectName: "bubble"
            anchors.fill: parent
            visible: island.floating && !island.expanded

            Rectangle {
                anchors.fill: parent
                z: 1 // above the eyelids
                anchors.margins: 1
                radius: notch.bottomLeftRadius - 1
                color: "transparent"
                border.width: island.dragging || bubbleArea.containsMouse ? 4 : 3
                border.color: island.liveStatus !== "" ? PoniTheme.amber : bubbleEyes.accent
                Behavior on border.width { enabled: island.animate; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
            PoniEyes {
                id: bubbleEyes
                objectName: "bubbleEyes"
                anchors.centerIn: parent
                showEyes: true
                markAbove: true
                styleIndex: island.activity.eyeStyle
                sizeIndex: island.activity.eyeSize ?? 1
                mood: island.roaming ? 4 : island.activity.eyeMood ?? 0
                // Grows on hover, squeezes on press.
                scale: Math.min(1.3, 41 / Math.max(1, width))
                    * (bubbleArea.pressed && !island.dragging ? 0.85 : bubbleArea.containsMouse ? 1.1 : 1)
                Behavior on scale { enabled: island.animate; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            }
            MouseArea {
                id: bubbleArea
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: { if (containsMouse) bubbleEyes.wake() }
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: "Buka panel " + island.brand
                Accessible.onPressAction: island.openHome()
                property point grab
                property bool dragged: false
                function drop() {
                    if (island.dragging)
                        island.service.setBubblePosition(Math.round(island.centerX), Math.round(island.centerY))
                    island.dragging = false
                }
                onPressed: mouse => { grab = Qt.point(mouse.x, mouse.y); dragged = false }
                onPositionChanged: mouse => {
                    if (!pressed)
                        return
                    if (!dragged) {
                        if (Math.abs(mouse.x - grab.x) + Math.abs(mouse.y - grab.y) < Qt.styleHints.startDragDistance)
                            return
                        dragged = true
                        island.dragging = true
                    }
                    // Until the screen-sized surface is configured, coordinates are still bubble-local.
                    if (island.contentItem.width < island.screen.width)
                        return
                    const at = mapToItem(null, mouse.x, mouse.y)
                    island.bubbleX = at.x - grab.x + island.bubbleSize / 2
                    island.bubbleY = at.y - grab.y + island.bubbleSize / 2
                }
                onReleased: drop()
                onCanceled: drop()
                onClicked: { if (!dragged) island.openHome() }
            }
        }

        // STATE 4: ALERT OVERLAY (Workroom 02 — red or yellow LayerOverlay)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 18
            spacing: 12
            visible: island.alerting
            Accessible.role: Accessible.AlertMessage

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: Qt.alpha(island.alertColor, 0.18)
                border.width: 1
                border.color: island.alertColor

                PoniRing {
                    anchors.centerIn: parent
                    implicitWidth: 18
                    implicitHeight: 18
                    progress: 1.0
                    accentColor: island.alertColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: island.alertTitle
                    color: PoniTheme.text
                    font.family: PoniTheme.fontDisplay
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    text: island.alertMessage
                    color: PoniTheme.muted
                    font.family: PoniTheme.fontBody
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            PoniButton {
                text: "Tutup"
                variant: island.alertWarning ? "subtle" : "danger"
                implicitHeight: 30
                Accessible.name: "Hentikan suara dan tutup pengingat"
                onClicked: island.dismissAlert()
            }
        }

        // STATE 5: EXPANDED DYNAMIC ISLAND HUB
        ColumnLayout {
            id: expandedPanel
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            anchors.topMargin: 12
            anchors.bottomMargin: 12
            spacing: 10
            enabled: island.expanded
            // Fades in, but leaves at once: Shapes ignore the clip and would show around the shrinking notch.
            property real fade: 1
            opacity: island.expanded ? fade : 0
            visible: opacity > 0 && !island.alerting

            transform: Translate {
                y: island.expanded ? 0 : -8
                Behavior on y {
                    enabled: island.animate
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
            }
            NumberAnimation { id: fadeIn; target: expandedPanel; property: "fade"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }

            // TOP BAR
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 30

                // Left: Branded Module Title
                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        text: island.page === 4 ? "Todo"
                            : island.page === island.settingsIndex ? "Setelan"
                            : island.pages[island.page].label
                        color: PoniTheme.text
                        font.family: PoniTheme.fontDisplay
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                    Text {
                        visible: island.page === 4
                        text: "List"
                        color: PoniTheme.emerald
                        font.family: PoniTheme.fontDisplay
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                }

                // Center: Battery Indicator Ring + Date + Tabular Clock + Live Countdown Pill
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Item {
                        visible: island.batteryProgress >= 0
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16

                        PoniRing {
                            objectName: "headerBatteryRing"
                            anchors.fill: parent
                            strokeWidth: 2.5
                            progress: island.batteryProgress >= 0 ? island.batteryProgress : 0
                            accentColor: island.batteryRingColor
                        }

                        MouseArea {
                            id: headerBatHover
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                        ToolTip.visible: headerBatHover.containsMouse && island.activity.battery !== ""
                        ToolTip.text: "Baterai " + island.activity.battery
                    }

                    Text {
                        objectName: "headerDate"
                        // Narrow pages have no room for the date next to the countdown pill.
                        visible: island.expandedWidth >= 720 || island.liveStatus === ""
                        text: island.now.toLocaleString(Qt.locale("id_ID"), "ddd d MMM yyyy")
                        color: PoniTheme.text
                        font.family: PoniTheme.fontBody
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    Text {
                        text: Qt.formatTime(island.now, "HH:mm")
                        color: PoniTheme.text
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        visible: island.dropping || island.liveStatus !== ""
                        Layout.preferredWidth: livePillText.implicitWidth + 14
                        Layout.preferredHeight: 20
                        radius: 10
                        color: island.dropping ? PoniTheme.emeraldTint : PoniTheme.cardElevated
                        border.width: 1
                        border.color: island.dropping ? PoniTheme.emerald : PoniTheme.ghostBorder

                        Text {
                            id: livePillText
                            anchors.centerIn: parent
                            text: island.dropping ? "Lepas ke Shelf" : (island.liveLabel + " · " + island.liveStatus)
                            color: island.dropping ? PoniTheme.emeraldBright : PoniTheme.amber
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                }

                // Right: Waveform + Battery + Settings + Close
                RowLayout {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    PoniWave {
                        visible: island.audioPlaying
                        playing: island.audioPlaying
                        barHeight: 14
                        Layout.rightMargin: 4
                    }

                    Rectangle {
                        visible: island.activity.battery !== "" && !island.audioPlaying
                        Layout.preferredWidth: headerBat.implicitWidth + 12
                        Layout.preferredHeight: 22
                        radius: 11
                        color: PoniTheme.card
                        border.width: 1
                        border.color: PoniTheme.ghostBorder
                        Text {
                            id: headerBat
                            anchors.centerIn: parent
                            text: island.activity.battery
                            color: PoniTheme.emerald
                            font.family: PoniTheme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }

                    PoniButton {
                        objectName: "settingsButton"
                        variant: "ghost"
                        circular: true
                        implicitHeight: 28
                        iconSize: 15
                        icon.source: "icons/settings.svg"
                        ToolTip.visible: hovered
                        ToolTip.text: "Setelan"
                        highlighted: island.page === island.settingsIndex
                        Accessible.name: "Setelan tampilan dan perilaku"
                        onClicked: {
                            if (island.page === island.settingsIndex) {
                                island.page = island.previousPage
                            } else {
                                island.previousPage = island.page
                                island.page = island.settingsIndex
                            }
                        }
                    }

                    PoniButton {
                        id: closeButton
                        variant: "ghost"
                        circular: true
                        implicitHeight: 28
                        iconSize: 15
                        icon.source: "icons/x.svg"
                        ToolTip.visible: hovered
                        ToolTip.text: "Tutup panel"
                        Accessible.name: "Tutup panel"
                        onClicked: island.pinned = false
                    }
                }
            }

            // MAIN CONTENT STACK WITH SMOOTH CROSS-FADE + MICRO-SLIDE
            StackLayout {
                id: panel
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: island.page

                Component {
                    id: homePage
                    DashboardPage {
                        dashboard: island.dashboard
                        metrics: island.metrics
                        activity: island.activity
                        tasks: island.service.todoItems
                        now: island.now
                        onOpenTodo: island.page = 4
                    }
                }
                Component {
                    id: mediaPage
                    MediaPage {
                        service: island.service
                        player: island.player
                        track: island.track
                        artist: island.artist
                        playing: island.playing
                        audioPlaying: island.audioPlaying
                        seekable: island.seekable
                        fxMode: island.activity.mediaFx ?? 0
                    }
                }
                Component {
                    id: focusPage
                    FocusPage {
                        service: island.service
                        activity: island.activity
                        remaining: island.elapsed(island.activity.remaining * 1000000)
                    }
                }
                Component {
                    id: shelfPage
                    ShelfPage {
                        service: island.service
                        files: island.service.shelfFiles
                    }
                }
                Component {
                    id: todoPage
                    TodoPage {
                        service: island.service
                        activity: island.activity
                        tasks: island.service.todoItems
                        now: island.now
                    }
                }
                Component {
                    id: prayerPage
                    PrayerPage {
                        service: island.service
                        activity: island.activity
                        now: island.now
                    }
                }
                Component {
                    id: notesPage
                    NotesPage {
                        service: island.service
                    }
                }
                Component {
                    id: systemPage
                    SystemPage {
                        objectName: "systemPage"
                        metrics: island.metrics
                        monitoring: island.expanded && island.visible && island.page === 7
                    }
                }
                Component {
                    id: calendarPage
                    KalenderPage {
                        service: island.service
                        now: island.now
                    }
                }
                Component {
                    id: settingsPage
                    SettingsPage {
                        service: island.service
                    }
                }

                Repeater {
                    model: [homePage, mediaPage, focusPage, shelfPage, todoPage,
                            prayerPage, notesPage, systemPage, calendarPage, settingsPage]
                    delegate: Loader {
                        id: pageLoader
                        required property Component modelData
                        required property int index
                        objectName: "pageLoader"
                        readonly property bool selected: island.expanded && island.visible && island.page === index
                        property bool visited: false
                        active: selected || (visited && (modelData === focusPage || modelData === shelfPage
                            || modelData === todoPage || modelData === prayerPage || modelData === notesPage
                            || modelData === calendarPage || modelData === settingsPage))
                        onSelectedChanged: { if (selected) visited = true }
                        sourceComponent: modelData

                        opacity: selected ? 1 : 0
                        Behavior on opacity {
                            enabled: island.animate
                            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                        }
                        transform: Translate {
                            y: pageLoader.selected ? 0 : 6
                            Behavior on y {
                                enabled: island.animate
                                NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                }
            }

            // BOTTOM NOTCHOS PILL NAVIGATION DOCK
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 36

                Rectangle {
                    id: dock
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -(bubbleButton.width + 8) / 2
                    width: navRow.implicitWidth + 10
                    height: 36
                    radius: 18
                    color: PoniTheme.card
                    border.width: 1
                    border.color: PoniTheme.ghostBorder

                    Behavior on width {
                        enabled: island.animate
                        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
                    }

                    Row {
                        id: navRow
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: island.pages
                            delegate: Button {
                                id: navBtn
                                required property var modelData
                                required property int index
                                objectName: "navButton"
                                readonly property bool isCurrent: island.page === index
                                implicitHeight: 28
                                implicitWidth: isCurrent ? (navContent.implicitWidth + 20) : 34
                                hoverEnabled: true
                                Accessible.name: modelData.shortLabel
                                ToolTip.visible: hovered && !isCurrent
                                ToolTip.text: modelData.shortLabel
                                onClicked: island.page = index

                                HoverHandler { cursorShape: Qt.PointingHandCursor }

                                Behavior on implicitWidth {
                                    enabled: island.animate
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }

                                background: Rectangle {
                                    radius: 14
                                    color: navBtn.isCurrent ? PoniTheme.cardElevated
                                        : navBtn.hovered ? Qt.rgba(PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, PoniTheme.isLight ? 0 : 1, 0.06)
                                        : "transparent"
                                    border.width: navBtn.visualFocus ? 2 : (navBtn.isCurrent ? 1 : 0)
                                    border.color: navBtn.visualFocus ? PoniTheme.emerald : PoniTheme.ghostBorderStrong
                                    scale: !island.animate ? 1.0 : navBtn.down ? 0.94 : 1.0

                                    Behavior on color { enabled: island.animate; ColorAnimation { duration: PoniTheme.durationState } }
                                    Behavior on scale { enabled: island.animate; NumberAnimation { duration: 90 } }
                                }

                                contentItem: Row {
                                    id: navContent
                                    anchors.centerIn: parent
                                    spacing: 6

                                    ColorImage {
                                        anchors.verticalCenter: parent.verticalCenter
                                        source: "icons/" + navBtn.modelData.icon + ".svg"
                                        sourceSize: Qt.size(15, 15)
                                        color: navBtn.isCurrent
                                            ? (navBtn.index === 4 ? PoniTheme.emerald : PoniTheme.text)
                                            : (navBtn.hovered ? PoniTheme.text : PoniTheme.muted)
                                        Behavior on color { enabled: island.animate; ColorAnimation { duration: PoniTheme.durationState } }
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: navBtn.isCurrent
                                        text: navBtn.modelData.shortLabel
                                        color: PoniTheme.text
                                        font.family: PoniTheme.fontBody
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }
                    }
                }

                // Next to the menu and drawn as a tiny bubble, so assistive touch is seen right away.
                Button {
                    id: bubbleButton
                    objectName: "bubbleButton"
                    readonly property bool active: !!island.activity.bubbleMode
                    anchors.left: dock.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: dock.verticalCenter
                    implicitHeight: 36
                    leftPadding: 4; rightPadding: 14
                    topPadding: 0; bottomPadding: 0
                    hoverEnabled: true
                    ToolTip.visible: hovered
                    ToolTip.text: active ? "Kembali ke notch di atas layar"
                        : "Assistive touch: tombol bulat yang bisa digeser"
                    Accessible.name: "Mode assistive touch"
                    Accessible.checkable: true
                    Accessible.checked: active
                    onClicked: {
                        const enable = !active
                        island.pinned = false
                        island.service.setBubbleMode(enable)
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }

                    background: Rectangle {
                        radius: 18
                        color: bubbleButton.hovered ? PoniTheme.cardHover : PoniTheme.cardElevated
                        border.width: bubbleButton.visualFocus ? 2.5 : 1.5
                        border.color: PoniTheme.accent
                        scale: island.animate && bubbleButton.down ? 0.95 : 1
                        Behavior on color { enabled: island.animate; ColorAnimation { duration: PoniTheme.durationState } }
                        Behavior on scale { enabled: island.animate; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                    contentItem: Row {
                        spacing: 7
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 14
                            color: PoniTheme.bg
                            PoniEyes {
                                anchors.centerIn: parent
                                styleIndex: island.activity.eyeStyle
                                mood: bubbleButton.hovered ? 3 : 0
                                scale: Math.min(0.6, 22 / width)
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: bubbleButton.active ? "Jadi notch" : "Jadi bubble"
                            color: PoniTheme.text
                            font.family: PoniTheme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
