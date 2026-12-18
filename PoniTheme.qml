pragma Singleton
import QtQuick

QtObject {
    // 4 NotchOS-harmonized presets from Workroom 11 (Klasik, Terang, Gelap, Brutal)
    readonly property var palettes: [
        {
            name: "Klasik",
            light: false,
            bg: "#050507",
            card: "#141418",
            cardElevated: "#1E1E24",
            cardHover: "#2A2A2C",
            text: "#FAFAFA",
            muted: "#9CA3AF",
            subtle: "#858C99",
            emerald: "#22C55E",
            emeraldBright: "#4BE277",
            emeraldTint: "#003915",
            sky: "#3E90FF",
            skySoft: "#AAC7FF",
            amber: "#FF9F0A",
            crimson: "#DC2626",
            crimsonSoft: "#FFB4AB",
            crimsonTint: "#3B1214",
            accent: "#22C55E",
            accentText: "#050507",
            shellBorder: "transparent",
            borderScale: 1
        },
        {
            name: "Terang",
            light: true,
            bg: "#FCF8FB",
            card: "#F0EDF0",
            cardElevated: "#E4E0E7",
            cardHover: "#D9D4DE",
            text: "#1C1B1D",
            muted: "#52525B",
            subtle: "#64646D",
            emerald: "#006E2F",
            emeraldBright: "#15803D",
            emeraldTint: "#DCFCE7",
            sky: "#005AB3",
            skySoft: "#DBEAFE",
            amber: "#A35200",
            crimson: "#BA1A1A",
            crimsonSoft: "#991B1B",
            crimsonTint: "#FEE2E2",
            accent: "#006E2F",
            accentText: "#FFFFFF",
            shellBorder: "#D4D0DA",
            borderScale: 1
        },
        {
            name: "Gelap",
            light: false,
            bg: "#131315",
            card: "#1C1B1D",
            cardElevated: "#252429",
            cardHover: "#302F36",
            text: "#E5E1E4",
            muted: "#A1A1AA",
            subtle: "#8B8B94",
            emerald: "#4BE277",
            emeraldBright: "#86EFAC",
            emeraldTint: "#052E16",
            sky: "#60A5FA",
            skySoft: "#BFDBFE",
            amber: "#FBBF24",
            crimson: "#EF4444",
            crimsonSoft: "#FCA5A5",
            crimsonTint: "#450A0A",
            accent: "#4BE277",
            accentText: "#052E16",
            shellBorder: "#2A2A2C",
            borderScale: 1
        },
        {
            name: "Brutal",
            light: false,
            bg: "#050507",
            card: "#141418",
            cardElevated: "#1F1D18",
            cardHover: "#2D291E",
            text: "#FAFAFA",
            muted: "#B4A99A",
            subtle: "#8F8882",
            emerald: "#22C55E",
            emeraldBright: "#4BE277",
            emeraldTint: "#003915",
            sky: "#3E90FF",
            skySoft: "#AAC7FF",
            amber: "#FF9F0A",
            crimson: "#DC2626",
            crimsonSoft: "#FFB4AB",
            crimsonTint: "#3B1214",
            accent: "#FF9F0A",
            accentText: "#050507",
            shellBorder: "#FF9F0A",
            borderScale: 2
        }
    ]

    property int index: 0
    readonly property var selected: palettes[index] || palettes[0]
    readonly property bool isLight: selected.light

    // Surfaces
    readonly property color bg: selected.bg
    readonly property color card: selected.card
    readonly property color cardElevated: selected.cardElevated
    readonly property color cardHover: selected.cardHover
    readonly property color surfaceHigh: selected.cardHover

    // Foregrounds
    readonly property color text: selected.text
    readonly property color muted: selected.muted
    readonly property color subtle: selected.subtle

    // Accents
    readonly property color emerald: selected.emerald
    readonly property color emeraldBright: selected.emeraldBright
    readonly property color emeraldTint: selected.emeraldTint
    readonly property color sky: selected.sky
    readonly property color skySoft: selected.skySoft
    readonly property color skyDeep: "#0B4CA8"
    readonly property color skyMid: "#11244A"
    readonly property color amber: selected.amber
    readonly property color crimson: selected.crimson
    readonly property color crimsonSoft: selected.crimsonSoft
    readonly property color crimsonTint: selected.crimsonTint
    readonly property color error: selected.crimson
    readonly property color errorSoft: selected.crimsonSoft
    readonly property color errorTint: selected.crimsonTint
    readonly property color accent: selected.accent
    readonly property color accentText: selected.accentText
    readonly property color shellBorder: selected.shellBorder
    readonly property int borderScale: selected.borderScale

    // Ghost Outlines tuned for light & dark themes
    readonly property color ghostBorder: isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.06)
    readonly property color ghostBorderStrong: isLight ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(1, 1, 1, 0.14)

    // Radii
    readonly property int radiusSm: 6
    readonly property int radiusDefault: 12
    readonly property int radiusMd: 16
    readonly property int radiusLg: 22
    readonly property int radiusXl: 28

    // Motion Timings (NotchOS Spec)
    property bool motionEnabled: true
    readonly property int durationState: 120
    readonly property int durationEnter: 280
    readonly property int durationExit: 180

    // Typography Families
    property string fontDisplay: "sans-serif"
    property string fontBody: "sans-serif"
    property string fontMono: "monospace"
}
