.pragma library

var TEAMS_URL = "https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams?limit=1000"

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
  var list = teams || []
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
