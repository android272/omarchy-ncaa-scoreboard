# NCAA Scoreboard

The bar shows a football and, once you follow a team that has a game today, the score as away-home, for example `13 - 21`. Click the football to choose teams. Later phases are in [PLAN.md](PLAN.md).

```bash
scripts/check.sh

node scripts/print-state.js
node scripts/print-state.js --team 194
node scripts/print-state.js --fixture fixtures/live.json
```
