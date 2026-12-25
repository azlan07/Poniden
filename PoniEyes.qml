pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

// Eye styles:
// 0 = NotchOS   (crisp white pill eyes)
// 1 = Biasa     (sky-blue glowing round eyes)
// 2 = Kucing    (vertical white eyes + 3-line animated whiskers)
// 3 = Buas      (sharp amber eyes + vertical dark slit pupils)
// 4 = Sharingan (red iris, three tomoe)
// 5 = Mangekyo  (red iris, three ringed blades)
// Every style can also sleep, ask, smile and be surprised, see "mood".
Item {
    id: eyes
    property bool showEyes: true
    property int styleIndex: 0
    property int sizeIndex: 1 // 0 = Kecil, 1 = Normal, 2 = Besar
    // 0 = Otomatis, 1 = Tidur, 2 = Bertanya, 3 = Senang, 4 = Kaget
    property int mood: 0
    property bool markAbove: false // put z, ? and ! above the eyes instead of beside them
    property color lidColor: PoniTheme.bg // must match the surface behind the eyes

    readonly property bool notchStyle: styleIndex === 0
    readonly property bool skyStyle: styleIndex === 1
    readonly property bool catStyle: styleIndex === 2
    readonly property bool wildStyle: styleIndex === 3
    readonly property bool irisStyle: styleIndex === 4 || styleIndex === 5
    readonly property color accent: skyStyle ? PoniTheme.sky : wildStyle ? PoniTheme.amber
        : irisStyle ? "#E11414" : PoniTheme.text

    readonly property real sizeScale: sizeIndex === 0 ? 0.85 : sizeIndex === 2 ? (irisStyle ? 1.1 : 1.18) : 1.0
    readonly property int eyeBox: irisStyle ? 22 : 16
    readonly property real eyeWidth: notchStyle ? 8.5 : catStyle ? 6.5 : skyStyle ? 9.5 : irisStyle ? 22 : 14
    readonly property int faceWidth: catStyle ? 48 : wildStyle ? 40 : irisStyle ? 47 : 32
    width: showEyes ? faceWidth : 0
    height: irisStyle ? 22 : 18
    property real opening: 1
    property real gaze: 0
    property real wink: 1
    property real hopY: 0
    property real spin: 0
    property real drift: 0.5 // 0 to 1, one floating "z"
    readonly property bool moving: showEyes && visible && PoniTheme.motionEnabled

    property int autoMood: 0
    readonly property int shownMood: mood > 0 ? mood : autoMood
    property real sleepy: shownMood === 1 ? 1 : 0
    property real asking: shownMood === 2 ? 1 : 0
    property real happy: shownMood === 3 ? 1 : 0
    property real shocked: shownMood === 4 ? 1 : 0
    Behavior on sleepy { enabled: eyes.moving; NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
    Behavior on asking { enabled: eyes.moving; NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
    Behavior on happy { enabled: eyes.moving; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on shocked { enabled: eyes.moving; NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

    property var remainingMoves: []
    property int lastMove: -1
    property int lastAutoMood: 1

    function triggerBlink() {
        if (showEyes && shownMood !== 1) blinkTwice.restart()
    }

    // Shows one mood for a while, then returns to normal. A mood picked in the settings wins.
    function express(wanted, duration) {
        if (!showEyes || mood > 0) {
            triggerBlink()
            return
        }
        autoMood = wanted
        moodHold.interval = duration
        moodHold.restart()
    }

    function expressNext(duration) {
        lastAutoMood = lastAutoMood % 4 + 1
        express(lastAutoMood, duration)
    }

    function wake() {
        if (autoMood === 1) express(4, 900)
        nap.restart()
    }

    function waitForNextMove() {
        if (moving && shownMood !== 1) {
            delay.interval = 2100 + Math.floor(Math.random() * 2200)
            delay.restart()
        }
    }

    onMovingChanged: {
        if (moving) {
            waitForNextMove()
        } else {
            for (const animation of [delay, glance, blinkTwice, winkOnce, hop, shake, spinOnce, floatZ, moodHold])
                animation.stop()
            autoMood = 0
            gaze = 0
            opening = 1
            wink = 1
            hopY = 0
            spin = 0
            drift = 0.5
        }
    }

    onShownMoodChanged: {
        if (!moving) return
        if (shownMood === 3) hop.restart()
        if (shownMood === 4) {
            shake.restart()
            if (irisStyle) spinOnce.restart()
        }
        if (shownMood !== 1) waitForNextMove()
    }
    onStyleIndexChanged: { if (moving && irisStyle) spinOnce.restart() }

    Item {
        id: faceGroup
        width: eyes.faceWidth
        height: eyes.height
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: eyes.hopY
        anchors.left: parent.left
        scale: eyes.sizeScale
        rotation: (eyes.irisStyle ? -4 : -7) * eyes.asking
        Behavior on scale {
            enabled: PoniTheme.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: eyes.showEyes ? 2 : 0
            delegate: Item {
                id: eye
                required property int index
                readonly property real center: width / 2
                readonly property real middle: height / 2
                readonly property real aperture: (index === 1 ? Math.min(eyes.opening, eyes.wink) : eyes.opening)
                    * (1 - 0.9 * eyes.sleepy) * (index === 1 ? 1 - (eyes.irisStyle ? 0.6 : 0.42) * eyes.asking : 1)
                x: (eyes.catStyle ? 9 : eyes.wildStyle ? 1 : 0)
                    + index * (eyes.wildStyle ? 22 : eyes.catStyle ? 14 : eyes.irisStyle ? 25 : 16)
                    + eyes.gaze + 1.5 * eyes.asking
                width: eyes.eyeBox
                height: eyes.height

                // Open eye: blinks, narrows one side when asking, widens when surprised.
                Item {
                    anchors.fill: parent
                    opacity: Math.min(1, 2 - 2 * eyes.sleepy)
                    visible: opacity > 0
                    transform: Scale {
                        origin.x: eye.center
                        origin.y: eye.middle
                        xScale: 1 + (eyes.irisStyle ? 0.06 : 0.18) * eyes.shocked
                        yScale: (eyes.irisStyle ? 1 : eye.aperture) * (1 + (eyes.irisStyle ? 0.06 : 0.22) * eyes.shocked)
                    }

                    // Soft radial glow for Biasa (sky) and Buas (amber)
                    Shape {
                        anchors.fill: parent
                        visible: eyes.skyStyle || eyes.wildStyle
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillGradient: RadialGradient {
                                centerX: 8
                                centerY: 9
                                focalX: 8
                                focalY: 9
                                centerRadius: 8
                                GradientStop { position: 0.15; color: eyes.wildStyle ? "#80FF9F0A" : "#683E90FF" }
                                GradientStop { position: 1.0; color: eyes.wildStyle ? "#00FF9F0A" : "#003E90FF" }
                            }
                            PathRectangle { width: 16; height: 18 }
                        }
                    }

                    // NotchOS pill, Biasa circle, Kucing oval. A Shape, because a scaled Rectangle gets jagged corners.
                    Shape {
                        id: pill
                        anchors.centerIn: parent
                        visible: !eyes.wildStyle && !eyes.irisStyle
                        width: eyes.eyeWidth
                        height: eyes.skyStyle ? 9.5 : 12
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillColor: eyes.accent
                            PathRectangle { width: pill.width; height: pill.height; radius: pill.width / 2 }
                        }
                    }

                    Loader {
                        active: eyes.irisStyle
                        anchors.fill: parent
                        sourceComponent: PoniIris {
                            mangekyo: eyes.styleIndex === 5
                            rotation: eyes.spin
                        }
                    }

                    // The iris must not be squashed: almond-shaped lids close over it instead.
                    Shape {
                        anchors.fill: parent
                        visible: eyes.irisStyle && eye.aperture < 0.99
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillColor: eyes.lidColor
                            fillRule: ShapePath.OddEvenFill
                            PathRectangle { x: -3; y: -1; width: 28; height: 24 }
                            PathMove { x: -3; y: 11 }
                            PathQuad { x: 25; y: 11; controlX: 11; controlY: 11 - 32 * eye.aperture }
                            PathQuad { x: -3; y: 11; controlX: 11; controlY: 11 + 32 * eye.aperture }
                        }
                    }

                    // Buas: sharp amber eye + vertical dark slit pupil
                    Loader {
                        active: eyes.wildStyle
                        anchors.fill: parent
                        sourceComponent: Item {
                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeWidth: -1
                                    fillColor: PoniTheme.amber
                                    PathSvg {
                                        path: eye.index === 0 ? "M 1 4 L 15 8 L 6.5 14 Z"
                                            : "M 15 4 L 1 8 L 9.5 14 Z"
                                    }
                                }
                            }
                            Rectangle {
                                x: 7 + eyes.gaze * 0.2
                                y: 6.5
                                width: 1.8
                                height: 5.5
                                radius: 0.9
                                color: "#050507"
                            }
                        }
                    }

                    // Senang: the lower lid rises and leaves a smiling crescent.
                    Shape {
                        id: lid
                        readonly property real side: eyes.eyeWidth / 2 + 1
                        readonly property real floor: eye.height + 1
                        readonly property real crest: floor - eyes.happy
                            * (floor - eye.middle - (eyes.irisStyle || eyes.wildStyle ? 0.5 : -1))
                        readonly property real corner: Math.min(floor, crest + eyes.eyeWidth * 0.3)
                        anchors.fill: parent
                        visible: eyes.happy > 0.01
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillColor: eyes.lidColor
                            startX: eye.center - lid.side
                            startY: lid.floor
                            PathLine { x: eye.center - lid.side; y: lid.corner }
                            PathQuad {
                                x: eye.center + lid.side
                                y: lid.corner
                                controlX: eye.center
                                controlY: 2 * lid.crest - lid.corner
                            }
                            PathLine { x: eye.center + lid.side; y: lid.floor }
                        }
                    }
                }

                // Tidur: closed eyelid
                Shape {
                    id: closedLid
                    readonly property real reach: eyes.irisStyle ? 8 : eyes.catStyle ? 4.5 : 5.5
                    anchors.fill: parent
                    opacity: Math.max(0, 2 * eyes.sleepy - 1)
                    visible: opacity > 0
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: eyes.accent
                        strokeWidth: eyes.irisStyle ? 2.6 : 2.2
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        startX: eye.center - closedLid.reach
                        startY: eye.middle
                        PathQuad {
                            x: eye.center + closedLid.reach
                            y: eye.middle
                            controlX: eye.center
                            controlY: eye.middle + closedLid.reach
                        }
                    }
                }
            }
        }

        // Cat Whiskers (Style 2)
        Item {
            objectName: "catWhiskers"
            visible: eyes.showEyes && eyes.catStyle
            x: eyes.gaze
            width: 48
            height: 18

            Repeater {
                model: eyes.showEyes && eyes.catStyle ? 2 : 0
                delegate: Shape {
                    id: whisker
                    required property int index
                    readonly property bool rightSide: index === 1
                    readonly property real blink: 1 - (rightSide ? Math.min(eyes.opening, eyes.wink) : eyes.opening)
                    width: parent.width
                    height: parent.height
                    preferredRendererType: Shape.CurveRenderer

                    transform: Rotation {
                        origin.x: whisker.rightSide ? 38 : 10
                        origin.y: 9
                        angle: (whisker.rightSide ? -1 : 1)
                            * (Math.sin(whisker.blink * Math.PI * 2) * 7 + 9 * eyes.happy - 9 * eyes.sleepy)
                    }

                    ShapePath {
                        strokeColor: PoniTheme.text
                        strokeWidth: 1.15
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        PathSvg {
                            path: whisker.rightSide
                                ? "M 38 6 L 46 4.5 M 38 9 L 47 9 M 37.5 12 L 45.5 13.5"
                                : "M 2 4.5 L 10 6 M 1 9 L 10 9 M 2.5 13.5 L 10.5 12"
                        }
                    }
                }
            }
        }
    }

    // z, ? or ! next to the face
    Text {
        objectName: "eyeMark"
        readonly property real strength: Math.max(eyes.asking, eyes.shocked)
        visible: eyes.showEyes && opacity > 0
        text: eyes.sleepy > 0 ? "z" : eyes.asking > 0 ? "?" : "!"
        opacity: Math.max(0, Math.min(1, eyes.sleepy > 0 ? eyes.sleepy * Math.sin(Math.PI * eyes.drift) : strength))
        x: (eyes.markAbove ? eyes.faceWidth / 2 - width / 2 : eyes.faceWidth * (1 + eyes.sizeScale) / 2 + 2)
            + (eyes.sleepy > 0 ? 3 * eyes.drift : 2 * eyes.asking)
        y: (eyes.markAbove ? -height + (eyes.irisStyle ? 2 : 5) : (eyes.height - height) / 2 - 1)
            + (eyes.sleepy > 0 ? 3 - 6 * eyes.drift : 0)
        scale: eyes.sleepy > 0 ? 0.75 + 0.35 * eyes.drift : Math.max(0.01, strength)
        color: eyes.accent
        font.family: PoniTheme.fontDisplay
        font.pixelSize: 13
        font.weight: Font.Bold
    }

    Timer {
        id: delay
        onTriggered: {
            if (eyes.autoMood > 0) return // moodHold starts the next move
            if (eyes.remainingMoves.length === 0) {
                eyes.remainingMoves = [0, 1, 2, 3]
                if (eyes.lastMove >= 0) {
                    eyes.remainingMoves.splice(eyes.lastMove, 1)
                    eyes.remainingMoves.push(eyes.lastMove)
                    // One mood after each full round of glances, blinks and winks.
                    if (eyes.mood === 0) {
                        eyes.express(2 + Math.floor(Math.random() * 3), 1900)
                        return
                    }
                }
            }
            const count = eyes.remainingMoves.length
            const choices = count === 4 && eyes.lastMove >= 0 ? 3 : count
            const pick = Math.floor(Math.random() * choices)
            const action = eyes.remainingMoves.splice(pick, 1)[0]
            eyes.lastMove = action

            if (action < 2) {
                lookOut.to = action === 0 ? -3 : 3
                glance.start()
            } else if (action === 2) {
                blinkTwice.start()
            } else {
                winkOnce.start()
            }
        }
    }

    Timer {
        id: moodHold
        onTriggered: {
            eyes.autoMood = 0
            eyes.waitForNextMove()
        }
    }

    // Left alone for three minutes: a short nap.
    Timer {
        id: nap
        interval: 180000
        repeat: true
        running: eyes.moving && eyes.mood === 0
        onTriggered: eyes.express(1, 45000)
    }

    // One "z" per breath, with a rest in between to keep the CPU quiet.
    Timer {
        interval: 6000
        repeat: true
        triggeredOnStart: true
        running: eyes.moving && eyes.shownMood === 1
        onTriggered: floatZ.restart()
    }
    NumberAnimation { id: floatZ; target: eyes; property: "drift"; from: 0; to: 1; duration: 1900; easing.type: Easing.InOutSine }

    NumberAnimation { id: spinOnce; target: eyes; property: "spin"; from: 0; to: 360; duration: 900; easing.type: Easing.InOutCubic }

    SequentialAnimation {
        id: hop
        loops: 2
        NumberAnimation { target: eyes; property: "hopY"; to: -2; duration: 130; easing.type: Easing.OutQuad }
        NumberAnimation { target: eyes; property: "hopY"; to: 0; duration: 150; easing.type: Easing.InQuad }
    }

    SequentialAnimation {
        id: shake
        loops: 2
        NumberAnimation { target: eyes; property: "gaze"; to: -1.5; duration: 45 }
        NumberAnimation { target: eyes; property: "gaze"; to: 1.5; duration: 70 }
        NumberAnimation { target: eyes; property: "gaze"; to: 0; duration: 45 }
    }

    SequentialAnimation {
        id: glance
        onFinished: eyes.waitForNextMove()
        NumberAnimation { id: lookOut; target: eyes; property: "gaze"; duration: 180; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 460 }
        NumberAnimation { target: eyes; property: "gaze"; to: 0; duration: 160; easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: blinkTwice
        loops: 2
        onFinished: eyes.waitForNextMove()
        NumberAnimation { target: eyes; property: "opening"; to: 0.14; duration: 65 }
        PauseAnimation { duration: 40 }
        NumberAnimation { target: eyes; property: "opening"; to: 1; duration: 105 }
        PauseAnimation { duration: 105 }
    }

    SequentialAnimation {
        id: winkOnce
        onFinished: eyes.waitForNextMove()
        NumberAnimation { target: eyes; property: "wink"; to: 0.12; duration: 75 }
        PauseAnimation { duration: 135 }
        NumberAnimation { target: eyes; property: "wink"; to: 1; duration: 125 }
    }
}
