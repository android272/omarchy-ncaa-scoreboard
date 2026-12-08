"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function loadLibrary() {
  const source = fs.readFileSync(path.join(__dirname, "..", "summary.js"), "utf8")
    .replace(/^[\s\uFEFF]*\.pragma library;?\s*/, "");
  const context = {
    console, Math, Date, Number, String, Array, JSON, Object,
    isFinite, isNaN, encodeURIComponent,
  };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: "summary.js" });
  return context;
}

function load(name) {
  return JSON.parse(fs.readFileSync(path.join(__dirname, "..", "fixtures", name), "utf8"));
}

function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

function sumLines(lines) {
  return lines.reduce((total, line) => total + (Number(line) || 0), 0);
}

const { normalizeSummary, summaryUrl, testSummary } = loadLibrary();
const sec = normalizeSummary(load("summary-sec.json"));

test("summary URL is the game summary and skips the offline test game", () => {
  assert.equal(summaryUrl("401869545"),
    "https://site.api.espn.com/apis/site/v2/sports/football/college-football/summary?event=401869545");
  assert.equal(summaryUrl(""), "");
  assert.equal(summaryUrl("test-12"), "");
});

test("a finished game keeps the linescore, scoring plays, team stats, and skill players", () => {
  assert.equal(sec.started, true);
  assert.equal(sec.broadcast, "ABC");
  assert.equal(sec.venue, "Mercedes-Benz Stadium");
  assert.equal(sec.spread, undefined);
  assert.deepEqual(plain(sec.quarters), ["1", "2", "3", "4"]);
  assert.equal(sec.away.abbr, "TEX");
  assert.equal(sec.home.abbr, "UGA");
  assert.deepEqual(plain(sec.away.lines), ["3", "7", "0", "7"]);
  assert.deepEqual(plain(sec.home.lines), ["10", "14", "0", "10"]);

  assert.equal(sec.scoring.length, 9);
  assert.equal(sec.scoring[0].period, "1st");
  assert.equal(sec.scoring[0].clock, "8:52");
  assert.equal(sec.scoring[0].abbr, "UGA");
  assert.equal(sec.scoring[0].awayScore, 0);
  assert.equal(sec.scoring[0].homeScore, 7);
  assert.equal(sec.scoring[0].text, "Sacovie White-Helton 56 Yd Punt Return (Peyton Woodring Kick)");
  assert.equal(sec.scoring[8].period, "4th");
  assert.equal(sec.scoring[8].awayScore, 17);
  assert.equal(sec.scoring[8].homeScore, 34);

  assert.deepEqual(plain(sec.stats.map((row) => row.label)), [
    "Total", "Rush", "Pass", "1st downs", "3rd down", "Possession", "Turnovers", "Penalties",
  ]);
  assert.equal(sec.stats[0].away, "289");
  assert.equal(sec.stats[0].home, "397");
  assert.equal(sec.stats[4].away, "5-14");
  assert.equal(sec.stats[5].away, "21:47");
  assert.equal(sec.stats[5].home, "38:13");
  assert.equal(sec.stats[7].home, "5-66");

  assert.deepEqual(plain(sec.players.passing.labels), ["C/ATT", "YDS", "AVG", "TD", "INT", "QBR"]);
  assert.equal(sec.players.passing.away.length, 2);
  assert.equal(sec.players.passing.away[0].name, "Arch Manning");
  assert.deepEqual(plain(sec.players.passing.away[0].stats), ["20/36", "194", "5.4", "1", "1", "61.2"]);
  assert.equal(sec.players.passing.home[0].name, "Gunner Stockton");
  assert.equal(sec.players.rushing.away[0].name, "Derrek Cooper");
  assert.equal(sec.players.receiving.home[0].name, "Talyn Taylor");
  assert.equal(sec.players.defensive, undefined);
});

test("pregame keeps the network and stadium and drops season averages", () => {
  const summary = normalizeSummary(load("summary-pregame.json"));
  assert.equal(summary.started, false);
  assert.equal(summary.broadcast, "CBS");
  assert.equal(summary.venue, "MetLife Stadium");
  assert.deepEqual(plain(summary.quarters), []);
  assert.deepEqual(plain(summary.scoring), []);
  assert.deepEqual(plain(summary.stats), []);
  assert.equal(summary.away.abbr, "NAVY");
  assert.equal(summary.home.abbr, "ARMY");
  assert.equal(summary.players.passing.away.length, 0);
});

test("only the in-game stat names become rows", () => {
  const summary = normalizeSummary({
    boxscore: {
      teams: [
        {
          homeAway: "away",
          statistics: [
            { name: "totalYards", displayValue: "10" },
            { name: "yardsPerGame", displayValue: "400" },
          ],
        },
        { homeAway: "home", statistics: [{ name: "yardsPerPass", displayValue: "8.0" }] },
      ],
    },
  });
  assert.equal(summary.started, true);
  assert.equal(summary.stats.length, 8);
  assert.equal(summary.stats[0].label, "Total");
  assert.equal(summary.stats[0].away, "10");
  assert.equal(summary.stats[0].home, "—");
  assert.equal(summary.stats[2].label, "Pass");
  assert.equal(summary.stats[2].away, "—");
  assert.equal(summary.stats[2].home, "—");
});

test("overtime adds a column and a short name wins over the full name", () => {
  const summary = normalizeSummary({
    header: {
      competitions: [{
        competitors: [
          {
            homeAway: "away",
            team: { id: "1", abbreviation: "TEX" },
            linescores: ["0", "0", "0", "7", "3"],
          },
          {
            homeAway: "home",
            team: { id: "2", abbreviation: "UGA" },
            linescores: [
              { displayValue: "0" }, { displayValue: "0" }, { displayValue: "0" },
              { displayValue: "7" }, { displayValue: "6" },
            ],
          },
        ],
      }],
    },
    boxscore: {
      players: [{
        team: { id: "1" },
        statistics: [{
          name: "passing",
          labels: ["YDS"],
          athletes: [{
            athlete: { shortName: "A. Manning", displayName: "Arch Manning" },
            stats: [194],
          }],
        }],
      }],
    },
  });
  assert.deepEqual(plain(summary.quarters), ["1", "2", "3", "4", "OT"]);
  assert.deepEqual(plain(summary.away.lines), ["0", "0", "0", "7", "3"]);
  assert.equal(summary.players.passing.away[0].name, "A. Manning");
  assert.deepEqual(plain(summary.players.passing.away[0].stats), ["194"]);
});

test("television wins over radio, and a names list is a fallback", () => {
  const summary = normalizeSummary({
    header: {
      competitions: [{
        broadcasts: [
          { type: { shortName: "Radio" }, media: { shortName: "ESPN Radio" } },
          { names: ["ABC"], type: { shortName: "TV" } },
        ],
      }],
    },
  });
  assert.equal(summary.broadcast, "ABC");
  assert.equal(normalizeSummary({ broadcasts: [{ names: ["CBS"] }] }).broadcast, "CBS");
});

test("a scoreless linescore means the game has started", () => {
  const summary = normalizeSummary({
    header: {
      competitions: [{
        competitors: [
          { homeAway: "away", team: { abbreviation: "TEX" }, linescores: [{ displayValue: "0" }] },
          { homeAway: "home", team: { abbreviation: "UGA" }, linescores: [{ displayValue: "0" }] },
        ],
      }],
    },
  });
  assert.equal(summary.started, true);
  assert.deepEqual(plain(summary.quarters), ["1"]);
  assert.deepEqual(plain(summary.away.lines), ["0"]);
});

test("blank scoring text and a broken payload stay empty", () => {
  const summary = normalizeSummary({ scoringPlays: [{ text: "   ", awayScore: 0, homeScore: 7 }] });
  assert.equal(summary.started, false);
  assert.deepEqual(plain(summary.scoring), []);
  assert.equal(normalizeSummary(null).started, false);
  assert.equal(normalizeSummary(null).venue, "");
  assert.deepEqual(plain(normalizeSummary({}).quarters), []);
});

test("the test-team preview follows the fake score", () => {
  const summary = testSummary({
    eventId: "test-1",
    period: 5,
    clock: "4:12",
    away: { id: "130", abbr: "MICH", score: 14 },
    home: { id: "194", abbr: "OSU", score: 21 },
  });
  assert.equal(summary.started, true);
  assert.equal(summary.broadcast, "TEST");
  assert.equal(summary.venue, "Test Stadium");
  assert.deepEqual(plain(summary.quarters), ["1", "2", "3", "4", "OT"]);
  assert.equal(sumLines(summary.away.lines), 14);
  assert.equal(sumLines(summary.home.lines), 21);
  assert.equal(summary.scoring.length, 2);
  assert.equal(summary.scoring[1].abbr, "OSU");
  assert.equal(summary.scoring[1].awayScore, 14);
  assert.equal(summary.scoring[1].homeScore, 21);
  assert.equal(summary.stats.length, 8);
  assert.equal(summary.players.passing.labels.length, 6);
  assert.equal(summary.players.passing.away[0].name, "MICH QB");
  assert.equal(summary.players.receiving.home[0].name, "OSU WR");
  assert.equal(testSummary(null).started, false);
});
