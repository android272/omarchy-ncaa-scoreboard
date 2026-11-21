import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui as Ui
import "scoreboard.js" as Scoreboard
import "schedule.js" as Schedule
import "teams.js" as Teams
import "rankings.js" as Rankings

Ui.Panel {
  id: root

  moduleName: "android272.ncaa-scoreboard"
  ipcTarget: moduleName
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root
  readonly property var teamIds: hostWidget ? hostWidget.teamIds : []
  readonly property var game: hostWidget ? hostWidget.game : null
  readonly property bool busy: hostWidget ? hostWidget.busy === true : false
  readonly property color ink: bar ? bar.barForeground : Color.foreground
  readonly property bool hasGame: Scoreboard.hasGameToday(game)
  readonly property string unrankedMode: Scoreboard.unrankedMode(root.settings)

  function cycleUnrankedMode() {
    root.saveSetting("unrankedLabel", Scoreboard.nextUnrankedMode(root.unrankedMode))
  }

  property string viewName: "pick"
  property var catalog: []
  property var matches: []
  property bool catalogLoading: false
  property bool catalogFailed: false
  property string query: ""

  property string scheduleTeamId: ""
  property string scheduleRequestedId: ""
  property int scheduleToken: 0
  property var scheduleGames: []
  property bool scheduleLoading: false
  property bool scheduleFailed: false

  property var rankings: []
  property string rankingsPollId: "all"
  property bool rankingsLoading: false
  property bool rankingsFailed: false

  readonly property var followedTeams: {
    var byId = {}
    for (var i = 0; i < catalog.length; i++) byId[catalog[i].id] = catalog[i]
    var out = []
    for (var j = 0; j < teamIds.length; j++) {
      var known = byId[teamIds[j]]
      out.push(known || { id: teamIds[j], abbr: teamIds[j], name: "Team " + teamIds[j], color: "", logo: "" })
    }
    return out
  }
  readonly property string followedLine: {
    var names = []
    for (var i = 0; i < followedTeams.length; i++) names.push(followedTeams[i].name)
    return names.join(", ")
  }

  function open() {
    root.viewName = root.teamIds.length ? "game" : "pick"
    root.ensureCatalog()
    root.controller.show()
    if (root.hostWidget && root.hostWidget.refresh) root.hostWidget.refresh()
    Qt.callLater(function() {
      if (root.opened && root.viewName === "pick") searchField.forceActiveFocus()
    })
  }

  function close() {
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function showTeams() {
    root.viewName = "pick"
    root.ensureCatalog()
    Qt.callLater(function() { if (root.opened) searchField.forceActiveFocus() })
  }

  function showSettings() {
    root.viewName = "settings"
    searchField.focus = false
  }

  function showGame() {
    root.viewName = "game"
    searchField.focus = false
  }

  function showSchedule() {
    root.viewName = "schedule"
    searchField.focus = false
    root.ensureSchedule()
  }

  function showRankings() {
    root.viewName = "rankings"
    searchField.focus = false
    root.ensureRankings()
  }

  function selectRankingsPoll(id) {
    root.rankingsPollId = String(id)
  }

  function ensureRankings() {
    if (rankingsProc.running) return
    root.rankingsLoading = true
    root.rankingsFailed = false
    if (root.rankings.length && !Rankings.pollById(root.rankings, root.rankingsPollId))
      root.rankingsPollId = Rankings.defaultPollId(root.rankings)
    rankingsProc.running = true
  }

  function scheduleId() {
    var ids = root.teamIds || []
    for (var i = 0; i < ids.length; i++) {
      if (String(ids[i]) === root.scheduleTeamId) return root.scheduleTeamId
    }
    return ids.length ? String(ids[0]) : ""
  }

  function selectScheduleTeam(id) {
    root.scheduleTeamId = String(id)
    root.ensureSchedule()
  }

  function ensureSchedule() {
    var id = root.scheduleId()
    root.scheduleTeamId = id
    if (scheduleProc.running) {
      if (root.scheduleRequestedId === id) return
      root.scheduleToken++
      scheduleProc.running = false
    }
    if (!id) {
      root.scheduleGames = []
      root.scheduleLoading = false
      root.scheduleFailed = false
      return
    }
    root.scheduleRequestedId = id
    root.scheduleLoading = true
    root.scheduleFailed = false
    scheduleProc.token = root.scheduleToken
    scheduleProc.running = true
  }

  function saveSetting(key, value) {
    if (root.hostWidget && typeof root.hostWidget.saveSetting === "function") {
      root.hostWidget.saveSetting(key, value)
      return
    }
    var entry = { id: moduleName }
    for (var item in root.settings) if (item !== "id" && item !== "teamId") entry[item] = root.settings[item]
    entry[key] = value
    root.settings = entry
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function")
      bar.shell.updateEntryInline(moduleName, entry)
  }

  function clearTeams() {
    if (!root.hostWidget) return
    root.hostWidget.saveTeams([])
    root.applyQuery("")
    searchField.text = ""
    root.showTeams()
  }

  function ensureCatalog() {
    if (root.catalog.length || catalogProc.running) return
    root.catalogFailed = false
    root.catalogLoading = true
    catalogProc.running = true
  }

  function applyQuery(text) {
    root.query = text
    root.matches = Teams.filterTeams(root.catalog, text)
  }

  function choose(team) {
    if (!team || !team.id || !root.hostWidget) return
    var ids = []
    for (var i = 0; i < root.teamIds.length; i++) ids.push(String(root.teamIds[i]))
    if (ids.indexOf(String(team.id)) === -1) ids.push(String(team.id))
    root.hostWidget.saveTeams(ids)
    root.viewName = "game"
    searchField.focus = false
  }

  function unfollow(id) {
    if (!root.hostWidget) return
    var next = []
    for (var i = 0; i < root.teamIds.length; i++) {
      if (root.teamIds[i] !== id) next.push(root.teamIds[i])
    }
    root.hostWidget.saveTeams(next)
    if (!next.length) root.viewName = "pick"
  }

  function kickoffText(iso) {
    var when = new Date(iso)
    if (isNaN(when.getTime())) return "Pregame"
    return Qt.formatDateTime(when, "ddd h:mm AP")
  }

  function periodText(info) {
    if (!info) return ""
    if (info.phase === "final") return "Final"
    if (info.phase === "pregame") return root.kickoffText(info.kickoff)
    if (info.period > 4) return info.clock ? info.clock + "  OT" : "OT"
    var names = ["", "1st", "2nd", "3rd", "4th"]
    var quarter = names[info.period] || (info.period ? "Q" + info.period : "")
    if (info.clock && quarter) return info.clock + "  " + quarter
    return info.clock || quarter || info.detail || ""
  }

  function scoreInk(hex) {
    var color = Scoreboard.inkColor(hex)
    return color || root.ink
  }

  function plainHex(hex) {
    if (typeof hex !== "string") return ""
    var raw = hex.replace("#", "")
    if (!/^[0-9a-fA-F]{6}$/.test(raw)) return ""
    return raw.toLowerCase()
  }

  function sectionFill(hex) {
    if (Scoreboard.sectionFill) {
      var fromLib = Scoreboard.sectionFill(hex)
      return fromLib || "transparent"
    }
    var raw = plainHex(hex)
    return raw ? "#" + raw : "transparent"
  }

  function sectionInk(hex) {
    if (!plainHex(hex)) return root.ink
    if (Scoreboard.sectionInk) {
      var fromLib = Scoreboard.sectionInk(hex)
      if (fromLib) return fromLib
    }
    var raw = plainHex(hex)
    var r = parseInt(raw.slice(0, 2), 16)
    var g = parseInt(raw.slice(2, 4), 16)
    var b = parseInt(raw.slice(4, 6), 16)
    var lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
    return lum >= 0.62 ? "#161616" : "#ffffff"
  }

  Process {
    id: catalogProc
    command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Teams.TEAMS_URL]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.catalogLoading = false
        var raw = String(text || "").trim()
        if (!raw) {
          root.catalogFailed = root.catalog.length === 0
          return
        }
        try {
          root.catalog = Teams.teamsFromCatalog(JSON.parse(raw))
          root.catalogFailed = false
          root.matches = Teams.filterTeams(root.catalog, root.query)
        } catch (err) {
          root.catalogFailed = root.catalog.length === 0
        }
      }
    }
    onExited: function(code) {
      if (code === 0) return
      root.catalogLoading = false
      root.catalogFailed = root.catalog.length === 0
    }
  }

  Process {
    id: scheduleProc
    property int token: 0
    command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Schedule.scheduleUrl(root.scheduleRequestedId)]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (scheduleProc.token !== root.scheduleToken) return
        root.scheduleLoading = false
        var raw = String(text || "").trim()
        if (!raw) {
          root.scheduleFailed = root.scheduleGames.length === 0
          return
        }
        try {
          root.scheduleGames = Schedule.normalizeSchedule(JSON.parse(raw), root.scheduleRequestedId)
          root.scheduleFailed = false
        } catch (err) {
          root.scheduleFailed = root.scheduleGames.length === 0
        }
      }
    }
    onExited: function(code) {
      if (code === 0 || scheduleProc.token !== root.scheduleToken) return
      root.scheduleLoading = false
      root.scheduleFailed = root.scheduleGames.length === 0
    }
  }

  Process {
    id: rankingsProc
    command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Rankings.RANKINGS_URL]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.rankingsLoading = false
        var raw = String(text || "").trim()
        if (!raw) {
          root.rankingsFailed = root.rankings.length === 0
          return
        }
        try {
          var polls = Rankings.normalizeRankings(JSON.parse(raw))
          if (!polls.length) {
            root.rankingsFailed = root.rankings.length === 0
            return
          }
          root.rankings = polls
          if (!Rankings.pollById(polls, root.rankingsPollId))
            root.rankingsPollId = Rankings.defaultPollId(polls)
          root.rankingsFailed = false
        } catch (err) {
          root.rankingsFailed = root.rankings.length === 0
        }
      }
    }
    onExited: function(code) {
      if (code === 0) return
      root.rankingsLoading = false
      root.rankingsFailed = root.rankings.length === 0
    }
  }

  Component {
    id: scoreboardView

    Column {
      width: boardLoader.width
      spacing: Style.space(10)

      Item {
        width: parent.width
        height: Math.max(awaySide.height, clockSide.implicitHeight, homeSide.height)

        Item {
          id: awaySide
          width: (parent.width - Style.space(120) - Style.space(16)) / 2
          height: Math.max(awayLogo.height, awayStack.implicitHeight) + Style.space(36)
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.fill: parent
            radius: Style.cornerRadius
            color: root.sectionFill(root.game.away.color)
          }

          Image {
            id: awayLogo
            anchors.left: parent.left
            anchors.leftMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(48)
            height: Style.space(48)
            source: root.game.away.logo || ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
          }

          Column {
            id: awayStack
            anchors.left: awayLogo.right
            anchors.leftMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)
            width: Math.max(awayAbbr.implicitWidth, awayScore.implicitWidth, awayDots.implicitWidth)

            Text {
              id: awayAbbr
              width: parent.width
              horizontalAlignment: Text.AlignLeft
              text: root.game.away.abbr
              color: root.sectionInk(root.game.away.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: root.game.possessionTeamId === root.game.away.id
            }

            Text {
              id: awayScore
              width: parent.width
              horizontalAlignment: Text.AlignLeft
              text: root.game.away.score == null ? "" : String(root.game.away.score)
              color: root.sectionInk(root.game.away.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.displayLarge
              font.bold: true
            }

            Item {
              width: parent.width
              height: awayDots.implicitHeight
              visible: root.game.away.timeouts !== null && root.game.away.timeouts !== undefined

              Row {
                id: awayDots
                spacing: Style.space(4)

                Repeater {
                  model: 3
                  delegate: Rectangle {
                    required property int index
                    width: Style.space(7)
                    height: Style.space(7)
                    radius: width / 2
                    color: index < root.game.away.timeouts ? root.sectionInk(root.game.away.color) : "transparent"
                    border.color: root.sectionInk(root.game.away.color)
                    border.width: 1
                  }
                }
              }
            }
          }

          Text {
            id: awayRank
            anchors.left: parent.left
            anchors.leftMargin: Style.space(8)
            anchors.top: parent.top
            anchors.topMargin: Style.space(2)
            text: Scoreboard.rankCornerText(root.game.away.rank, root.unrankedMode)
            color: root.sectionInk(root.game.away.color)
            opacity: root.game.away.rank ? 1.0 : 0.45
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }
        }

        Column {
          id: clockSide
          width: Style.space(120)
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.periodText(root.game)
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.title
            font.bold: true
            wrapMode: Text.WordWrap
          }
        }

        Item {
          id: homeSide
          width: awaySide.width
          height: Math.max(homeLogo.height, homeStack.implicitHeight) + Style.space(36)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.fill: parent
            radius: Style.cornerRadius
            color: root.sectionFill(root.game.home.color)
          }

          Column {
            id: homeStack
            anchors.right: homeLogo.left
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)
            width: Math.max(homeAbbr.implicitWidth, homeScore.implicitWidth, homeDots.implicitWidth)

            Text {
              id: homeAbbr
              width: parent.width
              horizontalAlignment: Text.AlignRight
              text: root.game.home.abbr
              color: root.sectionInk(root.game.home.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: root.game.possessionTeamId === root.game.home.id
            }

            Text {
              id: homeScore
              width: parent.width
              horizontalAlignment: Text.AlignRight
              text: root.game.home.score == null ? "" : String(root.game.home.score)
              color: root.sectionInk(root.game.home.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.displayLarge
              font.bold: true
            }

            Item {
              width: parent.width
              height: homeDots.implicitHeight
              visible: root.game.home.timeouts !== null && root.game.home.timeouts !== undefined

              Row {
                id: homeDots
                anchors.right: parent.right
                spacing: Style.space(4)

                Repeater {
                  model: 3
                  delegate: Rectangle {
                    required property int index
                    width: Style.space(7)
                    height: Style.space(7)
                    radius: width / 2
                    color: index < root.game.home.timeouts ? root.sectionInk(root.game.home.color) : "transparent"
                    border.color: root.sectionInk(root.game.home.color)
                    border.width: 1
                  }
                }
              }
            }
          }

          Image {
            id: homeLogo
            anchors.right: parent.right
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(48)
            height: Style.space(48)
            source: root.game.home.logo || ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
          }

          Text {
            id: homeRank
            anchors.right: parent.right
            anchors.rightMargin: Style.space(8)
            anchors.top: parent.top
            anchors.topMargin: Style.space(2)
            text: Scoreboard.rankCornerText(root.game.home.rank, root.unrankedMode)
            color: root.sectionInk(root.game.home.color)
            opacity: root.game.home.rank ? 1.0 : 0.45
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: Scoreboard.downLabel(root.game) !== ""
        text: Scoreboard.downLabel(root.game)
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.game.away.name + " at " + root.game.home.name
        color: root.ink
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }
    }
  }

  Ui.KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: keyCatcher
    padding: 0
    contentWidth: panel.fittedContentWidth(Style.space(440))
    contentHeight: panel.fittedContentHeight(page.implicitHeight + Style.spacing.popupPadding * 2, Style.space(520))

    Ui.PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: searchField.activeFocus
      onCloseRequested: root.close()

      Flickable {
        id: scroller
        anchors.fill: parent
        anchors.topMargin: viewTabs.visible ? Style.spacing.popupPadding + viewTabs.height + Style.space(12) : Style.spacing.popupPadding
        anchors.bottomMargin: Style.spacing.popupPadding
        contentWidth: width
        contentHeight: page.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: page
          x: Style.spacing.popupPadding
          width: scroller.width - Style.spacing.popupPadding * 2
          spacing: Style.space(12)

          Column {
            width: parent.width
            spacing: Style.space(8)
            visible: root.viewName === "pick"

            Text {
              width: parent.width
              text: "Which teams do you want to follow?"
              color: root.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.title
              font.bold: true
              wrapMode: Text.WordWrap
            }

            Text {
              width: parent.width
              text: "Pick one or more. The scoreboard shows up on game day."
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }

            Column {
              width: parent.width
              spacing: Style.space(4)
              visible: root.followedTeams.length > 0

              Text {
                text: "Following"
                color: root.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              Repeater {
                model: root.followedTeams.length

                delegate: Item {
                  required property int index
                  readonly property var team: root.followedTeams[index]
                  width: parent.width
                  height: Math.max(nameLabel.implicitHeight, removeButton.implicitHeight)

                  Text {
                    id: nameLabel
                    width: parent.width - removeButton.implicitWidth - Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    text: team ? team.name : ""
                    color: root.ink
                    font.family: Style.font.family
                    font.pixelSize: Style.font.body
                    elide: Text.ElideRight
                  }

                  Ui.Button {
                    id: removeButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Remove"
                    foreground: root.ink
                    onClicked: if (team) root.unfollow(team.id)
                  }
                }
              }

              Ui.Button {
                text: "Show scoreboard"
                foreground: root.ink
                onClicked: {
                  root.viewName = "game"
                  searchField.focus = false
                }
              }

              Ui.Button {
                text: "Settings"
                foreground: root.ink
                onClicked: root.showSettings()
              }
            }

            Ui.TextField {
              id: searchField
              width: parent.width
              placeholderText: "Search teams"
              text: root.query
              foreground: root.ink
              onTextChanged: root.applyQuery(text)
              Keys.onEscapePressed: function(event) {
                if (text !== "") {
                  text = ""
                } else {
                  root.close()
                }
                event.accepted = true
              }
            }

            Text {
              width: parent.width
              visible: root.catalogLoading
              text: "Loading teams…"
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            Text {
              width: parent.width
              visible: root.catalogFailed && !root.catalogLoading
              text: "Couldn't load the team list."
              color: root.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }

            Ui.Button {
              visible: root.catalogFailed && !root.catalogLoading
              text: "Try again"
              foreground: root.ink
              onClicked: {
                root.catalogFailed = false
                root.ensureCatalog()
              }
            }

            Text {
              width: parent.width
              visible: !root.catalogLoading && !root.catalogFailed && root.query.trim().length < 2
              text: "Type at least two letters, such as Ohio or OSU."
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }

            Text {
              width: parent.width
              visible: !root.catalogLoading && root.query.trim().length >= 2 && root.matches.length === 0 && root.catalog.length > 0
              text: "No teams match."
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            Repeater {
              model: root.matches.length

              delegate: Rectangle {
                required property int index
                readonly property var team: root.matches[index]
                width: parent.width
                height: Style.space(40)
                radius: Style.cornerRadius
                color: rowMouse.containsMouse ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.08) : "transparent"

                Image {
                  id: logo
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  width: Style.space(22)
                  height: Style.space(22)
                  source: team && team.logo ? team.logo : ""
                  fillMode: Image.PreserveAspectFit
                  asynchronous: true
                  visible: team && team.logo !== ""
                }

                Text {
                  anchors.left: logo.right
                  anchors.leftMargin: Style.space(8)
                  anchors.right: abbrLabel.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: team ? team.name : ""
                  color: root.ink
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body
                  elide: Text.ElideRight
                }

                Text {
                  id: abbrLabel
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: team ? team.abbr : ""
                  color: root.ink
                  opacity: 0.7
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                MouseArea {
                  id: rowMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: if (team) root.choose(team)
                }
              }
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(14)
            visible: root.viewName === "game"

            Row {
              width: parent.width
              spacing: Style.space(8)

              Ui.Button {
                text: "Teams"
                foreground: root.ink
                onClicked: root.showTeams()
              }

              Ui.Button {
                text: "Settings"
                foreground: root.ink
                onClicked: root.showSettings()
              }
            }

            Column {
              width: parent.width
              spacing: Style.space(6)
              visible: !root.hasGame

              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.busy ? "Checking today's scoreboard…" : "No game today."
                color: root.ink
                font.family: Style.font.family
                font.pixelSize: Style.font.title
                font.bold: true
                wrapMode: Text.WordWrap
              }

              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: root.followedLine !== "" && !root.busy
                text: root.followedLine
                color: root.ink
                opacity: 0.75
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                wrapMode: Text.WordWrap
              }
            }

            Loader {
              id: boardLoader
              x: -Style.spacing.popupPadding
              width: parent.width + Style.spacing.popupPadding * 2
              active: root.hasGame
              visible: active
              sourceComponent: scoreboardView
            }
          }

          ScheduleView {
            width: parent.width
            visible: root.viewName === "schedule"
            scrollView: scroller
            ink: root.ink
            teams: root.followedTeams
            selectedTeamId: root.scheduleTeamId
            games: root.scheduleGames
            loading: root.scheduleLoading
            failed: root.scheduleFailed
            onReload: root.ensureSchedule()
            onTeamSelected: function(id) { root.selectScheduleTeam(id) }
          }

          RankingsView {
            width: parent.width
            visible: root.viewName === "rankings"
            scrollView: scroller
            ink: root.ink
            polls: root.rankings
            selectedPollId: root.rankingsPollId
            loading: root.rankingsLoading
            failed: root.rankingsFailed
            onReload: root.ensureRankings()
            onPollSelected: function(id) { root.selectRankingsPoll(id) }
          }

          Column {
            width: parent.width
            spacing: Style.space(12)
            visible: root.viewName === "settings"

            Row {
              width: parent.width
              spacing: Style.space(8)

              Ui.Button {
                text: "Teams"
                foreground: root.ink
                onClicked: root.showTeams()
              }
            }

            Text {
              width: parent.width
              text: "Settings"
              color: root.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.title
              font.bold: true
            }

            Text {
              width: parent.width
              text: root.teamIds.length ? "Following" : "No team followed."
              color: root.ink
              opacity: root.teamIds.length ? 0.7 : 1
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }

            Repeater {
              model: root.followedTeams.length
              delegate: Text {
                required property int index
                width: parent.width
                text: root.followedTeams[index] ? root.followedTeams[index].name : ""
                color: root.ink
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                elide: Text.ElideRight
              }
            }

            Text {
              width: parent.width
              text: "Unranked label"
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            Ui.Button {
              text: "Unranked: " + Scoreboard.unrankedLabel(root.unrankedMode)
              foreground: root.ink
              onClicked: root.cycleUnrankedMode()
            }

            Text {
              width: parent.width
              text: "Tap to cycle #, RV, — and off."
              color: root.ink
              opacity: 0.55
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              wrapMode: Text.WordWrap
            }

            Ui.Button {
              visible: root.teamIds.length > 0
              text: root.teamIds.length > 1 ? "Clear teams" : "Clear team"
              foreground: root.ink
              onClicked: root.clearTeams()
            }

            Text {
              width: parent.width
              visible: root.teamIds.length > 0
              text: "The bar goes back to the football until you pick a team."
              color: root.ink
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }
          }
        }

        ViewTabs {
          id: viewTabs
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.topMargin: Style.spacing.popupPadding
          anchors.leftMargin: Style.spacing.popupPadding
          anchors.rightMargin: Style.spacing.popupPadding
          z: 2
          visible: root.teamIds.length > 0 && root.viewName !== "pick"
          currentView: root.viewName === "schedule" ? "schedule"
            : (root.viewName === "rankings" ? "rankings"
            : (root.viewName === "game" ? "game" : ""))
          ink: root.ink
          onScoreboardSelected: root.showGame()
          onScheduleSelected: root.showSchedule()
          onRankingsSelected: root.showRankings()
        }
      }
    }
  }
}
