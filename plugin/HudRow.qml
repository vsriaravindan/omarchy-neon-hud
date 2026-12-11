import QtQuick
import qs.Commons

// One telemetry line: an uppercase micro-label on the left, its value on the
// right, and a hairline rule underneath. No interactive state.
Item {
  id: root

  property string label: ""
  property string value: ""
  property color foreground: "#d6e9ff"
  property color accent: "#00e5ff"
  property string fontFamily: Style.font.family

  implicitHeight: Math.max(labelText.implicitHeight, valueText.implicitHeight) + Style.space(7)

  Text {
    id: labelText
    anchors.left: parent.left
    anchors.top: parent.top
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
    anchors.top: parent.top
    textFormat: Text.PlainText
    text: root.value
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    elide: Text.ElideLeft
    width: Math.max(0, parent.width - labelText.implicitWidth - Style.space(12))
    horizontalAlignment: Text.AlignRight
  }

  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 1
    color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)
  }
}
