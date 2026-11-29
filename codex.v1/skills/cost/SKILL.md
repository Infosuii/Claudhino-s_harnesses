---
name: cost
description: "Usage so far - this clone by model, and the team"
---
*Codex: this is the harness's `/hackathon:cost` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Run `hk cost` and `hk cost --team` and report in at most 4 lines. If a budget is set (`hk config get budget_usd` is above 0), say how much is left. If usage looks high, run `hk cost --why` (it reads Claude Code's session logs, so it costs no tokens) and pass on its first one or two suggestions as they are; the usual one is the context: `/compact` now, and `hk config set context_cap=200k` so sessions compact by themselves.
