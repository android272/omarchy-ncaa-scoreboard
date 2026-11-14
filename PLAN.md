# NCAA Scoreboard

Omarchy top-bar plugin for one college football team. The default team is Ohio State (ESPN id 194). The bar shows a short live score. A click opens a scoreboard panel with the clock, down and distance, timeouts, and, in a later phase, a field-position graphic.

This file is the working plan. Each session does one phase. The next phase starts only after the current one meets its checks.

## Status

- Phase 0, this plan: done
- Phase 1, data normalizer: done
- Phase 2, bar widget: in progress. The pill is a football plus the score as `away - home`, for example `13 - 21`. Abbreviations stay on the tooltip. Hiding on off days and the panel are still open.

## Product

### Bar

- Standard bar height. Default section is `right`.
- Live (`status.state == "in"`): a football and the score as away-home, for example `13 - 21`. The tooltip names the teams.
- Scheduled (`pre`): local kickoff time.
- Final (`post`): final score through the end of that local day.
- No game for the followed team: the widget hides.
- Left click opens the panel.

### Panel

The scoreboard is the widget's popout panel, the same shape as the weather and lunar sabbath widgets. It is anchored to the bar pill and exposes `open`, `close`, and `toggle` on the bar widget.

- Both logos, both scores, quarter, clock, down and distance, and timeout marks.
- Team colors come from ESPN: `#` plus `team.color`.
- Pregame shows the kickoff. Final shows the score and the word Final.
- The field graphic is Phase 4. It waits on the yard-line note from Phase 1.

## Decisions

| Topic | Choice |
| --- | --- |
| Plugin id | `android272.ncaa-scoreboard` |
| Kind | `bar-widget` only |
| Default team | `194` (Ohio State), overridable |
| Data | ESPN site scoreboard. No API key |
| Fetch | `curl` through `Quickshell.Io.Process`, same approach as the weather plugin |
| Logic | Plain JS normalizer, tested in Node against saved fixtures |
| Settings | Manifest `defaults` and `schema`, stored inline on the widget entry in `shell.json` |
| Dev install | Symlink this repo to `~/.config/omarchy/plugins/<id>/` |
| License | MIT, added with the first code |

v1 settings:

- `teamId` (string, default `194`)
- `offDay` (enum: `hide` or `icon`, default `hide`)

Poll intervals stay in code. Poll every 15 seconds when the game is live, or when it is scheduled and kickoff is inside two hours. Otherwise poll every 60 seconds. A failed fetch keeps the last good state and sets `stale: true`.

## Data

Checked against the live scoreboard on 2026-11-14 (season 2026, week 11). One request is enough. Clock, period, down, distance, yard line, red zone, and timeouts are already on each event. The core situation and status URLs repeat those fields, so v1 does not call them.

```
GET https://site.api.espn.com/apis/site/v2/sports/football/college-football/scoreboard
```

Pass `dates=YYYYMMDD` only when the normalizer needs a day other than the API's current slate.

Fields the normalizer reads:

- Event: `id`, `date`, `shortName`, `name`
- `competitions[0].status`: `displayClock`, `period`, `type.state` (`pre`, `in`, or `post`), `type.shortDetail`
- `competitions[0].situation`: `down`, `distance`, `yardLine`, `isRedZone`, `homeTimeouts`, `awayTimeouts`, and `possession` when a down is active
- Each competitor: `homeAway`, `score`, `team.id`, `team.abbreviation`, `team.displayName`, `team.logo`, `team.color`

`down` and `distance` are `-1` between plays and right after a score. Timeouts live on `situation`, not on the competitor.

On that date Ohio State was event `401858522`, Northwestern at Ohio State, home team `194`. `fixtures/live.json` freezes a between-plays moment: NU 13, OSU 21, 2:48 in the 3rd, `down` and `distance` both `-1`, `yardLine` 65. A later live read of the same game was 2nd and 11 at yard line 44 with possession `77`. Logos are `https://a.espncdn.com/i/teamlogos/ncaa/500/<id>.png`.

Normalized state the widget and panel both consume:

```json
{
  "teamId": "194",
  "phase": "live",
  "stale": false,
  "eventId": "401858522",
  "kickoff": "2026-11-14T17:00Z",
  "period": 3,
  "clock": "2:48",
  "detail": "2:48 - 3rd",
  "down": null,
  "distance": null,
  "yardLine": 65,
  "isRedZone": false,
  "possessionTeamId": null,
  "home": {
    "id": "194",
    "abbr": "OSU",
    "name": "Ohio State Buckeyes",
    "score": 21,
    "logo": "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png",
    "color": "#ba0c2f",
    "timeouts": 1
  },
  "away": {
    "id": "77",
    "abbr": "NU",
    "name": "Northwestern Wildcats",
    "score": 13,
    "logo": "https://a.espncdn.com/i/teamlogos/ncaa/500/77.png",
    "color": "#492f92",
    "timeouts": 2
  }
}
```

`phase` is `none`, `pregame`, `live`, or `final`. ESPN `pre`, `in`, and `post` map onto the last three. `down` and `distance` are `null` when ESPN sends `-1`.

When the payload has more than one event for the team, prefer `in`, then the next `pre`, then the latest `post`.

The scoreboard names DraftKings as a provider. The plugin does not read odds or any other betting field.

### Yard line and possession

`situation.yardLine` is the ball's distance from the home goal line. The home goal is 0, midfield is 50, and the away goal is 100. The number does not flip when possession changes.

| yardLine | Label | What the feed showed |
| --- | --- | --- |
| 17 | MIA 17 | Miami (home, id 2390) with the ball, 1st and 10. `possessionText` was `MIA 17`. |
| 50 | 50 | SMU (home) with the ball. `downDistanceText` was `3rd & 10 at 50`. |
| 44 | OSU 44 | Northwestern (id 77) with the ball, 2nd and 11, not a red zone. |
| 97 | NU 3 | Ohio State's scoring drive ended on Northwestern's 3. |
| 65 | NU 35 | Ohio State between plays. ESPN omitted `possession`. |
| 94 | DUKE 6 | Earlier the same day, `isRedZone` true and the distance was 6. |

`fieldSpot(yardLine, homeAbbr, awayAbbr)` returns `{ side, yard, label }` from that table. Phase 4 places the marker at `yardLine / 100` with the home goal on the left. `isRedZone` stays the API boolean. It is the opponent's 20: `yardLine >= 80` when the home team has the ball, and `yardLine <= 20` when the away team has the ball.

`situation.possession` is the offense's team id while a down is in progress. The normalizer copies it to `possessionTeamId`. ESPN omits it between plays, when `down` is `-1`, and also omitted it at the Alabama halftime while `down` was still 2. Those cases stay `null`. The normalizer does not guess from the last play.

## Repository

```
manifest.json     Phase 2
BarWidget.qml     Phase 2
Panel.qml         Phase 3
Field.qml         Phase 4
scoreboard.js     Phase 1 normalizer
tests/            Phase 1
fixtures/         trimmed scoreboard samples
scripts/check.sh  the check for every phase
README.md
PLAN.md
```

Once the manifest exists, local dev is a symlink so saves hot-reload:

```bash
omarchy plugin validate .
id=android272.ncaa-scoreboard
dest="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$id"
ln -sfn "$PWD" "$dest"
omarchy-shell shell rescanPlugins
```

Enabling inserts the widget into the bar. That step waits for an explicit yes.

`scripts/check.sh` grows with the repo: Node tests first, then `omarchy plugin validate`, then `qmllint` once QML exists.

## Phases

### Phase 0 — Plan

This document. Done when it is committed and the next session can start Phase 1 without re-deciding the architecture.

### Phase 1 — Data normalizer

No QML.

- `scoreboard.js` exports `normalize(payload, teamId)`.
- Trimmed fixtures: live (Ohio State, 2026-11-14), pregame, final, and a slate with no matching team.
- Node tests for those four, for `down: -1` becoming `null`, for a missing `situation`, and for a second event that must not override a live one.
- A small CLI prints the normalized object for a fixture or a live fetch.
- A short note here records the yard-line mapping, or says what is still unknown.

Done. `scripts/check.sh` passes, and `node scoreboard.js --team 194` printed the live Ohio State state.

### Phase 2 — Bar widget

- `manifest.json`, `BarWidget.qml`, and a poller that calls the normalizer.
- Live score, pregame kickoff, final score, and a hidden widget when `phase` is `none`.
- Click is unwired, or it opens an empty panel shell if that is the smaller change. No scoreboard layout yet.
- `omarchy plugin validate` passes.
- Symlink install. Enable only after a yes.

Done when the pill matches a live or fixture state, and the widget hides for `none`.

### Phase 3 — Scoreboard panel

- `Panel.qml`: logos, scores, quarter, clock, down and distance, timeout marks, team colors.
- Pregame shows the kickoff. Final shows the final score and the word Final.
- Stale data stays on screen with a quiet stale mark.

Done when a click opens the panel and the fields match the normalized state.

### Phase 4 — Field position

- `Field.qml` under the scoreboard. The football marker uses the Phase 1 mapping.
- Red-zone shading when `isRedZone` is true.
- The marker holds the last yard line when `down` is null.

Done when the marker sits on a yard line we have already verified, and it moves when a new fixture says so.

### Phase 5 — Edges

- Overtime label when `period` is greater than 4.
- Final score remains until local midnight, then the widget hides.
- Fetch errors keep the last state.
- Spacing, team colors, and a short move on the yard marker.

Done when that list has been tried against fixtures or a live game.

## Out of scope

- Any sport other than college football.
- Following more than one team at once.
- Play-by-play text, win probability, and betting.
- A fullscreen overlay or a second plugin kind.
- Logo files on disk. The panel loads the ESPN logo URL.

## Working agreement

Say which phase to start. A session stays inside that phase. If a change starts pulling in the next one, stop and leave it for the next pass.
