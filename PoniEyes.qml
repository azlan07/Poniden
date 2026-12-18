pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

// 4 Eye Styles from Stitch 01_idle_eyes_notchos:
// 0 = NotchOS (Crisp white Presence Pill eyes)
// 1 = Biasa   (Sky-blue glowing round eyes)
// 2 = Kucing  (Vertical white eyes + 3-line animated whiskers)
// 3 = Buas    (Sharp amber/gold eyes + vertical dark slit pupils)
Item {
    id: eyes
    property bool showEyes: true
    property int styleIndex: 0
    property int sizeIndex: 1 // 0 = Kecil, 1 = Normal, 2 = Besar

    readonly property bool notchStyle: styleIndex === 0
    readonly property bool skyStyle: styleIndex === 1
    readonly property bool catStyle: styleIndex === 2
    readonly property bool wildStyle: styleIndex === 3
    readonly property bool rippleStyle: styleIndex === 4
    readonly property bool spiralStyle: styleIndex === 5
    // Archimedean spiral around (8, 9), drawn once for the Pusaran iris.
    readonly property string spiralPath: {
        let path = "M 8 9"
        for (let i = 1; i <= 40; ++i) {
            const angle = i * Math.PI / 10, radius = i * 0.13
            path += " L " + (8 + radius * Math.cos(angle)).toFixed(2) + " " + (9 + radius * Math.sin(angle)).toFixed(2)
        }
        return path
    }
    readonly property real sizeScale: sizeIndex === 0 ? 0.85 : sizeIndex === 2 ? 1.18 : 1.0
    readonly property int faceWidth: catStyle ? 48 : wildStyle ? 40 : 32
    width: showEyes ? faceWidth : 0
    height: 18
    property real opening: 1
    property real gaze: 0
    property real wink: 1
    readonly property bool moving: showEyes && visible && PoniTheme.motionEnabled

    property var remainingMoves: []
    property int lastMove: -1

    function triggerBlink() {
        if (!showEyes) return
        blinkTwice.restart()
    }

    function waitForNextMove() {
        if (moving) {
            delay.interval = 2100 + Math.floor(Math.random() * 2200)
            delay.restart()
        }
    }

    onMovingChanged: {
        if (moving) {
            waitForNextMove()
        } else {
            delay.stop()
            glance.stop()
            blinkTwice.stop()
            winkOnce.stop()
            gaze = 0
            opening = 1
            wink = 1
        }
    }

    Item {
        id: faceGroup
        width: eyes.faceWidth
        height: 18
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        scale: eyes.sizeScale
        Behavior on scale {
            enabled: PoniTheme.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: eyes.showEyes ? 2 : 0
            delegate: Item {
                id: eye
                required property int index
                x: (eyes.catStyle ? 9 : eyes.wildStyle ? 1 : 0)
                    + index * (eyes.wildStyle ? 22 : eyes.catStyle ? 14 : 16) + eyes.gaze
                width: 16
                height: 18
                transform: Scale {
                    origin.x: 8
                    origin.y: 9
                    yScale: eye.index === 1 ? Math.min(eyes.opening, eyes.wink) : eyes.opening
                }

                // Soft radial glow for Biasa (sky) and Hewan Buas (amber)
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

                // Style 0: NotchOS White Pills | Style 1: Biasa Sky Round | Style 2: Kucing White Oval
                Rectangle {
                    visible: !eyes.wildStyle && !eyes.rippleStyle && !eyes.spiralStyle
                    anchors.centerIn: parent
                    width: eyes.notchStyle ? 8.5 : eyes.catStyle ? 6.5 : 9.5
                    height: eyes.notchStyle ? 12 : eyes.catStyle ? 12 : 9.5
                    radius: width / 2
                    color: eyes.skyStyle ? PoniTheme.sky : PoniTheme.text
                    antialiasing: true

                    Behavior on width { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on height { enabled: PoniTheme.motionEnabled; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on color { enabled: PoniTheme.motionEnabled; ColorAnimation { duration: 160 } }
                }

                // Style 4: Riak (aqua water ripples) | Style 5: Pusaran (red iris with a spiral)
                Loader {
                    active: eyes.rippleStyle || eyes.spiralStyle
                    anchors.fill: parent
                    sourceComponent: Item {
                        Rectangle {
                            x: 1; y: 2; width: 14; height: 14; radius: 7
                            color: eyes.rippleStyle ? "#5EEAD4" : "#E11D48"
                        }
                        Repeater {
                            model: eyes.rippleStyle ? [8.5] : []
                            delegate: Rectangle {
                                required property int modelData
                                x: 8 - width / 2; y: 9 - height / 2
                                width: modelData; height: modelData; radius: modelData / 2
                                color: "transparent"
                                border.width: 1.5
                                border.color: "#0F3D3A"
                            }
                        }
                        Rectangle {
                            visible: eyes.rippleStyle
                            x: 6.5; y: 7.5; width: 3; height: 3; radius: 1.5
                            color: "#0F3D3A"
                        }
                        Shape {
                            anchors.fill: parent
                            visible: eyes.spiralStyle
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: "#18060A"
                                strokeWidth: 1.4
                                capStyle: ShapePath.RoundCap
                                PathSvg { path: eyes.spiralPath }
                            }
                        }
                    }
                }

                // Style 3: Hewan Buas (Sharp amber/gold + vertical dark slit pupil)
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
                        angle: (whisker.rightSide ? -1 : 1) * Math.sin(whisker.blink * Math.PI * 2) * 7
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

    Timer {
        id: delay
        onTriggered: {
            if (eyes.remainingMoves.length === 0) {
                eyes.remainingMoves = [0, 1, 2, 3]
                if (eyes.lastMove >= 0) {
                    eyes.remainingMoves.splice(eyes.lastMove, 1)
                    eyes.remainingMoves.push(eyes.lastMove)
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
