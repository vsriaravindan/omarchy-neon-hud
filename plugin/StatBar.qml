import QtQuick
import qs.Commons

// A compact labelled meter: uppercase micro-label, right-aligned readout and
// a thin neon fill bar. Used for temperature, memory and disk in the HUD.
Item {
  id: root

  property string label: ""
  property string value: ""
  property real ratio: 0 // 0 .. 1
  property color accent: "#00e5ff"
  property color secondary: "#ff2bd6"
  property color foreground: "#d6e9ff"
  property string fontFamily: Style.font.family

  readonly property real clamped: Math.max(0, Math.min(1, ratio))

  implicitHeight: labelRow.implicitHeight + Style.space(5) + track.height

  Item {
    id: labelRow
    width: parent.width
    implicitHeight: Math.max(labelText.implicitHeight, valueText.implicitHeight)

    Text {
      id: labelText
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.label
      color: Qt.darker(root.foreground, 1.7)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.capitalization: Font.AllUppercase
      font.letterSpacing: 1.2
    }

    Text {
      id: valueText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.value
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      font.bold: true
    }
  }

  Rectangle {
    id: track
    width: parent.width
    height: Style.space(3)
    anchors.bottom: parent.bottom
    radius: height / 2
    color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.14)

    Rectangle {
      width: parent.width * root.clamped
      height: parent.height
      radius: parent.radius
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: root.accent }
        GradientStop { position: 1.0; color: root.secondary }
      }

      Behavior on width {
        NumberAnimation {
          duration: Style.duration(420)
          easing.type: Easing.OutCubic
        }
      }
    }
  }
}
