"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function loadLibrary() {
  const source = fs.readFileSync(path.join(__dirname, "..", "rankings.js"), "utf8")
    .replace(/^[\s\uFEFF]*\.pragma library;?\s*/, "");
  const context = { console, Math, Date, Number, String, Array, JSON, Object, RegExp, isFinite, isNaN };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: "rankings.js" });
  return context;
}

const {
  ALL_POLL_ID, RANKINGS_URL, allTeamsPoll, defaultPollId, logoOf, normalizeRankings,
  pollById, pollsFromPayload, sourceText, teamName, trendText,
} = loadLibrary();
const fixture = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "fixtures", "rankings.json"), "utf8"));

function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

test("rankings come from one ESPN endpoint", () => {
  assert.equal(RANKINGS_URL,
    "https://site.api.espn.com/apis/site/v2/sports/football/college-football/rankings");
});

test("normalizing the saved feed keeps all polls and their ranked teams", () => {
  const polls = normalizeRankings(fixture);
  assert.equal(polls.length, 4);
  assert.equal(polls[0].id, ALL_POLL_ID);
  assert.deepEqual(plain(polls.slice(1).map((poll) => poll.id)), ["21", "1", "2"]);
  assert.equal(polls[2].name, "AP Top 25");
  assert.equal(polls[2].shortName, "AP Poll");
  assert.equal(polls[2].week, "Week 12");
  assert.equal(polls[2].date, "2026-11-16T08:00Z");
  assert.equal(polls[2].updated, "2026-11-16T22:19Z");
  assert.deepEqual(plain(polls[2].ranks.map((entry) => entry.rank)), [1, 2, 3, 4]);

  const top = polls[2].ranks[0];
  assert.equal(top.team.id, "61");
  assert.equal(top.team.abbr, "UGA");
  assert.equal(top.team.name, "Georgia Bulldogs");
  assert.equal(top.team.color, "#ba0c2f");
  assert.equal(top.team.logo, "https://a.espncdn.com/i/teamlogos/ncaa/500/61.png");
  assert.equal(top.points, 1734);
  assert.equal(top.firstPlaceVotes, 58);
  assert.equal(top.previous, 1);
  assert.equal(top.trend, "-");
});

test("ranks are sorted and unusable entries are dropped", () => {
  const team = { id: "194", abbreviation: "OSU", location: "Ohio State", name: "Buckeyes" };
  const polls = pollsFromPayload({ rankings: [{
    id: "1", name: "AP Top 25", shortName: "AP Poll", type: "ap",
    ranks: [
      { current: 3, team: team },
      { current: 0, team: team },
      { current: 1, previous: 0, trend: "NEW", team: team },
      { current: 2, team: { abbreviation: "NO ID" } },
      null,
    ],
  }] });
  assert.equal(polls.length, 1);
  assert.deepEqual(plain(polls[0].ranks.map((entry) => entry.rank)), [1, 3]);
  assert.equal(polls[0].ranks[0].previous, null);
  assert.equal(polls[0].ranks[0].trend, "NEW");
});

test("the combined view lists each team once, major polls first", () => {
  const polls = pollsFromPayload(fixture);
  const all = allTeamsPoll(polls);
  assert.equal(all.id, ALL_POLL_ID);
  assert.equal(all.shortName, "All");
  assert.equal(all.updated, "2026-11-18T05:46Z");
  assert.deepEqual(plain(all.ranks.map((entry) => entry.team.abbr)),
    ["UGA", "UTAH", "ALA", "UCLA", "ND"]);
  assert.deepEqual(plain(all.ranks.map((entry) => entry.rank)), [1, 2, 3, 4, 5]);
  assert.deepEqual(plain(all.ranks.map((entry) => entry.bestRank)), [1, 2, 3, 4, 3]);

  const georgia = all.ranks[0];
  assert.equal(georgia.polls.length, 3);
  assert.equal(sourceText(georgia.polls),
    "CFP Rankings #1 · AP Poll #1 · AFCA Coaches Poll #1");
  const alabama = all.ranks[2];
  assert.equal(alabama.polls.length, 1);
  assert.equal(sourceText(alabama.polls), "CFP Rankings #3");
  const notreDame = all.ranks[4];
  assert.equal(notreDame.bestRank, 3);
  assert.equal(sourceText(notreDame.polls), "AP Poll #3 · AFCA Coaches Poll #3");
});

test("the combined view is the default choice", () => {
  const polls = normalizeRankings(fixture);
  assert.equal(defaultPollId(polls), ALL_POLL_ID);
  assert.equal(defaultPollId(pollsFromPayload(fixture)), "21");
  assert.equal(defaultPollId([]), "");
  assert.equal(pollById(polls, "1").shortName, "AP Poll");
  assert.equal(pollById(polls, "missing"), null);
  assert.equal(trendText({ trend: "+2", previous: 1 }), "↑2");
  assert.equal(trendText({ trend: "-6", previous: 7 }), "↓6");
  assert.equal(trendText({ trend: "-", previous: 1 }), "—");
  assert.equal(trendText({ trend: "", previous: null }), "");
  assert.equal(trendText({ trend: "unexpected", previous: null }), "NEW");
});

test("broken payloads yield no polls", () => {
  assert.deepEqual(plain(normalizeRankings(null)), []);
  assert.deepEqual(plain(normalizeRankings({})), []);
  assert.deepEqual(plain(normalizeRankings({ rankings: "nope" })), []);
  assert.deepEqual(plain(normalizeRankings({ rankings: [{ name: "Empty", ranks: [] }] })), []);
});

test("logos prefer the feed's default and team names use ESPN's fields", () => {
  assert.equal(logoOf([
    { href: "https://example.test/first.png", rel: ["full"] },
    { href: "https://example.test/default.png", rel: ["full", "default"] },
  ]), "https://example.test/default.png");
  assert.equal(logoOf([]), "");
  assert.equal(teamName({ location: "Ohio State", name: "Buckeyes" }), "Ohio State Buckeyes");
  assert.equal(teamName({ displayName: "Ohio State Buckeyes" }), "Ohio State Buckeyes");
});
