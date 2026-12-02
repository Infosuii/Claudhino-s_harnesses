---
name: demo-check
description: "Walk the demo path in a real browser and log DEMO GREEN or DEMO RED for the team"
argument-hint: "[url]  (default: Live URL in PLAN.md)"
---
1. URL: $ARGUMENTS, else the Live URL in `.hackathon/PLAN.md`. If neither loads, say so and stop.
2. Fast path first: if `.hackathon/demo-steps.md` exists, run `hk smoke <url>` (under 30 seconds; it plays the steps, checks the demo's APIs and logs DEMO GREEN or DEMO RED itself). GREEN: report it in one line and stop here. RED, or no steps file: go on with step 3 (for a RED, start at the step it names).
3. With Playwright, walk every step of the PLAN.md demo path exactly as a judge would. Don't fix anything yet.
4. All steps work: `hk demo green "<url>"`. Any step fails: `hk demo red "step <n> <what broke> at <url>"` (one line, the first failure only).
5. Report in at most 3 lines. RED and the failing step is yours: fix it next (after the feature stop, as a `fix-<what>` task: that is the only kind `hk claim` accepts then); otherwise leave it to its owner (they're notified).
