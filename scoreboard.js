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

function wantedIds(teamId) {
  if (Array.isArray(teamId)) {
    var ids = [];
    for (var i = 0; i < teamId.length; i++) {
      if (teamId[i] != null && String(teamId[i]) !== "") ids.push(String(teamId[i]));
    }
    return ids;
  }
  if (teamId == null || String(teamId) === "") return [];
  return [String(teamId)];
}

function teamIdsFromSettings(settings) {
  var ids = [];
  var saved = settings && settings.teamIds;
  if (saved && typeof saved.length === "number") {
    for (var i = 0; i < saved.length; i++) {
      if (saved[i] != null && String(saved[i]) !== "") ids.push(String(saved[i]));
    }
  }
  if (!ids.length && settings && settings.teamId != null && String(settings.teamId) !== "")
    ids.push(String(settings.teamId));
  return ids;
}

// The panel reopens on the last tab the user was on. This is a hidden setting:
// it lives in the bar entry but is not exposed in the Settings tab.
var VIEW_NAMES = ["game", "schedule", "rankings", "settings"];

function lastViewFromSettings(settings) {
  var value = settings && settings.lastView;
  for (var i = 0; i < VIEW_NAMES.length; i++) {
    if (VIEW_NAMES[i] === value) return value;
  }
  return "";
}

function openView(settings, teamIds) {
  var hasTeams = !!(teamIds && typeof teamIds.length === "number" && teamIds.length > 0);
  var saved = lastViewFromSettings(settings);
  if (!saved) return hasTeams ? "game" : "settings";
  if (!hasTeams && saved !== "rankings" && saved !== "settings") return "settings";
  return saved;
}

// A hidden test team. Following it skips the feed and draws a random live game
// that the widget refreshes every 8 seconds.
var TEST_TEAM_ID = "test";

var TEST_TEAMS = [
  { id: "194", abbr: "OSU", name: "Ohio State Buckeyes", color: "#ba0c2f" },
  { id: "130", abbr: "MICH", name: "Michigan Wolverines", color: "#00274c" },
  { id: "61", abbr: "UGA", name: "Georgia Bulldogs", color: "#ba0c2f" },
  { id: "333", abbr: "ALA", name: "Alabama Crimson Tide", color: "#9e1b32" },
  { id: "87", abbr: "ND", name: "Notre Dame Fighting Irish", color: "#0c2340" },
  { id: "99", abbr: "LSU", name: "LSU Tigers", color: "#461d7c" },
  { id: "251", abbr: "TEX", name: "Texas Longhorns", color: "#bf5700" },
  { id: "201", abbr: "OU", name: "Oklahoma Sooners", color: "#841922" },
  { id: "2483", abbr: "ORE", name: "Oregon Ducks", color: "#154733" },
  { id: "52", abbr: "FLA", name: "Florida Gators", color: "#0021a5" },
  { id: "158", abbr: "PSU", name: "Penn State Nittany Lions", color: "#041e42" },
  { id: "30", abbr: "USC", name: "USC Trojans", color: "#990000" }
];

function hasTestTeam(teamIds) {
  if (!teamIds || typeof teamIds.length !== "number") return false;
  for (var i = 0; i < teamIds.length; i++) {
    if (String(teamIds[i]) === TEST_TEAM_ID) return true;
  }
  return false;
}

function randomInt(min, max) {
  return min + Math.floor(Math.random() * (max - min + 1));
}

function randomPick(list) {
  return list[randomInt(0, list.length - 1)];
}

function pad2(value) {
  return value < 10 ? "0" + value : String(value);
}

function randomRank() {
  return Math.random() < 0.35 ? randomInt(1, 25) : null;
}

function randomRecord() {
  var games = randomInt(0, 12);
  var wins = randomInt(0, games);
  return wins + "-" + (games - wins);
}

function testSide(team, score, timeouts, rank) {
  return {
    id: team.id,
    abbr: team.abbr,
    name: team.name,
    score: score,
    logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/" + team.id + ".png",
    color: team.color,
    timeouts: timeouts,
    rank: rank,
    record: randomRecord()
  };
}

function testGame(now) {
  var when = now == null ? new Date() : new Date(now);
  var homeTeam = randomPick(TEST_TEAMS);
  var awayTeam = randomPick(TEST_TEAMS);
  while (awayTeam.id === homeTeam.id) awayTeam = randomPick(TEST_TEAMS);

  var period = randomInt(1, 4);
  var quarters = ["", "1st", "2nd", "3rd", "4th"];
  var clock = randomInt(0, 14) + ":" + pad2(randomInt(0, 59));
  var spot = testSituation(homeTeam, awayTeam);

  return {
    teamId: TEST_TEAM_ID,
    phase: "live",
    stale: false,
    eventId: "test-" + when.getTime(),
    kickoff: when.toISOString(),
    period: period,
    clock: clock,
    detail: clock + " - " + quarters[period],
    down: spot.down,
    distance: spot.distance,
    yardLine: spot.yardLine,
    ballMode: spot.ballMode,
    isRedZone: spot.isRedZone,
    possessionTeamId: spot.possessionTeamId,
    fieldLogo: "https://a.espncdn.com/i/teamlogos/ncaa/500/" + homeTeam.id + ".png",
    home: testSide(homeTeam, randomInt(0, 48), randomInt(0, 3), randomRank()),
    away: testSide(awayTeam, randomInt(0, 48), randomInt(0, 3), randomRank())
  };
}

// Each refresh is one moment in a game: a scrimmage at a random yard line, a
// kickoff, an extra point, a field goal before the kickoff, or a touchdown.
function testSituation(homeTeam, awayTeam) {
  var kind = randomPick(["play", "play", "kickoff", "extraPoint", "fieldGoal", "touchdown"]);
  var homeHasIt = Math.random() < 0.5;
  var offenseId = homeHasIt ? homeTeam.id : awayTeam.id;
  if (kind === "kickoff") {
    return {
      down: null,
      distance: null,
      yardLine: homeHasIt ? 35 : 65,
      ballMode: "kickoff",
      isRedZone: false,
      possessionTeamId: offenseId,
    };
  }
  if (kind === "extraPoint") {
    return {
      down: null,
      distance: null,
      yardLine: homeHasIt ? 97 : 3,
      ballMode: "extraPoint",
      isRedZone: false,
      possessionTeamId: offenseId,
    };
  }
  if (kind === "fieldGoal") {
    // The kick is good and the situation has not become a kickoff yet.
    // ESPN parks that spot on the upcoming kickoff yard line.
    return {
      down: null,
      distance: null,
      yardLine: homeHasIt ? 35 : 65,
      ballMode: "fieldGoal",
      isRedZone: false,
      possessionTeamId: offenseId,
    };
  }
  if (kind === "touchdown") {
    return {
      down: null,
      distance: null,
      yardLine: homeHasIt ? 100 : 0,
      ballMode: "play",
      isRedZone: false,
      possessionTeamId: offenseId,
    };
  }
  var yardLine = randomInt(1, 99);
  return {
    down: randomInt(1, 4),
    distance: randomInt(1, 15),
    yardLine: yardLine,
    ballMode: "play",
    isRedZone: homeHasIt ? yardLine >= 80 : yardLine <= 20,
    possessionTeamId: offenseId,
  };
}

function normalize(payload, teamId) {
  const ids = wantedIds(teamId);
  if (!ids.length) return emptyState("");
  const events = payload && Array.isArray(payload.events) ? payload.events : [];
  const event = pickEvent(events.filter((item) => eventHasTeam(item, ids)));
  if (!event) return emptyState(ids[0]);
  const id = primaryId(event, ids);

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
    ballMode: kickMode(competition),
    isRedZone: !!(situation && situation.isRedZone === true),
    possessionTeamId: possessionId(situation),
    fieldLogo: fieldMark(competition, home),
    home,
    away,
  };
}

function downLabel(state) {
  if (!state) return "";
  var spot = fieldSpot(state.yardLine, state.home && state.home.abbr, state.away && state.away.abbr);
  if (state.ballMode === "kickoff") return spot ? "Kickoff at " + spot.label : "Kickoff";
  if (state.ballMode === "extraPoint") return spot ? "Extra point at " + spot.label : "Extra point";
  if (state.ballMode === "fieldGoal") return "Field goal";
  if (state.down == null) {
    if (state.yardLine === 0 || state.yardLine === 100) return "Touchdown";
    return "";
  }
  var names = ["", "1st", "2nd", "3rd", "4th"];
  var name = names[state.down] || (state.down + "th");
  var distance = state.distance === 0 ? "Goal" : (state.distance == null ? "" : String(state.distance));
  var line = name + (distance ? " & " + distance : "");
  if (spot) line += " at " + spot.label;
  return line;
}

function inkColor(hex) {
  if (typeof hex !== "string") return "";
  var raw = hex.replace("#", "");
  if (!/^[0-9a-fA-F]{6}$/.test(raw)) return "";
  var r = parseInt(raw.slice(0, 2), 16);
  var g = parseInt(raw.slice(2, 4), 16);
  var b = parseInt(raw.slice(4, 6), 16);
  var lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
  // Ohio State scarlet (#ba0c2f) is about 0.20. Near-black still falls back.
  if (lum < 0.18) return "";
  return "#" + raw.toLowerCase();
}

function sectionFill(hex) {
  if (typeof hex !== "string") return "";
  var raw = hex.replace("#", "");
  if (!/^[0-9a-fA-F]{6}$/.test(raw)) return "";
  return "#" + raw.toLowerCase();
}

// Ink that stays readable on a section painted with the team color.
function sectionInk(hex) {
  var fill = sectionFill(hex);
  if (!fill) return "";
  var raw = fill.slice(1);
  var r = parseInt(raw.slice(0, 2), 16);
  var g = parseInt(raw.slice(2, 4), 16);
  var b = parseInt(raw.slice(4, 6), 16);
  var lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
  return lum >= 0.62 ? "#161616" : "#ffffff";
}

// Bar text is the away score, then the home score: "13 - 21".
function scoreText(state) {
  if (!state || !state.home || !state.away) return "";
  if (state.home.score == null || state.away.score == null) return "";
  return state.away.score + " - " + state.home.score;
}

// A game counts as today only when its kickoff falls on the current local day.
// The scoreboard feed also returns upcoming or just-finished games, which must
// not put a score on the bar on an off day.
function gameIsToday(state, now) {
  if (!state || !state.kickoff) return false;
  const kickoff = new Date(state.kickoff);
  const today = now == null ? new Date() : new Date(now);
  if (isNaN(kickoff.getTime()) || isNaN(today.getTime())) return false;
  return kickoff.getFullYear() === today.getFullYear() &&
    kickoff.getMonth() === today.getMonth() &&
    kickoff.getDate() === today.getDate();
}

function hasGameToday(state, now) {
  return !!(state && state.phase !== "none" && state.home && state.away && gameIsToday(state, now));
}

// The bar only shows a score once today's game has started. Pregame keeps the
// football alone instead of showing a meaningless 0 - 0.
function barScoreText(state, now) {
  if (!state || (state.phase !== "live" && state.phase !== "final")) return "";
  if (!gameIsToday(state, now)) return "";
  return scoreText(state);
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
    ballMode: "play",
    isRedZone: false,
    possessionTeamId: null,
    fieldLogo: null,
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

function eventHasTeam(event, ids) {
  var present = teamIdsOn(event);
  for (var i = 0; i < ids.length; i++) {
    if (present[ids[i]]) return true;
  }
  return false;
}

function primaryId(event, ids) {
  var present = teamIdsOn(event);
  for (var i = 0; i < ids.length; i++) {
    if (present[ids[i]]) return ids[i];
  }
  return ids.length ? ids[0] : "";
}

function teamIdsOn(event) {
  var present = {};
  var competition = event && event.competitions && event.competitions[0];
  var competitors = competition && competition.competitors;
  if (!competitors) return present;
  for (var i = 0; i < competitors.length; i++) {
    var team = competitors[i] && competitors[i].team;
    if (team && team.id != null) present[String(team.id)] = true;
  }
  return present;
}

function eventState(event) {
  const competition = event && event.competitions && event.competitions[0];
  const type = competition && competition.status && competition.status.type;
  return type && type.state;
}

// ESPN file names are not the conference slugs (big_ten.png, not big-ten).
var CONFERENCE_LOGO = {
  "1": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/acc.png",
  "4": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/big_12.png",
  "5": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/big_ten.png",
  "8": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/sec.png",
  "9": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/pac_12.png",
  "12": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/conference_usa.png",
  "15": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/mid_american.png",
  "17": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/mountain_west.png",
  "37": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/sun_belt.png",
  "151": "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/american.png",
};

// Midfield mark: the home logo on that team's field. Anywhere else, the event
// logo from the feed, or the conference logo for a championship.
function fieldMark(competition, home) {
  const homeLogo = (home && home.logo) || "";
  if (onHomeField(competition)) return homeLogo || null;
  const noteLogo = logoFromNotes(competition && competition.notes);
  if (noteLogo) return noteLogo;
  if (!isChampionship(competition)) return null;
  const conferenceId = sharedConferenceId(competition);
  return (conferenceId && CONFERENCE_LOGO[conferenceId]) || null;
}

function onHomeField(competition) {
  const home = homeCompetitor(competition);
  const gameVenue = venueId(competition && competition.venue);
  const homeVenue = venueId(home && home.team && home.team.venue);
  if (gameVenue && homeVenue) return gameVenue === homeVenue;
  return !(competition && competition.neutralSite === true);
}

function homeCompetitor(competition) {
  const rows = (competition && competition.competitors) || [];
  for (let i = 0; i < rows.length; i++) {
    if (rows[i] && rows[i].homeAway === "home") return rows[i];
  }
  return null;
}

function venueId(venue) {
  if (venue == null || venue === "") return "";
  if (typeof venue === "string" || typeof venue === "number") return String(venue);
  if (venue.id == null || venue.id === "") return "";
  return String(venue.id);
}

function isChampionship(competition) {
  const type = competition && competition.type;
  const label = type && (type.abbreviation || type.text || type.slug || "");
  if (typeof label === "string" && /championship/i.test(label)) return true;
  const notes = competition && competition.notes;
  if (!Array.isArray(notes)) return false;
  for (let i = 0; i < notes.length; i++) {
    const headline = notes[i] && notes[i].headline;
    if (typeof headline === "string" && /championship/i.test(headline)) return true;
  }
  return false;
}

function sharedConferenceId(competition) {
  const rows = (competition && competition.competitors) || [];
  let homeId = "";
  let awayId = "";
  for (let i = 0; i < rows.length; i++) {
    const row = rows[i];
    if (!row) continue;
    const id = row.team && row.team.conferenceId;
    const text = id == null || id === "" ? "" : String(id);
    if (row.homeAway === "home") homeId = text;
    if (row.homeAway === "away") awayId = text;
  }
  if (!homeId || homeId !== awayId) return "";
  return homeId;
}

function logoFromNotes(notes) {
  if (!Array.isArray(notes)) return "";
  for (let i = 0; i < notes.length; i++) {
    const href = logoHref(notes[i] && notes[i].logo) || logoHref(notes[i] && notes[i].logos);
    if (href) return href;
  }
  return "";
}

function logoHref(value) {
  if (typeof value === "string" && value) return value;
  if (Array.isArray(value)) {
    for (let i = 0; i < value.length; i++) {
      const href = logoHref(value[i]);
      if (href) return href;
    }
    return "";
  }
  if (value && typeof value.href === "string" && value.href) return value.href;
  return "";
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
    rank: teamRank(row),
    record: teamRecord(row),
    logo: team.logo || null,
    color: cssColor(team.color),
    timeouts: null,
  };
}

// The competitor records array repeats the overall mark with different scopes.
function teamRecord(row) {
  const records = row && row.records;
  if (!Array.isArray(records)) return null;
  for (let i = 0; i < records.length; i++) {
    const record = records[i];
    if (!record) continue;
    if (record.type === "total" || record.name === "overall" || record.abbreviation === "Game") {
      const summary = typeof record.summary === "string" ? record.summary : "";
      if (/^\d+-\d+(-\d+)?$/.test(summary)) return summary;
    }
  }
  return null;
}

function recordText(record) {
  if (typeof record !== "string") return "";
  const numbers = record.match(/\d+/g);
  if (!numbers || numbers.length < 2) return "";
  return "(" + numbers[0] + " - " + numbers[1] + ")";
}

// ESPN uses 99 (and sometimes 0) for an unranked team.
function teamRank(row) {
  const rank = toCount(row && row.curatedRank && row.curatedRank.current);
  if (rank === 99 || rank === 0) return null;
  return rank;
}

function rankText(rank) {
  return rank ? "#" + rank : "";
}

// What an unranked team shows in the scoreboard corner. The default is a faint
// "#"; the other choices let a user prefer "RV" or a dash instead.
var UNRANKED_MODES = ["hash", "rv", "dash", "none"];
var UNRANKED_DEFAULT = "hash";

function unrankedMode(settings) {
  var value = settings && settings.unrankedLabel;
  for (var i = 0; i < UNRANKED_MODES.length; i++) {
    if (UNRANKED_MODES[i] === value) return value;
  }
  return UNRANKED_DEFAULT;
}

function nextUnrankedMode(mode) {
  var current = unrankedMode({ unrankedLabel: mode });
  var index = UNRANKED_MODES.indexOf(current);
  return UNRANKED_MODES[(index + 1) % UNRANKED_MODES.length];
}

function unrankedText(mode) {
  if (mode === "hash") return "#";
  if (mode === "rv") return "RV";
  if (mode === "dash") return "—";
  return "";
}

function unrankedLabel(mode) {
  if (mode === "hash") return "#";
  if (mode === "rv") return "RV";
  if (mode === "dash") return "—";
  return "nothing";
}

// The scoreboard corner shows the real rank, or the configured unranked label.
function rankCornerText(rank, mode) {
  return rankText(rank) || unrankedText(unrankedMode({ unrankedLabel: mode }));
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

// "kickoff" and "extraPoint" replace the football with a kicker. "fieldGoal"
// is a made field goal before the kickoff is posted, and the ball sits above
// that goalpost. Anything else, including a between-plays pause at the 35,
// stays "play" so the football can sit on the reported yard line.
function kickMode(competition) {
  const situation = competition && competition.situation;
  if (!situation || yardLineOf(situation) == null) return "play";
  if (isExtraPoint(situation)) return "extraPoint";
  if (isKickoff(situation, competition && competition.status)) return "kickoff";
  if (isFieldGoalGood(situation)) return "fieldGoal";
  return "play";
}

// The kick is already good. A miss, a block, or a live down stays on the
// yard line. An announced kickoff is handled before this.
function isFieldGoalGood(situation) {
  if (!/field goal good/i.test(lastPlayType(situation))) return false;
  const down = toCount(situation.down);
  return down == null || down < 1;
}

// The try is snapped from the 3. ESPN marks that spot with down 0 and distance
// 0, and the down-and-distance text has a blank down (" & Goal at IU 3").
function isExtraPoint(situation) {
  const yardLine = yardLineOf(situation);
  if (yardLine !== 3 && yardLine !== 97) return false;
  const down = toCount(situation.down);
  const distance = toCount(situation.distance);
  if (down === 0 && (distance === 0 || distance == null)) return true;
  const label = spotLabel(situation);
  if (/extra point/i.test(label)) return true;
  return /^\s*&\s*goal\b/i.test(label);
}

// A kickoff is spotted on the kicking team's 35 (yard line 35 or 65). The same
// numbers are an ordinary scrimmage once a down is live, and a between-plays
// pause unless the last play was a score or the half is just starting.
function isKickoff(situation, status) {
  const yardLine = yardLineOf(situation);
  if (yardLine !== 35 && yardLine !== 65) return false;
  const down = toCount(situation.down);
  if (down != null && down >= 1) return false;
  if (/kickoff/i.test(spotLabel(situation))) return true;
  const play = lastPlayType(situation);
  // A made field goal keeps the ball above the post until the kickoff itself
  // is what the feed is reporting.
  if (/touchdown|safety/i.test(play)) return true;
  if (/kickoff/i.test(play)) return true;
  return !play && isOpeningKick(status);
}

function isOpeningKick(status) {
  const period = toCount(status && status.period);
  const clock = status && status.displayClock;
  return (period === 1 || period === 3)
    && typeof clock === "string"
    && clock.indexOf("15:00") === 0;
}

function spotLabel(situation) {
  return [situation.downDistanceText, situation.shortDownDistanceText, situation.possessionText]
    .filter((part) => typeof part === "string")
    .join(" ");
}

function lastPlayType(situation) {
  const last = situation && situation.lastPlay;
  if (!last) return "";
  const type = last.type;
  if (typeof type === "string") return type;
  if (type && typeof type.text === "string") return type.text;
  return "";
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
