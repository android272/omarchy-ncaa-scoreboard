import QtQuick
import qs.Commons

// Team logos arrive in every color, including black and the same color as the
// team box. A neutral plate keeps each mark legible on team colors and on the
// dark schedule and rankings lists.
Item {
  id: root

  property string source: ""
  property color ring: Qt.rgba(0, 0, 0, 0.24)
  readonly property real pad: Math.max(2, Math.round(width * 0.09))

  width: Style.space(22)
  height: width
  visible: source !== ""

  Rectangle {
    anchors.fill: parent
    anchors.margins: -root.pad
    radius: width * 0.24
    color: Qt.rgba(1, 1, 1, 0.92)
    border.color: root.ring
    border.width: 1
  }

  Image {
    anchors.fill: parent
    source: root.source
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
  }
}
