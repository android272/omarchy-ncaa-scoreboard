# NCAA Scoreboard

Omarchy top-bar plugin for one college football team. Ohio State (ESPN id 194) is the default. The bar shows a short score, and a click opens a scoreboard panel.

The bar shows a football and the score as away-home, for example `13 - 21`. Later phases are in [PLAN.md](PLAN.md).

```bash
scripts/check.sh

node scripts/print-state.js
node scripts/print-state.js --team 194
node scripts/print-state.js --fixture fixtures/live.json
```
