import QtQuick
import qs.Commons
import "schedule.js" as Schedule

Rectangle {
  id: root

  property var game: null
  property color ink: "#cacccc"
  property bool next: false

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

  function matchupText(info) {
    if (!info) return ""
    return Schedule.rankedAbbr(info.team) + (info.isHome ? "  vs  " : "  at  ") + Schedule.rankedAbbr(info.opponent)
  }

  function detailText(info) {
    if (!info) return ""
    if (info.venue) return info.venue
    return info.detail || ""
  }

  function statusText(info) {
    if (!info) return ""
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
        text: root.game ? root.dateText(root.game.date) : ""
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

      Text {
        width: parent.width
        text: root.matchupText(root.game)
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: root.next
        elide: Text.ElideRight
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
