"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function loadLibrary() {
  const source = fs.readFileSync(path.join(__dirname, "..", "scoreboard.js"), "utf8")
    .replace(/^[\s\uFEFF]*\.pragma library;?\s*/, "");
  const context = {
    console, Math, Date, Number, String, Array, JSON, Object, isFinite, isNaN,
  };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: "scoreboard.js" });
  return context;
}

const { barScoreText, downLabel, fieldSpot, gameIsToday, hasGameToday, hasTestTeam, inkColor, lastViewFromSettings, normalize, nextUnrankedMode, openView, rankCornerText, rankText, recordText, scoreText, sectionFill, sectionInk, teamIdsFromSettings, testGame, TEST_TEAM_ID, unrankedLabel, unrankedMode } = loadLibrary();

function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

const root = path.join(__dirname, "..");

function load(name) {
  return JSON.parse(fs.readFileSync(path.join(root, "fixtures", name), "utf8"));
}

function game(options) {
  const situation = Object.prototype.hasOwnProperty.call(options, "situation")
    ? options.situation
    : {
        down: options.down ?? 1,
        distance: options.distance ?? 10,
        yardLine: options.yardLine ?? 25,
        isRedZone: options.isRedZone === true,
        homeTimeouts: options.homeTimeouts ?? 3,
        awayTimeouts: options.awayTimeouts ?? 3,
        ...(options.possession ? { possession: options.possession } : {}),
      };
  return {
    id: options.id,
    date: options.date,
    competitions: [
      {
        status: {
          displayClock: options.clock ?? "12:00",
          period: options.period ?? 1,
          type: { state: options.state, shortDetail: options.detail ?? options.state },
        },
        situation,
        neutralSite: options.neutralSite === true,
        ...(options.venueId ? { venue: { id: options.venueId } } : {}),
        ...(options.notes ? { notes: options.notes } : {}),
        ...(options.competitionType ? { type: options.competitionType } : {}),
        competitors: [
          {
            homeAway: "home",
            score: options.homeScore ?? "7",
            team: {
              id: options.homeId,
              abbreviation: options.homeAbbr ?? "HOM",
              displayName: options.homeName ?? "Home",
              color: options.homeColor ?? "111111",
              logo: options.homeLogo ?? "https://example.test/home.png",
              ...(options.homeConferenceId ? { conferenceId: options.homeConferenceId } : {}),
              ...(options.homeVenueId ? { venue: { id: options.homeVenueId } } : {}),
            },
          },
          {
            homeAway: "away",
            score: options.awayScore ?? "3",
            team: {
              id: options.awayId,
              abbreviation: options.awayAbbr ?? "AWY",
              displayName: options.awayName ?? "Away",
              color: options.awayColor ?? "222222",
              logo: options.awayLogo ?? "https://example.test/away.png",
              ...(options.awayConferenceId ? { conferenceId: options.awayConferenceId } : {}),
              ...(options.awayVenueId ? { venue: { id: options.awayVenueId } } : {}),
            },
          },
        ],
      },
    ],
  };
}

test("bar text is the away score, a hyphen, and the home score", () => {
  assert.equal(scoreText(normalize(load("live.json"), "194")), "13 - 21");
  assert.equal(scoreText(normalize(load("no-team.json"), "194")), "");
  assert.equal(scoreText(null), "");
});

test("the bar shows a score only for a game happening today", () => {
  const live = normalize(load("live.json"), "194");
  const pregame = normalize(load("pregame.json"), "245");
  const gameDay = new Date(2026, 10, 14, 18, 0, 0);
  const wednesday = new Date(2026, 10, 18, 18, 0, 0);

  assert.equal(gameIsToday(live, gameDay), true);
  assert.equal(gameIsToday(live, wednesday), false);
  assert.equal(hasGameToday(pregame, gameDay), true);
  assert.equal(hasGameToday(pregame, wednesday), false);

  assert.equal(barScoreText(live, gameDay), "13 - 21");
  assert.equal(barScoreText(live, wednesday), "");
  assert.equal(barScoreText(pregame, gameDay), "");
  assert.equal(barScoreText(null, gameDay), "");
});

test("live Ohio State fixture keeps the score and drops a negative down", () => {
  const state = normalize(load("live.json"), "194");
  assert.equal(state.teamId, "194");
  assert.equal(state.phase, "live");
  assert.equal(state.stale, false);
  assert.equal(state.eventId, "401858522");
  assert.equal(state.kickoff, "2026-11-14T17:00Z");
  assert.equal(state.period, 3);
  assert.equal(state.clock, "2:48");
  assert.equal(state.detail, "2:48 - 3rd");
  assert.equal(state.down, null);
  assert.equal(state.distance, null);
  assert.equal(state.yardLine, 65);
  assert.equal(state.isRedZone, false);
  assert.equal(state.possessionTeamId, null);
  assert.equal(state.fieldLogo, "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png");
  assert.deepEqual(plain(state.home), {
    id: "194",
    abbr: "OSU",
    name: "Ohio State Buckeyes",
    score: 21,
    logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png",
    color: "#ba0c2f",
    rank: 1,
    record: "9-1",
    timeouts: 1,
  });
  assert.deepEqual(plain(state.away), {
    id: "77",
    abbr: "NU",
    name: "Northwestern Wildcats",
    score: 13,
    logo: "https://a.espncdn.com/i/teamlogos/ncaa/500/77.png",
    color: "#492f92",
    rank: null,
    record: "6-4",
    timeouts: 2,
  });
});

test("the midfield logo is the home team at home and the event mark anywhere else", () => {
  const homeLogo = "https://example.test/home.png";
  const atHome = normalize({
    events: [game({
      id: "home-field",
      state: "in",
      homeId: "84",
      awayId: "26",
      venueId: "3604",
      homeVenueId: "3604",
      neutralSite: false,
      notes: [{ type: "event", headline: "American Championship" }],
      homeConferenceId: "151",
      awayConferenceId: "151",
    })],
  }, "84");
  assert.equal(atHome.fieldLogo, homeLogo);

  const championship = normalize({
    events: [game({
      id: "title",
      state: "in",
      homeId: "84",
      awayId: "26",
      venueId: "3812",
      homeVenueId: "3830",
      neutralSite: true,
      competitionType: { abbreviation: "Conference Championship" },
      notes: [{ type: "event", headline: "Big Ten Championship" }],
      homeConferenceId: "5",
      awayConferenceId: "5",
    })],
  }, "84");
  assert.equal(championship.fieldLogo, "https://a.espncdn.com/i/teamlogos/ncaa_conf/500/big_ten.png");

  const bowl = normalize({
    events: [game({
      id: "bowl",
      state: "in",
      homeId: "99",
      awayId: "248",
      venueId: "3891",
      homeVenueId: "3830",
      neutralSite: true,
      competitionType: { abbreviation: "Bowl Game" },
      notes: [{ type: "event", headline: "Texas Bowl", logo: "https://example.test/texas-bowl.png" }],
      homeConferenceId: "8",
      awayConferenceId: "4",
    })],
  }, "99");
  assert.equal(bowl.fieldLogo, "https://example.test/texas-bowl.png");

  const unnamedBowl = normalize({
    events: [game({
      id: "plain-bowl",
      state: "in",
      homeId: "99",
      awayId: "248",
      venueId: "3891",
      homeVenueId: "3830",
      neutralSite: true,
      notes: [{ type: "event", headline: "Texas Bowl" }],
      homeConferenceId: "8",
      awayConferenceId: "4",
    })],
  }, "99");
  assert.equal(unnamedBowl.fieldLogo, null);
});

test("team ranks come from the scoreboard feed and format as #n", () => {
  const live = normalize(load("live.json"), "194");
  assert.equal(live.home.rank, 1);
  assert.equal(live.away.rank, null);
  assert.equal(rankText(live.home.rank), "#1");
  assert.equal(rankText(live.away.rank), "");
  assert.equal(rankText(null), "");
  assert.equal(rankText(0), "");
  assert.equal(rankCornerText(live.home.rank), "#1");
  assert.equal(rankCornerText(live.away.rank), "#");
  assert.equal(rankCornerText(null), "#");

  const ranked = game({
    id: "ranked",
    date: "2026-11-14T17:00Z",
    state: "in",
    homeId: "194",
    awayId: "77",
  });
  ranked.competitions[0].competitors[0].curatedRank = { current: 0 };
  ranked.competitions[0].competitors[1].curatedRank = { current: 14 };
  const state = normalize({ events: [ranked] }, "194");
  assert.equal(state.home.rank, null);
  assert.equal(state.away.rank, 14);
  assert.equal(rankText(state.away.rank), "#14");
});

test("the overall record appears as a parenthesized wins-losses mark", () => {
  const live = normalize(load("live.json"), "194");
  assert.equal(live.home.record, "9-1");
  assert.equal(live.away.record, "6-4");
  assert.equal(recordText(live.away.record), "(6 - 4)");
  assert.equal(recordText(null), "");
  assert.equal(recordText(""), "");

  const missing = normalize({ events: [game({
    id: "missing-record",
    date: "2026-11-14T17:00Z",
    state: "in",
    homeId: "194",
    awayId: "77",
  })] }, "194");
  assert.equal(missing.away.record, null);
  assert.equal(recordText(missing.away.record), "");
});

test("the unranked label is configurable and defaults to hash", () => {
  assert.equal(unrankedMode(null), "hash");
  assert.equal(unrankedMode({}), "hash");
  assert.equal(unrankedMode({ unrankedLabel: "rv" }), "rv");
  assert.equal(unrankedMode({ unrankedLabel: "nonsense" }), "hash");

  assert.equal(rankCornerText(null, "hash"), "#");
  assert.equal(rankCornerText(null, "rv"), "RV");
  assert.equal(rankCornerText(null, "dash"), "—");
  assert.equal(rankCornerText(null, "none"), "");
  assert.equal(rankCornerText(3, "rv"), "#3");
  assert.equal(unrankedLabel("hash"), "#");
  assert.equal(unrankedLabel("none"), "nothing");

  assert.equal(nextUnrankedMode("hash"), "rv");
  assert.equal(nextUnrankedMode("rv"), "dash");
  assert.equal(nextUnrankedMode("dash"), "none");
  assert.equal(nextUnrankedMode("none"), "hash");
});

test("the panel reopens on the last valid tab", () => {
  assert.equal(lastViewFromSettings(null), "");
  assert.equal(lastViewFromSettings({}), "");
  assert.equal(lastViewFromSettings({ lastView: "rankings" }), "rankings");
  assert.equal(lastViewFromSettings({ lastView: "nonsense" }), "");

  assert.equal(openView({}, ["194"]), "game");
  assert.equal(openView({}, []), "settings");
  assert.equal(openView({ lastView: "rankings" }, ["194"]), "rankings");
  assert.equal(openView({ lastView: "rankings" }, []), "rankings");
  assert.equal(openView({ lastView: "schedule" }, []), "settings");
  assert.equal(openView({ lastView: "game" }, []), "settings");
  assert.equal(openView({ lastView: "settings" }, ["194"]), "settings");
});

test("the test team generates a random live game", () => {
  const now = new Date("2026-11-21T12:00:00Z");
  const state = testGame(now);
  assert.equal(state.teamId, TEST_TEAM_ID);
  assert.equal(state.phase, "live");
  assert.equal(hasGameToday(state, now), true);
  assert.ok(barScoreText(state, now).includes(" - "));
  assert.ok(state.home && state.away);
  assert.notEqual(state.home.id, state.away.id);
  assert.ok(state.home.score >= 0 && state.home.score <= 48);
  assert.ok(state.away.score >= 0 && state.away.score <= 48);
  assert.match(state.home.record, /^\d+-\d+$/);
  assert.match(state.away.record, /^\d+-\d+$/);
  assert.match(recordText(state.away.record), /^\(\d+ - \d+\)$/);
  assert.ok(state.home.timeouts >= 0 && state.home.timeouts <= 3);
  assert.ok(state.period >= 1 && state.period <= 4);
  assert.match(state.clock, /^\d{1,2}:\d{2}$/);
  assert.ok(state.yardLine >= 0 && state.yardLine <= 100);
  assert.ok(state.possessionTeamId === state.home.id || state.possessionTeamId === state.away.id);
  assert.ok(["play", "kickoff", "extraPoint", "fieldGoal"].includes(state.ballMode));

  assert.equal(hasTestTeam(["194", "test"]), true);
  assert.equal(hasTestTeam(["194"]), false);
  assert.equal(hasTestTeam(null), false);
});

test("the test team walks the ball through scrimmage and special teams", () => {
  const seen = new Set();
  for (let i = 0; i < 80; i++) {
    const state = testGame(new Date());
    const kind = state.ballMode === "play" && (state.yardLine === 0 || state.yardLine === 100)
      ? "touchdown"
      : state.ballMode;
    seen.add(kind);
    const homeKicks = state.possessionTeamId === state.home.id;
    if (kind === "play") {
      assert.ok(state.down >= 1 && state.down <= 4);
      assert.ok(state.distance >= 1 && state.distance <= 15);
      assert.ok(state.yardLine >= 1 && state.yardLine <= 99);
      assert.match(downLabel(state), /^[1-4](?:st|nd|rd|th) & /);
    } else if (kind === "kickoff") {
      assert.equal(state.down, null);
      assert.equal(state.yardLine, homeKicks ? 35 : 65);
      assert.match(downLabel(state), /^Kickoff at /);
    } else if (kind === "extraPoint") {
      assert.equal(state.down, null);
      assert.equal(state.yardLine, homeKicks ? 97 : 3);
      assert.match(downLabel(state), /^Extra point at /);
    } else if (kind === "fieldGoal") {
      assert.equal(state.down, null);
      assert.equal(state.yardLine, homeKicks ? 35 : 65);
      assert.equal(downLabel(state), "Field goal");
    } else if (kind === "touchdown") {
      assert.equal(state.down, null);
      assert.equal(state.yardLine, homeKicks ? 100 : 0);
      assert.equal(downLabel(state), "Touchdown");
    }
  }
  for (const kind of ["play", "kickoff", "extraPoint", "fieldGoal", "touchdown"]) {
    assert.equal(seen.has(kind), true, kind);
  }
});

test("a numeric team id matches the string id on the event", () => {
  const state = normalize(load("live.json"), 194);
  assert.equal(state.phase, "live");
  assert.equal(state.teamId, "194");
  assert.equal(state.away.abbr, "NU");
});

test("pregame fixture reports the kickoff and no down", () => {
  const state = normalize(load("pregame.json"), "245");
  assert.equal(state.phase, "pregame");
  assert.equal(state.eventId, "401856888");
  assert.equal(state.kickoff, "2026-11-14T20:00Z");
  assert.equal(state.detail, "11/14 - 3:00 PM EST");
  assert.equal(state.period, 0);
  assert.equal(state.clock, "0:00");
  assert.equal(state.down, null);
  assert.equal(state.distance, null);
  assert.equal(state.yardLine, null);
  assert.equal(state.possessionTeamId, null);
  assert.equal(state.home.abbr, "TA&M");
  assert.equal(state.home.score, 0);
  assert.equal(state.home.timeouts, null);
  assert.equal(state.away.abbr, "TENN");
  assert.equal(state.away.score, 0);
});

test("final fixture keeps the final score without a yard line", () => {
  const state = normalize(load("final.json"), "26");
  assert.equal(state.phase, "final");
  assert.equal(state.eventId, "401858526");
  assert.equal(state.detail, "Final");
  assert.equal(state.period, 4);
  assert.equal(state.clock, "0:00");
  assert.equal(state.down, null);
  assert.equal(state.yardLine, null);
  assert.equal(state.isRedZone, false);
  assert.equal(state.home.abbr, "UCLA");
  assert.equal(state.home.score, 22);
  assert.equal(state.home.color, "#2774ae");
  assert.equal(state.away.abbr, "ILL");
  assert.equal(state.away.score, 14);
  assert.equal(state.away.color, "#ff5f05");
});

test("a slate with no matching team collapses to an empty state", () => {
  const state = normalize(load("no-team.json"), "194");
  assert.equal(state.phase, "none");
  assert.equal(state.teamId, "194");
  assert.equal(state.eventId, null);
  assert.equal(state.home, null);
  assert.equal(state.away, null);
  assert.equal(state.down, null);
  assert.equal(state.yardLine, null);
});

test("other games on the slate do not replace the followed team", () => {
  const merged = {
    events: [...load("no-team.json").events, ...load("live.json").events],
  };
  assert.equal(normalize(merged, "194").eventId, "401858522");
  assert.equal(normalize(merged, "26").phase, "final");
  assert.equal(normalize(merged, "245").phase, "pregame");
});

test("a second event for the same team does not override a live game", () => {
  const live = game({
    id: "live-game",
    date: "2026-11-14T17:00Z",
    state: "in",
    homeId: "194",
    awayId: "77",
  });
  const earlierFinal = game({
    id: "earlier-final",
    date: "2026-11-07T17:00Z",
    state: "post",
    homeId: "194",
    awayId: "1",
  });
  const laterPregame = game({
    id: "later-pregame",
    date: "2026-11-21T17:00Z",
    state: "pre",
    homeId: "194",
    awayId: "2",
  });
  const state = normalize({ events: [earlierFinal, laterPregame, live] }, "194");
  assert.equal(state.eventId, "live-game");
  assert.equal(state.phase, "live");
});

test("with no live game, the soonest pregame wins and otherwise the latest final wins", () => {
  const soon = game({
    id: "soon",
    date: "2026-11-14T20:00Z",
    state: "pre",
    homeId: "194",
    awayId: "1",
  });
  const later = game({
    id: "later",
    date: "2026-11-21T17:00Z",
    state: "pre",
    homeId: "194",
    awayId: "2",
  });
  assert.equal(normalize({ events: [later, soon] }, "194").eventId, "soon");

  const older = game({
    id: "older-final",
    date: "2026-11-07T17:00Z",
    state: "post",
    homeId: "194",
    awayId: "1",
  });
  const newer = game({
    id: "newer-final",
    date: "2026-11-14T17:00Z",
    state: "post",
    homeId: "194",
    awayId: "2",
  });
  assert.equal(normalize({ events: [older, newer] }, "194").eventId, "newer-final");
});

test("down and distance of -1 become null while the yard line stays", () => {
  const state = normalize({
    events: [
      game({
        id: "between",
        date: "2026-11-14T17:00Z",
        state: "in",
        homeId: "194",
        awayId: "77",
        down: -1,
        distance: -1,
        yardLine: 65,
      }),
    ],
  }, "194");
  assert.equal(state.down, null);
  assert.equal(state.distance, null);
  assert.equal(state.yardLine, 65);
  assert.equal(state.ballMode, "play");
});

test("a kickoff or extra point shows a kicker until the receive spot is posted", () => {
  function kicked(situation, period, clock) {
    return normalize({
      events: [
        game({
          id: "kick",
          date: "2026-11-14T17:00Z",
          state: "in",
          homeId: "194",
          awayId: "77",
          period: period ?? 2,
          clock: clock ?? "8:00",
          situation,
        }),
      ],
    }, "194");
  }

  assert.equal(kicked({
    down: 0,
    distance: 0,
    yardLine: 97,
    downDistanceText: " & Goal at UCLA 3",
  }).ballMode, "extraPoint");
  assert.equal(kicked({ down: 0, distance: 0, yardLine: 3 }).ballMode, "extraPoint");
  assert.equal(kicked({ down: 1, distance: 0, yardLine: 97 }).ballMode, "play");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 35,
    lastPlay: { type: { text: "Rushing Touchdown" } },
  }).ballMode, "kickoff");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 65,
    lastPlay: { type: { text: "Field Goal Good" } },
  }).ballMode, "fieldGoal");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 35,
    lastPlay: { type: { text: "Field Goal Good" } },
    downDistanceText: "Kickoff",
  }).ballMode, "kickoff");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 72,
    lastPlay: { type: { text: "Field Goal Missed" } },
  }).ballMode, "play");
  assert.equal(kicked({
    down: 1,
    distance: 10,
    yardLine: 35,
    downDistanceText: "1st & 10 at OSU 35",
  }).ballMode, "play");
  const received = kicked({
    down: 1,
    distance: 10,
    yardLine: 75,
    lastPlay: { type: { text: "Kickoff" } },
    downDistanceText: "1st & 10 at NU 25",
  });
  assert.equal(received.ballMode, "play");
  assert.equal(received.yardLine, 75);
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 65,
  }, 3, "2:48").ballMode, "play");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 35,
  }, 1, "15:00").ballMode, "kickoff");
  assert.equal(kicked({
    down: -1,
    distance: -1,
    yardLine: 100,
    lastPlay: { type: { text: "Rushing Touchdown" } },
  }).ballMode, "play");
});

test("a distance of 0 stays when the down is real", () => {
  const state = normalize({
    events: [
      game({
        id: "goal",
        date: "2026-11-14T17:00Z",
        state: "in",
        homeId: "194",
        awayId: "77",
        down: 1,
        distance: 0,
        yardLine: 97,
      }),
    ],
  }, "194");
  assert.equal(state.down, 1);
  assert.equal(state.distance, 0);
});

test("a missing situation still returns the score and clock", () => {
  for (const situation of [null, undefined]) {
    const event = game({
      id: "no-situation",
      date: "2026-11-14T17:00Z",
      state: "in",
      detail: "8:00 - 2nd",
      clock: "8:00",
      period: 2,
      homeId: "194",
      awayId: "77",
      homeScore: "14",
      awayScore: "7",
      situation,
    });
    if (situation === undefined) delete event.competitions[0].situation;
    const state = normalize({ events: [event] }, "194");
    assert.equal(state.phase, "live");
    assert.equal(state.clock, "8:00");
    assert.equal(state.period, 2);
    assert.equal(state.detail, "8:00 - 2nd");
    assert.equal(state.home.score, 14);
    assert.equal(state.away.score, 7);
    assert.equal(state.down, null);
    assert.equal(state.distance, null);
    assert.equal(state.yardLine, null);
    assert.equal(state.isRedZone, false);
    assert.equal(state.possessionTeamId, null);
    assert.equal(state.home.timeouts, null);
    assert.equal(state.away.timeouts, null);
  }
});

test("possession is the offense team id and is left blank when ESPN omits it", () => {
  const withBall = game({
    id: "miami",
    date: "2026-11-14T17:00Z",
    state: "in",
    homeId: "2390",
    awayId: "150",
    homeAbbr: "MIA",
    awayAbbr: "DUKE",
    down: 1,
    distance: 10,
    yardLine: 17,
    possession: "2390",
  });
  assert.equal(normalize({ events: [withBall] }, "2390").possessionTeamId, "2390");

  const halftime = game({
    id: "half",
    date: "2026-11-14T17:00Z",
    state: "in",
    detail: "Halftime",
    homeId: "238",
    awayId: "333",
    down: 2,
    distance: 10,
    yardLine: 28,
  });
  const quiet = normalize({ events: [halftime] }, "238");
  assert.equal(quiet.down, 2);
  assert.equal(quiet.yardLine, 28);
  assert.equal(quiet.possessionTeamId, null);
});

test("fieldSpot labels the yard line from the home goal toward the away goal", () => {
  assert.deepEqual(plain(fieldSpot(17, "MIA", "DUKE")), { side: "home", yard: 17, label: "MIA 17" });
  assert.deepEqual(plain(fieldSpot(50, "SMU", "WAKE")), { side: "midfield", yard: 50, label: "50" });
  assert.deepEqual(plain(fieldSpot(97, "OSU", "NU")), { side: "away", yard: 3, label: "NU 3" });
  assert.deepEqual(plain(fieldSpot(0, "VAN", "ALA")), { side: "home", yard: 0, label: "VAN 0" });
  assert.deepEqual(plain(fieldSpot(65, "OSU", "NU")), { side: "away", yard: 35, label: "NU 35" });
  assert.deepEqual(plain(fieldSpot(100, "OSU", "NU")), { side: "away", yard: 0, label: "NU 0" });
  assert.equal(fieldSpot(null, "OSU", "NU"), null);
});

test("no chosen team and a list of teams both resolve", () => {
  assert.equal(normalize(load("live.json"), "").phase, "none");
  assert.equal(normalize(load("live.json"), []).teamId, "");
  const merged = { events: [...load("no-team.json").events, ...load("live.json").events] };
  const state = normalize(merged, ["26", "194"]);
  assert.equal(state.eventId, "401858522");
  assert.equal(state.phase, "live");
  assert.equal(state.teamId, "194");
  assert.equal(scoreText(state), "13 - 21");
});

test("down label and ink color", () => {
  const state = normalize({
    events: [game({
      id: "spot",
      date: "2026-11-14T17:00Z",
      state: "in",
      homeId: "194",
      awayId: "77",
      homeAbbr: "OSU",
      awayAbbr: "NU",
      down: 2,
      distance: 11,
      yardLine: 44,
    })],
  }, "194");
  assert.equal(downLabel(state), "2nd & 11 at OSU 44");
  assert.equal(downLabel(normalize(load("live.json"), "194")), "");
  assert.equal(inkColor("#ba0c2f"), "#ba0c2f");
  assert.equal(inkColor("#000000"), "");
  assert.equal(inkColor(""), "");
  assert.equal(sectionFill("#BA0C2F"), "#ba0c2f");
  assert.equal(sectionFill("#4e2a84"), "#4e2a84");
  assert.equal(sectionFill("nope"), "");
  assert.equal(sectionFill(""), "");
  assert.equal(sectionInk("#ba0c2f"), "#ffffff");
  assert.equal(sectionInk("#4e2a84"), "#ffffff");
  assert.equal(sectionInk("#ffcb05"), "#161616");
  assert.equal(sectionInk(""), "");
});

test("settings remember a team list and a single legacy id", () => {
  assert.deepEqual(plain(teamIdsFromSettings({ teamIds: ["194", "77"] })), ["194", "77"]);
  assert.deepEqual(plain(teamIdsFromSettings({ teamId: "194" })), ["194"]);
  assert.deepEqual(plain(teamIdsFromSettings({})), []);
  assert.deepEqual(plain(teamIdsFromSettings(null)), []);
});

test("empty and broken payloads collapse to an empty state", () => {
  for (const payload of [null, undefined, {}, { events: null }, { events: [null, { competitions: [] }] }]) {
    const state = normalize(payload, "194");
    assert.equal(state.phase, "none");
    assert.equal(state.eventId, null);
    assert.equal(state.home, null);
  }
});
