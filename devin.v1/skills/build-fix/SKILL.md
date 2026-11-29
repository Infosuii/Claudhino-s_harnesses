---
name: build-fix
description: "Get a broken build or typecheck passing with minimal changes (delegates to the build-fixer agent)"
argument-hint: "[error text or the command that fails]"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

1. Reproduce: run the failing command ($ARGUMENTS, else `npm run check`, else `npm run build`) with `2>&1 | tail -40`.
2. Give the error output and the command to the `build-fixer` agent. It fixes errors only: no refactors, no config loosening, no deleted code.
3. Re-run the command. Report in at most 3 lines: what was wrong, what changed (path:line), and PASS/FAIL. Still failing after the agent's attempt: hand it to the `deep` agent with a brief, or log `hk log "BLOCKED build: <first error>"` and tell the human.
