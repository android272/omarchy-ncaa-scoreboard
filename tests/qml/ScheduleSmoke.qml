import QtQuick

// Instantiates the real ScheduleView/ScheduleRow with sample games. The Omarchy
// modules are supplied as minimal stubs by scripts/check.sh so this runs
// headless outside the live shell.
Item {
  id: root
  width: 440
  height: 600

  function logo(id) { return "https://a.espncdn.com/i/teamlogos/ncaa/500/" + id + ".png" }

  function side(id, abbr, rank, score, winner) {
    return { id: id, abbr: abbr, rank: rank, score: score, winner: winner, logo: logo(id) }
  }

  function bye(week, date) {
    return {
      id: "bye-194-" + week, date: date, phase: "bye", isBye: true, week: week,
      detail: "Bye week", venue: "", isHome: false, opponent: null,
      team: side("194", "OSU", null, null, false)
    }
  }

  property var games: [
    {
      id: "1", date: "2026-09-05T16:30Z", phase: "final", detail: "Final",
      venue: "Ohio Stadium", week: 1, isHome: true,
      team: side("194", "OSU", 1, 56, true),
      opponent: { id: "2050", abbr: "BALL", score: 3, winner: false, logo: logo("2050") }
    },
    bye(8, "2026-10-24T16:00Z"),
    {
      id: "3", date: "2026-11-07T17:00Z", phase: "pregame", detail: "11/7 - 12:00 PM EST",
      venue: "Michigan Stadium", week: 9, isHome: false,
      team: side("194", "OSU", 14, null, false),
      opponent: { id: "130", abbr: "MICH", score: null, winner: false, logo: logo("130") }
    },
    bye(10, "2026-11-14T17:00Z"),
    {
      id: "5", date: "2026-11-21T17:00Z", phase: "pregame", detail: "11/21 - 12:00 PM EST",
      venue: "Memorial Stadium", week: 12, isHome: false,
      team: side("194", "OSU", 14, null, false),
      opponent: { id: "158", abbr: "NEB", score: null, winner: false, logo: logo("158") }
    }
  ]

  Flickable {
    id: flick
    width: parent.width
    height: 220
    contentWidth: width
    contentHeight: view.implicitHeight
    clip: true

    ScheduleView {
      id: view
      width: parent.width
      scrollView: flick
      ink: "#cacccc"
      teams: [
        { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", logo: logo("194") },
        { id: "158", abbr: "NEB", name: "Nebraska Cornhuskers", logo: logo("158") }
      ]
      selectedTeamId: "194"
      games: root.games
      loading: false
      failed: false
      onReload: console.log("ScheduleSmoke: reload")
      onTeamSelected: function(id) { console.log("ScheduleSmoke: selected " + id) }
    }
  }

  Component.onCompleted: Qt.callLater(root.run)

  function collect(item, sources, texts) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if (!child.visible) continue
      // LogoBadge is a wrapper with its own source and an inner Image. Count
      // only the leaf image so each logo is counted once.
      if ("source" in child && String(child.source).length && child.children.length === 0)
        sources.push(String(child.source))
      if ("text" in child) texts.push(String(child.text))
      collect(child, sources, texts)
    }
  }

  function run() {
    var sources = []
    var texts = []
    collect(view, sources, texts)
    var byeLabels = 0
    var byeDateShown = false
    var weekLabelShown = false
    for (var i = 0; i < texts.length; i++) {
      if (texts[i] === "BYE WEEK") byeLabels++
      if (texts[i].indexOf("Oct 24") !== -1) byeDateShown = true
      if (texts[i] === "Week 8") weekLabelShown = true
    }
    console.log("ScheduleSmoke: count=" + view.games.length
      + " results=" + view.results.length + " upcoming=" + view.upcoming.length
      + " logos=" + sources.length + " byes=" + byeLabels
      + " byeDate=" + byeDateShown + " h=" + view.implicitHeight)
    root.contentOk = view.games.length === 5 && view.results.length === 2
      && view.upcoming.length === 3 && sources.length === 10 && byeLabels === 2
      && byeDateShown && !weekLabelShown && view.upcoming[0].phase === "pregame"
      && view.implicitHeight > 0
    view.scrollToNext()
    Qt.callLater(root.check)
  }

  property bool contentOk: false

  function check() {
    console.log("ScheduleSmoke: scrollY=" + Math.round(flick.contentY)
      + " contentOk=" + root.contentOk)
    if (root.contentOk && flick.contentY > 0)
      console.log("ScheduleSmoke: OK")
    else
      console.log("ScheduleSmoke: failed")
    Qt.quit()
  }
}
