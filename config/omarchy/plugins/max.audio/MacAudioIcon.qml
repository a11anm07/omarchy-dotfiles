import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Native macOS SF Symbols style menu bar audio icon: rounded speaker cone +
// 0..3 bold round-capped waves, true transparent cutout mute slash, or
// matching rounded over-ear headphones silhouette.
Item {
  id: root

  property real volume: 0.5
  property bool muted: false
  property bool headphones: false
  property color color: Commons.Color.foreground

  readonly property real s: Style.fontScale
  readonly property bool silent: muted || !(volume > 0)

  width: Math.round(20 * s)
  height: Math.round(14.5 * s)
  implicitWidth: width
  implicitHeight: height

  // Speaker silhouette + 3 volume waves + true transparent cutout mute.
  Shape {
    visible: !root.headphones
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Unmuted rounded SF Symbols speaker cone (H = 12.4*s, W = 8.45*s, stem = 6.0*s).
    ShapePath {
      fillColor: !root.silent ? root.color : "transparent"
      strokeWidth: 0
      startX: 2.10 * root.s; startY: 4.25 * root.s
      PathLine { x: 3.30 * root.s; y: 4.25 * root.s }
      PathQuad { controlX: 3.65 * root.s; controlY: 4.25 * root.s; x: 3.93 * root.s; y: 4.04 * root.s }
      PathLine { x: 7.61 * root.s; y: 1.28 * root.s }
      PathArc {
        x: 9.45 * root.s; y: 2.20 * root.s
        radiusX: 1.15 * root.s; radiusY: 1.15 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 9.45 * root.s; y: 12.30 * root.s }
      PathArc {
        x: 7.61 * root.s; y: 13.22 * root.s
        radiusX: 1.15 * root.s; radiusY: 1.15 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 3.93 * root.s; y: 10.46 * root.s }
      PathQuad { controlX: 3.65 * root.s; controlY: 10.25 * root.s; x: 3.30 * root.s; y: 10.25 * root.s }
      PathLine { x: 2.10 * root.s; y: 10.25 * root.s }
      PathArc {
        x: 1.00 * root.s; y: 9.15 * root.s
        radiusX: 1.10 * root.s; radiusY: 1.10 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 1.00 * root.s; y: 5.35 * root.s }
      PathArc {
        x: 2.10 * root.s; y: 4.25 * root.s
        radiusX: 1.10 * root.s; radiusY: 1.10 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Muted speaker upper-right piece (clipped to y <= x - 2.54 for transparent cutout).
    ShapePath {
      fillColor: root.silent ? root.color : "transparent"
      strokeWidth: 0
      startX: 5.44 * root.s; startY: 2.90 * root.s
      PathLine { x: 7.61 * root.s; y: 1.28 * root.s }
      PathArc {
        x: 9.45 * root.s; y: 2.20 * root.s
        radiusX: 1.15 * root.s; radiusY: 1.15 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 9.45 * root.s; y: 6.91 * root.s }
      PathLine { x: 5.44 * root.s; y: 2.90 * root.s }
    }

    // Muted speaker lower-left piece (clipped to y >= x + 2.04 for transparent cutout).
    ShapePath {
      fillColor: root.silent ? root.color : "transparent"
      strokeWidth: 0
      startX: 2.21 * root.s; startY: 4.25 * root.s
      PathLine { x: 2.10 * root.s; y: 4.25 * root.s }
      PathArc {
        x: 1.00 * root.s; y: 5.35 * root.s
        radiusX: 1.10 * root.s; radiusY: 1.10 * root.s
        direction: PathArc.Counterclockwise
      }
      PathLine { x: 1.00 * root.s; y: 9.15 * root.s }
      PathArc {
        x: 2.10 * root.s; y: 10.25 * root.s
        radiusX: 1.10 * root.s; radiusY: 1.10 * root.s
        direction: PathArc.Counterclockwise
      }
      PathLine { x: 3.30 * root.s; y: 10.25 * root.s }
      PathQuad { controlX: 3.65 * root.s; controlY: 10.25 * root.s; x: 3.93 * root.s; y: 10.46 * root.s }
      PathLine { x: 7.61 * root.s; y: 13.22 * root.s }
      PathArc {
        x: 9.45 * root.s; y: 12.30 * root.s
        radiusX: 1.15 * root.s; radiusY: 1.15 * root.s
        direction: PathArc.Counterclockwise
      }
      PathLine { x: 9.45 * root.s; y: 11.49 * root.s }
      PathLine { x: 2.21 * root.s; y: 4.25 * root.s }
    }

    // Muted diagonal slash (axis y = x - 0.25).
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.silent ? root.color : "transparent"
      strokeWidth: 1.42 * root.s
      capStyle: ShapePath.RoundCap
      startX: 1.55 * root.s; startY: 1.30 * root.s
      PathLine { x: 13.35 * root.s; y: 13.10 * root.s }
    }

    // Wave 1 (low+: > 0).
    ShapePath {
      fillColor: "transparent"
      strokeColor: !root.silent ? root.color : "transparent"
      strokeWidth: 1.5 * root.s
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: 9.55 * root.s
        centerY: 7.25 * root.s
        radiusX: 3.4 * root.s
        radiusY: 3.4 * root.s
        startAngle: -44
        sweepAngle: 88
      }
    }

    // Wave 2 (mid+: >= 0.34).
    ShapePath {
      fillColor: "transparent"
      strokeColor: (!root.silent && root.volume >= 0.34) ? root.color : "transparent"
      strokeWidth: 1.5 * root.s
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: 9.55 * root.s
        centerY: 7.25 * root.s
        radiusX: 6.2 * root.s
        radiusY: 6.2 * root.s
        startAngle: -44
        sweepAngle: 88
      }
    }

    // Wave 3 (high: >= 0.67).
    ShapePath {
      fillColor: "transparent"
      strokeColor: (!root.silent && root.volume >= 0.67) ? root.color : "transparent"
      strokeWidth: 1.5 * root.s
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: 9.55 * root.s
        centerY: 7.25 * root.s
        radiusX: 9.0 * root.s
        radiusY: 9.0 * root.s
        startAngle: -42
        sweepAngle: 84
      }
    }
  }

  // Matching rounded over-ear headphones silhouette (active + transparent cutout mute).
  Shape {
    visible: root.headphones
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Active full headband arch (flows seamlessly into outer edges of earcups).
    ShapePath {
      fillColor: "transparent"
      strokeColor: !root.silent ? root.color : "transparent"
      strokeWidth: 1.65 * root.s
      capStyle: ShapePath.FlatCap
      PathAngleArc {
        centerX: 10.0 * root.s
        centerY: 7.6 * root.s
        radiusX: 6.0 * root.s
        radiusY: 6.0 * root.s
        startAngle: -188
        sweepAngle: 196
      }
    }

    // Muted headband left stub (stops cleanly before slash corridor at -147.9 deg).
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.silent ? root.color : "transparent"
      strokeWidth: 1.65 * root.s
      capStyle: ShapePath.FlatCap
      PathAngleArc {
        centerX: 10.0 * root.s
        centerY: 7.6 * root.s
        radiusX: 6.0 * root.s
        radiusY: 6.0 * root.s
        startAngle: -188
        sweepAngle: 40.1
      }
    }

    // Muted headband right arch (resumes cleanly after slash corridor at -116.5 deg).
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.silent ? root.color : "transparent"
      strokeWidth: 1.65 * root.s
      capStyle: ShapePath.FlatCap
      PathAngleArc {
        centerX: 10.0 * root.s
        centerY: 7.6 * root.s
        radiusX: 6.0 * root.s
        radiusY: 6.0 * root.s
        startAngle: -116.5
        sweepAngle: 124.5
      }
    }

    // Left earcup (intact in both active and muted states: x=3.15..6.35, y=7.4..13.6, r=1.45).
    ShapePath {
      fillColor: root.color
      strokeWidth: 0
      startX: 4.60 * root.s; startY: 7.40 * root.s
      PathLine { x: 4.90 * root.s; y: 7.40 * root.s }
      PathArc {
        x: 6.35 * root.s; y: 8.85 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 6.35 * root.s; y: 12.15 * root.s }
      PathArc {
        x: 4.90 * root.s; y: 13.60 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 4.60 * root.s; y: 13.60 * root.s }
      PathArc {
        x: 3.15 * root.s; y: 12.15 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 3.15 * root.s; y: 8.85 * root.s }
      PathArc {
        x: 4.60 * root.s; y: 7.40 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Right earcup active (x=13.65..16.85, y=7.4..13.6, r=1.45).
    ShapePath {
      fillColor: !root.silent ? root.color : "transparent"
      strokeWidth: 0
      startX: 15.10 * root.s; startY: 7.40 * root.s
      PathLine { x: 15.40 * root.s; y: 7.40 * root.s }
      PathArc {
        x: 16.85 * root.s; y: 8.85 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 16.85 * root.s; y: 12.15 * root.s }
      PathArc {
        x: 15.40 * root.s; y: 13.60 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 15.10 * root.s; y: 13.60 * root.s }
      PathArc {
        x: 13.65 * root.s; y: 12.15 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 13.65 * root.s; y: 8.85 * root.s }
      PathArc {
        x: 15.10 * root.s; y: 7.40 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Right earcup muted (clipped cleanly to y <= x - 5.09 for transparent cutout).
    ShapePath {
      fillColor: root.silent ? root.color : "transparent"
      strokeWidth: 0
      startX: 15.10 * root.s; startY: 7.40 * root.s
      PathLine { x: 15.40 * root.s; y: 7.40 * root.s }
      PathArc {
        x: 16.85 * root.s; y: 8.85 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
      PathLine { x: 16.85 * root.s; y: 11.76 * root.s }
      PathLine { x: 13.68 * root.s; y: 8.59 * root.s }
      PathArc {
        x: 15.10 * root.s; y: 7.40 * root.s
        radiusX: 1.45 * root.s; radiusY: 1.45 * root.s
        direction: PathArc.Clockwise
      }
    }

    // Muted headphones diagonal slash (axis y = x - 2.8).
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.silent ? root.color : "transparent"
      strokeWidth: 1.42 * root.s
      capStyle: ShapePath.RoundCap
      startX: 3.80 * root.s; startY: 1.00 * root.s
      PathLine { x: 16.20 * root.s; y: 13.40 * root.s }
    }
  }
}
