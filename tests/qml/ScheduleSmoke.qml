import QtQuick

// Instantiates the real ScheduleView/ScheduleRow with sample games. The Omarchy
// modules are supplied as minimal stubs by scripts/check.sh so this runs
// headless outside the live shell.
Item {
  id: root
  width: 440
  height: 600

  property var games: [
    {
      id: "1", date: "2026-09-05T16:30Z", phase: "final", detail: "Final",
      venue: "Ohio Stadium", week: 1, isHome: true,
      team: { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", rank: 1, score: 56, winner: true },
      opponent: { id: "2066", abbr: "BALL", name: "Ball State Cardinals", rank: null, score: 3, winner: false }
    },
    {
      id: "2", date: "2026-11-21T17:00Z", phase: "pregame", detail: "11/21 - 12:00 PM EST",
      venue: "Memorial Stadium", week: 12, isHome: false,
      team: { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", rank: 14, score: null, winner: false },
      opponent: { id: "6853", abbr: "NEB", name: "Nebraska Cornhuskers", rank: null, score: null, winner: false }
    }
  ]

  ScheduleView {
    id: view
    width: parent.width
    ink: "#cacccc"
    teams: [{ id: "194", abbr: "OSU", name: "Ohio State Buckeyes" }]
    selectedTeamId: "194"
    games: root.games
    loading: false
    failed: false
    onReload: console.log("ScheduleSmoke: reload")
    onTeamSelected: function(id) { console.log("ScheduleSmoke: selected " + id) }
  }

  Component.onCompleted: Qt.callLater(root.run)

  function run() {
    console.log("ScheduleSmoke: count=" + view.games.length
      + " results=" + view.results.length + " upcoming=" + view.upcoming.length
      + " h=" + view.implicitHeight)
    if (view.games.length === 2 && view.results.length === 1 && view.upcoming.length === 1
      && view.implicitHeight > 0)
      console.log("ScheduleSmoke: OK")
    else
      console.log("ScheduleSmoke: failed")
    Qt.quit()
  }
}
