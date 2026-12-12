import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Native macOS menu bar connectivity icon: 3-arc Wi-Fi fan with signal bars,
// slashed Wi-Fi when disconnected, and macOS <•••> symbol on Ethernet.
Item {
  id: root

  property string kind: "disconnected" // "wifi" | "ethernet" | "disconnected"
  property int signalStrength: -1      // 0..100, or -1 while pending
  property color color: Commons.Color.foreground

  readonly property real s: Style.fontScale
  readonly property bool isWifi: kind === "wifi"
  readonly property bool isEthernet: kind === "ethernet"
  readonly property bool isDisconnected: !isWifi && !isEthernet

  readonly property real arc1Alpha: isWifi ? (signalStrength < 0 || signalStrength >= 25 ? 1.0 : 0.30) : 0.32
  readonly property real arc2Alpha: isWifi ? (signalStrength < 0 || signalStrength >= 55 ? 1.0 : 0.30) : 0.32
  readonly property real arc3Alpha: isWifi ? (signalStrength < 0 || signalStrength >= 80 ? 1.0 : 0.30) : 0.32

  width: Math.round(16 * s)
  height: Math.round(13 * s)
  implicitWidth: width
  implicitHeight: height

  // Wi-Fi / disconnected fan.
  Item {
    visible: !root.isEthernet
    anchors.fill: parent

    // Base dot.
    Rectangle {
      readonly property real d: 2.4 * root.s
      x: 8.0 * root.s - d / 2
      y: 10.7 * root.s - d / 2
      width: d
      height: d
      radius: d / 2
      color: root.color
      opacity: root.isDisconnected ? 0.35 : 1.0
      antialiasing: true
    }

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      antialiasing: true

      // Inner arc.
      ShapePath {
        fillColor: "transparent"
        strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, root.color.a * root.arc1Alpha)
        strokeWidth: 1.55 * root.s
        capStyle: ShapePath.RoundCap
        PathAngleArc {
          centerX: 8.0 * root.s
          centerY: 10.7 * root.s
          radiusX: 3.5 * root.s
          radiusY: 3.5 * root.s
          startAngle: -134
          sweepAngle: 88
        }
      }

      // Middle arc.
      ShapePath {
        fillColor: "transparent"
        strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, root.color.a * root.arc2Alpha)
        strokeWidth: 1.55 * root.s
        capStyle: ShapePath.RoundCap
        PathAngleArc {
          centerX: 8.0 * root.s
          centerY: 10.7 * root.s
          radiusX: 6.3 * root.s
          radiusY: 6.3 * root.s
          startAngle: -134
          sweepAngle: 88
        }
      }

      // Outer arc.
      ShapePath {
        fillColor: "transparent"
        strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, root.color.a * root.arc3Alpha)
        strokeWidth: 1.55 * root.s
        capStyle: ShapePath.RoundCap
        PathAngleArc {
          centerX: 8.0 * root.s
          centerY: 10.7 * root.s
          radiusX: 9.1 * root.s
          radiusY: 9.1 * root.s
          startAngle: -134
          sweepAngle: 88
        }
      }

      // Diagonal slash when disconnected.
      ShapePath {
        fillColor: "transparent"
        strokeColor: root.isDisconnected ? root.color : "transparent"
        strokeWidth: 1.5 * root.s
        capStyle: ShapePath.RoundCap
        startX: 2.6 * root.s; startY: 1.8 * root.s
        PathLine { x: 13.4 * root.s; y: 11.4 * root.s }
      }
    }
  }

  // Ethernet (<•••>) macOS network icon.
  Item {
    visible: root.isEthernet
    anchors.fill: parent

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      antialiasing: true

      ShapePath {
        fillColor: "transparent"
        strokeColor: root.color
        strokeWidth: 1.45 * root.s
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: 4.5 * root.s; startY: 3.1 * root.s
        PathLine { x: 1.5 * root.s; y: 6.5 * root.s }
        PathLine { x: 4.5 * root.s; y: 9.9 * root.s }
      }

      ShapePath {
        fillColor: "transparent"
        strokeColor: root.color
        strokeWidth: 1.45 * root.s
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: 11.5 * root.s; startY: 3.1 * root.s
        PathLine { x: 14.5 * root.s; y: 6.5 * root.s }
        PathLine { x: 11.5 * root.s; y: 9.9 * root.s }
      }
    }

    Repeater {
      model: [5.6, 8.0, 10.4]
      Rectangle {
        required property real modelData
        readonly property real d: 1.85 * root.s
        x: modelData * root.s - d / 2
        y: 6.5 * root.s - d / 2
        width: d
        height: d
        radius: d / 2
        color: root.color
        antialiasing: true
      }
    }
  }
}
