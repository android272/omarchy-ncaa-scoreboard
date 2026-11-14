import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui as Ui
import "scoreboard.js" as Scoreboard

Ui.BarWidget {
  id: root

  moduleName: "android272.ncaa-scoreboard"

  property var game: null

  readonly property string teamId: String(setting("teamId", Scoreboard.DEFAULT_TEAM_ID))
  readonly property string barText: vertical ? "" : Scoreboard.scoreText(game)
  readonly property int pollMs: {
    if (!game || game.phase === "live") return 15000
    if (game.phase === "pregame" && game.kickoff) {
      var delta = Date.parse(game.kickoff) - Date.now()
      if (delta === delta && delta < 2 * 60 * 60 * 1000 && delta > -15 * 60 * 1000) return 15000
    }
    return 60000
  }
  readonly property string hoverText: {
    if (!game || !game.home || !game.away || game.phase === "none") return "NCAA Scoreboard"
    var line = game.away.abbr + " " + game.away.score + "  " + game.home.abbr + " " + game.home.score
    return game.detail ? line + " · " + game.detail : line
  }

  function refresh() {
    if (poll.running) return
    poll.running = true
  }

  function applyPayload(raw) {
    var text = String(raw || "").trim()
    if (!text) return
    try {
      root.game = Scoreboard.normalize(JSON.parse(text), root.teamId)
    } catch (err) {
      console.warn("ncaa scoreboard: bad payload")
    }
  }

  visible: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onSettingsChanged: refresh()

  Timer {
    interval: root.pollMs
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Process {
    id: poll
    command: ["curl", "-fsS", "--max-time", "10", "-A", "omarchy-ncaa-scoreboard/0.1", Scoreboard.SCOREBOARD_URL]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyPayload(text)
    }
  }

  Ui.WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    tooltipText: root.hoverText
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical
      ? root.barSize
      : (contentRow.implicitWidth + Style.spacing.controlPaddingX * 2)
    fixedHeight: root.barSize

    onPressed: root.refresh()

    Row {
      id: contentRow
      anchors.centerIn: parent
      spacing: root.barText !== "" ? Style.spacing.controlGap : 0

      Football {
        anchors.verticalCenter: parent.verticalCenter
        size: Style.space(14)
      }

      Text {
        visible: root.barText !== ""
        anchors.verticalCenter: parent.verticalCenter
        text: root.barText
        color: button.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }
    }
  }
}
