import QtQuick
import qs.Commons

// Neon trace of recent CPU samples: a dim rail grid, a gradient area fill and
// a bright line whose newest sample carries a small glow.
Item {
  id: root

  property var values: []
  property int capacity: 45
  property color accent: "#00e5ff"
  property color foreground: "#d6e9ff"

  // Guarded because a Canvas can paint before its colour bindings settle.
  function cssColor(color, alpha) {
    var a = alpha === undefined ? 1 : alpha
    if (!color || color.r === undefined) return "rgba(0,229,255," + a + ")"
    return "rgba(" + Math.round(color.r * 255) + "," + Math.round(color.g * 255)
      + "," + Math.round(color.b * 255) + "," + a + ")"
  }

  Canvas {
    id: canvas
    anchors.fill: parent
    property var series: root.values
    property color lineColor: root.accent
    property color gridColor: root.foreground
    onSeriesChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onGridColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (width <= 4 || height <= 4) return

      // Horizontal reference lines at 25 / 50 / 75 / 100 %.
      ctx.lineWidth = 1
      for (var g = 1; g <= 4; g++) {
        var y = height - (g / 4) * height
        ctx.strokeStyle = root.cssColor(root.foreground, g === 4 ? 0.18 : 0.07)
        ctx.beginPath()
        ctx.moveTo(0, y)
        ctx.lineTo(width, y)
        ctx.stroke()
      }

      var data = root.values || []
      var count = data.length
      if (count < 2) return

      var capacity = Math.max(2, root.capacity)
      var stepX = width / (capacity - 1)
      var x0 = width - (count - 1) * stepX

      function px(i) { return x0 + i * stepX }
      function py(v) {
        var clamped = Math.max(0, Math.min(100, Number(v) || 0))
        return height - 2 - (clamped / 100) * (height - 4)
      }

      // Area fill.
      var fill = ctx.createLinearGradient(0, 0, 0, height)
      fill.addColorStop(0, root.cssColor(root.accent, 0.30))
      fill.addColorStop(1, root.cssColor(root.accent, 0.0))
      ctx.fillStyle = fill
      ctx.beginPath()
      ctx.moveTo(px(0), height)
      for (var i = 0; i < count; i++) ctx.lineTo(px(i), py(data[i]))
      ctx.lineTo(px(count - 1), height)
      ctx.closePath()
      ctx.fill()

      // Trace line.
      ctx.strokeStyle = root.cssColor(root.accent, 0.95)
      ctx.lineWidth = Math.max(1.4, Style.space(1.4))
      ctx.lineJoin = "round"
      ctx.lineCap = "round"
      ctx.beginPath()
      ctx.moveTo(px(0), py(data[0]))
      for (var j = 1; j < count; j++) ctx.lineTo(px(j), py(data[j]))
      ctx.stroke()

      // Newest sample.
      var lastX = px(count - 1)
      var lastY = py(data[count - 1])
      ctx.fillStyle = root.cssColor(root.accent, 0.30)
      ctx.beginPath()
      ctx.arc(lastX, lastY, Math.max(3, Style.space(4)), 0, Math.PI * 2, false)
      ctx.fill()
      ctx.fillStyle = root.cssColor(root.foreground, 0.95)
      ctx.beginPath()
      ctx.arc(lastX, lastY, Math.max(1.2, Style.space(1.5)), 0, Math.PI * 2, false)
      ctx.fill()
    }
  }
}
