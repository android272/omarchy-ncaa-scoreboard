import QtQuick
import qs.Commons

// Full-width strip pinned to the bottom of the scoreboard panel. The arrow
// points down while the stats drawer is closed and up while it is open.
Rectangle {
  id: root

  property bool open: false
  property color ink: "#cacccc"

  signal pressed()

  implicitHeight: Style.space(22)
  height: Style.space(22)
  color: hover.containsMouse ? Qt.rgba(ink.r, ink.g, ink.b, 0.1) : "transparent"

  Accessible.role: Accessible.Button
  Accessible.name: open ? "Collapse game stats" : "Show game stats"
  Accessible.onPressAction: root.pressed()

  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: 1
    color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.28)
  }

  Text {
    anchors.centerIn: parent
    text: root.open ? "▲" : "▼"
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.title
  }

  MouseArea {
    id: hover
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.pressed()
  }
}
