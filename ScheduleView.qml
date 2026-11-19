import QtQuick
import qs.Commons
import qs.Ui as Ui

// Scrollable season schedule, dropped into the panel's Flickable page.
Column {
  id: root

  property color ink: "#cacccc"
  property Flickable scrollView: null
  property var teams: []
  property var games: []
  property string selectedTeamId: ""
  property bool loading: false
  property bool failed: false

  signal reload()
  signal teamSelected(string teamId)

  width: parent ? parent.width : 0
  spacing: Style.space(10)

  // Byes belong to the timeline: before the first upcoming game they are past,
  // after it they are future. They never take the "Next" highlight.
  function picked(final) {
    var out = []
    var list = root.games || []
    var firstUpcoming = -1
    for (var i = 0; i < list.length; i++) {
      if (list[i].phase === "pregame" || list[i].phase === "live") {
        firstUpcoming = i
        break
      }
    }
    for (var j = 0; j < list.length; j++) {
      var game = list[j]
      var bye = game.isBye === true || game.phase === "bye"
      if (final) {
        if (game.phase === "final" || (bye && (firstUpcoming === -1 || j < firstUpcoming))) out.push(game)
      } else if (game.phase === "pregame" || game.phase === "live" ||
                 (bye && firstUpcoming !== -1 && j >= firstUpcoming)) {
        out.push(game)
      }
    }
    return out
  }

  readonly property var results: picked(true)
  readonly property var upcoming: picked(false)

  readonly property Item nextGameRow: upcomingRepeater.count ? upcomingRepeater.itemAt(0) : null

  onVisibleChanged: if (visible) Qt.callLater(root.scrollToNext)
  onGamesChanged: if (visible) Qt.callLater(root.scrollToNext)
  onNextGameRowChanged: if (visible && nextGameRow) Qt.callLater(root.scrollToNext)

  // Open on the next game rather than on last season's results.
  function scrollToNext() {
    if (!scrollView || !nextGameRow) return
    var y = nextGameRow.mapToItem(scrollView.contentItem, 0, 0).y
    var maxY = Math.max(0, scrollView.contentHeight - scrollView.height)
    scrollView.contentY = Math.min(maxY, Math.max(0, y - Style.space(12)))
  }

  Text {
    width: parent.width
    text: "Schedule"
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.title
    font.bold: true
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)
    visible: root.teams.length > 1

    Repeater {
      model: root.teams.length

      delegate: Rectangle {
        required property int index
        readonly property var team: root.teams[index]
        readonly property bool selected: team && team.id === root.selectedTeamId

        width: Math.max(Style.space(56), label.implicitWidth + Style.space(32))
        height: Style.space(28)
        radius: Style.cornerRadius
        color: selected ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.12) : "transparent"
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, selected ? 0.5 : 0.25)
        border.width: 1

        Row {
          anchors.centerIn: parent
          spacing: Style.space(4)

          Image {
            width: Style.space(16)
            height: width
            source: team ? team.logo : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            id: label
            text: team ? (team.abbr || team.name) : ""
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: selected
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        MouseArea {
          anchors.fill: parent
          onClicked: if (team) root.teamSelected(team.id)
        }
      }
    }
  }

  Text {
    width: parent.width
    visible: root.loading && !root.games.length
    text: "Loading this season's schedule…"
    color: root.ink
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Text {
    width: parent.width
    visible: root.failed && !root.games.length && !root.loading
    text: "Couldn't load the schedule."
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Ui.Button {
    visible: root.failed && !root.loading
    text: "Try again"
    foreground: root.ink
    onClicked: root.reload()
  }

  Text {
    width: parent.width
    visible: !root.loading && !root.games.length
    text: "No games yet for this season."
    color: root.ink
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Text {
    width: parent.width
    visible: root.results.length > 0
    text: "Results"
    color: root.ink
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    font.bold: true
  }

  Repeater {
    model: root.results.length

    delegate: ScheduleRow {
      required property int index
      game: root.results[index]
      ink: root.ink
      next: false
    }
  }

  Text {
    width: parent.width
    visible: root.upcoming.length > 0
    text: "Upcoming"
    color: root.ink
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    font.bold: true
  }

  Repeater {
    id: upcomingRepeater
    model: root.upcoming.length

    delegate: ScheduleRow {
      required property int index
      game: root.upcoming[index]
      ink: root.ink
      next: index === 0
    }
  }
}
