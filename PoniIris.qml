import QtQuick
import QtQuick.Shapes

// Red iris drawn as vectors in a 200 x 200 box centred on the pupil, so it stays sharp at any size.
Item {
    id: iris
    property bool mangekyo: false // false = three tomoe, true = three ringed blades

    Shape {
        width: 200
        height: 200
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: iris.width / 200; yScale: iris.height / 200 }

        // Disc: plain red, or the black rim of the Mangekyo.
        ShapePath {
            strokeWidth: -1
            fillColor: iris.mangekyo ? "#000000" : "#FF0100"
            PathAngleArc { centerX: 100; centerY: 100; radiusX: 100; radiusY: 100; sweepAngle: 360 }
        }
        // The tomoe ring is 3 units wide, which vanishes on small eyes; never thinner than 0.8 px.
        ShapePath {
            strokeWidth: iris.mangekyo ? -1 : Math.max(3, 160 / Math.max(1, iris.width))
            strokeColor: "#000000"
            fillColor: "transparent"
            PathAngleArc { centerX: 100; centerY: 100; radiusX: 64.3; radiusY: 64.3; sweepAngle: 360 }
        }
    }

    Shape {
        width: 200
        height: 200
        visible: !iris.mangekyo
        preferredRendererType: Shape.CurveRenderer
        transform: [Translate { x: 100; y: 100 }, Scale { xScale: iris.width / 200; yScale: iris.height / 200 }]
        ShapePath {
            strokeWidth: -1
            fillColor: "#000000"
            PathSvg {
                path: "M -17.8 0 a 17.8 17.8 0 1 0 35.6 0 a 17.8 17.8 0 1 0 -35.6 0 Z "
            + "M -63.8 14 C -78 14 -91 5 -92.5 -11 C -90 -3 -85 1.5 -77.8 1 A 14 14 0 1 1 -63.8 14 Z "
            + "M 19.8 -62.3 C 26.9 -74.5 41.2 -81.3 55.8 -74.6 C 47.6 -76.4 41.2 -74.4 38 -67.9 A 14 14 0 1 1 19.8 -62.3 Z "
            + "M 44 48.3 C 51.1 60.5 49.8 76.3 36.7 85.6 C 42.4 79.4 43.8 72.9 39.8 66.9 A 14 14 0 1 1 44 48.3 Z"
            }
        }
    }

    Shape {
        width: 200
        height: 200
        visible: iris.mangekyo
        preferredRendererType: Shape.CurveRenderer
        transform: [Translate { x: 100; y: 100 }, Scale { xScale: iris.width / 200; yScale: iris.height / 200 }]
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: RadialGradient {
                centerX: 0; centerY: 0; focalX: 0; focalY: 0; centerRadius: 100
                GradientStop { position: 0; color: "#D10A00" }
                GradientStop { position: 0.45; color: "#C20700" }
                GradientStop { position: 0.7; color: "#A80500" }
                GradientStop { position: 1; color: "#7C0200" }
            }
            PathSvg {
                path: "M -90.6 -31.5 L -62 -27 C -58.5 -35.5 -54 -43 -48.9 -50 C -49.5 -54.5 -48.8 -59.4 -47 -63.5 C -38.3 -83.1 -4.2 -79.4 12.8 -73.1 C 19.1 -70.8 25 -67.6 30.8 -63.8 L 46.2 -84 A 95.8 95.8 0 0 0 -90.6 -31.5 Z "
            + "M 73.1 -61.8 L 54.7 -39.7 C 60 -32.5 64.2 -25.3 67.5 -18 C 71.9 -16 75.8 -13 78.5 -9.4 C 91.1 7.6 73 33.6 60.6 44.3 C 56 48.4 51.3 52 45.7 55.2 L 57.2 76.8 A 95.8 95.8 0 0 0 73.1 -61.8 Z "
            + "M 25.9 92.2 L 13.5 66.5 C 2.5 68.3 -8.5 68.5 -18.9 67.3 C -22.6 70.2 -27.5 72.2 -32 72.5 C -52.8 74 -66.5 43.3 -69.6 26.1 C -70.7 19.5 -71.1 12.9 -70.8 6 L -95.8 3 A 95.8 95.8 0 0 0 25.9 92.2 Z "
            + "M 55.9 -18.7 C 53.5 -33.7 25.3 -60.1 8 -54.8 C -1.8 -51.8 -2.5 -44.4 -7.7 -38.5 C -19.2 -25.4 -32.7 -28.7 -44.2 -39.1 C -55.9 -29.5 -64.7 8.1 -51.5 20.5 C -44 27.5 -37.2 24.4 -29.5 25.9 C -12.4 29.3 -8.5 42.7 -11.8 57.8 C 2.4 63.2 39.4 52 43.5 34.3 C 45.8 24.3 39.7 20 37.2 12.6 C 31.6 -3.9 41.2 -14 56 -18.7 Z "
            + "M -21.2 0 a 21.2 21.2 0 1 0 42.4 0 a 21.2 21.2 0 1 0 -42.4 0 Z "
            + "M 44.9 3.8 a 14.4 14.4 0 1 0 28.8 0 a 14.4 14.4 0 1 0 -28.8 0 Z "
            + "M -48.2 48.9 a 14.4 14.4 0 1 0 28.8 0 a 14.4 14.4 0 1 0 -28.8 0 Z "
            + "M -39.9 -53.7 a 14.4 14.4 0 1 0 28.8 0 a 14.4 14.4 0 1 0 -28.8 0 Z"
            }
        }
    }
}
