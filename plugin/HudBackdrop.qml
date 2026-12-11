import QtQuick
import qs.Commons

// Decorative HUD chrome behind panel content: a faint scan grid, corner
// brackets and a centre crosshair. Purely visual — nothing here is interactive
// and nothing here renders text.
Item {
  id: root

  property color accent: "#00e5ff"
  property color ink: "#d6e9ff"
  property int cell: Style.space(26)

  // Canvas can paint once before a sibling binding has settled, so never trust
  // the colour to be a QColor yet.
  function cssColor(value, alpha) {
    var a = alpha === undefined ? 1 : alpha
    if (!value || value.r === undefined) return "rgba(0,229,255," + a + ")"
    return "rgba(" + Math.round(value.r * 255) + "," + Math.round(value.g * 255)
      + "," + Math.round(value.b * 255) + "," + a + ")"
  }

  Canvas {
    id: canvas
    anchors.fill: parent
    property color railColor: root.accent
    property color inkColor: root.ink
    property int grid: Math.max(8, root.cell)
    onRailColorChanged: requestPaint()
    onInkColorChanged: requestPaint()
    onGridChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (width < 8 || height < 8) return

      // Scan grid.
      ctx.strokeStyle = root.cssColor(root.accent, 0.055)
      ctx.lineWidth = 1
      ctx.beginPath()
      for (var x = 0; x < width; x += grid) {
        ctx.moveTo(x + 0.5, 0)
        ctx.lineTo(x + 0.5, height)
      }
      for (var y = 0; y < height; y += grid) {
        ctx.moveTo(0, y + 0.5)
        ctx.lineTo(width, y + 0.5)
      }
      ctx.stroke()

      // Corner brackets.
      var inset = Math.max(2, Style.space(4))
      var arm = Math.max(10, Style.space(14))
      ctx.strokeStyle = root.cssColor(root.accent, 0.45)
      ctx.lineWidth = 1.4

      function bracket(ox, oy, dx, dy) {
        ctx.beginPath()
        ctx.moveTo(ox, oy + dy * arm)
        ctx.lineTo(ox, oy)
        ctx.lineTo(ox + dx * arm, oy)
        ctx.stroke()
      }

      bracket(inset, inset, 1, 1)
      bracket(width - inset, inset, -1, 1)
      bracket(inset, height - inset, 1, -1)
      bracket(width - inset, height - inset, -1, -1)

      // Centre crosshair ticks at the panel's midline.
      ctx.strokeStyle = root.cssColor(root.accent, 0.22)
      ctx.lineWidth = 1
      var midY = height / 2
      ctx.beginPath()
      ctx.moveTo(inset + 2, midY)
      ctx.lineTo(inset + 10, midY)
      ctx.moveTo(width - inset - 2, midY)
      ctx.lineTo(width - inset - 10, midY)
      ctx.stroke()
    }
  }
}
