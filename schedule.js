.pragma library

// Team schedule data from ESPN's site API. Each event carries the score,
// status, kickoff, and a curated rank on both competitors.

var SCHEDULE_ENDPOINT =
  "https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams/";

function scheduleUrl(teamId) {
  var id = String(teamId == null ? "" : teamId).trim();
  return id ? SCHEDULE_ENDPOINT + encodeURIComponent(id) + "/schedule" : "";
}

function normalizeSchedule(payload, teamId) {
  var id = String(teamId == null ? "" : teamId);
  var events = payload && Array.isArray(payload.events) ? payload.events : [];
  var games = [];

  for (var i = 0; i < events.length; i++) {
    var event = events[i];
    var competition = event && event.competitions && event.competitions[0];
    if (!competition) continue;
    var rows = Array.isArray(competition.competitors) ? competition.competitors : [];
    var mine = findSide(rows, id);
    if (!mine) continue;
    var opponent = otherSide(rows, mine);
    if (!opponent) continue;

    var status = competition.status || {};
    var type = status.type || {};
    var week = event.week && event.week.number;

    games.push({
      id: event.id == null ? null : String(event.id),
      date: typeof event.date === "string" ? event.date : null,
      phase: phaseOf(type.state),
      detail: typeof type.shortDetail === "string" ? type.shortDetail : "",
      week: week == null ? null : Number(week),
      venue: competition.venue && typeof competition.venue.fullName === "string"
        ? competition.venue.fullName : "",
      isHome: mine.homeAway === "home",
      team: sideOf(mine),
      opponent: sideOf(opponent)
    });
  }

  games.sort(function(a, b) {
    return (Date.parse(a.date) || 0) - (Date.parse(b.date) || 0);
  });
  return games;
}

function phaseOf(state) {
  if (state === "pre") return "pregame";
  if (state === "in") return "live";
  if (state === "post") return "final";
  return "none";
}

function findSide(rows, id) {
  for (var i = 0; i < rows.length; i++) {
    var team = rows[i] && rows[i].team;
    if (team && team.id != null && String(team.id) === id) return rows[i];
  }
  return null;
}

function otherSide(rows, mine) {
  for (var i = 0; i < rows.length; i++) {
    if (rows[i] !== mine && rows[i] && rows[i].team) return rows[i];
  }
  return null;
}

function sideOf(row) {
  var team = row.team || {};
  var rank = toCount(row.curatedRank && row.curatedRank.current);
  if (rank === 99 || rank === 0) rank = null;
  return {
    id: team.id == null ? null : String(team.id),
    abbr: team.abbreviation || "",
    name: team.displayName || team.shortDisplayName || "",
    logo: logoOf(team.logos),
    rank: rank,
    score: toCount(row.score && (row.score.displayValue != null
      ? row.score.displayValue : row.score.value)),
    winner: row.winner === true
  };
}

// Result from the followed team's point of view: "W 56 - 3" or "L 23 - 24".
function resultText(game) {
  if (!game || !game.team || !game.opponent) return "";
  if (game.phase !== "final" && game.phase !== "live") return "";
  if (game.team.score == null || game.opponent.score == null) return "";
  var prefix = game.team.winner ? "W " : (game.opponent.winner ? "L " : "");
  return prefix + game.team.score + " - " + game.opponent.score;
}

function rankText(rank) {
  return rank ? "#" + rank : "";
}

// A ranked side is shown as "#1 OSU"; an unranked side is just its abbreviation.
function rankedAbbr(side) {
  if (!side) return "";
  var rank = rankText(side.rank);
  return (rank ? rank + " " : "") + (side.abbr || "");
}

function logoOf(logos) {
  if (!Array.isArray(logos)) return "";
  var fallback = "";
  for (var i = 0; i < logos.length; i++) {
    var logo = logos[i];
    if (!logo || !logo.href) continue;
    if (!fallback) fallback = logo.href;
    var rel = logo.rel || [];
    if (rel.indexOf("default") !== -1) return logo.href;
  }
  return fallback;
}

function toCount(value) {
  if (value == null || value === "") return null;
  var count = Number(value);
  return Number.isFinite(count) ? count : null;
}
