import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui as Ui
import "scoreboard.js" as Scoreboard
import "schedule.js" as Schedule
import "rankings.js" as Rankings
import "summary.js" as Summary

Ui.BarWidget {
  id: root

  moduleName: "android272.ncaa-scoreboard"

  property var game: null
  property bool busy: false
  property var now: new Date()

  readonly property var teamIds: idsFromSettings(settings)

  function idsFromSettings(settings) {
    if (Scoreboard && typeof Scoreboard.teamIdsFromSettings === "function")
      return Scoreboard.teamIdsFromSettings(settings)
    var ids = []
    var saved = settings && settings.teamIds
    if (saved && typeof saved.length === "number") {
      for (var i = 0; i < saved.length; i++) {
        if (saved[i] != null && String(saved[i]) !== "") ids.push(String(saved[i]))
      }
    }
    if (!ids.length && settings && settings.teamId != null && String(settings.teamId) !== "")
      ids.push(String(settings.teamId))
    return ids
  }

  function gameFromPayload(payload, ids) {
    if (!ids || !ids.length) return null
    if (typeof Scoreboard.teamIdsFromSettings === "function")
      return Scoreboard.normalize(payload, ids)
    var best = null
    var rank = { live: 0, pregame: 1, final: 2 }
    for (var i = 0; i < ids.length; i++) {
      var state = Scoreboard.normalize(payload, ids[i])
      if (!state || state.phase === "none" || !state.home) continue
      if (!best) {
        best = state
        continue
      }
      var left = rank[state.phase] === undefined ? 3 : rank[state.phase]
      var right = rank[best.phase] === undefined ? 3 : rank[best.phase]
      if (left < right) best = state
      else if (left === right) {
        var da = Date.parse(state.kickoff) || 0
        var db = Date.parse(best.kickoff) || 0
        if (state.phase === "final" ? da > db : da < db) best = state
      }
    }
    return best || Scoreboard.normalize(payload, ids[0])
  }
  readonly property string barText: vertical || !teamIds || !teamIds.length ? "" : Scoreboard.barScoreText(game, now)
  readonly property int pollMs: {
    if (Scoreboard.hasTestTeam(root.teamIds)) return 8000
    if (!game || game.phase === "live") return 15000
    if (game.phase === "pregame" && game.kickoff) {
      var delta = Date.parse(game.kickoff) - Date.now()
      if (delta === delta && delta < 2 * 60 * 60 * 1000 && delta > -15 * 60 * 1000) return 15000
    }
    return 60000
  }
  readonly property string hoverText: {
    if (!teamIds.length) return "Choose teams to follow"
    if (!Scoreboard.hasGameToday(game, now)) return "No game today"
    var score = Scoreboard.barScoreText(game, now)
    if (!score) return game.detail || "Game today"
    var line = game.away.abbr + " " + game.away.score + "  " + game.home.abbr + " " + game.home.score
    return game.detail ? line + " · " + game.detail : line
  }
  readonly property bool opened: panel.opened === true
  readonly property bool popoutSwitchClosing: panel.popoutSwitchClosing === true
  readonly property real openPanelIndicatorWidth: contentRow.implicitWidth

  function refresh() {
    if (!teamIds || !teamIds.length) return
    if (Scoreboard.hasTestTeam(teamIds)) {
      if (poll.running) poll.running = false
      root.busy = false
      root.game = Scoreboard.testGame(new Date())
      return
    }
    if (poll.running) return
    root.busy = true
    poll.running = true
  }

  function applyPayload(raw) {
    root.busy = false
    if (Scoreboard.hasTestTeam(root.teamIds)) return
    var text = String(raw || "").trim()
    if (!text) return
    try {
      root.game = root.gameFromPayload(JSON.parse(text), root.teamIds)
    } catch (err) {
      console.warn("ncaa scoreboard: bad payload")
    }
  }

  function saveSetting(key, value) {
    var entry = { id: root.moduleName }
    for (var item in root.settings) if (item !== "id" && item !== "teamId") entry[item] = root.settings[item]
    entry[key] = value
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function saveTeams(ids) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id" && key !== "teamId") entry[key] = root.settings[key]
    entry.teamIds = ids
    root.settings = entry
    root.game = null
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
    root.refresh()
  }

  function open() { panel.open() }
  function close() { panel.close() }
  function toggle() { panel.toggle() }
  function closeForPopoutSwitch() { panel.closeForPopoutSwitch() }

  visible: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onTeamIdsChanged: {
    if (teamIds && teamIds.length) refresh()
    else root.game = null
  }

  // Keeps the "is this game today?" check current across midnight.
  Timer {
    interval: 60000
    running: true
    repeat: true
    onTriggered: root.now = new Date()
  }

  Timer {
    interval: root.pollMs
    running: root.teamIds.length > 0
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
    onExited: function(code) {
      if (code !== 0) root.busy = false
    }
  }


  Ui.Panel {
    id: panel
    property string teamsUrl: "https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams?limit=1000"
    bar: root.bar
    settings: root.settings

    moduleName: "android272.ncaa-scoreboard"
    ipcTarget: moduleName
    manageIpc: false

    property var anchorItem: button
    property var hostWidget: root
    readonly property var barIdentity: hostWidget || root
    readonly property var teamIds: hostWidget ? hostWidget.teamIds : []
    readonly property var game: hostWidget ? hostWidget.game : null
    readonly property bool busy: hostWidget ? hostWidget.busy === true : false
    readonly property color ink: bar ? bar.barForeground : Color.foreground
    readonly property bool hasGame: Scoreboard.hasGameToday(game, hostWidget ? hostWidget.now : new Date())
    readonly property string unrankedMode: Scoreboard.unrankedMode(panel.settings)

    function cycleUnrankedMode() {
      var next = Scoreboard.nextUnrankedMode(panel.unrankedMode)
      if (panel.hostWidget && typeof panel.hostWidget.saveSetting === "function")
        panel.hostWidget.saveSetting("unrankedLabel", next)
    }

    property string viewName: "settings"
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

    property bool drawerOpen: false
    property string drawerSection: "scoring"
    property string summaryRequestedId: ""
    property string summaryEventId: ""
    property string summaryPhase: ""
    property int summaryToken: 0
    property var summary: null
    property bool summaryLoading: false
    property bool summaryFailed: false

    onHasGameChanged: if (!hasGame) drawerOpen = false
    onGameChanged: if (drawerOpen) ensureSummary()

    readonly property var followedTeams: {
      var out = []
      for (var j = 0; j < teamIds.length; j++) {
        var known = panel.teamById(panel.catalog, teamIds[j])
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
      // The stats drawer starts closed, so the scoreboard is what opens.
      panel.drawerOpen = false
      panel.viewName = Scoreboard.openView(panel.settings, panel.teamIds)
      panel.ensureCatalog()
      if (panel.viewName === "schedule") panel.ensureSchedule()
      if (panel.viewName === "rankings") panel.ensureRankings()
      panel.controller.show()
      if (panel.hostWidget && panel.hostWidget.refresh) panel.hostWidget.refresh()
      Qt.callLater(function() {
        if (panel.opened && panel.viewName === "settings") searchField.forceActiveFocus()
      })
    }

    function close() {
      panel.saveLastView()
      panel.controller.hide()
    }

    function saveLastView() {
      if (Scoreboard.lastViewFromSettings(panel.settings) === panel.viewName) return
      if (panel.hostWidget && typeof panel.hostWidget.saveSetting === "function")
        panel.hostWidget.saveSetting("lastView", panel.viewName)
    }

    function toggle() {
      if (panel.opened) panel.close()
      else panel.open()
    }

    function showSettings() {
      panel.viewName = "settings"
      panel.ensureCatalog()
      Qt.callLater(function() { if (panel.opened) searchField.forceActiveFocus() })
    }

    function showGame() {
      panel.viewName = "game"
      searchField.focus = false
    }

    function showSchedule() {
      panel.viewName = "schedule"
      searchField.focus = false
      panel.ensureSchedule()
    }

    function showRankings() {
      panel.viewName = "rankings"
      searchField.focus = false
      panel.ensureRankings()
    }

    function toggleDrawer() {
      panel.drawerOpen = !panel.drawerOpen
      if (!panel.drawerOpen) return
      drawerScroll.contentY = 0
      panel.ensureSummary()
    }

    // The summary payload is large. Fetch it only while the drawer is open,
    // and again on each live scoreboard update. A final or pregame game is
    // kept until the event or the phase changes.
    function ensureSummary() {
      if (!panel.drawerOpen || !panel.hasGame) return
      var game = panel.game
      var id = game && game.eventId != null ? String(game.eventId) : ""
      if (!id) return
      var phase = game.phase || ""
      if (Scoreboard.hasTestTeam(panel.teamIds) || id.indexOf("test-") === 0) {
        if (summaryProc.running) {
          panel.summaryToken++
          summaryProc.running = false
        }
        panel.summary = Summary.testSummary(game)
        panel.summaryEventId = id
        panel.summaryPhase = phase
        panel.summaryRequestedId = id
        panel.summaryLoading = false
        panel.summaryFailed = false
        return
      }
      var cached = panel.summary && panel.summaryEventId === id && panel.summaryPhase === phase && !panel.summaryFailed
      if (cached && phase !== "live") return
      if (summaryProc.running && panel.summaryRequestedId === id) return
      if (summaryProc.running) {
        panel.summaryToken++
        summaryProc.running = false
      }
      if (panel.summaryEventId && panel.summaryEventId !== id) {
        panel.summary = null
        panel.summaryEventId = ""
        panel.summaryPhase = ""
      }
      panel.summaryRequestedId = id
      panel.summaryLoading = !panel.summary
      panel.summaryFailed = false
      summaryProc.phase = phase
      summaryProc.token = panel.summaryToken
      summaryProc.running = true
    }

    function selectRankingsPoll(id) {
      panel.rankingsPollId = String(id)
    }

    function ensureRankings() {
      if (rankingsProc.running) return
      panel.rankingsLoading = true
      panel.rankingsFailed = false
      if (panel.rankings.length && !Rankings.pollById(panel.rankings, panel.rankingsPollId))
        panel.rankingsPollId = Rankings.defaultPollId(panel.rankings)
      rankingsProc.running = true
    }

    function scheduleId() {
      var ids = panel.teamIds || []
      for (var i = 0; i < ids.length; i++) {
        if (String(ids[i]) === panel.scheduleTeamId) return panel.scheduleTeamId
      }
      return ids.length ? String(ids[0]) : ""
    }

    function selectScheduleTeam(id) {
      panel.scheduleTeamId = String(id)
      panel.ensureSchedule()
    }

    function ensureSchedule() {
      var id = panel.scheduleId()
      panel.scheduleTeamId = id
      if (!id || id === "test") {
        if (scheduleProc.running) {
          panel.scheduleToken++
          scheduleProc.running = false
        }
        panel.scheduleGames = []
        panel.scheduleLoading = false
        panel.scheduleFailed = false
        return
      }
      if (scheduleProc.running) {
        if (panel.scheduleRequestedId === id) return
        panel.scheduleToken++
        scheduleProc.running = false
      }
      panel.scheduleRequestedId = id
      panel.scheduleLoading = true
      panel.scheduleFailed = false
      scheduleProc.token = panel.scheduleToken
      scheduleProc.running = true
    }

    function clearTeams() {
      if (!panel.hostWidget) return
      panel.hostWidget.saveTeams([])
      panel.applyQuery("")
      searchField.text = ""
      panel.showSettings()
    }

    function ensureCatalog() {
      if (panel.catalog.length || catalogProc.running) return
      panel.catalogFailed = false
      panel.catalogLoading = true
      catalogProc.running = true
    }

    function applyQuery(text) {
      panel.query = text
      panel.matches = panel.filterTeams(panel.catalog, text)
    }

    function choose(team) {
      if (!team || !team.id || !panel.hostWidget) return
      var ids = []
      for (var i = 0; i < panel.teamIds.length; i++) ids.push(String(panel.teamIds[i]))
      if (ids.indexOf(String(team.id)) === -1) ids.push(String(team.id))
      panel.hostWidget.saveTeams(ids)
      panel.viewName = "game"
      searchField.focus = false
    }

    function unfollow(id) {
      if (!panel.hostWidget) return
      var next = []
      for (var i = 0; i < panel.teamIds.length; i++) {
        if (panel.teamIds[i] !== id) next.push(panel.teamIds[i])
      }
      panel.hostWidget.saveTeams(next)
      if (!next.length) panel.viewName = "settings"
    }

    function kickoffText(iso) {
      var when = new Date(iso)
      if (isNaN(when.getTime())) return "Pregame"
      return Qt.formatDateTime(when, "ddd h:mm AP")
    }

    function periodText(info) {
      if (!info) return ""
      if (info.phase === "final") return "Final"
      if (info.phase === "pregame") return panel.kickoffText(info.kickoff)
      if (info.period > 4) return info.clock ? info.clock + "  OT" : "OT"
      var names = ["", "1st", "2nd", "3rd", "4th"]
      var quarter = names[info.period] || (info.period ? "Q" + info.period : "")
      if (info.clock && quarter) return info.clock + "  " + quarter
      return info.clock || quarter || info.detail || ""
    }

    function scoreInk(hex) {
      var color = panel.inkColor(hex)
      return color || panel.ink
    }

    function downLabel(state) {
      if (Scoreboard.downLabel) return Scoreboard.downLabel(state)
      if (!state || state.down == null) return ""
      var names = ["", "1st", "2nd", "3rd", "4th"]
      var name = names[state.down] || (state.down + "th")
      var distance = state.distance === 0 ? "Goal" : (state.distance == null ? "" : String(state.distance))
      var spot = Scoreboard.fieldSpot(state.yardLine, state.home && state.home.abbr, state.away && state.away.abbr)
      var line = name + (distance ? " & " + distance : "")
      if (spot) line += " at " + spot.label
      return line
    }

    function inkColor(hex) {
      if (Scoreboard.inkColor) return Scoreboard.inkColor(hex)
      if (typeof hex !== "string") return ""
      var raw = hex.replace("#", "")
      if (!/^[0-9a-fA-F]{6}$/.test(raw)) return ""
      var r = parseInt(raw.slice(0, 2), 16)
      var g = parseInt(raw.slice(2, 4), 16)
      var b = parseInt(raw.slice(4, 6), 16)
      var lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
      if (lum < 0.18) return ""
      return "#" + raw.toLowerCase()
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
      if (!plainHex(hex)) return panel.ink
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

    function testTeam() {
      return { id: "test", abbr: "TEST", name: "Test Team", color: "#8e44ad", logo: "" }
    }

    function teamById(teams, id) {
      if (id != null && String(id) === "test") return panel.testTeam()
      var list = teams || []
      for (var i = 0; i < list.length; i++) {
        if (String(list[i].id) === String(id)) return list[i]
      }
      return null
    }

    function teamsFromCatalog(payload) {
      var teams = []
      var sports = payload && payload.sports
      var leagues = sports && sports.length ? sports[0].leagues : null
      var rows = leagues && leagues.length ? leagues[0].teams : null
      if (!rows) return teams
      for (var i = 0; i < rows.length; i++) {
        var team = rows[i] && (rows[i].team || rows[i])
        if (!team || team.id == null) continue
        teams.push({
          id: String(team.id),
          abbr: team.abbreviation || "",
          name: team.displayName || team.name || "",
          color: panel.colorOf(team.color),
          logo: panel.logoOf(team.logos)
        })
      }
      teams.sort(function(a, b) {
        if (a.name < b.name) return -1
        if (a.name > b.name) return 1
        return 0
      })
      return teams
    }

    function filterTeams(teams, query) {
      var q = String(query || "").trim().toLowerCase()
      if (q.length < 2) return []
      var hits = []
      var list = []
      var hasTest = false
      var source = teams || []
      for (var k = 0; k < source.length; k++) {
        list.push(source[k])
        if (String(source[k].id) === "test") hasTest = true
      }
      if (!hasTest) list.push(panel.testTeam())
      for (var i = 0; i < list.length; i++) {
        var team = list[i]
        var name = String(team.name || "").toLowerCase()
        var abbr = String(team.abbr || "").toLowerCase()
        if (name.indexOf(q) === -1 && abbr.indexOf(q) === -1) continue
        hits.push({ team: team, rank: panel.rankTeam(name, abbr, q) })
      }
      hits.sort(function(a, b) {
        if (a.rank !== b.rank) return a.rank - b.rank
        if (a.team.name < b.team.name) return -1
        if (a.team.name > b.team.name) return 1
        return 0
      })
      var out = []
      for (var j = 0; j < hits.length && j < 12; j++) out.push(hits[j].team)
      return out
    }

    function rankTeam(name, abbr, query) {
      if (abbr === query || name.indexOf(query) === 0) return 0
      if (abbr.indexOf(query) === 0) return 1
      return 2
    }

    function colorOf(value) {
      if (typeof value !== "string") return ""
      var hex = value.trim().replace(/^#/, "")
      if (!/^[0-9a-fA-F]{6}$/.test(hex)) return ""
      return "#" + hex.toLowerCase()
    }

    function logoOf(logos) {
      if (!logos || !logos.length) return ""
      var fallback = ""
      for (var i = 0; i < logos.length; i++) {
        var logo = logos[i]
        if (!logo || !logo.href) continue
        if (!fallback) fallback = logo.href
        var rel = logo.rel || []
        if (rel.indexOf("default") !== -1) return logo.href
      }
      return fallback
    }


    Process {
      id: catalogProc
      command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", panel.teamsUrl]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: {
          panel.catalogLoading = false
          var raw = String(text || "").trim()
          if (!raw) {
            panel.catalogFailed = panel.catalog.length === 0
            return
          }
          try {
            panel.catalog = panel.teamsFromCatalog(JSON.parse(raw))
            panel.catalogFailed = false
            panel.matches = panel.filterTeams(panel.catalog, panel.query)
          } catch (err) {
            panel.catalogFailed = panel.catalog.length === 0
          }
        }
      }
      onExited: function(code) {
        if (code === 0) return
        panel.catalogLoading = false
        panel.catalogFailed = panel.catalog.length === 0
      }
    }

    Process {
      id: scheduleProc
      property int token: 0
      command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Schedule.scheduleUrl(panel.scheduleRequestedId)]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: {
          if (scheduleProc.token !== panel.scheduleToken) return
          panel.scheduleLoading = false
          var raw = String(text || "").trim()
          if (!raw) {
            panel.scheduleFailed = panel.scheduleGames.length === 0
            return
          }
          try {
            panel.scheduleGames = Schedule.normalizeSchedule(JSON.parse(raw), panel.scheduleRequestedId)
            panel.scheduleFailed = false
          } catch (err) {
            panel.scheduleFailed = panel.scheduleGames.length === 0
          }
        }
      }
      onExited: function(code) {
        if (code === 0 || scheduleProc.token !== panel.scheduleToken) return
        panel.scheduleLoading = false
        panel.scheduleFailed = panel.scheduleGames.length === 0
      }
    }

    Process {
      id: rankingsProc
      command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Rankings.RANKINGS_URL]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: {
          panel.rankingsLoading = false
          var raw = String(text || "").trim()
          if (!raw) {
            panel.rankingsFailed = panel.rankings.length === 0
            return
          }
          try {
            var polls = Rankings.normalizeRankings(JSON.parse(raw))
            if (!polls.length) {
              panel.rankingsFailed = panel.rankings.length === 0
              return
            }
            panel.rankings = polls
            if (!Rankings.pollById(polls, panel.rankingsPollId))
              panel.rankingsPollId = Rankings.defaultPollId(polls)
            panel.rankingsFailed = false
          } catch (err) {
            panel.rankingsFailed = panel.rankings.length === 0
          }
        }
      }
      onExited: function(code) {
        if (code === 0) return
        panel.rankingsLoading = false
        panel.rankingsFailed = panel.rankings.length === 0
      }
    }

    Process {
      id: summaryProc
      property int token: 0
      property string phase: ""
      command: ["curl", "-fsS", "--max-time", "20", "-A", "omarchy-ncaa-scoreboard/0.1", Summary.summaryUrl(panel.summaryRequestedId)]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: {
          if (summaryProc.token !== panel.summaryToken) return
          panel.summaryLoading = false
          var raw = String(text || "").trim()
          if (!raw) {
            panel.summaryFailed = !panel.summary
            return
          }
          try {
            panel.summary = Summary.normalizeSummary(JSON.parse(raw))
            panel.summaryEventId = panel.summaryRequestedId
            panel.summaryPhase = summaryProc.phase
            panel.summaryFailed = false
          } catch (err) {
            panel.summaryFailed = !panel.summary
            console.warn("ncaa scoreboard: bad summary")
          }
        }
      }
      onExited: function(code) {
        if (code === 0 || summaryProc.token !== panel.summaryToken) return
        panel.summaryLoading = false
        panel.summaryFailed = !panel.summary
      }
    }

    Component {
      id: scoreboardView

      Column {
        width: boardLoader.width
        spacing: 0

        Item {
          width: parent.width
          height: Math.max(awaySide.height, homeSide.height)

          Item {
            id: awaySide
            width: (parent.width - Style.space(120) - Style.space(16)) / 2
            height: Style.space(2) + Math.max(awayName.implicitHeight, awayRank.implicitHeight, awayRecord.implicitHeight) + Style.space(4) + Math.max(awayLogo.height, awayStack.implicitHeight) + Style.space(4)
            anchors.left: parent.left
            anchors.top: parent.top

            Rectangle {
              anchors.fill: parent
              radius: Style.cornerRadius
              color: panel.sectionFill(panel.game.away.color)
            }

            Row {
              id: awayContent
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.top: awayName.bottom
              anchors.topMargin: Style.space(4)
              spacing: Math.max(Style.space(12), (awaySide.width - awayLogo.width - awayStack.implicitWidth) / 3)

              LogoBadge {
                id: awayLogo
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(60)
                source: panel.game.away.logo || ""
              }

              Column {
                id: awayStack
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(4)
                width: Math.max(awayScore.implicitWidth, awayDots.implicitWidth)

                Text {
                  id: awayScore
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: panel.game.away.score == null ? "" : String(panel.game.away.score)
                  color: panel.sectionInk(panel.game.away.color)
                  font.family: Style.font.family
                  font.pixelSize: Math.round(Style.font.displayLarge * 1.35)
                  font.bold: true
                }

                Item {
                  width: parent.width
                  height: awayDots.implicitHeight
                  visible: panel.game.away.timeouts !== null && panel.game.away.timeouts !== undefined

                  Row {
                    id: awayDots
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Style.space(4)

                    Repeater {
                      model: 3
                      delegate: Rectangle {
                        required property int index
                        width: Style.space(7)
                        height: Style.space(7)
                        radius: width / 2
                        color: index < panel.game.away.timeouts ? panel.sectionInk(panel.game.away.color) : "transparent"
                        border.color: panel.sectionInk(panel.game.away.color)
                        border.width: 1
                      }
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
              text: Scoreboard.rankCornerText(panel.game.away.rank, panel.unrankedMode)
              color: panel.sectionInk(panel.game.away.color)
              opacity: panel.game.away.rank ? 1.0 : 0.45
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: true
            }

            Text {
              id: awayName
              anchors.left: awayRank.right
              anchors.right: awayRecord.left
              anchors.leftMargin: Style.space(6)
              anchors.rightMargin: Style.space(6)
              anchors.top: parent.top
              anchors.topMargin: Style.space(2)
              horizontalAlignment: Text.AlignHCenter
              text: panel.game.away.abbr
              color: panel.sectionInk(panel.game.away.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: panel.game.possessionTeamId === panel.game.away.id
              elide: Text.ElideRight
            }

            Text {
              id: awayRecord
              anchors.right: parent.right
              anchors.rightMargin: Style.space(8)
              anchors.top: parent.top
              anchors.topMargin: Style.space(2)
              text: Scoreboard.recordText(panel.game.away.record)
              color: panel.sectionInk(panel.game.away.color)
              opacity: 0.8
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
              text: panel.periodText(panel.game)
              color: panel.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.title
              font.bold: true
              wrapMode: Text.WordWrap
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              visible: panel.downLabel(panel.game) !== ""
              text: panel.downLabel(panel.game)
              color: panel.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              wrapMode: Text.WordWrap
            }
          }

          Item {
            id: homeSide
            width: awaySide.width
            height: Style.space(2) + Math.max(homeName.implicitHeight, homeRank.implicitHeight, homeRecord.implicitHeight) + Style.space(4) + Math.max(homeLogo.height, homeStack.implicitHeight) + Style.space(4)
            anchors.right: parent.right
            anchors.top: parent.top

            Rectangle {
              anchors.fill: parent
              radius: Style.cornerRadius
              color: panel.sectionFill(panel.game.home.color)
            }

            Row {
              id: homeContent
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.top: homeName.bottom
              anchors.topMargin: Style.space(4)
              spacing: Math.max(Style.space(12), (homeSide.width - homeLogo.width - homeStack.implicitWidth) / 3)

              Column {
                id: homeStack
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(4)
                width: Math.max(homeScore.implicitWidth, homeDots.implicitWidth)

                Text {
                  id: homeScore
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: panel.game.home.score == null ? "" : String(panel.game.home.score)
                  color: panel.sectionInk(panel.game.home.color)
                  font.family: Style.font.family
                  font.pixelSize: Math.round(Style.font.displayLarge * 1.35)
                  font.bold: true
                }

                Item {
                  width: parent.width
                  height: homeDots.implicitHeight
                  visible: panel.game.home.timeouts !== null && panel.game.home.timeouts !== undefined

                  Row {
                    id: homeDots
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Style.space(4)

                    Repeater {
                      model: 3
                      delegate: Rectangle {
                        required property int index
                        width: Style.space(7)
                        height: Style.space(7)
                        radius: width / 2
                        color: index < panel.game.home.timeouts ? panel.sectionInk(panel.game.home.color) : "transparent"
                        border.color: panel.sectionInk(panel.game.home.color)
                        border.width: 1
                      }
                    }
                  }
                }
              }

              LogoBadge {
                id: homeLogo
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(60)
                source: panel.game.home.logo || ""
              }
            }

            Text {
              id: homeRecord
              anchors.left: parent.left
              anchors.leftMargin: Style.space(8)
              anchors.top: parent.top
              anchors.topMargin: Style.space(2)
              text: Scoreboard.recordText(panel.game.home.record)
              color: panel.sectionInk(panel.game.home.color)
              opacity: 0.8
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: true
            }

            Text {
              id: homeName
              anchors.left: homeRecord.right
              anchors.right: homeRank.left
              anchors.leftMargin: Style.space(6)
              anchors.rightMargin: Style.space(6)
              anchors.top: parent.top
              anchors.topMargin: Style.space(2)
              horizontalAlignment: Text.AlignHCenter
              text: panel.game.home.abbr
              color: panel.sectionInk(panel.game.home.color)
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: panel.game.possessionTeamId === panel.game.home.id
              elide: Text.ElideRight
            }

            Text {
              id: homeRank
              anchors.right: parent.right
              anchors.rightMargin: Style.space(8)
              anchors.top: parent.top
              anchors.topMargin: Style.space(2)
              text: Scoreboard.rankCornerText(panel.game.home.rank, panel.unrankedMode)
              color: panel.sectionInk(panel.game.home.color)
              opacity: panel.game.home.rank ? 1.0 : 0.45
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: true
            }
          }
        }

        Field {
          width: parent.width
          height: Style.space(72)
          homeColor: panel.sectionFill(panel.game.home.color)
          awayColor: panel.sectionFill(panel.game.away.color)
          period: panel.game.period == null ? 0 : panel.game.period
          logo: panel.game.fieldLogo || ""
          homeLogo: (panel.game.home && panel.game.home.logo) || ""
          awayLogo: (panel.game.away && panel.game.away.logo) || ""
          yardLine: panel.game.yardLine
          ballMode: panel.game.ballMode || "play"
          down: panel.game.down
          homeHasBall: {
            var game = panel.game
            if (!game || game.possessionTeamId == null || !game.home || game.home.id == null) return null
            return game.possessionTeamId === game.home.id
          }
        }
      }
    }

    Ui.KeyboardPanel {
      id: popup
      anchorItem: panel.anchorItem
      owner: panel.barIdentity
      bar: panel.bar
      open: panel.opened
      centerOnBar: false
      focusTarget: keyCatcher
      padding: 0
      contentWidth: popup.fittedContentWidth(Style.space(440))
      contentHeight: popup.fittedContentHeight(
        panel.viewName === "rankings" ? Style.space(520)
          : panel.viewName === "game" && panel.hasGame
            ? viewTabs.height + boardLoader.height + drawerChevron.height
              + (panel.drawerOpen ? Math.min(drawer.implicitHeight, Math.max(0, Style.space(520) - viewTabs.height - boardLoader.height - drawerChevron.height)) : 0)
            : panel.viewName === "game"
              ? page.implicitHeight + viewTabs.height + Style.space(12)
              : page.implicitHeight + Style.spacing.popupPadding * 2,
        Style.space(520))

      Ui.PanelKeyCatcher {
        id: keyCatcher
        anchors.fill: parent
        blocked: searchField.activeFocus
        onCloseRequested: panel.close()

        Flickable {
          id: scroller
          visible: !(panel.viewName === "game" && panel.hasGame)
          anchors.fill: parent
          anchors.topMargin: !viewTabs.visible ? Style.spacing.popupPadding
            : panel.viewName === "game" && panel.hasGame ? viewTabs.height
            : viewTabs.height + Style.space(12)
          anchors.bottomMargin: panel.viewName === "game" ? 0 : Style.spacing.popupPadding
          contentWidth: width
          contentHeight: page.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          interactive: panel.viewName !== "rankings" && contentHeight > height

          Column {
            id: page
            x: Style.spacing.popupPadding
            width: scroller.width - Style.spacing.popupPadding * 2
            spacing: Style.space(12)

            Column {
              width: parent.width
              spacing: Style.space(12)
              visible: panel.viewName === "settings"

              Text {
                width: parent.width
                text: "Settings"
                color: panel.ink
                font.family: Style.font.family
                font.pixelSize: Style.font.title
                font.bold: true
              }

              Text {
                width: parent.width
                text: "Which teams do you want to follow?"
                color: panel.ink
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                font.bold: true
                wrapMode: Text.WordWrap
              }

              Text {
                width: parent.width
                text: "Pick one or more. The scoreboard shows up on game day."
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                wrapMode: Text.WordWrap
              }

              Column {
                width: parent.width
                spacing: Style.space(4)
                visible: panel.followedTeams.length > 0

                Text {
                  text: "Following"
                  color: panel.ink
                  opacity: 0.7
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Repeater {
                  model: panel.followedTeams.length

                  delegate: Item {
                    required property int index
                    readonly property var team: panel.followedTeams[index]
                    width: parent.width
                    height: Math.max(nameLabel.implicitHeight, removeButton.implicitHeight)

                    Text {
                      id: nameLabel
                      width: parent.width - removeButton.implicitWidth - Style.space(8)
                      anchors.verticalCenter: parent.verticalCenter
                      text: team ? team.name : ""
                      color: panel.ink
                      font.family: Style.font.family
                      font.pixelSize: Style.font.body
                      elide: Text.ElideRight
                    }

                    Ui.Button {
                      id: removeButton
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      text: "Remove"
                      foreground: panel.ink
                      onClicked: if (team) panel.unfollow(team.id)
                    }
                  }
                }
              }

              Ui.TextField {
                id: searchField
                width: parent.width
                placeholderText: "Search teams"
                text: panel.query
                foreground: panel.ink
                onTextChanged: panel.applyQuery(text)
                Keys.onEscapePressed: function(event) {
                  if (text !== "") {
                    text = ""
                  } else {
                    panel.close()
                  }
                  event.accepted = true
                }
              }

              Text {
                width: parent.width
                visible: panel.catalogLoading
                text: "Loading teams…"
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Text {
                width: parent.width
                visible: panel.catalogFailed && !panel.catalogLoading
                text: "Couldn't load the team list."
                color: panel.ink
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                wrapMode: Text.WordWrap
              }

              Ui.Button {
                visible: panel.catalogFailed && !panel.catalogLoading
                text: "Try again"
                foreground: panel.ink
                onClicked: {
                  panel.catalogFailed = false
                  panel.ensureCatalog()
                }
              }

              Text {
                width: parent.width
                visible: !panel.catalogLoading && !panel.catalogFailed && panel.query.trim().length < 2
                text: "Type at least two letters, such as Ohio or OSU."
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                wrapMode: Text.WordWrap
              }

              Text {
                width: parent.width
                visible: !panel.catalogLoading && panel.query.trim().length >= 2 && panel.matches.length === 0 && panel.catalog.length > 0
                text: "No teams match."
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Repeater {
                model: panel.matches.length

                delegate: Rectangle {
                  required property int index
                  readonly property var team: panel.matches[index]
                  width: parent.width
                  height: Style.space(40)
                  radius: Style.cornerRadius
                  color: rowMouse.containsMouse ? Qt.rgba(panel.ink.r, panel.ink.g, panel.ink.b, 0.08) : "transparent"

                  LogoBadge {
                    id: logo
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.space(22)
                    source: team && team.logo ? team.logo : ""
                  }

                  Text {
                    anchors.left: logo.right
                    anchors.leftMargin: Style.space(8)
                    anchors.right: abbrLabel.left
                    anchors.rightMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    text: team ? team.name : ""
                    color: panel.ink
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
                    color: panel.ink
                    opacity: 0.7
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (team) panel.choose(team)
                  }
                }
              }

              Text {
                width: parent.width
                text: "Unranked label"
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Ui.Button {
                text: "Unranked: " + Scoreboard.unrankedLabel(panel.unrankedMode)
                foreground: panel.ink
                onClicked: panel.cycleUnrankedMode()
              }

              Text {
                width: parent.width
                text: "Tap to cycle #, RV, — and off."
                color: panel.ink
                opacity: 0.55
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                wrapMode: Text.WordWrap
              }

              Ui.Button {
                visible: panel.teamIds.length > 0
                text: panel.teamIds.length > 1 ? "Clear teams" : "Clear team"
                foreground: panel.ink
                onClicked: panel.clearTeams()
              }

              Text {
                width: parent.width
                visible: panel.teamIds.length > 0
                text: "The bar goes back to the football until you pick a team."
                color: panel.ink
                opacity: 0.7
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                wrapMode: Text.WordWrap
              }
            }

            Column {
              width: parent.width
              spacing: Style.space(14)
              visible: panel.viewName === "game"

              Column {
                width: parent.width
                spacing: Style.space(6)
                visible: !panel.hasGame

                Text {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: panel.busy ? "Checking today's scoreboard…" : "No game today."
                  color: panel.ink
                  font.family: Style.font.family
                  font.pixelSize: Style.font.title
                  font.bold: true
                  wrapMode: Text.WordWrap
                }

                Text {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  visible: panel.followedLine !== "" && !panel.busy
                  text: panel.followedLine
                  color: panel.ink
                  opacity: 0.75
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body
                  wrapMode: Text.WordWrap
                }
              }
            }

            ScheduleView {
              width: parent.width
              visible: panel.viewName === "schedule"
              scrollView: scroller
              ink: panel.ink
              teams: panel.followedTeams
              selectedTeamId: panel.scheduleTeamId
              games: panel.scheduleGames
              loading: panel.scheduleLoading
              failed: panel.scheduleFailed
              onReload: panel.ensureSchedule()
              onTeamSelected: function(id) { panel.selectScheduleTeam(id) }
            }

            RankingsView {
              width: parent.width
              visible: panel.viewName === "rankings"
              scrollView: scroller
              ink: panel.ink
              polls: panel.rankings
              teamIds: panel.teamIds
              selectedPollId: panel.rankingsPollId
              loading: panel.rankingsLoading
              failed: panel.rankingsFailed
              onReload: panel.ensureRankings()
              onPollSelected: function(id) { panel.selectRankingsPoll(id) }
            }
          }
        }

        // The scoreboard stays under the tabs. Opening the drawer grows the
        // panel downward; only the new area scrolls. The arrow stays on the
        // bottom edge.
        Item {
          id: gameFrame
          visible: panel.viewName === "game" && panel.hasGame
          anchors.top: viewTabs.bottom
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: drawerChevron.top
          clip: true
          z: 1

          Loader {
            id: boardLoader
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            active: panel.hasGame
            height: item ? item.implicitHeight : 0
            sourceComponent: scoreboardView
          }

          Flickable {
            id: drawerScroll
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: boardLoader.bottom
            anchors.bottom: parent.bottom
            visible: panel.drawerOpen
            clip: true
            contentWidth: width
            contentHeight: drawer.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            GameDrawer {
              id: drawer
              width: drawerScroll.width
              ink: panel.ink
              summary: panel.summary
              loading: panel.summaryLoading
              failed: panel.summaryFailed
              section: panel.drawerSection
              onSectionSelected: function(name) {
                panel.drawerSection = name
                drawerScroll.contentY = 0
              }
              onReload: panel.ensureSummary()
            }
          }
        }

        DrawerChevron {
          id: drawerChevron
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          z: 3
          visible: panel.viewName === "game" && panel.hasGame
          height: visible ? Style.space(22) : 0
          open: panel.drawerOpen
          ink: panel.ink
          onPressed: panel.toggleDrawer()
        }

        ViewTabs {
          id: viewTabs
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          z: 2
          currentView: panel.viewName
          ink: panel.ink
          onScoreboardSelected: panel.showGame()
          onScheduleSelected: panel.showSchedule()
          onRankingsSelected: panel.showRankings()
          onSettingsSelected: panel.showSettings()
        }
      }
    }
  }

  Ui.WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    tooltipText: root.hoverText
    labelVisible: false
    hasVisualContent: true
    active: root.opened
    fixedWidth: root.vertical
      ? root.barSize
      : (contentRow.implicitWidth + Style.spacing.controlPaddingX * 2)
    fixedHeight: root.barSize

    onPressed: function(buttonCode) {
      if (buttonCode === Qt.MiddleButton) root.refresh()
      else root.toggle()
    }

    Row {
      id: contentRow
      anchors.centerIn: parent
      spacing: root.barText !== "" ? Style.spacing.controlGap : 0

      Football {
        anchors.verticalCenter: parent.verticalCenter
        size: Style.space(14)
        color: button.foreground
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
