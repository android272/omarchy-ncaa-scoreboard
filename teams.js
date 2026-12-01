.pragma library

var TEAMS_URL = "https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams?limit=1000"

// A virtual team that cycles a random live game for testing. Search finds it
// even before the real catalog loads.
var TEST_TEAM = {
  id: "test",
  abbr: "TEST",
  name: "Test Team",
  color: "#8e44ad",
  logo: ""
}

function testTeam() {
  return {
    id: TEST_TEAM.id,
    abbr: TEST_TEAM.abbr,
    name: TEST_TEAM.name,
    color: TEST_TEAM.color,
    logo: TEST_TEAM.logo
  }
}

function teamById(teams, id) {
  if (id != null && String(id) === TEST_TEAM.id) return testTeam()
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
      color: colorOf(team.color),
      logo: logoOf(team.logos)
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
    if (String(source[k].id) === TEST_TEAM.id) hasTest = true
  }
  if (!hasTest) list.push(testTeam())
  for (var i = 0; i < list.length; i++) {
    var team = list[i]
    var name = String(team.name || "").toLowerCase()
    var abbr = String(team.abbr || "").toLowerCase()
    if (name.indexOf(q) === -1 && abbr.indexOf(q) === -1) continue
    hits.push({ team: team, rank: rank(name, abbr, q) })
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

function rank(name, abbr, query) {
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
