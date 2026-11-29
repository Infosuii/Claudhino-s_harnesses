---
name: build-fix
description: "Get a broken build or typecheck passing with minimal changes (delegates to the build-fixer agent) Input: [error text or the command that fails]"
---
*Codex: this is the harness's `/hackathon:build-fix` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. Reproduce: run the failing command ($ARGUMENTS, else `npm run check`, else `npm run build`) with `2>&1 | tail -40`.
2. Give the error output and the command to the `build-fixer` agent. It fixes errors only: no refactors, no config loosening, no deleted code.
3. Re-run the command. Report in at most 3 lines: what was wrong, what changed (path:line), and PASS/FAIL. Still failing after the agent's attempt: hand it to the `deep` agent with a brief, or log `hk log "BLOCKED build: <first error>"` and tell the human.
