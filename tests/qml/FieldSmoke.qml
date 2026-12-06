import QtQuick

// Instantiates the real Field with sample team colors and verifies that the
// component sizes itself, draws every yard marker from goal to goal, and swaps
// the end zones with the period.
Item {
  id: root
  width: 440
  height: 160

  property bool contentOk: false

  Field {
    id: field
    width: parent.width
    height: 72
    homeColor: "#ba0c2f"
    awayColor: "#00274c"
    homeLogo: "https://example.test/home.png"
    awayLogo: "https://example.test/away.png"
  }

  Field {
    id: secondQuarterField
    y: 80
    width: parent.width
    height: 72
    homeColor: "#ba0c2f"
    awayColor: "#00274c"
    homeLogo: "https://example.test/home.png"
    awayLogo: "https://example.test/away.png"
    period: 2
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

  function run() {
    var found = []
    texts(field, found)
    var expected = ["<10", "<20", "<30", "<40", "50", "40>", "30>", "20>", "10>"]

    function countOf(list, value) {
      var n = 0
      for (var i = 0; i < list.length; i++) if (list[i] === value) n++
      return n
    }

    root.contentOk = field.width === root.width
      && field.height === 72
      && field.endMargin > 0
      && field.width > field.endMargin * 2 + field.endZoneWidth * 2
      && field.endZoneWidth > 0
      && field.endZoneWidth < field.width / 2
      && field.homeOnLeft
      && String(field.leftZoneColor) === String(field.homeColor)
      && String(field.rightZoneColor) === String(field.awayColor)
      && field.leftLogo === field.homeLogo
      && field.rightLogo === field.awayLogo
      && !secondQuarterField.homeOnLeft
      && String(secondQuarterField.leftZoneColor) === String(secondQuarterField.awayColor)
      && String(secondQuarterField.rightZoneColor) === String(secondQuarterField.homeColor)
      && secondQuarterField.leftLogo === secondQuarterField.awayLogo
      && secondQuarterField.rightLogo === secondQuarterField.homeLogo
    for (var i = 0; i < expected.length; i++) {
      if (countOf(found, expected[i]) !== 2) root.contentOk = false
    }

    console.log("FieldSmoke: markers=" + found.length
      + " endZone=" + Math.round(field.endZoneWidth)
      + " endMargin=" + Math.round(field.endMargin)
      + " swapped=" + !secondQuarterField.homeOnLeft
      + " contentOk=" + root.contentOk)
    if (root.contentOk)
      console.log("FieldSmoke: OK")
    else
      console.log("FieldSmoke: failed")
    Qt.quit()
  }
}
