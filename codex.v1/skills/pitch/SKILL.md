---
name: pitch
description: "Generate the tagline, pitch and submission text from PLAN.md"
---
*Codex: this is the harness's `/hackathon:pitch` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

From `.hackathon/PLAN.md`, `.hackathon/RESEARCH.md` (if any: speak to these judges and name the sponsor tech you used), `.hackathon/state/LOG.md`, `git log --oneline` and `.hackathon/MAP.md` (don't read source files), write: a 10-word tagline, a 60-second pitch (problem, solution, demo moment, why now), and a Devpost-style description under 250 words. Concrete claims only; nothing listed as `FAKE:` may be claimed as real. No filler.
