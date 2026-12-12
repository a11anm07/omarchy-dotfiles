import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Native macOS menu bar Bluetooth rune with paired flanking dots and disabled slash.
Item {
  id: root

  property bool enabled: true
  property bool connected: false
  property color color: Commons.Color.foreground

  readonly property real s: Style.fontScale

  width: Math.round(13 * s)
  height: Math.round(14 * s)
  implicitWidth: width
  implicitHeight: height

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Bluetooth rune.
    ShapePath {
      fillColor: "transparent"
      strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, root.color.a * (root.enabled ? 1.0 : 0.36))
      strokeWidth: 1.35 * root.s
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      startX: 3.6 * root.s; startY: 4.3 * root.s
      PathLine { x: 9.4 * root.s; y: 9.7 * root.s }
      PathLine { x: 6.5 * root.s; y: 12.5 * root.s }
      PathLine { x: 6.5 * root.s; y: 1.5 * root.s }
      PathLine { x: 9.4 * root.s; y: 4.3 * root.s }
      PathLine { x: 3.6 * root.s; y: 9.7 * root.s }
    }

    // Disabled diagonal slash.
    ShapePath {
      fillColor: "transparent"
      strokeColor: !root.enabled ? root.color : "transparent"
      strokeWidth: 1.4 * root.s
      capStyle: ShapePath.RoundCap
      startX: 2.0 * root.s; startY: 2.4 * root.s
      PathLine { x: 11.0 * root.s; y: 11.6 * root.s }
    }
  }

  // Paired-device flanking dots (classic macOS active Bluetooth look).
  Repeater {
    model: root.enabled && root.connected ? [1.7, 11.3] : []
    Rectangle {
      required property real modelData
      readonly property real d: 1.9 * root.s
      x: modelData * root.s - d / 2
      y: 7.0 * root.s - d / 2
      width: d
      height: d
      radius: d / 2
      color: root.color
      antialiasing: true
    }
  }
}
