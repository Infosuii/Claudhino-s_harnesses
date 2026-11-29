---
name: sync
description: "Refresh the team board and pull teammates' code (cheap)"
---
*Codex: this is the harness's `/hackathon:sync` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. `hk sync`. It only touches the board branch, never your code.
2. Pull code: `git pull --rebase --autostash`. On a conflict, resolve it keeping both sides' intent, then `git rebase --continue`. No upstream: skip.
3. Summarise in at most 3 lines only what affects your current task: URGENT FOR YOU lines first, then changed contracts, STALE tasks you could take, DONE you depend on. Don't read other files unless needed.
