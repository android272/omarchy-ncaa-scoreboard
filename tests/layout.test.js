"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const root = path.join(__dirname, "..");

// Record the brace depth of each id so we can check that the rank labels are
// siblings of the team stack, not children of the Column. A Text with anchors
// inside a Column makes Qt disable the Column entirely ("Column will not
// function"), which piles the abbreviation, score and timeouts on top of each
// other.
function depths(file) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  const found = {};
  let depth = 0;
  for (const line of source.split("\n")) {
    depth += (line.match(/\{/g) || []).length - (line.match(/\}/g) || []).length;
    const id = line.match(/^\s*id:\s*(awaySide|homeSide|awayStack|homeStack|awayRank|homeRank|awayRecord|homeRecord)\s*$/);
    if (id) found[id[1]] = depth;
  }
  return found;
}

for (const file of ["BarWidget.qml", "Panel.qml"]) {
  test(`${file} keeps rank labels beside the team stacks`, () => {
    const d = depths(file);
    assert.equal(d.awayRank, d.awayStack, "away rank must be a sibling of awayStack");
    assert.equal(d.homeRank, d.homeStack, "home rank must be a sibling of homeStack");
    assert.equal(d.awayRecord, d.awayStack, "away record must be a sibling of awayStack");
    assert.equal(d.homeRecord, d.homeStack, "home record must be a sibling of homeStack");
    assert.equal(d.awayStack, d.awaySide + 1, "awayStack belongs to awaySide");
    assert.equal(d.homeStack, d.homeSide + 1, "homeStack belongs to homeSide");
  });
}
