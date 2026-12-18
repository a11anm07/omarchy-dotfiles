.pragma library

// Apple / Figma 60% G2 continuous rounded-rectangle SVG path builder and
// concentric radius helper.
//
// Each corner uses a cubic Bezier ramp-in (collinear P0-P1-P2 => zero initial
// curvature for G2 continuity), a central circular arc, and a symmetric cubic
// Bezier ramp-out. Degrades cleanly to a circular arc/pill when r approaches
// min(width, height) / 2.

function concentricRadius(outerRadius, inset, minRadius) {
  var minR = (minRadius !== undefined && minRadius !== null) ? minRadius : 0
  return Math.max(minR, outerRadius - inset)
}

function buildSquirclePath(width, height, cornerRadius, cornerSmoothing, inset) {
  var ins = inset || 0
  var w = width - ins * 2
  var h = height - ins * 2
  if (w <= 0 || h <= 0) return ""

  var x0 = ins
  var y0 = ins
  var x1 = x0 + w
  var y1 = y0 + h

  var maxR = Math.min(w, h) / 2
  var r = Math.max(0, Math.min(cornerRadius - ins, maxR))

  if (r <= 0.01) {
    return "M " + x0 + " " + y0
      + " H " + x1
      + " V " + y1
      + " H " + x0
      + " Z"
  }

  var smoothing = (cornerSmoothing !== undefined && cornerSmoothing !== null)
    ? Math.max(0, Math.min(1, cornerSmoothing))
    : 0.6

  var p = (1 + smoothing) * r
  var effSmoothing = smoothing
  if (p > maxR) {
    p = maxR
    effSmoothing = Math.max(0, maxR / r - 1)
  }

  var deg2rad = Math.PI / 180
  var arcMeasure = 90 * (1 - effSmoothing)
  var arcSectionLength = Math.sin((arcMeasure / 2) * deg2rad) * r * Math.SQRT2
  var angleAlpha = (90 - arcMeasure) / 2
  var p3ToP4 = r * Math.tan((angleAlpha / 2) * deg2rad)
  var angleBeta = 45 * effSmoothing
  var c = p3ToP4 * Math.cos(angleBeta * deg2rad)
  var d = c * Math.tan(angleBeta * deg2rad)
  var b = Math.max(0, (p - arcSectionLength - c - d) / 3)
  var a = 2 * b

  var pa = p - a
  var pab = p - a - b
  var pabc = p - a - b - c

  var f = function(v) { return v.toFixed(3) }

  // Top edge -> Top-Right corner
  var path = "M " + f(x0 + p) + " " + f(y0)
    + " L " + f(x1 - p) + " " + f(y0)
    + " C " + f(x1 - pa) + " " + f(y0)
      + " " + f(x1 - pab) + " " + f(y0)
      + " " + f(x1 - pabc) + " " + f(y0 + d)
    + " A " + f(r) + " " + f(r) + " 0 0 1 "
      + f(x1 - d) + " " + f(y0 + pabc)
    + " C " + f(x1) + " " + f(y0 + pab)
      + " " + f(x1) + " " + f(y0 + pa)
      + " " + f(x1) + " " + f(y0 + p)

  // Right edge -> Bottom-Right corner
  path += " L " + f(x1) + " " + f(y1 - p)
    + " C " + f(x1) + " " + f(y1 - pa)
      + " " + f(x1) + " " + f(y1 - pab)
      + " " + f(x1 - d) + " " + f(y1 - pabc)
    + " A " + f(r) + " " + f(r) + " 0 0 1 "
      + f(x1 - pabc) + " " + f(y1 - d)
    + " C " + f(x1 - pab) + " " + f(y1)
      + " " + f(x1 - pa) + " " + f(y1)
      + " " + f(x1 - p) + " " + f(y1)

  // Bottom edge -> Bottom-Left corner
  path += " L " + f(x0 + p) + " " + f(y1)
    + " C " + f(x0 + pa) + " " + f(y1)
      + " " + f(x0 + pab) + " " + f(y1)
      + " " + f(x0 + pabc) + " " + f(y1 - d)
    + " A " + f(r) + " " + f(r) + " 0 0 1 "
      + f(x0 + d) + " " + f(y1 - pabc)
    + " C " + f(x0) + " " + f(y1 - pab)
      + " " + f(x0) + " " + f(y1 - pa)
      + " " + f(x0) + " " + f(y1 - p)

  // Left edge -> Top-Left corner
  path += " L " + f(x0) + " " + f(y0 + p)
    + " C " + f(x0) + " " + f(y0 + pa)
      + " " + f(x0) + " " + f(y0 + pab)
      + " " + f(x0 + d) + " " + f(y0 + pabc)
    + " A " + f(r) + " " + f(r) + " 0 0 1 "
      + f(x0 + pabc) + " " + f(y0 + d)
    + " C " + f(x0 + pab) + " " + f(y0)
      + " " + f(x0 + pa) + " " + f(y0)
      + " " + f(x0 + p) + " " + f(y0)
    + " Z"

  return path
}
