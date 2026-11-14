import QtQuick

Item {
  id: root

  property color fill: "#c68642"
  property color lace: "#f7f3ea"
  property color outline: "#3a2412"
  property real size: 14

  width: size
  height: size

  Rectangle {
    id: ball
    anchors.centerIn: parent
    width: root.size
    height: root.size * 0.56
    radius: height / 2
    color: root.fill
    border.color: root.outline
    border.width: 1
  }

  Rectangle {
    id: seam
    anchors.centerIn: ball
    width: Math.max(1, root.size * 0.06)
    height: ball.height * 0.7
    color: root.lace
  }

  Column {
    anchors.centerIn: seam
    spacing: Math.max(1, ball.height * 0.14)

    Repeater {
      model: 3

      Rectangle {
        width: ball.width * 0.28
        height: Math.max(1, root.size * 0.06)
        anchors.horizontalCenter: parent.horizontalCenter
        color: root.lace
      }
    }
  }
}
