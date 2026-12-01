"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function loadLibrary() {
  const source = fs.readFileSync(path.join(__dirname, "..", "teams.js"), "utf8")
    .replace(/^[\s\uFEFF]*\.pragma library;?\s*/, "");
  const context = {
    console, Math, Date, Number, String, Array, JSON, Object, isFinite, isNaN,
  };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: "teams.js" });
  return context;
}

const { filterTeams, teamById, teamsFromCatalog } = loadLibrary();

const catalog = {
  sports: [{
    leagues: [{
      teams: [
        { team: { id: "194", abbreviation: "OSU", displayName: "Ohio State Buckeyes", color: "ba0c2f", logos: [{ href: "https://example.test/194.png", rel: ["full", "default"] }] } },
        { team: { id: "195", abbreviation: "OHIO", displayName: "Ohio Bobcats", color: "154734", logos: [{ href: "https://example.test/195.png", rel: ["default"] }] } },
        { team: { id: "130", abbreviation: "MICH", displayName: "Michigan Wolverines", color: "00274c", logos: [{ href: "https://example.test/130.png", rel: ["dark"] }] } },
      ],
    }],
  }],
};

test("catalog rows become a sorted team list", () => {
  const teams = JSON.parse(JSON.stringify(teamsFromCatalog(catalog)));
  assert.deepEqual(teams.map((team) => team.abbr), ["MICH", "OHIO", "OSU"]);
  assert.equal(teams[2].id, "194");
  assert.equal(teams[2].color, "#ba0c2f");
  assert.equal(teams[2].logo, "https://example.test/194.png");
  assert.equal(teams[0].logo, "https://example.test/130.png");
});

test("search waits for two characters and prefers the start of the name", () => {
  const teams = teamsFromCatalog(catalog);
  assert.deepEqual(JSON.parse(JSON.stringify(filterTeams(teams, "o"))), []);
  const ohio = JSON.parse(JSON.stringify(filterTeams(teams, "ohio")));
  assert.deepEqual(ohio.map((team) => team.abbr), ["OHIO", "OSU"]);
  const osu = JSON.parse(JSON.stringify(filterTeams(teams, "osu")));
  assert.deepEqual(osu.map((team) => team.id), ["194"]);
});

test("the test team is searchable before the catalog loads", () => {
  const hits = JSON.parse(JSON.stringify(filterTeams([], "test")));
  assert.deepEqual(hits.map((team) => team.id), ["test"]);
  assert.equal(hits[0].name, "Test Team");
  assert.equal(hits[0].abbr, "TEST");

  const inCatalog = JSON.parse(JSON.stringify(filterTeams(teamsFromCatalog(catalog), "test")));
  assert.deepEqual(inCatalog.map((team) => team.id), ["test"]);

  assert.equal(teamById([], "test").abbr, "TEST");
  assert.equal(teamById(catalog.sports[0].leagues[0].teams.map((row) => row.team), "194").id, "194");
  assert.equal(teamById([], "194"), null);
});
