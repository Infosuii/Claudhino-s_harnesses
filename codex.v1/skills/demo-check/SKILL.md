---
name: demo-check
description: "Walk the demo path in a real browser and log DEMO GREEN or DEMO RED for the team Input: [url]  (default: Live URL in PLAN.md)"
---
*Codex: this is the harness's `/hackathon:demo-check` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. URL: $ARGUMENTS, else the Live URL in `.hackathon/PLAN.md`. If neither loads, say so and stop.
2. Fast path first: if `.hackathon/demo-steps.md` exists, run `hk smoke <url>` (under 30 seconds; it plays the steps, checks the demo's APIs and logs DEMO GREEN or DEMO RED itself). GREEN: report it in one line and stop here. RED, or no steps file: go on with step 3 (for a RED, start at the step it names).
3. With Playwright, walk every step of the PLAN.md demo path exactly as a judge would. Don't fix anything yet.
4. All steps work: `hk demo green "<url>"`. Any step fails: `hk demo red "step <n> <what broke> at <url>"` (one line, the first failure only).
5. Report in at most 3 lines. RED and the failing step is yours: fix it next (after the feature stop, as a `fix-<what>` task: that is the only kind `hk claim` accepts then); otherwise leave it to its owner (they're notified).
