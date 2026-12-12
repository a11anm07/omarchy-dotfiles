import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Native macOS SF Symbols `switch.2` Control Center menu bar icon:
// top outlined toggle pill (knob left) over bottom filled toggle pill with
// true OddEvenFill transparent circular cutout (knob right).
Item {
  id: root

  property color color: Commons.Color.foreground
  property bool active: false

  readonly property real s: Style.fontScale

  width: Math.round(16 * s)
  height: Math.round(14 * s)
  implicitWidth: width
  implicitHeight: height

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Top switch: outlined capsule track (x=1.0..15.0, y=1.1..6.3, r=2.6).
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.color
      strokeWidth: 1.25 * root.s
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      startX: 3.6 * root.s; startY: 1.1 * root.s
      PathLine { x: 12.4 * root.s; y: 1.1 * root.s }
      PathArc {
        x: 12.4 * root.s; y: 6.3 * root.s
        radiusX: 2.6 * root.s; radiusY: 2.6 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 3.6 * root.s; y: 6.3 * root.s }
      PathArc {
        x: 3.6 * root.s; y: 1.1 * root.s
        radiusX: 2.6 * root.s; radiusY: 2.6 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Top switch: solid circular knob on left (cx=3.7, cy=3.7, r=1.55).
    ShapePath {
      fillColor: root.color
      strokeWidth: 0
      startX: 5.25 * root.s; startY: 3.7 * root.s
      PathArc {
        x: 2.15 * root.s; y: 3.7 * root.s
        radiusX: 1.55 * root.s; radiusY: 1.55 * root.s
        direction: PathArc.Clockwise
      }
      PathArc {
        x: 5.25 * root.s; y: 3.7 * root.s
        radiusX: 1.55 * root.s; radiusY: 1.55 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Bottom switch: filled capsule with transparent circular cutout on right.
    ShapePath {
      fillColor: root.color
      fillRule: ShapePath.OddEvenFill
      strokeWidth: 0
      startX: 3.6 * root.s; startY: 7.8 * root.s
      PathLine { x: 12.4 * root.s; y: 7.8 * root.s }
      PathArc {
        x: 12.4 * root.s; y: 13.0 * root.s
        radiusX: 2.6 * root.s; radiusY: 2.6 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 3.6 * root.s; y: 13.0 * root.s }
      PathArc {
        x: 3.6 * root.s; y: 7.8 * root.s
        radiusX: 2.6 * root.s; radiusY: 2.6 * root.s
        direction: PathArc.Clockwise
      }
      // Cutout circle on right (cx=12.3, cy=10.4, r=1.65).
      PathMove { x: 13.95 * root.s; y: 10.4 * root.s }
      PathArc {
        x: 10.65 * root.s; y: 10.4 * root.s
        radiusX: 1.65 * root.s; radiusY: 1.65 * root.s
        direction: PathArc.Clockwise
      }
      PathArc {
        x: 13.95 * root.s; y: 10.4 * root.s
        radiusX: 1.65 * root.s; radiusY: 1.65 * root.s
        direction: PathArc.Clockwise
      }
    }
  }
}
