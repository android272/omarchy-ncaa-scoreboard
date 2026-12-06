import QtQuick

// Side view of a kicker for a kickoff or an extra point. The small ball at the
// foot is the same leather color as the field football.
Item {
  id: root

  property real size: 22
  property color uniform: "#f7f4ee"
  property color ball: "#7a4520"
  // Drawn facing right. False mirrors the whole figure, ball included.
  property bool facingRight: true

  width: size
  height: size

  Item {
    anchors.fill: parent
    transform: Scale {
      origin.x: root.size / 2
      origin.y: root.size / 2
      xScale: root.facingRight ? 1 : -1
    }

    Rectangle {
      width: root.size * 0.26
      height: width
      radius: width / 2
      x: root.size * 0.22
      y: root.size * 0.02
      color: root.uniform
    }

    Rectangle {
      width: root.size * 0.12
      height: root.size * 0.28
      radius: width / 2
      x: root.size * 0.29
      y: root.size * 0.30
      color: root.uniform
    }

    Rectangle {
      width: root.size * 0.10
      height: root.size * 0.32
      radius: width / 2
      x: root.size * 0.24
      y: root.size * 0.56
      color: root.uniform
    }

    Rectangle {
      id: kickLeg
      width: root.size * 0.36
      height: root.size * 0.09
      radius: height / 2
      x: root.size * 0.36
      y: root.size * 0.50
      color: root.uniform
      transform: Rotation {
        origin.x: 0
        origin.y: kickLeg.height / 2
        angle: -32
      }
    }

    Rectangle {
      width: root.size * 0.24
      height: root.size * 0.15
      radius: height / 2
      x: root.size * 0.66
      y: root.size * 0.30
      color: root.ball
      rotation: -40
    }
  }
}
