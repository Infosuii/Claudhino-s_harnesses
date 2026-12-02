---
name: demo-guard
description: "Before a rehearsal or the pitch: is the live demo safe from the venue wifi, a dead key and a missing page? Checks, fixes what's safe, says what to switch to (hk demo-guard) Input: [url]  (default: the Live URL in PLAN.md, else its local URL)"
---
*Codex: this is the harness's `/hackathon:demo-guard` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Context: $ARGUMENTS
Keys and wifi have cost us a demo before (Oxford: a free-tier key died in the final checks). This makes sure plan B exists and looks identical.

1. Run `hk demo-guard $ARGUMENTS`. It prints five numbered checks (app, health, keys, replay, video), each PASS or FAIL with a `fix:` line, and logs `DEMO-GUARD` for the team.
2. Fix what is safe to fix, then run it again (at most twice):
   - **health** says `/api/health is missing`: `hk kit add health`, then restart the dev server.
   - **replay** says nothing is recorded: stop the dev server, start it with `DEMO_RECORD=1` (for example `DEMO_RECORD=1 npm run dev`), click through PLAN.md's Demo path once in the browser (or with `hk demo-video` if `.hackathon/demo-steps.md` exists), then restart it normally. Use demo data only.
   - **video** says there's no backup video: run `/hackathon:demo-video`.
   - Never fix **keys** yourself: show `hk env` to the human (it says where to get each key). Never print a key's value.
   - An **app** FAIL (a page 404s, or nothing answers) is a bug: hand it to the owner of that route, or fix it if it's yours.
3. Tell the human in at most 5 lines:
   - Safe to present: yes or no, and the first FAIL if no.
   - What you fixed.
   - If the wifi dies mid-pitch: on a laptop running the app, restart it with `DEMO_REPLAY=1 npm run dev` (same screens, recorded sponsor answers, no network); otherwise play `.hackathon/demo/demo.mp4`.
   - Which keys are missing or refused (names only), from `hk env`.
