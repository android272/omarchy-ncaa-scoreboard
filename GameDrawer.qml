import QtQuick
import qs.Commons
import qs.Ui as Ui

// Scoring, team stats, and skill players for the open game. The panel shows
// this under the field only while the bottom arrow is open.
Column {
  id: root

  property var summary: null
  property bool loading: false
  property bool failed: false
  property color ink: "#cacccc"
  property string section: "scoring"
  property string playerCategory: "passing"

  signal sectionSelected(string name)
  signal reload()

  width: parent ? parent.width : 0
  spacing: Style.space(8)
  topPadding: Style.space(8)
  bottomPadding: Style.space(8)
  leftPadding: Style.space(12)
  rightPadding: Style.space(12)

  readonly property bool ready: !!summary
  readonly property bool started: !!(summary && summary.started)
  readonly property int innerWidth: Math.max(0, width - leftPadding - rightPadding)
  readonly property string infoText: {
    if (!summary) return ""
    var parts = []
    if (summary.broadcast) parts.push(summary.broadcast)
    if (summary.venue) parts.push(summary.venue)
    return parts.join(" · ")
  }
  readonly property var quarters: (summary && summary.quarters) || []
  readonly property var awayLines: (summary && summary.away && summary.away.lines) || []
  readonly property var homeLines: (summary && summary.home && summary.home.lines) || []
  readonly property string awayAbbr: (summary && summary.away && summary.away.abbr) || ""
  readonly property string homeAbbr: (summary && summary.home && summary.home.abbr) || ""
  readonly property bool hasLines: awayLines.length > 0 || homeLines.length > 0
  readonly property int lineNameWidth: Style.space(52)
  readonly property int lineCellWidth: {
    var n = Math.max(1, quarters.length)
    var room = Math.max(0, innerWidth - lineNameWidth)
    return Math.min(Style.space(44), Math.floor(room / n))
  }
  readonly property var scoring: (summary && summary.scoring) || []
  readonly property var stats: (summary && summary.stats) || []
  readonly property int statValueWidth: Style.space(76)
  readonly property var playerGroup: {
    var players = summary && summary.players
    return (players && players[playerCategory]) || null
  }
  readonly property var playerLabels: (playerGroup && playerGroup.labels) || []
  readonly property var playerAway: (playerGroup && playerGroup.away) || []
  readonly property var playerHome: (playerGroup && playerGroup.home) || []
  readonly property int playerNameWidth: Style.space(118)
  readonly property int playerStatWidth: {
    var n = Math.max(1, playerLabels.length)
    var room = Math.max(0, innerWidth - playerNameWidth)
    return Math.max(Style.space(28), Math.floor(room / n))
  }
  readonly property var playerRows: buildPlayerRows()
  readonly property var sectionIds: ["scoring", "stats", "players"]
  readonly property var sectionLabels: ["Scoring", "Stats", "Players"]

  function scoreLine(play) {
    if (!play) return ""
    var away = play.awayScore == null ? "" : play.awayScore
    var home = play.homeScore == null ? "" : play.homeScore
    return away + " - " + home
  }

  function playerEmpty() {
    if (playerCategory === "rushing") return "No rushing yet."
    if (playerCategory === "receiving") return "No receiving yet."
    return "No passing yet."
  }

  function buildPlayerRows() {
    var rows = []
    if (!playerLabels.length && !playerAway.length && !playerHome.length) return rows
    addSide(awayAbbr, playerAway)
    addSide(homeAbbr, playerHome)
    return rows

    function addSide(abbr, list) {
      rows.push({ kind: "team", name: abbr || "" })
      if (!list || !list.length) {
        rows.push({ kind: "note", name: "None" })
        return
      }
      for (var i = 0; i < list.length; i++) {
        rows.push({
          kind: "player",
          name: list[i].name || "",
          stats: list[i].stats || []
        })
      }
    }
  }

  Text {
    width: root.innerWidth
    visible: root.infoText !== ""
    text: root.infoText
    color: root.ink
    opacity: 0.75
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    elide: Text.ElideRight
  }

  Column {
    width: root.innerWidth
    visible: root.hasLines
    spacing: Style.space(2)

    Row {
      width: parent.width
      spacing: 0

      Item {
        width: root.lineNameWidth
        height: 1
      }

      Repeater {
        model: root.quarters.length

        delegate: Text {
          required property int index
          width: root.lineCellWidth
          horizontalAlignment: Text.AlignHCenter
          text: root.quarters[index]
          color: root.ink
          opacity: 0.55
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }

    Row {
      width: parent.width
      spacing: 0

      Text {
        width: root.lineNameWidth
        text: root.awayAbbr
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        elide: Text.ElideRight
      }

      Repeater {
        model: root.awayLines.length

        delegate: Text {
          required property int index
          width: root.lineCellWidth
          horizontalAlignment: Text.AlignHCenter
          text: root.awayLines[index]
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }

    Row {
      width: parent.width
      spacing: 0

      Text {
        width: root.lineNameWidth
        text: root.homeAbbr
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
        elide: Text.ElideRight
      }

      Repeater {
        model: root.homeLines.length

        delegate: Text {
          required property int index
          width: root.lineCellWidth
          horizontalAlignment: Text.AlignHCenter
          text: root.homeLines[index]
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }

  Rectangle {
    id: sectionTabs
    width: root.innerWidth
    height: Style.space(28)
    visible: root.ready
    radius: Style.cornerRadius
    color: "transparent"
    border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.22)
    border.width: 1

    Row {
      anchors.fill: parent
      spacing: 0

      Repeater {
        model: root.sectionIds.length

        delegate: Item {
          required property int index
          readonly property string name: root.sectionIds[index]
          readonly property bool selected: root.section === name

          width: parent.width / 3
          height: parent.height

          Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, sectionTabs.radius - 1)
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, selected ? 0.16 : 0)
          }

          Text {
            anchors.centerIn: parent
            text: root.sectionLabels[index]
            color: root.ink
            opacity: selected ? 1 : 0.6
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: selected
          }

          MouseArea {
            anchors.fill: parent
            onClicked: root.sectionSelected(name)
          }
        }
      }
    }
  }

  Text {
    width: root.innerWidth
    visible: root.ready && !root.started
    horizontalAlignment: Text.AlignHCenter
    text: "Numbers start at kickoff."
    color: root.ink
    opacity: 0.75
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Text {
    width: root.innerWidth
    visible: root.loading && !root.summary
    text: "Loading game stats…"
    color: root.ink
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Text {
    width: root.innerWidth
    visible: root.failed && !root.summary && !root.loading
    text: "Couldn't load game stats."
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Ui.Button {
    visible: root.failed && !root.loading && !root.summary
    text: "Try again"
    foreground: root.ink
    onClicked: root.reload()
  }

  Column {
    id: scoringBody
    width: root.innerWidth
    visible: root.ready && root.started && root.section === "scoring"
    spacing: Style.space(8)

    Text {
      width: parent.width
      visible: !root.scoring.length
      text: "No score yet."
      color: root.ink
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    Repeater {
      model: root.scoring.length

      delegate: Column {
        required property int index
        readonly property var play: root.scoring[index]
        width: scoringBody.width
        spacing: Style.space(2)

        Row {
          id: scoreHead
          width: parent.width
          spacing: Style.space(6)

          Text {
            width: Style.space(78)
            text: play ? (play.period + (play.clock ? "  " + play.clock : "")) : ""
            color: root.ink
            opacity: 0.75
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }

          Text {
            width: Style.space(44)
            text: play ? play.abbr : ""
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }

          Item {
            width: Math.max(0, scoreHead.width - Style.space(78) - Style.space(44) - Style.space(72) - scoreHead.spacing * 3)
            height: 1
          }

          Text {
            width: Style.space(72)
            horizontalAlignment: Text.AlignRight
            text: root.scoreLine(play)
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }
        }

        Text {
          width: parent.width
          text: play ? play.text : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          wrapMode: Text.WordWrap
        }
      }
    }
  }

  Column {
    id: statsBody
    width: root.innerWidth
    visible: root.ready && root.started && root.section === "stats"
    spacing: Style.space(4)

    Text {
      width: parent.width
      visible: !root.stats.length
      text: "No team stats yet."
      color: root.ink
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    Row {
      id: statHead
      width: parent.width
      visible: root.stats.length
      spacing: Style.space(8)

      Item {
        width: Math.max(0, statHead.width - root.statValueWidth * 2 - statHead.spacing * 2)
        height: 1
      }

      Text {
        width: root.statValueWidth
        horizontalAlignment: Text.AlignRight
        text: root.awayAbbr
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        width: root.statValueWidth
        horizontalAlignment: Text.AlignRight
        text: root.homeAbbr
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }
    }

    Repeater {
      model: root.stats.length

      delegate: Row {
        id: statLine
        required property int index
        readonly property var stat: root.stats[index]
        width: statsBody.width
        spacing: Style.space(8)

        Text {
          width: Math.max(0, statLine.width - root.statValueWidth * 2 - statLine.spacing * 2)
          text: stat ? stat.label : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          elide: Text.ElideRight
        }

        Text {
          width: root.statValueWidth
          horizontalAlignment: Text.AlignRight
          text: stat ? stat.away : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        Text {
          width: root.statValueWidth
          horizontalAlignment: Text.AlignRight
          text: stat ? stat.home : ""
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }
    }
  }

  Column {
    id: playersBody
    width: root.innerWidth
    visible: root.ready && root.started && root.section === "players"
    spacing: Style.space(6)

    Row {
      spacing: Style.space(6)

      Repeater {
        model: 3

        delegate: Rectangle {
          required property int index
          readonly property string key: ["passing", "rushing", "receiving"][index]
          readonly property string label: ["Pass", "Rush", "Rec"][index]
          readonly property bool selected: root.playerCategory === key

          width: chip.implicitWidth + Style.space(20)
          height: Style.space(24)
          radius: Style.cornerRadius
          color: selected ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.12) : "transparent"
          border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, selected ? 0.5 : 0.25)
          border.width: 1

          Text {
            id: chip
            anchors.centerIn: parent
            text: label
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: selected
          }

          MouseArea {
            anchors.fill: parent
            onClicked: root.playerCategory = key
          }
        }
      }
    }

    Text {
      width: parent.width
      visible: !root.playerRows.length
      text: root.playerEmpty()
      color: root.ink
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    Row {
      width: parent.width
      visible: root.playerLabels.length > 0
      spacing: 0

      Item {
        width: root.playerNameWidth
        height: 1
      }

      Repeater {
        model: root.playerLabels.length

        delegate: Text {
          required property int index
          width: root.playerStatWidth
          horizontalAlignment: Text.AlignRight
          text: root.playerLabels[index]
          color: root.ink
          opacity: 0.55
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
        }
      }
    }

    Repeater {
      model: root.playerRows.length

      delegate: Item {
        required property int index
        readonly property var entry: root.playerRows[index]
        width: playersBody.width
        height: entry && entry.kind === "player" ? playerLine.implicitHeight : entryText.implicitHeight

        Text {
          id: entryText
          width: parent.width
          visible: entry && entry.kind !== "player"
          text: entry && entry.kind !== "player" ? entry.name : ""
          color: root.ink
          opacity: entry && entry.kind === "note" ? 0.55 : 1
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: entry && entry.kind === "team"
        }

        Row {
          id: playerLine
          width: parent.width
          visible: entry && entry.kind === "player"
          spacing: 0

          Text {
            width: root.playerNameWidth
            text: entry && entry.kind === "player" ? entry.name : ""
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
          }

          Repeater {
            model: entry && entry.stats ? entry.stats.length : 0

            delegate: Text {
              required property int index
              width: root.playerStatWidth
              horizontalAlignment: Text.AlignRight
              text: entry && entry.stats ? String(entry.stats[index]) : ""
              color: root.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }
      }
    }
  }
}
