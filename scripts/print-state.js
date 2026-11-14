#!/usr/bin/env node
"use strict";

const fs = require("node:fs");
const path = require("node:path");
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

async function main(argv) {
  const lib = loadLibrary();
  let teamId = lib.DEFAULT_TEAM_ID;
  let fixture = null;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "--team") {
      teamId = argv[++i];
      if (teamId == null) throw new Error("Missing value for --team");
    } else if (arg === "--fixture") {
      fixture = argv[++i];
      if (fixture == null) throw new Error("Missing value for --fixture");
    } else if (arg === "--help") {
      process.stdout.write("Usage: node scripts/print-state.js [--team 194] [--fixture fixtures/live.json]\n");
      return;
    } else {
      throw new Error("Unknown argument " + arg);
    }
  }

  let payload;
  if (fixture) {
    payload = JSON.parse(fs.readFileSync(fixture, "utf8"));
  } else {
    const response = await fetch(lib.SCOREBOARD_URL, {
      headers: { "user-agent": "omarchy-ncaa-scoreboard/0.1" },
    });
    if (!response.ok) throw new Error("Scoreboard request failed: HTTP " + response.status);
    payload = await response.json();
  }
  process.stdout.write(JSON.stringify(lib.normalize(payload, teamId), null, 2) + "\n");
}

main(process.argv.slice(2)).catch((err) => {
  process.stderr.write((err && err.message ? err.message : String(err)) + "\n");
  process.exitCode = 1;
});
