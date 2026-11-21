.pragma library

// Current college football polls from ESPN's site API. One request returns
// every active poll; the first item is an "all ranked teams" view built from
// the unique teams across those polls.

var RANKINGS_URL =
  "https://site.api.espn.com/apis/site/v2/sports/football/college-football/rankings";

var ALL_POLL_ID = "all";

function normalizeRankings(payload) {
  var polls = pollsFromPayload(payload);
  if (!polls.length) return [];
  return [allTeamsPoll(polls)].concat(polls);
}

function pollsFromPayload(payload) {
  var rows = payload && Array.isArray(payload.rankings) ? payload.rankings : [];
  var polls = [];

  for (var i = 0; i < rows.length; i++) {
    var row = rows[i];
    if (!row || !Array.isArray(row.ranks)) continue;
    var ranks = [];

    for (var j = 0; j < row.ranks.length; j++) {
      var entry = row.ranks[j];
      var team = entry && entry.team;
      var rank = toCount(entry && entry.current);
      if (!team || team.id == null || rank == null || rank <= 0) continue;
      var previous = toCount(entry.previous);
      if (previous === 0) previous = null;

      ranks.push({
        rank: rank,
        previous: previous,
        trend: typeof entry.trend === "string" ? entry.trend : "",
        points: toCount(entry.points),
        firstPlaceVotes: toCount(entry.firstPlaceVotes),
        team: {
          id: String(team.id),
          abbr: team.abbreviation || "",
          name: teamName(team),
          location: team.location || "",
          nickname: team.nickname || "",
          color: colorOf(team.color),
          logo: logoOf(team.logos)
        }
      });
    }
    if (!ranks.length) continue;

    ranks.sort(function(a, b) { return a.rank - b.rank; });
    polls.push({
      id: row.id == null ? "" : String(row.id),
      name: row.name || row.shortName || "Poll",
      shortName: row.shortName || row.name || "Poll",
      type: row.type || "",
      week: row.occurrence && row.occurrence.displayValue
        ? String(row.occurrence.displayValue) : "",
      date: typeof row.date === "string" ? row.date : "",
      updated: typeof row.lastUpdated === "string" ? row.lastUpdated
        : (typeof row.date === "string" ? row.date : ""),
      ranks: ranks
    });
  }
  return polls;
}

// The combined view keeps each team once and records where it is ranked so the
// row can show every poll's rank. ESPN lists the major polls first, so a rank
// in an earlier poll outranks the same number in a later one. The 100-slot
// stride keeps every poll's ranks together (polls have at most 25 teams).
function allTeamsPoll(polls) {
  var byId = {};
  var teams = [];
  var updated = "";
  var list = polls || [];

  for (var i = 0; i < list.length; i++) {
    var poll = list[i];
    if (poll.updated > updated) updated = poll.updated;
    for (var j = 0; j < poll.ranks.length; j++) {
      var entry = poll.ranks[j];
      var key = entry.team.id;
      var team = byId[key];
      var sortKey = entry.rank + i * 100;
      if (!team) {
        team = {
          rank: teams.length + 1,
          bestRank: entry.rank,
          sortKey: sortKey,
          previous: null,
          trend: "",
          points: null,
          firstPlaceVotes: null,
          team: entry.team,
          polls: []
        };
        byId[key] = team;
        teams.push(team);
      }
      if (entry.rank < team.bestRank) team.bestRank = entry.rank;
      if (sortKey < team.sortKey) team.sortKey = sortKey;
      team.polls.push({
        id: poll.id,
        shortName: poll.shortName,
        rank: entry.rank,
        trend: entry.trend
      });
    }
  }

  teams.sort(function(a, b) {
    if (a.sortKey !== b.sortKey) return a.sortKey - b.sortKey;
    if (a.team.name < b.team.name) return -1;
    if (a.team.name > b.team.name) return 1;
    return 0;
  });
  for (var k = 0; k < teams.length; k++) teams[k].rank = k + 1;

  return {
    id: ALL_POLL_ID,
    name: "All ranked teams",
    shortName: "All",
    type: "all",
    week: "",
    date: "",
    updated: updated,
    ranks: teams
  };
}

// normalizeRankings puts the combined view first, so that is the default.
function defaultPollId(polls) {
  var list = polls || [];
  return list.length ? list[0].id : "";
}

function pollById(polls, id) {
  var list = polls || [];
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === id) return list[i];
  }
  return null;
}

// ESPN sends "-" for steady, "+2"/"-6" for movement, and previous: 0 for new.
function trendText(entry) {
  if (!entry || !entry.trend) return "";
  var trend = entry.trend;
  if (trend === "NEW") return "NEW";
  if (trend === "-") return "—";
  if (/^\+\d+$/.test(trend)) return "↑" + trend.slice(1);
  if (/^-\d+$/.test(trend)) return "↓" + trend.slice(1);
  if (entry.previous == null) return "NEW";
  return trend;
}

function sourceText(sources) {
  var out = [];
  var list = sources || [];
  for (var i = 0; i < list.length; i++) {
    out.push((list[i].shortName || "Poll") + " #" + list[i].rank);
  }
  return out.join(" · ");
}

function teamName(team) {
  if (team.displayName) return String(team.displayName);
  var location = team.location || "";
  var name = team.name || "";
  if (location && name) return location + " " + name;
  return location || name || team.nickname || "";
}

function colorOf(value) {
  if (typeof value !== "string") return "";
  var hex = value.trim().replace(/^#/, "");
  if (!/^[0-9a-fA-F]{6}$/.test(hex)) return "";
  return "#" + hex.toLowerCase();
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
