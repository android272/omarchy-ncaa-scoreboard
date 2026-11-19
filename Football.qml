import QtQuick

// Flat, single-color football for the bar. Laces are cut out of the fill so
// the bar shows through; callers pass the themed bar foreground as `color`.
Item {
  id: root

  property color color: "#cacccc"
  property real size: 14

  width: size
  height: size

  Canvas {
    id: canvas
    anchors.fill: parent
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      ctx.fillStyle = root.color

      var w = root.size
      var h = root.size * 0.6
      var cy = root.size / 2
      var top = cy - h / 2
      var bottom = cy + h / 2

      ctx.beginPath()
      ctx.moveTo(0, cy)
      ctx.bezierCurveTo(w * 0.10, top - h * 0.06, w * 0.38, top, w / 2, top)
      ctx.bezierCurveTo(w * 0.62, top, w * 0.90, top - h * 0.06, w, cy)
      ctx.bezierCurveTo(w * 0.90, bottom + h * 0.06, w * 0.62, bottom, w / 2, bottom)
      ctx.bezierCurveTo(w * 0.38, bottom, w * 0.10, bottom + h * 0.06, 0, cy)
      ctx.closePath()
      ctx.fill()

      // clearRect punches the seam and laces out of the fill, leaving the
      // bar visible through them in a single, solid theme color.
      var seamW = Math.max(1, w * 0.07)
      ctx.clearRect((w - seamW) / 2, cy - h * 0.34, seamW, h * 0.68)

      var laceW = Math.max(1, w * 0.28)
      var laceH = Math.max(1, h * 0.09)
      for (var i = -1; i <= 1; i++) {
        var laceY = cy + i * h * 0.2
        ctx.clearRect((w - laceW) / 2, laceY - laceH / 2, laceW, laceH)
      }
    }

    Connections {
      target: root
      function onColorChanged() { canvas.requestPaint() }
      function onSizeChanged() { canvas.requestPaint() }
    }
  }
}
