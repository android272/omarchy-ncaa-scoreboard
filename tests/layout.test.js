"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const root = path.join(__dirname, "..");

// Record the brace depth of each id so we can check that the header labels
// stay outside the content Column. A Text with anchors inside a Column makes Qt
// disable the Column entirely ("Column will not function"), which piles the
// score and timeouts on top of each other.
function depths(file) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  const found = {};
  let depth = 0;
  for (const line of source.split("\n")) {
    depth += (line.match(/\{/g) || []).length - (line.match(/\}/g) || []).length;
    const id = line.match(
      /^\s*id:\s*(awaySide|homeSide|awayContent|homeContent|awayStack|homeStack|awayRank|homeRank|awayRecord|homeRecord|awayName|homeName)\s*$/
    );
    if (id) found[id[1]] = depth;
  }
  return found;
}

test("the stats drawer opens under the field and keeps its arrow on the bottom edge", () => {
  const source = fs.readFileSync(path.join(root, "BarWidget.qml"), "utf8");
  const frame = source.slice(source.indexOf("id: gameFrame"), source.indexOf("id: gameFrame") + 800);
  const chevron = source.slice(source.indexOf("id: drawerChevron"), source.indexOf("id: drawerChevron") + 500);
  assert.match(frame, /anchors\.top: viewTabs\.bottom/);
  assert.match(frame, /anchors\.bottom: drawerChevron\.top/);
  assert.match(chevron, /anchors\.bottom: parent\.bottom/);
  assert.match(source, /if \(!panel\.drawerOpen \|\| !panel\.hasGame\) return/);
  assert.match(source, /panel\.drawerOpen \? Math\.min\(drawer\.implicitHeight, Math\.max\(0, Style\.space\(520\)/);
});

for (const file of ["BarWidget.qml"]) {
  test(`${file} keeps header labels outside the team content stack`, () => {
    const d = depths(file);
    assert.equal(d.awayContent, d.awaySide + 1, "awayContent belongs to awaySide");
    assert.equal(d.homeContent, d.homeSide + 1, "homeContent belongs to homeSide");
    assert.equal(d.awayStack, d.awayContent + 1, "awayStack belongs to awayContent");
    assert.equal(d.homeStack, d.homeContent + 1, "homeStack belongs to homeContent");
    assert.equal(d.awayRank, d.awaySide + 1, "away rank must be a sibling of awayContent");
    assert.equal(d.homeRank, d.homeSide + 1, "home rank must be a sibling of homeContent");
    assert.equal(d.awayRecord, d.awaySide + 1, "away record must be a sibling of awayContent");
    assert.equal(d.homeRecord, d.homeSide + 1, "home record must be a sibling of homeContent");
    assert.equal(d.awayName, d.awaySide + 1, "away name must be a sibling of awayContent");
    assert.equal(d.homeName, d.homeSide + 1, "home name must be a sibling of homeContent");
  });
}
