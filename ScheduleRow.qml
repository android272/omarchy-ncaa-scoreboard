import QtQuick
import qs.Commons
import "schedule.js" as Schedule

Rectangle {
  id: root

  property var game: null
  property color ink: "#cacccc"
  property bool next: false
  readonly property bool isBye: game && (game.isBye === true || game.phase === "bye")

  width: parent ? parent.width : 0
  height: row.implicitHeight + Style.space(12)
  radius: Style.cornerRadius
  color: root.next ? Qt.rgba(ink.r, ink.g, ink.b, 0.08) : "transparent"
  border.color: root.next ? Qt.rgba(ink.r, ink.g, ink.b, 0.22) : "transparent"
  border.width: root.next ? 1 : 0

  function dateText(iso) {
    var when = new Date(iso)
    if (isNaN(when.getTime())) return ""
    return Qt.formatDateTime(when, "ddd MMM d") + "\n" + Qt.formatDateTime(when, "h:mm AP")
  }

  // A bye has no kickoff, so only its Saturday date is meaningful.
  function dateOnlyText(iso) {
    var when = new Date(iso)
    if (isNaN(when.getTime())) return ""
    return Qt.formatDateTime(when, "ddd MMM d")
  }

  function detailText(info) {
    if (root.isBye) return "No game"
    if (!info) return ""
    if (info.venue) return info.venue
    return info.detail || ""
  }

  function statusText(info) {
    if (!info || root.isBye) return ""
    if (info.phase === "final") return Schedule.resultText(info)
    if (info.phase === "live") return "In progress"
    if (root.next) return "Next"
    return info.week ? "Week " + info.week : ""
  }

  Row {
    id: row
    anchors.fill: parent
    anchors.margins: Style.space(6)
    spacing: Style.space(10)

    Column {
      width: Style.space(74)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        text: root.game ? (root.isBye ? root.dateOnlyText(root.game.date) : root.dateText(root.game.date)) : ""
        color: root.ink
        opacity: 0.8
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        lineHeight: 1.15
      }
    }

    Column {
      width: Math.max(0, row.width - Style.space(74) - Style.space(84) - row.spacing * 2)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Row {
        visible: !root.isBye
        width: parent.width
        spacing: Style.space(4)

        Image {
          width: Style.space(22)
          height: width
          source: root.game && root.game.team ? root.game.team.logo : ""
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            radius: width / 2
            color: "transparent"
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.15)
            border.width: 1
            visible: parent.status !== Image.Ready
          }
        }

        Text {
          text: root.game ? Schedule.rankedAbbr(root.game.team) : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: root.next
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          text: root.game ? (root.game.isHome ? "vs" : "at") : ""
          color: root.ink
          opacity: 0.6
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          text: root.game ? Schedule.rankedAbbr(root.game.opponent) : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: root.next
          anchors.verticalCenter: parent.verticalCenter
        }

        Image {
          width: Style.space(22)
          height: width
          source: root.game && root.game.opponent ? root.game.opponent.logo : ""
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            radius: width / 2
            color: "transparent"
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.15)
            border.width: 1
            visible: parent.status !== Image.Ready
          }
        }
      }

      Row {
        visible: root.isBye
        width: parent.width
        spacing: Style.space(6)

        Image {
          width: Style.space(22)
          height: width
          source: root.isBye && root.game.team ? root.game.team.logo : ""
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            radius: width / 2
            color: "transparent"
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.15)
            border.width: 1
            visible: parent.status !== Image.Ready
          }
        }

        Text {
          text: "BYE WEEK"
          color: root.ink
          opacity: 0.8
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Text {
        width: parent.width
        text: root.detailText(root.game)
        color: root.ink
        opacity: 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }
    }

    Column {
      width: Style.space(84)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignRight
        text: root.statusText(root.game)
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
      }
    }
  }
}
