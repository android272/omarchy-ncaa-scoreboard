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
      team: { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", rank: 1, score: 56, winner: true,
        logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png" },
      opponent: { id: "2066", abbr: "BALL", name: "Ball State Cardinals", rank: null, score: 3, winner: false,
        logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/2050.png" }
    },
    {
      id: "2", date: "2026-11-21T17:00Z", phase: "pregame", detail: "11/21 - 12:00 PM EST",
      venue: "Memorial Stadium", week: 12, isHome: false,
      team: { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", rank: 14, score: null, winner: false,
        logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png" },
      opponent: { id: "158", abbr: "NEB", name: "Nebraska Cornhuskers", rank: null, score: null, winner: false,
        logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/158.png" }
    }
  ]

  ScheduleView {
    id: view
    width: parent.width
    ink: "#cacccc"
    teams: [
      { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png" },
      { id: "158", abbr: "NEB", name: "Nebraska Cornhuskers", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/158.png" }
    ]
    selectedTeamId: "194"
    games: root.games
    loading: false
    failed: false
    onReload: console.log("ScheduleSmoke: reload")
    onTeamSelected: function(id) { console.log("ScheduleSmoke: selected " + id) }
  }

  Component.onCompleted: Qt.callLater(root.run)

  function collectSources(item, out) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if ("source" in child && String(child.source).length) out.push(String(child.source))
      collectSources(child, out)
    }
  }

  function run() {
    var logos = []
    collectSources(view, logos)
    console.log("ScheduleSmoke: count=" + view.games.length
      + " results=" + view.results.length + " upcoming=" + view.upcoming.length
      + " logos=" + logos.length + " h=" + view.implicitHeight)
    if (view.games.length === 2 && view.results.length === 1 && view.upcoming.length === 1
      && logos.length === 6 && view.implicitHeight > 0)
      console.log("ScheduleSmoke: OK")
    else
      console.log("ScheduleSmoke: failed")
    Qt.quit()
  }
}
