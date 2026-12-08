import QtQuick
import qs.Commons

// The football field under the scoreboard. The end zones are painted in the
// teams' colors and the teams swap ends each quarter. A strip of turf past
// each end line holds the goalposts. The team logos are centered in the end
// zones, and a post may overlap its logo. The yard markers run
// 10, 20, 30, 40, 50, 40, 30, 20, 10 along both sidelines; the top row is the
// bottom row flipped vertically, and the arrows point toward the nearest goal
// line. Each mark is shifted so the yard line falls between its two digits.
// The midfield logo is the home team on its own field, or the event logo
// when the game is played somewhere else. Each colored end zone carries
// that team's logo, and the logos swap ends with the colors. The ball sits on
// ESPN's yard line, measured from the home goal, and stays centered between
// the sidelines. A kickoff or extra point shows a kicker until the feed posts
// the yard line where the kick was received. After a touchdown, and before
// the extra point, the ball sits on that end zone's team logo. A made field
// goal leaves the ball above that goalpost until the kickoff is posted. The
// football's point and the kicker face the goal that team is attacking.
// Red-zone shading comes later.
Item {
  id: root

  property color homeColor: "#3d1d1d"
  property color awayColor: "#1d2a3d"
  property color fieldColor: "#1f6b3a"
  property color stripeColor: "#1a5d33"
  property color lineColor: "#f4f7f3"
  property color goalColor: "#f4c542"
  property int period: 0
  property string logo: ""
  property string homeLogo: ""
  property string awayLogo: ""
  // Yards from the home goal line toward the away goal line. Null hides the ball.
  property var yardLine: null
  // "play" draws the football. "kickoff" and "extraPoint" draw a kicker.
  property string ballMode: "play"
  // Null with a goal-line yard line is a touchdown. A real down stays on the yard line.
  property var down: null
  // True when the home team has the ball. Null keeps the icons pointing right.
  property var homeHasBall: null

  readonly property bool homeOnLeft: period <= 0 || period % 2 === 1
  // A score still on the goal line, before the try or the kickoff.
  readonly property bool ballInGoal: {
    if (!showBall || showKicker || ballMode === "fieldGoal") return false
    if (down !== null && down !== undefined && down !== "") return false
    var yl = Number(yardLine)
    return yl === 0 || yl === 100
  }
  // Home on the left is driving toward the right goal. A ball in the goal
  // points out through the back of that end zone. An unknown offense keeps
  // the default facing.
  readonly property bool facingRight: {
    if (ballAboveGoal) return !aboveGoalOnLeft
    if (ballInGoal) return !ballInLeftGoal
    if (homeHasBall === null || homeHasBall === undefined) return true
    return !!homeHasBall === homeOnLeft
  }
  readonly property bool ballInLeftGoal: {
    if (!ballInGoal) return false
    var homeGoal = Number(yardLine) <= 0
    return homeGoal === homeOnLeft
  }
  readonly property color leftZoneColor: homeOnLeft ? homeColor : awayColor
  readonly property color rightZoneColor: homeOnLeft ? awayColor : homeColor
  readonly property string leftLogo: homeOnLeft ? homeLogo : awayLogo
  readonly property string rightLogo: homeOnLeft ? awayLogo : homeLogo
  // Grass beyond the end line, wide enough for a goalpost centered on that line
  // with a little turf still showing behind the uprights.
  readonly property real endMargin: Style.space(16)
  readonly property real endZoneWidth: Math.max(Style.space(16), (width - 2 * endMargin) / 12)
  readonly property real yardLineWidth: Math.max(1, Math.round(height * 0.018))
  readonly property bool showBall: {
    if (yardLine === null || yardLine === undefined || yardLine === "") return false
    var yl = Number(yardLine)
    return !isNaN(yl) && yl >= 0
  }
  // Share of the 100 yards measured from the left goal line. The home goal
  // swaps sides with the end-zone colors, and ESPN's yard line does not.
  readonly property real ballFromLeft: {
    if (!showBall) return 0
    var fromHome = Math.min(100, Number(yardLine)) / 100
    return homeOnLeft ? fromHome : 1 - fromHome
  }
  readonly property bool showKicker: showBall && (ballMode === "kickoff" || ballMode === "extraPoint")
  readonly property bool ballAboveGoal: showBall && ballMode === "fieldGoal"
  // The kick scores through the opponent's goal. The post stands on that end line.
  readonly property bool aboveGoalOnLeft: {
    if (!ballAboveGoal) return false
    var homeScored = homeHasBall === null || homeHasBall === undefined
      ? (Number(yardLine) === 35 || (Number(yardLine) !== 65 && Number(yardLine) > 50))
      : !!homeHasBall
    return homeScored !== homeOnLeft
  }
  readonly property real spotCenterX: endMargin + endZoneWidth + (width - 2 * endMargin - 2 * endZoneWidth) * ballFromLeft
  readonly property real ballSize: Math.round(Math.min(height * 0.32, Style.space(22)))
  readonly property real endZoneLogoSize: Math.round(Math.min(endZoneWidth * 0.62, height * 0.46))
  readonly property real goalCenterX: ballInLeftGoal
    ? endMargin + endZoneWidth / 2
    : width - endMargin - endZoneWidth / 2
  readonly property real aboveGoalCenterX: aboveGoalOnLeft ? endMargin : width - endMargin
  // Top of the uprights. The ball sits in the gap above them.
  readonly property real goalPostTop: (height - Style.space(30)) / 2
  readonly property real aboveGoalCenterY: Math.max(ballSize / 2, goalPostTop - ballSize / 2)

  width: parent ? parent.width : Style.space(400)
  height: Style.space(72)

  function markerLabel(index) {
    var labels = ["◂10", "◂20", "◂30", "◂40", "50", "40▸", "30▸", "20▸", "10▸"]
    return labels[index] || ""
  }

  // The glyphs that sit to the left of the yard line: ◂1|0, 5|0, 4|0▸.
  function markerLeft(index) {
    var left = ["◂1", "◂2", "◂3", "◂4", "5", "4", "3", "2", "1"]
    return left[index] || ""
  }

  Rectangle {
    id: frame
    anchors.fill: parent
    radius: Style.cornerRadius
    color: root.fieldColor
    border.color: Qt.rgba(1, 1, 1, 0.28)
    border.width: 1
    clip: true

    Rectangle {
      id: leftZone
      anchors.left: parent.left
      anchors.leftMargin: root.endMargin
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: root.endZoneWidth
      color: root.leftZoneColor

      LogoBadge {
        anchors.centerIn: parent
        width: root.endZoneLogoSize
        source: root.leftLogo
      }
    }

    Rectangle {
      id: rightZone
      anchors.right: parent.right
      anchors.rightMargin: root.endMargin
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: root.endZoneWidth
      color: root.rightZoneColor

      LogoBadge {
        anchors.centerIn: parent
        width: root.endZoneLogoSize
        source: root.rightLogo
      }
    }

    Item {
      id: playingField
      anchors.left: leftZone.right
      anchors.right: rightZone.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom

      Repeater {
        model: 10

        delegate: Rectangle {
          required property int index
          x: playingField.width * index / 10
          y: 0
          width: playingField.width / 10
          height: playingField.height
          color: index % 2 === 0 ? root.fieldColor : root.stripeColor
        }
      }

      Repeater {
        model: 9

        delegate: Item {
          required property int index
          readonly property int lineNumber: index + 1
          // Move the centered label so the boundary after markerLeft lands on
          // the yard line instead of the middle character.
          readonly property real splitOffset: bottomMarker.width / 2 - leftOfLine.advanceWidth
          x: playingField.width * lineNumber / 10 - width / 2
          width: Style.space(34)
          height: playingField.height

          TextMetrics {
            id: leftOfLine
            font.family: bottomMarker.font.family
            font.pixelSize: bottomMarker.font.pixelSize
            font.bold: bottomMarker.font.bold
            text: root.markerLeft(index)
          }

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.yardLineWidth
            height: parent.height
            color: root.lineColor
            opacity: 0.38
          }

          Text {
            id: bottomMarker
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: splitOffset
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.space(2)
            text: root.markerLabel(index)
            color: root.lineColor
            font.family: Style.font.family
            font.pixelSize: Math.max(9, Math.min(13, Math.round(root.height * 0.17)))
            font.bold: true
          }

          // Same mark, mirrored top to bottom along the far sideline.
          Text {
            id: topMarker
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: splitOffset
            anchors.top: parent.top
            anchors.topMargin: Style.space(2)
            text: bottomMarker.text
            color: root.lineColor
            font.family: Style.font.family
            font.pixelSize: bottomMarker.font.pixelSize
            font.bold: true
            renderType: Text.QtRendering
            transform: Scale {
              origin.x: bottomMarker.width / 2
              origin.y: bottomMarker.height / 2
              yScale: -1
            }
          }
        }
      }

      Image {
        anchors.centerIn: parent
        width: Math.round(Math.min(parent.height * 0.42, Style.space(32)))
        height: width
        source: root.logo
        visible: root.logo !== ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
      }
    }

    Rectangle {
      anchors.left: leftZone.right
      width: root.yardLineWidth
      height: parent.height
      color: root.lineColor
      opacity: 0.55
    }

    Rectangle {
      anchors.right: rightZone.left
      width: root.yardLineWidth
      height: parent.height
      color: root.lineColor
      opacity: 0.55
    }

    FieldBall {
      objectName: "fieldBall"
      visible: root.showBall && !root.showKicker
      // A vertical anchor would drop the x binding, so both axes are explicit.
      x: (root.ballAboveGoal ? root.aboveGoalCenterX : root.ballInGoal ? root.goalCenterX : root.spotCenterX) - width / 2
      y: root.ballAboveGoal ? root.aboveGoalCenterY - height / 2 : (parent.height - height) / 2
      size: root.ballSize
      facingRight: root.facingRight
    }

    KickerMark {
      objectName: "kickerMark"
      visible: root.showKicker
      x: root.spotCenterX - width / 2
      y: (parent.height - height) / 2
      size: Math.round(Math.min(root.height * 0.38, Style.space(26)))
      facingRight: root.facingRight
    }

    // Goalposts stand on the end line, at the back of each end zone.
    Repeater {
      model: 2

      delegate: Item {
        required property int index
        width: Style.space(18)
        height: Style.space(30)
        x: index === 0 ? root.endMargin - width / 2 : root.width - root.endMargin - width / 2
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          width: Math.max(1, Math.round(parent.width * 0.1))
          height: parent.height * 0.6
          color: root.goalColor
        }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height * 0.4
          width: parent.width
          height: Math.max(1, Math.round(parent.width * 0.1))
          color: root.goalColor
        }

        Rectangle {
          x: 0
          y: 0
          width: Math.max(1, Math.round(parent.width * 0.1))
          height: parent.height * 0.4
          color: root.goalColor
        }

        Rectangle {
          anchors.right: parent.right
          y: 0
          width: Math.max(1, Math.round(parent.width * 0.1))
          height: parent.height * 0.4
          color: root.goalColor
        }
      }
    }
  }
}
