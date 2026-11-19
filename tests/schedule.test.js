"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function loadLibrary() {
  const source = fs.readFileSync(path.join(__dirname, "..", "schedule.js"), "utf8")
    .replace(/^[\s\uFEFF]*\.pragma library;?\s*/, "");
  const context = { console, Math, Date, Number, String, Array, JSON, Object, isFinite, isNaN };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: "schedule.js" });
  return context;
}

const { logoOf, normalizeSchedule, rankText, rankedAbbr, resultText, scheduleUrl } = loadLibrary();
const fixture = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "fixtures", "schedule-194.json"), "utf8"));

function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

// The trimmed fixture is only four events out of a season, so week gaps in it
// are not byes. The bye tests below use a complete week range instead.
const normalizeGames = (payload, id) => normalizeSchedule(payload, id, false);

test("schedule URL is built from the followed team id", () => {
  assert.equal(scheduleUrl("194"),
    "https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams/194/schedule");
  assert.equal(scheduleUrl(""), "");
});

test("logo selection prefers the feed's default logo", () => {
  const logos = [
    { href: "https://example.test/first.png", rel: ["full"] },
    { href: "https://example.test/default.png", rel: ["full", "default"] },
  ];
  assert.equal(logoOf(logos), "https://example.test/default.png");
  assert.equal(logoOf([logos[0]]), "https://example.test/first.png");
  assert.equal(logoOf([]), "");
});

test("schedule keeps past scores, the next game, and future games in order", () => {
  const games = normalizeGames(fixture, "194");
  assert.equal(games.length, 4);
  assert.deepEqual(plain(games.map((game) => game.phase)), ["final", "final", "pregame", "pregame"]);
  assert.deepEqual(plain(games.map((game) => game.date)), [
    "2026-09-05T16:30Z", "2026-09-12T23:30Z", "2026-11-21T17:00Z", "2026-11-28T17:00Z",
  ]);
  assert.equal(games[0].isHome, true);
  assert.equal(games[0].opponent.abbr, "BALL");
  assert.equal(games[0].team.rank, 1);
  assert.equal(games[0].opponent.rank, null);
  assert.equal(games[0].venue, "Ohio Stadium");
  assert.equal(games[0].team.logo, "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png");
  assert.equal(games[0].opponent.logo, "https://a.espncdn.com/i/teamlogos/ncaa/500/2050.png");
  assert.equal(games[0].week, 1);
  assert.equal(resultText(games[0]), "W 56 - 3");
  assert.equal(resultText(games[1]), "L 23 - 24");
  assert.equal(resultText(games[2]), "");
  assert.equal(rankText(games[0].team.rank), "#1");
  assert.equal(rankText(games[0].opponent.rank), "");
  assert.equal(rankedAbbr(games[0].team), "#1 OSU");
  assert.equal(rankedAbbr(games[0].opponent), "BALL");
});

test("an away game keeps the followed team on the team side", () => {
  const games = normalizeGames(fixture, "194");
  const away = games[1];
  assert.equal(away.isHome, false);
  assert.equal(away.team.abbr, "OSU");
  assert.equal(away.team.score, 23);
  assert.equal(away.opponent.abbr, "TEX");
  assert.equal(away.opponent.rank, 4);
});

test("a broken or unmatched payload yields no games", () => {
  assert.deepEqual(plain(normalizeGames(null, "194")), []);
  assert.deepEqual(plain(normalizeGames({ events: [] }, "194")), []);
  assert.deepEqual(plain(normalizeGames(fixture, "999")), []);
});

function seasonPayload(weeks) {
  return {
    events: weeks.map((week, i) => ({
      id: String(100 + i),
      date: new Date(Date.UTC(2026, 8, 5 + week * 7)).toISOString(),
      week: { number: week },
      competitions: [{
        status: { type: { state: "post", shortDetail: "Final" } },
        venue: { fullName: "Stadium" },
        competitors: [
          {
            homeAway: "home", winner: true,
            curatedRank: { current: 1 }, score: { displayValue: "21" },
            team: {
              id: "194", abbreviation: "OSU", displayName: "Ohio State",
              logos: [{ href: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png", rel: ["default"] }],
            },
          },
          {
            homeAway: "away", winner: false,
            curatedRank: { current: 99 }, score: { displayValue: "7" },
            team: { id: "77", abbreviation: "NU", displayName: "Northwestern" },
          },
        ],
      }],
    })),
  };
}

test("a missing interior week becomes a bye row with a date between its neighbours", () => {
  const games = normalizeSchedule(seasonPayload([1, 2, 4]), "194");
  assert.equal(games.length, 4);
  assert.deepEqual(plain(games.map((game) => game.week)), [1, 2, 3, 4]);

  const bye = games[2];
  assert.equal(bye.isBye, true);
  assert.equal(bye.phase, "bye");
  assert.equal(bye.week, 3);
  assert.equal(bye.detail, "Bye week");
  assert.equal(bye.opponent, null);
  assert.equal(bye.team.abbr, "OSU");
  assert.equal(bye.team.logo, "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png");
  assert.equal(bye.date, "2026-09-26T00:00:00.000Z");
  assert.equal(normalizeSchedule(seasonPayload([1, 2, 4]), "194", false).length, 3);
});

test("no byes are invented at the edges or in a complete week range", () => {
  const full = normalizeSchedule(seasonPayload([1, 2, 3]), "194");
  assert.equal(full.length, 3);
  assert.equal(full.some((game) => game.isBye), false);

  const late = normalizeSchedule(seasonPayload([5, 6]), "194");
  assert.equal(late.length, 2);
  assert.equal(late.some((game) => game.isBye), false);
});
