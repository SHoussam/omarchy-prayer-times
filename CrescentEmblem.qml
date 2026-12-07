import QtQuick
import qs.Commons
import qs.Commons as Commons

// Celestial crescent disc sitting between "Prayer" and "Times" in the hero header,
// matching Elsewhen's MiniGlobe size, contrast, and crispness.
Item {
  id: root

  property color color: Commons.Color.foreground
  property color accent: "#E5C736"
  property real spin: 0

  onColorChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onSpinChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent
    renderStrategy: Canvas.Cooperative

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var cx = width / 2
      var cy = height / 2
      var r = Math.min(width, height) / 2 - 1.5
      if (r <= 2) return

      ctx.save()
      ctx.translate(cx, cy)

      // Subtle night-sky disc fill + crisp orbital rim (mirrors MiniGlobe weight)
      ctx.beginPath()
      ctx.arc(0, 0, r, 0, Math.PI * 2)
      ctx.fillStyle = Util.alpha(root.color, 0.14)
      ctx.fill()
      ctx.lineWidth = 1.4
      ctx.strokeStyle = Util.alpha(root.color, 0.72)
      ctx.stroke()

      // Subtle latitude arc inside the disc
      ctx.save()
      ctx.beginPath()
      ctx.arc(0, 0, r - 0.8, 0, Math.PI * 2)
      ctx.clip()

      ctx.rotate((root.spin - 14) * Math.PI / 180)

      // Crescent moon carved cleanly with even-odd / shadow disc
      var mr = r * 0.58
      ctx.beginPath()
      ctx.arc(-r * 0.08, 0, mr, 0.25 * Math.PI, 1.75 * Math.PI, false)
      ctx.arc(r * 0.22, -r * 0.04, mr * 0.84, 1.60 * Math.PI, 0.40 * Math.PI, true)
      ctx.closePath()
      ctx.fillStyle = root.color
      ctx.fill()

      // Crisp 4-point star in the crescent's embrace (gold accent, echoing Elsewhen's marker)
      var sx = r * 0.34
      var sy = -r * 0.16
      var sr = Math.max(2.2, r * 0.20)
      var ir = sr * 0.32
      ctx.beginPath()
      for (var i = 0; i < 8; i++) {
        var ang = i * Math.PI / 4
        var rad = (i % 2 === 0) ? sr : ir
        var px = sx + Math.cos(ang) * rad
        var py = sy + Math.sin(ang) * rad
        if (i === 0) ctx.moveTo(px, py)
        else ctx.lineTo(px, py)
      }
      ctx.closePath()
      ctx.fillStyle = root.accent
      ctx.fill()

      ctx.restore()
      ctx.restore()
    }
  }
}
