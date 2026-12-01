import QtQuick
import qs.Commons
import "rankings.js" as Rankings

// One team in a poll: rank, logo, name, points (or all poll placements), trend.
Rectangle {
  id: root

  property var entry: null
  property color ink: "#cacccc"
  property bool combined: false
  property bool followed: false

  width: parent ? parent.width : 0
  height: row.implicitHeight + Style.space(12)
  radius: Style.cornerRadius
  color: root.followed ? Qt.rgba(ink.r, ink.g, ink.b, 0.08) : "transparent"
  border.color: root.followed ? Qt.rgba(ink.r, ink.g, ink.b, 0.22) : "transparent"
  border.width: root.followed ? 1 : 0

  function detailText() {
    if (!root.entry) return ""
    if (root.combined) return Rankings.sourceText(root.entry.polls)
    var detail = root.entry.team ? (root.entry.team.abbr || "") : ""
    if (root.entry.points) detail += (detail ? " · " : "") + root.entry.points + " pts"
    return detail
  }

  Row {
    id: row
    anchors.fill: parent
    anchors.margins: Style.space(6)
    spacing: Style.space(8)

    Text {
      width: Style.space(34)
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      text: root.entry ? "#" + root.entry.rank : ""
      color: root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }

    Image {
      width: Style.space(22)
      height: width
      anchors.verticalCenter: parent.verticalCenter
      source: root.entry && root.entry.team ? root.entry.team.logo : ""
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      smooth: true
    }

    Column {
      width: Math.max(0, row.width - Style.space(34) - Style.space(22)
        - Style.space(52) - row.spacing * 3)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        text: root.entry && root.entry.team ? root.entry.team.name : ""
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
      }

      Text {
        width: parent.width
        text: root.detailText()
        color: root.ink
        opacity: 0.65
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }
    }

    Text {
      width: Style.space(52)
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      text: root.entry ? Rankings.trendText(root.entry) : ""
      color: root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
      elide: Text.ElideRight
    }
  }
}
