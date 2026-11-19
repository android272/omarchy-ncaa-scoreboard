import QtQuick
import "../../scoreboard.js" as Scoreboard

Item {
  id: root
  width: 16
  height: 16

  Component.onCompleted: Qt.callLater(root.run)

  function run() {
    var empty = Scoreboard.normalize({ events: [] }, "194")
    var live = Scoreboard.normalize({
      events: [{
        id: "1",
        date: "2026-11-14T17:00Z",
        competitions: [{
          status: {
            displayClock: "1:00",
            period: 3,
            type: { state: "in", shortDetail: "1:00 - 3rd" }
          },
          situation: {
            down: 2,
            distance: 11,
            yardLine: 44,
            isRedZone: false,
            homeTimeouts: 1,
            awayTimeouts: 2,
            possession: "77"
          },
          competitors: [
            {
              homeAway: "home",
              score: "21",
              team: {
                id: "194",
                abbreviation: "OSU",
                displayName: "Ohio State Buckeyes",
                color: "ba0c2f",
                logo: "https://example.test/194.png"
              }
            },
            {
              homeAway: "away",
              score: "13",
              team: {
                id: "77",
                abbreviation: "NU",
                displayName: "Northwestern Wildcats",
                color: "492f92",
                logo: "https://example.test/77.png"
              }
            }
          ]
        }]
      }]
    }, "194")
    var text = Scoreboard.scoreText(live)
    var barText = Scoreboard.barScoreText(live, new Date(2026, 10, 14, 18, 0, 0))
    var offDayText = Scoreboard.barScoreText(live, new Date(2026, 10, 18, 18, 0, 0))
    console.log("NormalizeSmoke: " + empty.phase + " " + live.phase + " " + text)
    var urlOk = String(Scoreboard.SCOREBOARD_URL).indexOf("https://site.api.espn.com/") === 0
    if (empty.phase === "none" && live.phase === "live" && text === "13 - 21" && barText === "13 - 21" && offDayText === "" && live.possessionTeamId === "77" && urlOk)
      console.log("NormalizeSmoke: OK")
    else
      console.log("NormalizeSmoke: failed")
    Qt.quit()
  }
}
