---
name: off
description: "Turn the harness plugin off for this project (Claude goes back to normal here; the board is kept)"
---
*Codex: this is the harness's `/hackathon:off` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Run `hk off` and relay its instruction: `/reload-plugins` (or a new session) makes it take effect; `/plugin enable hackathon@claudhino` turns it back on. One line on what stays: the board, PLAN.md and history in `.hackathon/`.
