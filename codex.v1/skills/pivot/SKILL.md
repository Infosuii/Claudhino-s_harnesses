---
name: pivot
description: "Switch to a runner-up idea from IDEAS.md and re-plan the time left, thought through on Opus by the planner agent Input: [your pick]"
---
*Codex: this is the harness's `/hackathon:pivot` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Input: $ARGUMENTS
The thinking runs on Opus in the `planner` agent; this session keeps its own model. Don't re-plan yourself.
1. If IDEAS.md has no runners-up (idea generation was off), ask the human for the new idea in plain text and skip to step 2. No pick in the input: give the `planner` phase `pivot-options`, show the human its reply, then STOP and ask them to reply `/hackathon:pivot <pick>`. Never pick for them.
2. With a pick: give the `planner` phase `pivot`, the pick exactly as the human named it, and the `hk lessons` output. It rewrites PLAN.md's Plan section. Run the board commands it returns (`hk decide "PIVOT to <idea>: <why>"`, `hk release`, `hk add`), commit. Report in at most 5 lines.
