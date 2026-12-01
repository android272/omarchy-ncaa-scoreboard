import QtQuick
import qs.Commons

// Instantiates the real RankingsView/RankingRow with sample polls. Omarchy's
// modules are stubbed by scripts/check.sh so this runs headless.
Item {
  id: root
  width: 440
  height: 600

  property string selected: "all"
  property var teamIds: ["61"]
  property var polls: makePolls()
  property bool loading: false
  property bool failed: false
  property int pollSignals: 0
  property int reloads: 0
  property bool contentOk: false
  property bool pinOk: false

  function makePolls() {
    var combined = [
      {
        rank: 1, bestRank: 1, previous: null, trend: "", points: null,
        team: { id: "61", abbr: "UGA", name: "Georgia Bulldogs", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/61.png" },
        polls: [{ shortName: "AP Poll", rank: 1 }, { shortName: "CFP Rankings", rank: 1 }]
      },
      {
        rank: 2, bestRank: 2, previous: null, trend: "", points: null,
        team: { id: "254", abbr: "UTAH", name: "Utah Utes", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/254.png" },
        polls: [{ shortName: "AP Poll", rank: 2 }]
      }
    ]
    for (var i = 3; i <= 18; i++) {
      combined.push({
        rank: i, bestRank: i, previous: null, trend: "", points: null,
        team: { id: String(100 + i), abbr: "T" + i, name: "Team " + i, logo: "" },
        polls: [{ shortName: "AP Poll", rank: i }]
      })
    }
    return [
      {
        id: "all", name: "All ranked teams", shortName: "All", type: "all",
        week: "", updated: "2026-11-18T05:46Z", ranks: combined
      },
      {
        id: "1", name: "AP Top 25", shortName: "AP Poll", type: "ap",
        week: "Week 12", updated: "2026-11-16T22:19Z",
        ranks: [
          {
            rank: 1, previous: 3, trend: "+2", points: 1734, firstPlaceVotes: 58,
            team: { id: "61", abbr: "UGA", name: "Georgia Bulldogs", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/61.png" },
            polls: [{ shortName: "AP Poll", rank: 1 }]
          }
        ]
      },
      {
        id: "21", name: "Playoff Committee Rankings", shortName: "CFP Rankings",
        type: "cfp", week: "Week 12", updated: "2026-11-17T08:00Z",
        ranks: [
          {
            rank: 1, previous: 1, trend: "-", points: 0,
            team: { id: "61", abbr: "UGA", name: "Georgia Bulldogs", logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/61.png" },
            polls: [{ shortName: "CFP Rankings", rank: 1 }]
          }
        ]
      }
    ]
  }

  Flickable {
    id: outer
    width: parent.width
    height: 360
    contentWidth: width
    contentHeight: view.implicitHeight + 180
    clip: true

    RankingsView {
      id: view
      width: parent.width
      scrollView: outer
      ink: "#cacccc"
      polls: root.polls
      teamIds: root.teamIds
      selectedPollId: root.selected
      loading: root.loading
      failed: root.failed
      onPollSelected: function(id) {
        root.selected = id
        root.pollSignals++
      }
      onReload: root.reloads++
    }
  }

  Component.onCompleted: Qt.callLater(root.run)

  function texts(item, out) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if (!child.visible) continue
      if ("text" in child && String(child.text).length) out.push(String(child.text))
      texts(child, out)
    }
  }

  function snapshot() {
    var out = []
    texts(view, out)
    return out
  }

  function findText(item, value) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if ("text" in child && String(child.text) === value) return child
      var found = findText(child, value)
      if (found) return found
    }
    return null
  }

  function findRow(item, teamId) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if ("entry" in child && child.entry && child.entry.team
          && String(child.entry.team.id) === teamId) return child
      var found = findRow(child, teamId)
      if (found) return found
    }
    return null
  }

  function has(list, value) { return list.indexOf(value) !== -1 }

  function run() {
    var all = snapshot()
    root.contentOk = view.implicitHeight > 0
      && !has(all, "Rankings") && !has(all, "All ranked teams")
      && has(all, "#1") && has(all, "Georgia Bulldogs")
      && has(all, "AP Poll #1 · CFP Rankings #1")
      && has(all, "All") && has(all, "AP Poll") && has(all, "CFP Rankings")
      && has(all, "Updated Nov 18")

    var followedRow = findRow(view, "61")
    var otherRow = findRow(view, "254")
    root.contentOk = root.contentOk
      && followedRow !== null && followedRow.followed === true
      && otherRow !== null && otherRow.followed === false

    // Only the team list moves: the buttons and the footer stay put.
    var headerY = view.headerItem.mapToItem(view, 0, 0).y
    var footerY = view.footerItem.mapToItem(view, 0, 0).y
    var row = findText(view, "Team 10")
    var rowY = row ? row.mapToItem(view, 0, 0).y : -1
    view.listView.contentY = 60
    root.pinOk = view.listView.contentY > 0
      && Math.abs(view.headerItem.mapToItem(view, 0, 0).y - headerY) < 0.01
      && Math.abs(view.footerItem.mapToItem(view, 0, 0).y - footerY) < 0.01
      && footerY >= view.listView.mapToItem(view, 0, 0).y + view.listView.height
      && row !== null && Math.abs(row.mapToItem(view, 0, 0).y - rowY + 60) < 1
      && outer.contentY === 0
    view.listView.contentY = 0

    view.pollSelected("1")
    var ap = snapshot()
    root.contentOk = root.contentOk && root.pollSignals === 1
      && has(ap, "Updated Nov 16") && has(ap, "UGA · 1734 pts") && has(ap, "↑2")
      && !has(ap, "AP Poll #1 · CFP Rankings #1")

    root.polls = []
    root.loading = true
    var loadingTexts = snapshot()
    root.contentOk = root.contentOk && has(loadingTexts, "Loading rankings…")

    root.loading = false
    root.failed = true
    var failedTexts = snapshot()
    root.contentOk = root.contentOk && has(failedTexts, "Couldn't load the rankings.")
      && has(failedTexts, "Try again")
    view.reload()

    console.log("RankingsSmoke: rows=" + all.length + " selected=" + root.selected
      + " reloads=" + root.reloads + " contentOk=" + root.contentOk + " pinOk=" + root.pinOk)
    if (root.contentOk && root.pinOk && root.reloads === 1)
      console.log("RankingsSmoke: OK")
    else
      console.log("RankingsSmoke: failed")
    Qt.quit()
  }
}
