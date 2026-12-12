pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

// Ultra-lightweight ambient visualizer for MediaPage (active ONLY when music plays & Media tab is visible)
// Modes: 0 = Listrik (Electric arcs), 1 = Kode (Matrix code rain), 2 = Hujan (Neon rain)
Item {
    id: viz
    property bool active: false
    property int mode: 0
    readonly property bool running: active && visible && PoniTheme.motionEnabled
    clip: true

    opacity: active ? 1 : 0
    Behavior on opacity {
        enabled: PoniTheme.motionEnabled
        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
    }

    property int tick: 0
    property string boltPathA: ""
    property string boltPathB: ""
    readonly property string glyphs: "01ABCDEF79<>/*+=-"

    function rebuildBolts() {
        const w = Math.max(120, width)
        const h = Math.max(80, height)
        const segs = 12
        const dx = w / segs
        let pA = "M 0 " + (h * 0.42).toFixed(1)
        let pB = "M 0 " + (h * 0.66).toFixed(1)
        for (let i = 1; i <= segs; ++i) {
            const x = (i * dx).toFixed(1)
            const edgeFade = i === segs ? 0 : Math.sin((i / segs) * Math.PI)
            const jitterA = (Math.sin(tick * 0.55 + i * 1.7) * 14 + (Math.random() - 0.5) * 18) * edgeFade
            const jitterB = (Math.cos(tick * 0.48 + i * 2.1) * 12 + (Math.random() - 0.5) * 15) * edgeFade
            pA += " L " + x + " " + (h * 0.42 + jitterA).toFixed(1)
            pB += " L " + x + " " + (h * 0.66 + jitterB).toFixed(1)
        }
        boltPathA = pA
        boltPathB = pB
    }

    onRunningChanged: {
        if (running && mode === 0)
            rebuildBolts()
    }
    onModeChanged: {
        if (running && mode === 0)
            rebuildBolts()
    }
    onWidthChanged: {
        if (running && mode === 0)
            rebuildBolts()
    }

    // Single lightweight 55ms (~18fps) heartbeat driving whichever mode is active (0% CPU when paused/hidden)
    Timer {
        interval: 55
        repeat: true
        running: viz.running
        onTriggered: {
            viz.tick = (viz.tick + 1) % 10000
            if (viz.mode === 0)
                viz.rebuildBolts()
        }
    }

    // =========================================================
    // MODE 0: LISTRIK (Electric Arcs + Subtle Energy Glow)
    // =========================================================
    Item {
        anchors.fill: parent
        visible: viz.mode === 0

        // Soft top/bottom electric ambient wash
        Rectangle {
            anchors.fill: parent
            opacity: 0.14
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.45; color: PoniTheme.sky }
                GradientStop { position: 0.72; color: PoniTheme.emerald }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // Outer soft electric halo + sharp core arcs
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            antialiasing: true

            // Halo A (Sky)
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(0.24, 0.56, 1.0, 0.22)
                strokeWidth: 5
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathSvg { path: viz.boltPathA }
            }
            // Core A (Bright Sky)
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(0.67, 0.84, 1.0, 0.62)
                strokeWidth: 1.5
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathSvg { path: viz.boltPathA }
            }
            // Halo B (Emerald)
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(0.13, 0.77, 0.37, 0.18)
                strokeWidth: 4.5
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathSvg { path: viz.boltPathB }
            }
            // Core B (Bright Emerald)
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(0.30, 0.89, 0.47, 0.50)
                strokeWidth: 1.3
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathSvg { path: viz.boltPathB }
            }
        }

        // Floating electric sparks
        Repeater {
            model: viz.mode === 0 ? 8 : 0
            delegate: Rectangle {
                required property int index
                readonly property real phase: ((viz.tick * (0.04 + (index % 3) * 0.015)) + index * 0.37) % 1.0
                x: viz.width * ((index + 0.5) / 8.0) + Math.sin(viz.tick * 0.12 + index) * 14
                y: viz.height * (0.28 + 0.46 * ((index * 37) % 10) / 10.0) - phase * 26
                width: 3; height: 3; radius: 1.5
                color: index % 2 === 0 ? PoniTheme.skySoft : PoniTheme.emeraldBright
                opacity: Math.sin(phase * Math.PI) * 0.65
            }
        }
    }

    // =========================================================
    // MODE 1: KODE (Lightweight Matrix Code Rain)
    // =========================================================
    Item {
        anchors.fill: parent
        visible: viz.mode === 1

        Repeater {
            model: viz.mode === 1 ? 18 : 0
            delegate: Column {
                id: stream
                required property int index
                readonly property real speed: 2.2 + (index % 4) * 0.9
                readonly property real span: viz.height + 90
                readonly property real offsetY: ((viz.tick * speed + index * 37) % span) - 80
                x: Math.round((index + 0.35) * (viz.width / 18))
                y: offsetY
                spacing: 2

                Repeater {
                    model: 5
                    delegate: Text {
                        required property int index
                        readonly property int charIdx: (Math.floor(viz.tick / 3) + stream.index * 5 + index * 3) % viz.glyphs.length
                        text: viz.glyphs.charAt(charIdx)
                        font.family: PoniTheme.fontMono
                        font.pixelSize: 10
                        font.weight: index === 4 ? Font.Bold : Font.Medium
                        color: index === 4 ? PoniTheme.emeraldBright : PoniTheme.emerald
                        opacity: index === 4 ? 0.55 : (0.08 + index * 0.08)
                    }
                }
            }
        }
    }

    // =========================================================
    // MODE 2: HUJAN (Neon Rain Streaks + Ripples)
    // =========================================================
    Item {
        anchors.fill: parent
        visible: viz.mode === 2

        Repeater {
            model: viz.mode === 2 ? 20 : 0
            delegate: Rectangle {
                required property int index
                readonly property real speed: 4.5 + (index % 4) * 1.4
                readonly property real span: viz.height + 40
                readonly property real posY: ((viz.tick * speed + index * 29) % span) - 30
                x: ((index * 53 + posY * 0.22) % Math.max(100, viz.width))
                y: posY
                width: 1.5
                height: 14 + (index % 3) * 7
                radius: 1
                rotation: -12
                color: index % 3 === 0 ? PoniTheme.skySoft : PoniTheme.sky
                opacity: 0.22 + (index % 3) * 0.11
            }
        }

        // Subtle bottom splash ripples
        Repeater {
            model: viz.mode === 2 ? 5 : 0
            delegate: Rectangle {
                required property int index
                readonly property real phase: ((viz.tick * 0.055) + index * 0.21) % 1.0
                x: viz.width * (0.12 + index * 0.19) - width / 2
                y: viz.height - 10 - height / 2
                width: 6 + phase * 22
                height: 2 + phase * 5
                radius: height / 2
                color: "transparent"
                border.width: 1
                border.color: PoniTheme.skySoft
                opacity: (1.0 - phase) * 0.35
            }
        }
    }
}
