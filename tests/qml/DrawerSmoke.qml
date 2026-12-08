import QtQuick
import qs.Commons

// The stats drawer sits under a fixed field. The arrow stays on the bottom
// edge while the panel grows, and each section shows only its own rows.
Item {
  id: frame
  width: 440
  height: open ? grown : collapsed
  property bool open: false
  property string section: "scoring"
  property bool loading: false
  property bool failed: false
  property int reloads: 0
  property int presses: 0

  readonly property int collapsed: field.height + chevron.height
  readonly property int grown: 520

  property var summary: ({
    started: true,
    broadcast: "ABC",
    venue: "Mercedes-Benz Stadium",
    quarters: ["1", "2", "3", "4"],
    away: { abbr: "TEX", lines: ["3", "7", "0", "7"] },
    home: { abbr: "UGA", lines: ["10", "14", "0", "10"] },
    scoring: [
      { period: "1st", clock: "8:52", abbr: "UGA", text: "Sacovie White-Helton 56 Yd Punt Return", awayScore: 0, homeScore: 7 },
      { period: "4th", clock: "1:45", abbr: "UGA", text: "Dwight Phillips Jr. 9 Yd Run", awayScore: 17, homeScore: 34 }
    ],
    stats: [
      { label: "Total", away: "289", home: "397" },
      { label: "Possession", away: "21:47", home: "38:13" }
    ],
    players: {
      passing: {
        labels: ["C/ATT", "YDS", "TD"],
        away: [{ name: "Arch Manning", stats: ["20/36", "194", "1"] }],
        home: [{ name: "Gunner Stockton", stats: ["20/25", "255", "1"] }]
      },
      rushing: {
        labels: ["CAR", "YDS"],
        away: [{ name: "Derrek Cooper", stats: ["14", "62"] }],
        home: [{ name: "Dwight Phillips Jr.", stats: ["12", "58"] }]
      },
      receiving: {
        labels: ["REC", "YDS"],
        away: [{ name: "Ryan Wingo", stats: ["8", "93"] }],
        home: [{ name: "Talyn Taylor", stats: ["5", "68"] }]
      }
    }
  })

  readonly property var pregame: ({
    started: false,
    broadcast: "CBS",
    venue: "MetLife Stadium",
    quarters: [],
    away: { abbr: "NAVY", lines: [] },
    home: { abbr: "ARMY", lines: [] },
    scoring: [],
    stats: [],
    players: {
      passing: { labels: [], away: [], home: [] },
      rushing: { labels: [], away: [], home: [] },
      receiving: { labels: [], away: [], home: [] }
    }
  })

  Rectangle {
    id: field
    width: parent.width
    height: Style.space(72)
    color: "transparent"
  }

  Flickable {
    id: flick
    y: field.height
    width: parent.width
    height: Math.max(0, frame.height - field.height - chevron.height)
    clip: true
    contentWidth: width
    contentHeight: drawer.implicitHeight
    visible: frame.open

    GameDrawer {
      id: drawer
      width: flick.width
      ink: "#cacccc"
      summary: frame.summary
      section: frame.section
      loading: frame.loading
      failed: frame.failed
      onSectionSelected: function(name) { frame.section = name }
      onReload: frame.reloads++
    }
  }

  DrawerChevron {
    id: chevron
    width: parent.width
    anchors.bottom: parent.bottom
    open: frame.open
    ink: "#cacccc"
    onPressed: {
      frame.presses++
      frame.open = !frame.open
    }
  }

  Component.onCompleted: Qt.callLater(frame.stepClosed)

  function textsOf(item, found) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if (!child.visible) continue
      if ("text" in child && String(child.text).length) found.push(String(child.text))
      textsOf(child, found)
    }
  }

  function has(found, text) {
    for (var i = 0; i < found.length; i++) if (found[i].indexOf(text) !== -1) return true
    return false
  }

  function arrowText() {
    var found = []
    textsOf(chevron, found)
    return found.length ? found[0] : ""
  }

  function stepClosed() {
    var closed = Math.abs(frame.height - frame.collapsed) < 1
      && Math.abs(field.y) < 0.5
      && Math.abs(chevron.y + chevron.height - frame.height) < 0.5
      && arrowText() === "▼"
      && flick.height < 1
    if (!closed) {
      console.log("DrawerSmoke: closed failed height=" + frame.height
        + " arrow=" + arrowText() + " flick=" + flick.height)
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    var fieldY = field.y
    chevron.pressed()
    Qt.callLater(function() { frame.stepOpen(fieldY) })
  }

  function stepOpen(fieldY) {
    var found = []
    textsOf(drawer, found)
    var open = frame.open
      && frame.presses === 1
      && Math.abs(frame.height - frame.grown) < 1
      && Math.abs(field.y - fieldY) < 0.5
      && Math.abs(chevron.y + chevron.height - frame.height) < 0.5
      && arrowText() === "▲"
      && flick.height > field.height
      && has(found, "ABC")
      && has(found, "Mercedes-Benz Stadium")
      && has(found, "Scoring") && has(found, "Stats") && has(found, "Players")
      && has(found, "Sacovie White-Helton 56 Yd Punt Return")
      && has(found, "0 - 7")
      && has(found, "TEX") && has(found, "UGA")
      && !has(found, "Total")
      && !has(found, "Arch Manning")
    if (!open) {
      console.log("DrawerSmoke: open failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    drawer.sectionSelected("stats")
    Qt.callLater(frame.stepStats)
  }

  function stepStats() {
    var found = []
    textsOf(drawer, found)
    var ok = frame.section === "stats"
      && has(found, "Total") && has(found, "289") && has(found, "397")
      && has(found, "Possession") && has(found, "21:47")
      && !has(found, "Sacovie White-Helton 56 Yd Punt Return")
    if (!ok) {
      console.log("DrawerSmoke: stats failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    drawer.sectionSelected("players")
    Qt.callLater(frame.stepPlayers)
  }

  function stepPlayers() {
    var found = []
    textsOf(drawer, found)
    var ok = has(found, "Pass") && has(found, "Arch Manning") && has(found, "20/36")
      && has(found, "Gunner Stockton") && has(found, "C/ATT")
      && !has(found, "Derrek Cooper")
    if (!ok) {
      console.log("DrawerSmoke: players failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    drawer.playerCategory = "rushing"
    Qt.callLater(frame.stepRush)
  }

  function stepRush() {
    var found = []
    textsOf(drawer, found)
    var ok = has(found, "Derrek Cooper") && has(found, "Rush")
      && !has(found, "Arch Manning")
    if (!ok) {
      console.log("DrawerSmoke: rush failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    frame.summary = frame.pregame
    Qt.callLater(frame.stepPregame)
  }

  function stepPregame() {
    var found = []
    textsOf(drawer, found)
    var ok = has(found, "Numbers start at kickoff.")
      && has(found, "CBS") && has(found, "MetLife Stadium")
      && has(found, "Scoring") && has(found, "Stats") && has(found, "Players")
      && !has(found, "Derrek Cooper") && !has(found, "Total")
    if (!ok) {
      console.log("DrawerSmoke: pregame failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    frame.summary = null
    frame.loading = true
    Qt.callLater(frame.stepLoading)
  }

  function stepLoading() {
    var found = []
    textsOf(drawer, found)
    var ok = has(found, "Loading game stats…") && !has(found, "Scoring")
    if (!ok) {
      console.log("DrawerSmoke: loading failed " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    frame.loading = false
    frame.failed = true
    Qt.callLater(frame.stepFailed)
  }

  function stepFailed() {
    var found = []
    textsOf(drawer, found)
    var ok = has(found, "Couldn't load game stats.") && has(found, "Try again")
    if (!ok) {
      console.log("DrawerSmoke: failed-state " + found.join(" | "))
      console.log("DrawerSmoke: failed")
      Qt.quit()
      return
    }
    drawer.reload()
    var pinned = Math.abs(chevron.y + chevron.height - frame.height) < 0.5 && Math.abs(field.y) < 0.5
    if (frame.reloads === 1 && pinned) console.log("DrawerSmoke: OK")
    else console.log("DrawerSmoke: failed reloads=" + frame.reloads + " pinned=" + pinned)
    Qt.quit()
  }
}
