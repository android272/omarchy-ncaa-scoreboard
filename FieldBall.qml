import QtQuick

// Diagonal brown football for the field graphic. White laces sit on the leather
// so the ball still reads when it crosses a yard line or the midfield logo.
Item {
  id: root

  property real size: 22
  // The high point of the ball leads. False mirrors it toward the left goal.
  property bool facingRight: true

  width: size
  height: size

  Item {
    id: facing
    anchors.fill: parent
    transform: Scale {
      origin.x: root.size / 2
      origin.y: root.size / 2
      xScale: root.facingRight ? 1 : -1
    }

    Item {
      id: tilted
      anchors.fill: parent
      transform: Rotation {
        origin.x: root.size / 2
        origin.y: root.size / 2
        angle: -36
      }

      Item {
        id: leather
        anchors.centerIn: parent
        width: root.size * 0.92
        height: width
        transform: Scale {
          origin.x: root.size * 0.46
          origin.y: root.size * 0.46
          yScale: 0.56
        }

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: "#7a4520"
          border.color: "#4e2c14"
          border.width: Math.max(1, root.size * 0.045)
        }

        Rectangle {
          anchors.centerIn: parent
          width: parent.width * 0.36
          height: Math.max(1, root.size * 0.05)
          color: "#f6f1e8"
        }

        Repeater {
          model: 3

          delegate: Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: (index - 1) * leather.width * 0.1
            width: Math.max(1, root.size * 0.05)
            height: leather.width * 0.15
            color: "#f6f1e8"
          }
        }
      }
    }
  }
}
