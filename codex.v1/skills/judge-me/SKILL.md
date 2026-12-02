---
name: judge-me
description: "Score the project as it stands, the way a real judge would, against this event's criteria (a fresh judge agent on Opus; it never edits code) Input: [extra context for the judge, e.g. the slot length]"
---
*Codex: this is the harness's `/hackathon:judge-me` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Context: $ARGUMENTS
Report only: nothing here edits code, PLAN.md or DESIGN.md.
1. Criteria: `.hackathon/INTAKE.md`'s Judging criteria with their weights (a weight marked `(guess)` is ours), else PLAN.md's "Judging criteria (weights)". If neither lists any, use the generic set and say so in the report: problem/impact 25, originality 20, technical execution 20, sponsor use 15, demo/pitch 20.
2. Gather only what a real judge sees: the project `README.md`, PLAN.md's One-line pitch and Demo path, the output of `hk sponsor-check`, and the screenshots in `.audit/` (list the image files; if there are none, the report says to run the Hack Design audit: `npm --prefix .design run audit -- <url>`). If `.design/docs/UNSLOP.md` exists, pass its path too, for visual quality.
   Also run `hk go event`: if it names a JUDGES.md (who judges this event and what they reward), pass its path as well; the judge tailors its scoring to those judges and says so in one line.
3. Give the `judge` agent mode judge-me with exactly that material (paths, not source code) and the criteria from step 1. It must not open source files or run the app.
4. Show its report as it is (at most 25 lines). Then log one line: `hk log "JUDGE-ME <score>/5: <its one-sentence what-this-is>; top gap: <gap 1>"` (skip if there's no team board).
