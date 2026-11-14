.pragma library

// yardLine is yards from the home goal line toward the away goal line.
// 0 is the home goal, 50 is midfield, 100 is the away goal.

var DEFAULT_TEAM_ID = "194"
var SCOREBOARD_URL =
  "https://site.api.espn.com/apis/site/v2/sports/football/college-football/scoreboard?limit=100"

const PHASE_BY_STATE = {
  pre: "pregame",
  in: "live",
  post: "final",
};

function normalize(payload, teamId) {
  const id = String(teamId);
  const events = payload && Array.isArray(payload.events) ? payload.events : [];
  const event = pickEvent(events.filter((item) => eventHasTeam(item, id)));
  if (!event) return emptyState(id);

  const competition = event.competitions[0];
  const status = competition.status || {};
  const type = status.type || {};
  const situation = competition.situation || null;
  const down = liveDown(situation);
  const home = teamSide(competition.competitors, "home");
  const away = teamSide(competition.competitors, "away");
  if (home) home.timeouts = timeoutCount(situation, "homeTimeouts");
  if (away) away.timeouts = timeoutCount(situation, "awayTimeouts");

  return {
    teamId: id,
    phase: PHASE_BY_STATE[type.state] || "none",
    stale: false,
    eventId: event.id == null ? null : String(event.id),
    kickoff: typeof event.date === "string" ? event.date : null,
    period: toCount(status.period),
    clock: typeof status.displayClock === "string" ? status.displayClock : null,
    detail: typeof type.shortDetail === "string" ? type.shortDetail : null,
    down: down.down,
    distance: down.distance,
    yardLine: yardLineOf(situation),
    isRedZone: !!(situation && situation.isRedZone === true),
    possessionTeamId: possessionId(situation),
    home,
    away,
  };
}

// Bar text is the away score, then the home score: "13 - 21".
function scoreText(state) {
  if (!state || !state.home || !state.away) return "";
  if (state.home.score == null || state.away.score == null) return "";
  return state.away.score + " - " + state.home.score;
}

function fieldSpot(yardLine, homeAbbr, awayAbbr) {
  if (yardLine == null || yardLine === "") return null;
  const yl = Number(yardLine);
  if (!Number.isFinite(yl)) return null;
  const home = homeAbbr || "HOME";
  const away = awayAbbr || "AWAY";
  if (yl === 50) return { side: "midfield", yard: 50, label: "50" };
  if (yl < 50) return { side: "home", yard: yl, label: home + " " + formatYard(yl) };
  const yard = 100 - yl;
  return { side: "away", yard, label: away + " " + formatYard(yard) };
}

function emptyState(teamId) {
  return {
    teamId: String(teamId),
    phase: "none",
    stale: false,
    eventId: null,
    kickoff: null,
    period: null,
    clock: null,
    detail: null,
    down: null,
    distance: null,
    yardLine: null,
    isRedZone: false,
    possessionTeamId: null,
    home: null,
    away: null,
  };
}

function pickEvent(events) {
  if (events.length === 0) return null;
  const rank = { in: 0, pre: 1, post: 2 };
  return events.slice().sort((a, b) => {
    const stateA = eventState(a);
    const stateB = eventState(b);
    const rankA = rank[stateA] ?? 3;
    const rankB = rank[stateB] ?? 3;
    if (rankA !== rankB) return rankA - rankB;
    const dateA = Date.parse(a.date) || 0;
    const dateB = Date.parse(b.date) || 0;
    if (stateA === "post") return dateB - dateA;
    return dateA - dateB;
  })[0];
}

function eventHasTeam(event, teamId) {
  const competition = event && event.competitions && event.competitions[0];
  if (!competition || !Array.isArray(competition.competitors)) return false;
  return competition.competitors.some((row) => {
    const team = row && row.team;
    return team && team.id != null && String(team.id) === teamId;
  });
}

function eventState(event) {
  const competition = event && event.competitions && event.competitions[0];
  const type = competition && competition.status && competition.status.type;
  return type && type.state;
}

function teamSide(competitors, side) {
  const row = (competitors || []).find((item) => item && item.homeAway === side);
  if (!row) return null;
  const team = row.team || {};
  return {
    id: team.id == null ? null : String(team.id),
    abbr: team.abbreviation || "",
    name: team.displayName || "",
    score: toCount(row.score),
    logo: team.logo || null,
    color: cssColor(team.color),
    timeouts: null,
  };
}

function liveDown(situation) {
  const down = toCount(situation && situation.down);
  if (down == null || down < 1) return { down: null, distance: null };
  const distance = toCount(situation.distance);
  return {
    down,
    distance: distance == null || distance < 0 ? null : distance,
  };
}

function yardLineOf(situation) {
  const yardLine = toCount(situation && situation.yardLine);
  if (yardLine == null || yardLine < 0) return null;
  return yardLine;
}

function possessionId(situation) {
  const value = situation && situation.possession;
  if (typeof value === "string" && value !== "") return value;
  if (typeof value === "number" && Number.isFinite(value)) return String(value);
  if (value && typeof value === "object" && value.id != null) return String(value.id);
  return null;
}

function timeoutCount(situation, key) {
  const count = toCount(situation && situation[key]);
  if (count == null || count < 0) return null;
  return count;
}

function toCount(value) {
  if (value == null || value === "") return null;
  const count = Number(value);
  return Number.isFinite(count) ? count : null;
}

function cssColor(value) {
  if (typeof value !== "string") return null;
  const hex = value.trim().replace(/^#/, "");
  if (!/^[0-9a-fA-F]{6}$/.test(hex)) return null;
  return "#" + hex.toLowerCase();
}

function formatYard(yard) {
  if (Number.isInteger(yard)) return String(yard);
  return String(yard);
}
