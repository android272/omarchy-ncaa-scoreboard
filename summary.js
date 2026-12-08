.pragma library

// One game's summary from ESPN. The scoreboard request does not carry the
// team comparison, the scoring plays, or the player lines. This request does,
// and it is large, so the panel calls it only while the stats drawer is open.
// Odds, win probability, drives, and play-by-play are on the same payload.
// None of those are read.

var SUMMARY_ENDPOINT =
  "https://site.api.espn.com/apis/site/v2/sports/football/college-football/summary?event=";

// In-game team stats, in the order the drawer shows them. Season averages on a
// pregame summary use different names (yardsPerGame) and stay out of this list.
var TEAM_STATS = [
  ["totalYards", "Total"],
  ["rushingYards", "Rush"],
  ["netPassingYards", "Pass"],
  ["firstDowns", "1st downs"],
  ["thirdDownEff", "3rd down"],
  ["possessionTime", "Possession"],
  ["turnovers", "Turnovers"],
  ["totalPenaltiesYards", "Penalties"]
];

var PLAYER_CATEGORIES = ["passing", "rushing", "receiving"];

function summaryUrl(eventId) {
  var id = String(eventId == null ? "" : eventId).trim();
  if (!id || id.indexOf("test-") === 0) return "";
  return SUMMARY_ENDPOINT + encodeURIComponent(id);
}

function normalizeSummary(payload) {
  var empty = emptySummary();
  if (!payload || typeof payload !== "object") return empty;

  var comp = headerCompetition(payload);
  var awayRow = competitor(comp, "away");
  var homeRow = competitor(comp, "home");
  var awayId = teamId(awayRow);
  var homeId = teamId(homeRow);
  var awayLines = lineValues(awayRow);
  var homeLines = lineValues(homeRow);
  var slots = Math.max(awayLines.length, homeLines.length);
  var quarters = [];
  for (var i = 0; i < slots; i++) quarters.push(quarterLabel(i));
  awayLines = padLines(awayLines, slots);
  homeLines = padLines(homeLines, slots);
  if (!linesMeaningful(awayLines) && !linesMeaningful(homeLines)) {
    quarters = [];
    awayLines = [];
    homeLines = [];
  }

  var scoring = scoringPlays(payload);
  var stats = teamStats(payload, awayId, homeId);
  var players = playerStats(payload, awayId, homeId);

  return {
    eventId: payload.header && payload.header.id != null ? String(payload.header.id) : "",
    started: scoring.length > 0 || stats.length > 0 || playersStarted(players) || quarters.length > 0,
    venue: venueName(payload),
    broadcast: broadcastName(payload),
    quarters: quarters,
    away: {
      id: awayId,
      abbr: teamAbbr(awayRow),
      lines: awayLines
    },
    home: {
      id: homeId,
      abbr: teamAbbr(homeRow),
      lines: homeLines
    },
    scoring: scoring,
    stats: stats,
    players: players
  };
}

// Offline preview for the hidden test team. The shape matches a live summary
// so the drawer can open without ESPN. Numbers follow the fake score.
function testSummary(game) {
  var empty = emptySummary();
  if (!game || !game.home || !game.away) return empty;
  var away = game.away;
  var home = game.home;
  var awayScore = toCount(away.score);
  var homeScore = toCount(home.score);
  if (awayScore == null || awayScore < 0) awayScore = 0;
  if (homeScore == null || homeScore < 0) homeScore = 0;
  var slots = slotsFor(game.period);
  var awayLines = splitScore(awayScore, slots);
  var homeLines = splitScore(homeScore, slots);
  var quarters = [];
  for (var i = 0; i < slots; i++) quarters.push(quarterLabel(i));
  var period = quarterLabel(slots - 1);
  var clock = typeof game.clock === "string" ? game.clock : "";
  var scoring = [];
  if (awayScore > 0) {
    scoring.push({
      period: period,
      clock: clock,
      abbr: away.abbr || "",
      text: (away.abbr || "Away") + " score",
      awayScore: awayScore,
      homeScore: 0
    });
  }
  if (homeScore > 0) {
    scoring.push({
      period: period,
      clock: clock,
      abbr: home.abbr || "",
      text: (home.abbr || "Home") + " score",
      awayScore: awayScore,
      homeScore: homeScore
    });
  }

  return {
    eventId: game.eventId == null ? "" : String(game.eventId),
    started: true,
    venue: "Test Stadium",
    broadcast: "TEST",
    quarters: quarters,
    away: { id: away.id == null ? "" : String(away.id), abbr: away.abbr || "", lines: awayLines },
    home: { id: home.id == null ? "" : String(home.id), abbr: home.abbr || "", lines: homeLines },
    scoring: scoring,
    stats: [
      { label: "Total", away: String(awayScore * 11 + 120), home: String(homeScore * 11 + 140) },
      { label: "Rush", away: String(awayScore * 4 + 40), home: String(homeScore * 4 + 55) },
      { label: "Pass", away: String(awayScore * 7 + 80), home: String(homeScore * 7 + 85) },
      { label: "1st downs", away: String(8 + (awayScore % 7)), home: String(10 + (homeScore % 7)) },
      { label: "3rd down", away: "4-10", home: "6-12" },
      { label: "Possession", away: "28:10", home: "31:50" },
      { label: "Turnovers", away: String(awayScore % 3), home: String(homeScore % 2) },
      { label: "Penalties", away: "5-40", home: "4-35" }
    ],
    players: {
      passing: playerSide(away, home, "QB", passingLine),
      rushing: playerSide(away, home, "RB", rushingLine),
      receiving: playerSide(away, home, "WR", receivingLine)
    }
  };
}

function emptySummary() {
  return {
    eventId: "",
    started: false,
    venue: "",
    broadcast: "",
    quarters: [],
    away: { id: "", abbr: "", lines: [] },
    home: { id: "", abbr: "", lines: [] },
    scoring: [],
    stats: [],
    players: emptyPlayers()
  };
}

function emptyPlayers() {
  return {
    passing: emptyCategory(),
    rushing: emptyCategory(),
    receiving: emptyCategory()
  };
}

function emptyCategory() {
  return { labels: [], away: [], home: [] };
}

function headerCompetition(payload) {
  var header = payload && payload.header;
  var comps = header && header.competitions;
  return comps && comps[0] ? comps[0] : null;
}

function competitor(comp, side) {
  var rows = comp && comp.competitors;
  if (!Array.isArray(rows)) return null;
  for (var i = 0; i < rows.length; i++) {
    if (rows[i] && rows[i].homeAway === side) return rows[i];
  }
  return null;
}

function teamId(row) {
  var team = row && row.team;
  if (!team || team.id == null || team.id === "") return "";
  return String(team.id);
}

function teamAbbr(row) {
  var team = row && row.team;
  return team && typeof team.abbreviation === "string" ? team.abbreviation : "";
}

function lineValues(row) {
  var lines = row && row.linescores;
  if (!Array.isArray(lines)) return [];
  var out = [];
  for (var i = 0; i < lines.length; i++) out.push(lineText(lines[i]));
  return out;
}

function lineText(entry) {
  if (entry == null) return "";
  if (typeof entry === "string" || typeof entry === "number") return String(entry);
  var value = entry.displayValue != null ? entry.displayValue : entry.value;
  return value == null ? "" : String(value);
}

function padLines(lines, slots) {
  var out = lines.slice();
  while (out.length < slots) out.push("");
  return out;
}

function linesMeaningful(lines) {
  for (var i = 0; i < lines.length; i++) {
    if (lines[i] !== "") return true;
  }
  return false;
}

function venueName(payload) {
  var info = payload && payload.gameInfo;
  var venue = info && info.venue;
  return venue && typeof venue.fullName === "string" ? venue.fullName : "";
}

function broadcastName(payload) {
  var lists = [];
  var comp = headerCompetition(payload);
  if (comp && Array.isArray(comp.broadcasts)) lists.push(comp.broadcasts);
  if (payload && Array.isArray(payload.broadcasts)) lists.push(payload.broadcasts);
  var fallback = "";
  for (var i = 0; i < lists.length; i++) {
    var rows = lists[i];
    for (var j = 0; j < rows.length; j++) {
      var name = broadcastLabel(rows[j]);
      if (!name) continue;
      if (isTelevision(rows[j])) return name;
      if (!fallback) fallback = name;
    }
  }
  return fallback;
}

function broadcastLabel(row) {
  if (!row) return "";
  var media = row.media && row.media.shortName;
  if (typeof media === "string" && media) return media;
  if (Array.isArray(row.names) && typeof row.names[0] === "string") return row.names[0];
  return "";
}

function isTelevision(row) {
  var type = row && row.type && row.type.shortName;
  if (type === "TV") return true;
  var market = row && row.market && row.market.type;
  return market === "National";
}

function scoringPlays(payload) {
  var rows = payload && payload.scoringPlays;
  if (!Array.isArray(rows)) return [];
  var out = [];
  for (var i = 0; i < rows.length; i++) {
    var play = rows[i];
    if (!play) continue;
    var text = typeof play.text === "string" ? play.text.trim() : "";
    if (!text) continue;
    var team = play.team || {};
    out.push({
      period: periodLabel(play.period && play.period.number),
      clock: play.clock && typeof play.clock.displayValue === "string" ? play.clock.displayValue : "",
      abbr: typeof team.abbreviation === "string" ? team.abbreviation : "",
      text: text,
      awayScore: scoreValue(play.awayScore),
      homeScore: scoreValue(play.homeScore)
    });
  }
  return out;
}

function teamStats(payload, awayId, homeId) {
  var box = payload && payload.boxscore;
  var teams = box && box.teams;
  if (!Array.isArray(teams)) return [];
  var awayMap = statMap(teamBySide(teams, "away", awayId));
  var homeMap = statMap(teamBySide(teams, "home", homeId));
  var found = false;
  for (var i = 0; i < TEAM_STATS.length; i++) {
    var name = TEAM_STATS[i][0];
    if (awayMap[name] != null || homeMap[name] != null) found = true;
  }
  if (!found) return [];
  var out = [];
  for (var j = 0; j < TEAM_STATS.length; j++) {
    var key = TEAM_STATS[j][0];
    out.push({
      label: TEAM_STATS[j][1],
      away: awayMap[key] == null ? "—" : awayMap[key],
      home: homeMap[key] == null ? "—" : homeMap[key]
    });
  }
  return out;
}

function teamBySide(teams, side, id) {
  var i;
  for (i = 0; i < teams.length; i++) {
    if (teams[i] && teams[i].homeAway === side) return teams[i];
  }
  if (!id) return null;
  for (i = 0; i < teams.length; i++) {
    var team = teams[i] && teams[i].team;
    if (team && String(team.id) === id) return teams[i];
  }
  return null;
}

function statMap(team) {
  var map = {};
  var stats = team && team.statistics;
  if (!Array.isArray(stats)) return map;
  for (var i = 0; i < stats.length; i++) {
    var stat = stats[i];
    if (!stat || typeof stat.name !== "string") continue;
    if (stat.displayValue == null || stat.displayValue === "") continue;
    map[stat.name] = String(stat.displayValue);
  }
  return map;
}

function playerStats(payload, awayId, homeId) {
  var players = emptyPlayers();
  var box = payload && payload.boxscore;
  var groups = box && box.players;
  if (!Array.isArray(groups)) return players;
  var away = groupFor(groups, awayId);
  var home = groupFor(groups, homeId);
  for (var i = 0; i < PLAYER_CATEGORIES.length; i++) {
    var name = PLAYER_CATEGORIES[i];
    var awayCat = category(away, name);
    var homeCat = category(home, name);
    var awayLabels = labelsOf(awayCat);
    var homeLabels = labelsOf(homeCat);
    players[name] = {
      labels: homeLabels.length > awayLabels.length ? homeLabels : awayLabels,
      away: athletesOf(awayCat),
      home: athletesOf(homeCat)
    };
  }
  return players;
}

function groupFor(groups, id) {
  if (!id) return null;
  for (var i = 0; i < groups.length; i++) {
    var team = groups[i] && groups[i].team;
    if (team && String(team.id) === id) return groups[i];
  }
  return null;
}

function category(group, name) {
  var stats = group && group.statistics;
  if (!Array.isArray(stats)) return null;
  for (var i = 0; i < stats.length; i++) {
    if (stats[i] && stats[i].name === name) return stats[i];
  }
  return null;
}

function labelsOf(cat) {
  var labels = cat && cat.labels;
  if (!Array.isArray(labels)) return [];
  var out = [];
  for (var i = 0; i < labels.length; i++) out.push(labels[i] == null ? "" : String(labels[i]));
  return out;
}

function athletesOf(cat) {
  var rows = cat && cat.athletes;
  if (!Array.isArray(rows)) return [];
  var out = [];
  for (var i = 0; i < rows.length; i++) {
    var row = rows[i];
    if (!row) continue;
    var name = athleteName(row.athlete);
    var stats = statList(row.stats);
    if (!name && !stats.length) continue;
    out.push({ name: name, stats: stats });
  }
  return out;
}

function athleteName(athlete) {
  if (!athlete) return "";
  if (typeof athlete.shortName === "string" && athlete.shortName) return athlete.shortName;
  if (typeof athlete.displayName === "string") return athlete.displayName;
  return "";
}

function statList(stats) {
  if (!Array.isArray(stats)) return [];
  var out = [];
  for (var i = 0; i < stats.length; i++) out.push(stats[i] == null ? "" : String(stats[i]));
  return out;
}

function playersStarted(players) {
  for (var i = 0; i < PLAYER_CATEGORIES.length; i++) {
    var group = players[PLAYER_CATEGORIES[i]];
    if (group && (group.away.length || group.home.length)) return true;
  }
  return false;
}

function quarterLabel(index) {
  var n = index + 1;
  if (n >= 1 && n <= 4) return String(n);
  if (n === 5) return "OT";
  return (n - 4) + "OT";
}

function periodLabel(number) {
  var n = toCount(number);
  if (n == null || n < 1) return "";
  if (n === 1) return "1st";
  if (n === 2) return "2nd";
  if (n === 3) return "3rd";
  if (n === 4) return "4th";
  if (n === 5) return "OT";
  return (n - 4) + "OT";
}

function splitScore(total, slots) {
  var n = Math.max(1, slots);
  var base = Math.floor(total / n);
  var extra = total - base * n;
  var lines = [];
  for (var i = 0; i < n; i++) lines.push(String(base + (i === n - 1 ? extra : 0)));
  return lines;
}

function slotsFor(period) {
  var n = toCount(period);
  if (n == null || n < 1) return 1;
  return n;
}

function playerSide(away, home, pos, line) {
  return {
    labels: line(away.score).labels,
    away: [{ name: (away.abbr || "Away") + " " + pos, stats: line(away.score).stats }],
    home: [{ name: (home.abbr || "Home") + " " + pos, stats: line(home.score).stats }]
  };
}

function passingLine(score) {
  var points = toCount(score) || 0;
  return {
    labels: ["C/ATT", "YDS", "AVG", "TD", "INT", "QBR"],
    stats: ["12/20", String(points * 9 + 40), "7.5", "1", "0", "80.0"]
  };
}

function rushingLine(score) {
  var points = toCount(score) || 0;
  return {
    labels: ["CAR", "YDS", "AVG", "TD", "LONG"],
    stats: ["14", String(points * 3 + 20), "4.1", "1", "18"]
  };
}

function receivingLine(score) {
  var points = toCount(score) || 0;
  return {
    labels: ["REC", "YDS", "AVG", "TD", "LONG"],
    stats: ["5", String(points * 4 + 15), "11.0", "1", "24"]
  };
}

function scoreValue(value) {
  if (value == null || value === "") return null;
  var score = Number(value);
  return Number.isFinite(score) ? score : null;
}

function toCount(value) {
  if (value == null || value === "") return null;
  var count = Number(value);
  return Number.isFinite(count) ? count : null;
}
