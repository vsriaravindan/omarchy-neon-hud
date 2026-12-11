import QtQuick
import qs.Commons

// Neon radial gauge: a 270° rail, a cyan→magenta value arc and tick marks.
// The readout is drawn in QML rather than the canvas so text stays crisp.
Item {
  id: root

  property real value: 0 // 0 .. 1
  property string readout: ""
  property string caption: ""
  property color accent: "#00e5ff"
  property color secondary: "#ff2bd6"
  property color foreground: "#d6e9ff"
  property string fontFamily: Style.font.family

  readonly property real clamped: Math.max(0, Math.min(1, value))

  implicitWidth: Style.space(150)
  implicitHeight: implicitWidth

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
    property real progress: root.clamped
    property color railColor: root.accent
    property color endColor: root.secondary
    property color tickColor: root.foreground
    onProgressChanged: requestPaint()
    onRailColorChanged: requestPaint()
    onEndColorChanged: requestPaint()
    onTickColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)

      var diameter = Math.min(width, height)
      var cx = width / 2
      var cy = height / 2
      var radius = diameter / 2 - Style.space(14)
      if (radius <= 4) return

      var start = Math.PI * 0.75
      var sweep = Math.PI * 1.5

      // Rail.
      ctx.lineWidth = Math.max(2, Style.space(3))
      ctx.lineCap = "round"
      ctx.strokeStyle = root.cssColor(root.accent, 0.14)
      ctx.beginPath()
      ctx.arc(cx, cy, radius, start, start + sweep, false)
      ctx.stroke()

      // Track ticks.
      ctx.lineWidth = 1
      for (var i = 0; i <= 45; i++) {
        var a = start + sweep * (i / 45)
        var inner = radius - Style.space(i % 5 === 0 ? 12 : 8)
        var outer = radius - Style.space(4)
        ctx.strokeStyle = root.cssColor(root.accent, i % 5 === 0 ? 0.42 : 0.16)
        ctx.beginPath()
        ctx.moveTo(cx + Math.cos(a) * inner, cy + Math.sin(a) * inner)
        ctx.lineTo(cx + Math.cos(a) * outer, cy + Math.sin(a) * outer)
        ctx.stroke()
      }

      // Value arc.
      if (root.clamped > 0.002) {
        var gradient = ctx.createLinearGradient(cx - radius, cy + radius, cx + radius, cy - radius)
        gradient.addColorStop(0, root.cssColor(root.accent, 1))
        gradient.addColorStop(1, root.cssColor(root.secondary, 1))
        ctx.lineWidth = Math.max(3, Style.space(5))
        ctx.lineCap = "round"
        ctx.strokeStyle = gradient
        ctx.beginPath()
        ctx.arc(cx, cy, radius, start, start + sweep * root.clamped, false)
        ctx.stroke()

        // Glow at the arc head.
        var head = start + sweep * root.clamped
        var hx = cx + Math.cos(head) * radius
        var hy = cy + Math.sin(head) * radius
        ctx.fillStyle = root.cssColor(root.accent, 0.28)
        ctx.beginPath()
        ctx.arc(hx, hy, Math.max(4, Style.space(6)), 0, Math.PI * 2, false)
        ctx.fill()
        ctx.fillStyle = root.cssColor(root.foreground, 0.95)
        ctx.beginPath()
        ctx.arc(hx, hy, Math.max(1.5, Style.space(2)), 0, Math.PI * 2, false)
        ctx.fill()
      }
    }
  }

  Column {
    anchors.centerIn: parent
    spacing: Style.space(2)

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: root.readout
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.display
      font.bold: true
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: root.caption
      color: Qt.darker(root.foreground, 1.7)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.capitalization: Font.AllUppercase
      font.letterSpacing: 1.6
    }
  }
}
