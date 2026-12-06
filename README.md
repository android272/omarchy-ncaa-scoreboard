# NCAA Scoreboard

An [Omarchy](https://omarchy.org/) bar widget for college football. It shows a theme-colored football, adds today's score once a game starts, and opens a panel with the live scoreboard, season schedule, national rankings, and team settings.

## Features

### Bar

- Shows a flat football on days without a game.
- Once a followed team's game starts today, adds the score as `away - home`, for example `13 - 21`.
- Click the football to open the panel; middle-click refreshes.
- The tooltip names the followed teams.

### Scoreboard

- Shows both teams' logos, abbreviations, scores, timeouts, and overall win-loss records.
- Ranked teams show `#n` in the top corner of their box.
- Records use `(9 - 1)` formatting: left team in the top-right corner, right team in the top-left corner.
- Live games show period, clock, down, distance, yard line, and possession.
- Under the team boxes, a green field strip shows the standard yard markers, team-colored end zones, and small goalposts.
- Team logos sit on a neutral badge so black, white, red, and other team-colored marks stay readable on team-color boxes and dark lists.

### Schedule

- Lists this season's results and upcoming games for the followed team.
- Highlights the next game and opens scrolled to it.
- Shows logos, kickoff dates/times, opponents, venues, and ranks.
- Keeps bye weeks as `BYE WEEK` rows.
- With multiple teams followed, a row of buttons picks whose schedule to show.

### Rankings

- Fetches ESPN's current polls: CFP, AP, Coaches, FCS, and the two AFCA division polls.
- Opens on a combined list showing every ranked team's position in each poll.
- Buttons switch to a single poll's top 25 with rank, logo, points, and movement.
- Teams you follow are highlighted in the list.
- Poll buttons stay pinned while the team list scrolls; the update date stays in a fixed footer.

### Settings

- Search for teams by name or abbreviation, then follow or remove them.
- `Unranked:` cycles the unranked label: `#` (default, faint), `RV`, `—`, or nothing.
- The panel reopens on the tab you last used.

## Hidden test team

For a preview without waiting for a real game, search for `test` in **Settings** and follow **Test Team**.

- The scoreboard draws a random live game with two random teams and random stats.
- Teams, scores, clock, timeouts, possession, ranks, and records re-randomize every 8 seconds. The ball switches among a random scrimmage spot, a kickoff, an extra point, a field goal before the kickoff, and a touchdown.
- It never calls the ESPN scoreboard feed, so it works offline.
- Its Schedule tab stays empty.
- If followed alongside real teams, test mode takes precedence.

## Install

This repo is a complete Omarchy plugin. Install it from GitHub with the built-in plugin command:

```bash
omarchy plugin add https://github.com/android272/omarchy-ncaa-scoreboard.git --enable
```

That clones the plugin into `~/.config/omarchy/plugins/android272.ncaa-scoreboard`, validates its manifest, and enables it. If Omarchy asks where to put the widget, choose a bar section; otherwise it uses the manifest default (`right`). To skip confirmation prompts, add `--yes`.

Update or remove it later with:

```bash
omarchy plugin update android272.ncaa-scoreboard
omarchy plugin remove android272.ncaa-scoreboard
```

### Local development

To work on the plugin from this checkout, symlink it into the plugin directory instead of cloning it:

```bash
omarchy plugin validate .

id=android272.ncaa-scoreboard
dest="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$id"
ln -sfn "$PWD" "$dest"
omarchy-shell shell rescanPlugins
omarchy plugin enable "$id"
```

Saving files reloads the plugin automatically. Do not run `omarchy plugin add` for this checkout while the symlink exists, because Omarchy treats it as an already-installed plugin.

## Development

Run the full check suite:

```bash
scripts/check.sh
```

Inspect normalized state from the live feed, one team, or a saved fixture:

```bash
node scripts/print-state.js
node scripts/print-state.js --team 194
node scripts/print-state.js --fixture fixtures/live.json
```

`PLAN.md` is the working plan and records the implementation decisions.

## Data

Scores, schedules, rankings, and team metadata come from ESPN's public site APIs. No API key is needed. This project is not affiliated with ESPN or the NCAA.

## License

[MIT](LICENSE)
