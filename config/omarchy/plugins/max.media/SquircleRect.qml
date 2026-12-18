import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "SquircleMath.js" as SquircleMath

// Drop-in Rectangle replacement using Apple / Figma 60% G2 continuous corners.
// Renders via Qt 6 GPU CurveRenderer for crisp anti-aliased fills and strokes.
// Set `maskContent: true` to clip child content (e.g. album art) to the squircle.
Item {
  id: root

  property real radius: 0
  property real cornerSmoothing: 0.6
  property color color: "transparent"
  property real borderWidth: 0
  property color borderColor: "transparent"
  property bool maskContent: false

  default property alias contentData: contentHolder.data

  readonly property real _strokeInset: borderWidth > 0 ? borderWidth / 2 : 0
  readonly property string _fillPath: SquircleMath.buildSquirclePath(
    width, height, radius, cornerSmoothing, _strokeInset
  )

  // Background fill (drawn below content)
  Shape {
    id: bgShape
    anchors.fill: parent
    visible: root.width > 0 && root.height > 0 && (root.color.a > 0 || (root.borderWidth > 0 && root.borderColor.a > 0 && !root.maskContent))
    preferredRendererType: Shape.CurveRenderer
    asynchronous: false
    z: -1

    ShapePath {
      fillColor: root.color
      strokeColor: (!root.maskContent && root.borderWidth > 0) ? root.borderColor : "transparent"
      strokeWidth: (!root.maskContent && root.borderWidth > 0) ? root.borderWidth : 0
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root._fillPath }
    }
  }

  // Child content container (optionally masked to the exact squircle silhouette)
  Item {
    id: contentHolder
    anchors.fill: parent
    layer.enabled: root.maskContent
    layer.smooth: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: squircleMask
      maskThresholdMin: 0.5
      maskSpreadAtMin: 1.0
    }
  }

  // Offscreen mask source (only instantiated/rendered when maskContent is true)
  Shape {
    id: squircleMask
    anchors.fill: parent
    visible: false
    layer.enabled: root.maskContent
    layer.smooth: true
    preferredRendererType: Shape.CurveRenderer
    asynchronous: false

    ShapePath {
      fillColor: "#FFFFFF"
      strokeColor: "transparent"
      strokeWidth: 0
      PathSvg {
        path: root.maskContent
          ? SquircleMath.buildSquirclePath(root.width, root.height, root.radius, root.cornerSmoothing, 0)
          : ""
      }
    }
  }

  // Foreground border overlay when maskContent is enabled (so the crisp border
  // sits cleanly on top of masked imagery like album art).
  Shape {
    id: borderOverlay
    anchors.fill: parent
    visible: root.maskContent && root.borderWidth > 0 && root.borderColor.a > 0 && root.width > 0 && root.height > 0
    preferredRendererType: Shape.CurveRenderer
    asynchronous: false
    z: 10

    ShapePath {
      fillColor: "transparent"
      strokeColor: root.borderColor
      strokeWidth: root.borderWidth
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root._fillPath }
    }
  }
}
