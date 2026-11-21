import QtQuick
import qs.Commons

// Instantiates the real ViewTabs beside a Flickable: switching works and the
// tab strip stays put when the content scrolls.
Item {
  id: root
  width: 420
  height: 200

  property string view: "game"
  property int scoreboardClicks: 0
  property int scheduleClicks: 0
  property int rankingsClicks: 0
  property int settingsClicks: 0
  property bool contentOk: false

  Item {
    id: keyCatcher
    anchors.fill: parent

    Flickable {
      id: flick
      anchors.fill: parent
      anchors.topMargin: tabs.visible ? tabs.height + Style.space(12) : 0
      contentWidth: width
      contentHeight: 600
      clip: true
      Rectangle {
        width: parent.width
        height: 600
        color: "transparent"
      }
    }

    ViewTabs {
      id: tabs
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      z: 2
      currentView: root.view
      ink: "#cacccc"
      onScoreboardSelected: {
        root.view = "game"
        root.scoreboardClicks++
      }
      onScheduleSelected: {
        root.view = "schedule"
        root.scheduleClicks++
      }
      onRankingsSelected: {
        root.view = "rankings"
        root.rankingsClicks++
      }
      onSettingsSelected: {
        root.view = "settings"
        root.settingsClicks++
      }
    }
  }

  Component.onCompleted: Qt.callLater(root.run)

  function opacities(item, found) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if ("text" in child && String(child.text).length)
        found[String(child.text)] = child.opacity
      opacities(child, found)
    }
  }

  function near(a, b) { return Math.abs(a - b) < 0.01 }

  function active(found, name) {
    var labels = ["Scoreboard", "Schedule", "Rankings", "Settings"]
    for (var i = 0; i < labels.length; i++) {
      var label = labels[i]
      if (found[label] === undefined) return false
      if (label === name) {
        if (!near(found[label], 1)) return false
      } else if (!near(found[label], 0.6)) {
        return false
      }
    }
    return true
  }

  function run() {
    var before = {}
    opacities(tabs, before)
    tabs.scheduleSelected()
    var after = {}
    opacities(tabs, after)
    tabs.rankingsSelected()
    var ranked = {}
    opacities(tabs, ranked)
    tabs.settingsSelected()
    var settings = {}
    opacities(tabs, settings)

    root.contentOk = tabs.height > 0
      && active(before, "Scoreboard") && active(after, "Schedule")
      && active(ranked, "Rankings") && active(settings, "Settings")
      && root.scoreboardClicks === 0 && root.scheduleClicks === 1
      && root.rankingsClicks === 1 && root.settingsClicks === 1

    var tabY = tabs.y
    flick.contentY = 120
    Qt.callLater(function() { root.check(tabY) })
  }

  function check(tabY) {
    var stuck = near(tabs.y, tabY)
    console.log("TabsSmoke: tabY=" + tabs.y + " scrollY=" + Math.round(flick.contentY)
      + " stuck=" + stuck + " contentOk=" + root.contentOk)
    if (root.contentOk && stuck && flick.contentY > 0)
      console.log("TabsSmoke: OK")
    else
      console.log("TabsSmoke: failed")
    Qt.quit()
  }
}
