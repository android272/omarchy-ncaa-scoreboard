# NCAA Scoreboard

The bar shows a flat, theme-colored football. Once today's game starts, it adds the score as away-home, for example `13 - 21`. On an off day, such as Wednesday, it stays just the football even when the feed offers an upcoming or finished game. Click the football to choose teams.

The panel has **Scoreboard**, **Schedule**, **Rankings**, and **Settings** tabs you can switch between in either direction. They stay pinned at the top while the views scroll, and the panel reopens on the tab you last used. For a quick look at the panel without waiting for a real game, search for `test` in **Settings** and follow **Test Team**: the scoreboard draws a random live game and changes the teams, score, clock, and situation every 30 seconds. This hidden team never calls the scoreboard feed, so it works offline; its Schedule tab stays empty. The **Schedule** tab is a scroll view of this season's games. It groups results (with `W`/`L` scores) above upcoming games, highlights the next one, and opens already scrolled to that next game. It shows both teams' logos, kickoff dates/times, opponents, venues, and ESPN's `curatedRank` as `#1`–`#25`; unranked teams get no number. The team selector uses the same logos. Bye weeks are kept as `BYE WEEK` rows too, with the Saturday date in the date column so a week with no game is not silently dropped and you can plan the weekend. If more than one team is followed, a row of team buttons picks whose schedule to show. The **Rankings** tab fetches ESPN's current polls (CFP, AP, Coaches, FCS, and the two AFCA division polls). It opens on a combined list of every ranked team with its position in each poll, and buttons switch to any single poll's top 25 with logo, rank, points, and movement. The selector buttons stay visible while only the team list scrolls, and the update date sits in a fixed footer below it. Teams you follow are highlighted in the list. In the scoreboard, a ranked team shows `#n` in the top corner of its box, and each team's overall record sits in the outer top corner — top right for the left team, top left for the right team — as `(9 - 1)`. The **Settings** tab combines the team picker (search, follow, remove) with an `Unranked:` button that cycles what an unranked team shows there: `#` (the default, faint), `RV`, `—`, or nothing. It can also clear the followed teams. Later phases are in [PLAN.md](PLAN.md).

```bash
scripts/check.sh

node scripts/print-state.js
node scripts/print-state.js --team 194
node scripts/print-state.js --fixture fixtures/live.json
```
