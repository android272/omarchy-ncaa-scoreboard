# NCAA Scoreboard

Omarchy top-bar plugin for the college football teams you follow. The bar shows a football and, once a followed team has a game today, the score. A click opens a panel that asks which teams to track, then shows that game's scoreboard, a scrollable season schedule, the current rankings, or the combined team/settings view. A field-position graphic comes in a later phase.

This file is the working plan. Each session does one phase. The next phase starts only after the current one meets its checks.

## Status

- Phase 0, this plan: done
- Phase 1, data normalizer: done
- Phase 2, bar widget: done. The pill is a football, plus `away - home` when a followed team has a game.
- Phase 3, panel: the first open asks which teams to follow. After a choice, today's scoreboard is shown for that team.
- Phase 4, field graphic: first pass done. `Field.qml` sits under the scoreboard row with green turf, team-colored end zones that swap ends each quarter, goalposts, and markers from `<10` through `50` to `10>`. The football marker and red-zone shading are still later.
- Phase 6, team schedule tab: done. Scoreboard and schedule are panes of one tab bar, switchable either way. The schedule is a scroll view of this season's results and upcoming games, with scores, dates/times, opponents, and ranks.
- Phase 7, rankings tab: done. ESPN's current polls and a combined list of ranked teams.
- Settings tab: done. Four tabs now; the team picker and settings share one panel.
- Test team: done. A hidden virtual team named `test` skips the feed and shows a random live game that refreshes every 30 seconds.

## Product

### Bar

- Standard bar height. Default section is `right`.
- The pill stays visible: a flat, theme-colored football, and the score as away-home once today's game starts, for example `13 - 21`. The tooltip names the teams.
- No team followed yet: the football only. Click it to choose teams.
- No game today: the football only. An upcoming or just-finished game in the feed does not put a score on the bar on an off day.
- Left click opens the panel. Middle click refreshes.

### Panel

The scoreboard is the widget's popout panel, the same shape as the weather and lunar sabbath widgets. It is anchored to the bar pill and exposes `open`, `close`, and `toggle` on the bar widget.

- Until a team is saved, the panel opens on **Settings**, where you pick teams to follow. Search needs two characters.
- `ViewTabs.qml` offers **Scoreboard**, **Schedule**, **Rankings**, and **Settings** pinned at the top of the panel, outside the `Flickable`, so they stay visible while any view scrolls. Every view stays reachable; none is a one-way button. Today's game is the scoreboard. The away side is painted in that team's color, with the logo left of the score and timeouts. Its overall record sits in the box's top right corner as `(9 - 1)`. The clock stays in the middle, uncolored. The home side is painted in that team's color, with the logo right of the score and timeouts; its overall record sits in the top left corner. Pregame shows the kickoff. Final shows the word Final.
- No game today: a short empty state, not a 0-0 board.
- The **Schedule** tab is a scroll view of the season: results with `W`/`L` scores, then upcoming games with the next one highlighted; the view opens scrolled to that next game. Each row shows both teams' logos (ESPN `team.logos[].href` with `default` rel), kickoff date and local time, the opponent with `vs`/`at`, the venue, and `curatedRank` as `#n` for ranked teams (unranked shows no number). The team selector uses the same logos. Bye weeks are synthesized from gaps in `week.number` and shown as `BYE WEEK` rows in their timeline position, dated to that Saturday in the date column. When several teams are followed, a team selector chooses whose schedule is loaded. Fetch failures offer a retry.
- The **Rankings** tab fetches ESPN's current polls once per open. It defaults to a combined list of every ranked team, ordered by poll (ESPN lists the major polls first) and then rank; each row shows the team's position in each poll. Buttons switch to a single poll's top 25, showing rank, logo, name, points, and movement (`↑`, `↓`, `NEW`, or `—`). Only the team rows scroll; the poll buttons stay pinned above the list and the update date sits in a fixed footer below it. Teams the user follows are highlighted in the rows. Fetch failures keep the last list and offer `Try again`.
- The **Settings** tab also holds the team search and remove buttons, the unranked-label control, and a button to clear the followed teams. Searching `test` offers a hidden **Test Team**. Following it replaces the feed with a random live game: two real team identities from a fixed pool, random scores, quarter, clock, down, distance, yard line, timeouts, possession, and ranks, regenerated every 30 seconds. The test team skips the scoreboard feed and the schedule fetch, so it works without ESPN. It takes precedence when followed alongside real teams.
- Team colors come from ESPN: `#` plus `team.color`.
- Team logos sit on a neutral light badge across the scoreboard, schedule, rankings, and team pickers. The badge keeps black and team-colored marks visible on team-color boxes and on the dark theme.
- The field graphic is Phase 4. It waits on the yard-line note from Phase 1.

## Decisions

| Topic | Choice |
| --- | --- |
| Plugin id | `android272.ncaa-scoreboard` |
| Kind | `bar-widget` only |
| Followed teams | None until chosen in the panel. Stored as `teamIds` on the bar entry. |
| Data | ESPN site scoreboard, team schedule, and rankings. No API key |
| Fetch | `curl` through `Quickshell.Io.Process`, same approach as the weather plugin |
| Logic | Plain JS normalizer, tested in Node against saved fixtures |
| Settings | `teamIds` inline on the bar entry. No default team in the manifest. |
| Dev install | Symlink this repo to `~/.config/omarchy/plugins/<id>/` |
| License | MIT, added with the first code |

v1 settings:

- `teamIds` (list of ESPN team ids, empty until the panel saves a choice)
- `lastView` (hidden; the tab the panel reopens on: `game`, `schedule`, `rankings`, or `settings`)
- `offDay` (enum: `hide` or `icon`, default `hide`) is still later

Poll intervals stay in code. Poll every 30 seconds while the test team is followed, every 15 seconds when the game is live or when it is scheduled and kickoff is inside two hours, and every 60 seconds otherwise. A failed fetch keeps the last good state and sets `stale: true`.

## Data

Checked against the live scoreboard on 2026-11-14 (season 2026, week 11). One request is enough. Clock, period, down, distance, yard line, red zone, and timeouts are already on each event. The core situation and status URLs repeat those fields, so v1 does not call them.

```
GET https://site.api.espn.com/apis/site/v2/sports/football/college-football/scoreboard
```

Pass `dates=YYYYMMDD` only when the normalizer needs a day other than the API's current slate.

The schedule tab uses one extra request, with no `season` parameter because the endpoint already returns the active season:

```
GET https://site.api.espn.com/apis/site/v2/sports/football/college-football/teams/<teamId>/schedule
```

Each event has `date`, `week.number`, `competitions[0].status.type.state` (`pre`/`in`/`post`), `shortDetail`, `venue.fullName`, and two competitors. A competitor carries `homeAway`, `winner`, `score.displayValue`, and `curatedRank.current` (`99` means unranked, normalized to `null`). Ranks are the feed's current curated rank, not the ranking on the day of an old game. `fixtures/schedule-194.json` keeps four events: two finals, the next pregame, and a later pregame. A bye has no event — its week is missing. `normalizeSchedule` fills interior gaps between the lowest and highest week as `phase: "bye"` rows dated to the Saturday of that week (for example, Ohio State's 2026 week 8). It never invents byes before the first game or after the last.

Fields the normalizer reads:

- Event: `id`, `date`, `shortName`, `name`
- `competitions[0].status`: `displayClock`, `period`, `type.state` (`pre`, `in`, or `post`), `type.shortDetail`
- `competitions[0].situation`: `down`, `distance`, `yardLine`, `isRedZone`, `homeTimeouts`, `awayTimeouts`, and `possession` when a down is active
- Each competitor: `homeAway`, `score`, `records[]` (the `total`/`overall` entry's `summary` is the W-L mark), `team.id`, `team.abbreviation`, `team.displayName`, `team.logo`, `team.color`

`down` and `distance` are `-1` between plays and right after a score. Timeouts live on `situation`, not on the competitor.

The rankings tab uses one more request:

```
GET https://site.api.espn.com/apis/site/v2/sports/football/college-football/rankings
```

One response carries every active poll. Each `rankings[]` entry has `id`, `name`, `shortName`, `type` (`cfp`, `ap`, `usa`, `fcs`, `afca`), `occurrence.displayValue` (for example `Week 12`), `date`, `lastUpdated`, and `ranks[]`. Each rank has `current`, `previous`, `trend` (`-`, `+n`, `-n`, or `NEW`), `points`, `firstPlaceVotes`, and a `team` with `id`, `location`, `name`, `nickname`, `abbreviation`, `color`, and `logos[]`. `fixtures/rankings.json` keeps three polls and four ranks each. A `previous` of `0` means a new entry. `normalizeRankings` sorts ranks, drops entries without a team or rank, and prepends a combined view: one row per team, ordered by the earliest poll in the feed and then rank, with all of that team's placements attached.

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
    "record": "9-1",
    "timeouts": 1
  },
  "away": {
    "id": "77",
    "abbr": "NU",
    "name": "Northwestern Wildcats",
    "score": 13,
    "logo": "https://a.espncdn.com/i/teamlogos/ncaa/500/77.png",
    "color": "#492f92",
    "record": "6-4",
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
BarWidget.qml     Phase 2, inline panel + schedule and rankings tabs
BarWidget.qml    panel UI lives here (single source of truth)
Field.qml         Phase 4
Football.qml      theme-colored off-day icon
LogoBadge.qml     neutral plate behind every team logo
ScheduleView.qml  Phase 6 scroll view
ScheduleRow.qml   Phase 6 game row
RankingsView.qml  Phase 7 poll view and selector
RankingRow.qml    Phase 7 ranked team row
ViewTabs.qml      Scoreboard / schedule / rankings / settings tab bar
scoreboard.js     Phase 1 normalizer
schedule.js       Phase 6 schedule normalizer
rankings.js       Phase 7 rankings normalizer
tests/            Node tests + headless QML smokes
fixtures/         trimmed scoreboard, schedule, and rankings samples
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
- The pill stays visible so it can open the team picker. It adds `away - home` when a followed team has a game.
- `omarchy plugin validate` passes.
- Symlink install, enabled on the right side.

Done. The pill is the football until a team with a game today is followed.

### Phase 3 — Scoreboard panel

- Opening the panel with no saved teams asks which teams to follow.
- Choosing a team writes `teamIds` and shows today's game: logos, scores, quarter, clock, down and distance, timeout marks, team colors.
- Pregame shows the kickoff. Final shows the final score and the word Final. No game today stays an empty state.
- The panel UI lives inline in `BarWidget.qml` (single source of truth). There is no separate `Panel.qml`.

The team question and the game view are in the running widget. A click opens the popup. A look at the open panel on screen is still owed: the session was locked and the display was off.

### Phase 4 — Field position

- `Field.qml` under the scoreboard. First pass done: green turf with alternating
  mowing stripes, home and away end zones in team colors, small goalposts, and
  the standard markers `<10 <20 <30 <40 50 40> 30> 20> 10>`.
- Still owed: the football marker using the Phase 1 mapping, red-zone shading
  when `isRedZone` is true, and holding the last yard line when `down` is null.

Done when the marker sits on a yard line we have already verified, and it moves when a new fixture says so.

### Phase 5 — Edges

- Overtime label when `period` is greater than 4.
- Final score remains until local midnight, then the widget hides.
- Fetch errors keep the last state.
- Spacing, team colors, and a short move on the yard marker.

Done when that list has been tried against fixtures or a live game.

### Phase 6 — Team schedule tab

- A `Schedule` button in the bar and standalone panels opens the tab.
- One `Process` fetches `schedule.js:scheduleUrl(teamId)` and normalizes the payload into a dated list of games.
- `ScheduleView.qml` uses the panel's `Flickable` as the scroll view. Results come first with `W`/`L` scores; upcoming games follow with the first marked `Next`. It scrolls the parent `Flickable` to that first upcoming game on visibility and data changes. Each row shows both teams' logos, the local kickoff date/time, `vs`/`at` opponent, venue, and rank. Synthesized bye rows show `BYE WEEK`, the team logo, and the Saturday date (no kickoff time) instead.
- With several followed teams, a selector reloads the chosen team's schedule. Changing teams mid-fetch discards the stale response. Fetch errors keep the last list and offer `Try again`.
- Both panel variants wire the same view, props, and signals.

Done when `scripts/check.sh` passes, including the headless `ScheduleSmoke` that instantiates the real `ScheduleView` and `ScheduleRow`. A visual pass in the live shell is still owed.

### Phase 7 — Rankings tab

- A third tab opens ESPN's current polls and fetches the rankings feed once per open.
- `rankings.js` normalizes all polls into dated lists with rank, trend, points, and team identity; it also builds one combined list of ranked teams with each team's placements.
- `RankingsView.qml` shows buttons for the combined view and every poll, the update date below the list, loading and failure states with a retry, and the rows. `RankingRow.qml` renders one team.
- The combined view leads with ESPN's major polls, so a Division II number one does not outrank an AP number one.
- Both panel variants wire the same store, view, and signals. Selecting a poll only changes the visible list; it does not refetch.
- Node tests cover normalization, the combined view, helpers, and broken payloads. `TabsSmoke` covers the third tab; `RankingsSmoke` instantiates the real view and row.

Done when `scripts/check.sh` passes. A visual pass in the live shell is still owed.

## Out of scope

- Any sport other than college football.
- Fetching every followed team's schedule at once. The tab loads one team at a time.
- Play-by-play text, win probability, and betting.
- Rankings for unranked teams. ESPN publishes poll positions for the top 25 of each poll only.
- A fullscreen overlay or a second plugin kind.
- Logo files on disk. The panel loads the ESPN logo URL.

## Working agreement

Say which phase to start. A session stays inside that phase. If a change starts pulling in the next one, stop and leave it for the next pass.
