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
    yardLine: 25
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
    yardLine: 25
  }

  Field {
    id: pregameField
    visible: false
    width: parent.width
    height: 72
  }

  Field {
    id: kickoffField
    y: 200
    width: parent.width
    height: 72
    yardLine: 35
    ballMode: "kickoff"
  }

  Field {
    id: homeScoreField
    y: 280
    width: parent.width
    height: 72
    period: 1
    yardLine: 100
    homeLogo: "https://example.test/home.png"
    awayLogo: "https://example.test/away.png"
  }

  Field {
    id: awayScoreField
    y: 360
    width: parent.width
    height: 72
    period: 1
    yardLine: 0
  }

  Field {
    id: swappedScoreField
    y: 440
    width: parent.width
    height: 72
    period: 2
    yardLine: 100
  }

  Field {
    id: goalLineField
    y: 520
    width: parent.width
    height: 72
    period: 1
    yardLine: 100
    down: 1
  }

  Field {
    id: extraPointField
    y: 600
    width: parent.width
    height: 72
    period: 1
    yardLine: 97
    ballMode: "extraPoint"
  }

  Field {
    id: homeFieldGoal
    y: 680
    width: parent.width
    height: 72
    period: 1
    yardLine: 35
    ballMode: "fieldGoal"
    homeHasBall: true
  }

  Field {
    id: awayFieldGoal
    y: 760
    width: parent.width
    height: 72
    period: 1
    yardLine: 65
    ballMode: "fieldGoal"
    homeHasBall: false
  }

  Field {
    id: swappedFieldGoal
    y: 840
    width: parent.width
    height: 72
    period: 2
    yardLine: 35
    ballMode: "fieldGoal"
    homeHasBall: true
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

  function findNamed(item, name) {
    if (!item) return null
    if (item.objectName === name) return item
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) {
      var found = findNamed(kids[i], name)
      if (found) return found
    }
    return null
  }

  // The ball's center is on the yard line and halfway between the sidelines.
  function ballPlaced(host) {
    var ball = findNamed(host, "fieldBall")
    if (!ball || !ball.visible || ball.width <= 0) return false
    var centerX = ball.x + ball.width / 2
    var centerY = ball.y + ball.height / 2
    var spot = host.endMargin + host.endZoneWidth + (host.width - 2 * host.endMargin - 2 * host.endZoneWidth) * host.ballFromLeft
    return Math.abs(centerX - spot) <= 1 && Math.abs(centerY - host.height / 2) <= 1
  }

  function kickPlaced(host) {
    var ball = findNamed(host, "fieldBall")
    var kicker = findNamed(host, "kickerMark")
    if (!ball || ball.visible) return false
    if (!kicker || !kicker.visible || kicker.width <= 0) return false
    var centerX = kicker.x + kicker.width / 2
    var centerY = kicker.y + kicker.height / 2
    var spot = host.endMargin + host.endZoneWidth + (host.width - 2 * host.endMargin - 2 * host.endZoneWidth) * host.ballFromLeft
    return Math.abs(centerX - spot) <= 1 && Math.abs(centerY - host.height / 2) <= 1
  }

  // A made field goal sits above that goalpost, aimed out the back.
  function goalAbove(host, onLeft) {
    if (!host.ballAboveGoal || host.aboveGoalOnLeft !== onLeft) return false
    var ball = findNamed(host, "fieldBall")
    if (!ball || !ball.visible || ball.width <= 0) return false
    var kicker = findNamed(host, "kickerMark")
    if (!kicker || kicker.visible) return false
    var centerX = ball.x + ball.width / 2
    var centerY = ball.y + ball.height / 2
    var postX = onLeft ? host.endMargin : host.width - host.endMargin
    var abovePost = centerY + ball.height / 2 <= host.goalPostTop + 1
    var onField = centerY - ball.height / 2 >= -1
    return Math.abs(centerX - postX) <= 1 && abovePost && onField && ball.facingRight === !onLeft
  }

  // A touchdown sits on the scored end zone's logo, aimed out the back.
  function goalPlaced(host, onLeft) {
    if (!host.ballInGoal || host.ballInLeftGoal !== onLeft) return false
    var ball = findNamed(host, "fieldBall")
    if (!ball || !ball.visible || ball.width <= 0) return false
    var centerX = ball.x + ball.width / 2
    var centerY = ball.y + ball.height / 2
    var zoneX = onLeft
      ? host.endMargin + host.endZoneWidth / 2
      : host.width - host.endMargin - host.endZoneWidth / 2
    var onLogo = Math.abs(centerY - host.height / 2) <= 1
    return Math.abs(centerX - zoneX) <= 1 && onLogo && ball.facingRight === !onLeft
  }

  // The icon's facing matches the field: toward the goal the offense attacks.
  function facingMatches(host, homeHasBall) {
    host.homeHasBall = homeHasBall
    var expect = homeHasBall === null || homeHasBall === undefined ? true : !!homeHasBall === host.homeOnLeft
    if (host.facingRight !== expect) return false
    var ball = findNamed(host, "fieldBall")
    var kicker = findNamed(host, "kickerMark")
    return !!ball && ball.facingRight === expect && !!kicker && kicker.facingRight === expect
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

    var facingOk = field.facingRight
      && secondQuarterField.facingRight
      && kickoffField.facingRight
      && facingMatches(field, true)
      && facingMatches(field, false)
      && facingMatches(secondQuarterField, true)
      && facingMatches(secondQuarterField, false)
      && facingMatches(kickoffField, true)
      && facingMatches(kickoffField, false)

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
      && !pregameField.showBall
      && field.showBall
      && field.ballFromLeft === 0.25
      && ballPlaced(field)
      && secondQuarterField.showBall
      && secondQuarterField.ballFromLeft === 0.75
      && ballPlaced(secondQuarterField)
      && kickPlaced(kickoffField)
      && facingOk
      && goalPlaced(homeScoreField, false)
      && goalPlaced(awayScoreField, true)
      && goalPlaced(swappedScoreField, true)
      && !goalLineField.ballInGoal
      && ballPlaced(goalLineField)
      && !extraPointField.ballInGoal
      && kickPlaced(extraPointField)
      && goalAbove(homeFieldGoal, false)
      && goalAbove(awayFieldGoal, true)
      && goalAbove(swappedFieldGoal, true)
    for (var i = 0; i < expected.length; i++) {
      if (countOf(found, expected[i]) !== 2) root.contentOk = false
    }

    console.log("FieldSmoke: markers=" + found.length
      + " endZone=" + Math.round(field.endZoneWidth)
      + " endMargin=" + Math.round(field.endMargin)
      + " swapped=" + !secondQuarterField.homeOnLeft
      + " facingOk=" + facingOk
      + " contentOk=" + root.contentOk)
    if (root.contentOk)
      console.log("FieldSmoke: OK")
    else
      console.log("FieldSmoke: failed")
    Qt.quit()
  }
}
