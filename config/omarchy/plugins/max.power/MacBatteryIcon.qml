import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Sleek 2:1 elongated rounded pill following the adaptive bar foreground color
// (turning Apple System Red with white numerals at <= 20% while discharging),
// with high-contrast optically centered percentage (and charging bolt while charging).
Item {
  id: root

  property real fraction: 1.0
  property bool charging: false
  property bool discharging: true
  property color color: Commons.Color.foreground
  property int lowThreshold: 20

  readonly property real s: Style.fontScale
  readonly property real clampedFraction: Math.max(0, Math.min(1, isFinite(fraction) ? fraction : 0))
  readonly property int percentValue: Math.round(clampedFraction * 100)
  readonly property bool isLow: discharging && !charging && percentValue <= lowThreshold
  readonly property color pillColor: isLow ? "#FF3B30" : root.color
  readonly property bool isLightPill: !isLow && Util.luminance(root.color) >= 0.35
  readonly property color inkColor: isLow ? "#FFFFFF" : (isLightPill ? "#000000" : "#FFFFFF")

  width: Math.max(Math.round(30 * s), Math.ceil(pillContent.implicitWidth + 14 * s))
  height: Math.round(15 * s)
  implicitWidth: width
  implicitHeight: height

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.pillColor
    border.width: 1
    border.color: root.isLow
      ? Qt.rgba(0, 0, 0, 0.16)
      : (root.isLightPill ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.18))
    antialiasing: true

    Behavior on color { ColorAnimation { duration: Style.duration(160) } }
  }

  TextMetrics {
    id: figureMetrics
    font.family: percentText.font.family
    font.pixelSize: percentText.font.pixelSize * 10
    font.weight: percentText.font.weight
    text: "88"
  }

  // Exact vertical shift to center numeral ink (removing unused descender space).
  readonly property real opticalYOffset: {
    var rect = figureMetrics.tightBoundingRect
    var inkCenter = percentText.baselineOffset + (rect.y + rect.height / 2) / 10
    return percentText.height / 2 - inkCenter
  }

  Row {
    id: pillContent
    anchors.centerIn: parent
    spacing: Math.round(2 * root.s)

    Text {
      id: percentText
      textFormat: Text.PlainText
      text: Commons.I18n.formatNumber(root.percentValue)
      color: root.inkColor
      font.family: "SF Pro Text"
      font.pixelSize: Math.max(9, Math.round(11 * root.s))
      font.weight: Font.DemiBold
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: root.opticalYOffset
      renderType: Text.NativeRendering

      Behavior on color { ColorAnimation { duration: Style.duration(160) } }
    }

    Shape {
      visible: root.charging
      width: Math.round(6.5 * root.s)
      height: Math.round(10 * root.s)
      anchors.verticalCenter: parent.verticalCenter
      preferredRendererType: Shape.CurveRenderer
      antialiasing: true

      ShapePath {
        fillColor: root.inkColor
        strokeWidth: 0
        startX: 4.1 * root.s; startY: 0.4 * root.s
        PathLine { x: 0.6 * root.s; y: 5.4 * root.s }
        PathLine { x: 3.1 * root.s; y: 5.4 * root.s }
        PathLine { x: 2.3 * root.s; y: 9.6 * root.s }
        PathLine { x: 5.9 * root.s; y: 4.6 * root.s }
        PathLine { x: 3.4 * root.s; y: 4.6 * root.s }
        PathLine { x: 4.1 * root.s; y: 0.4 * root.s }
      }
    }
  }
}
