---
name: pivot
description: "Switch to a runner-up idea from IDEAS.md and re-plan the time left, thought through on Opus by the planner agent"
argument-hint: "[your pick]"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

Input: $ARGUMENTS
The thinking runs on Opus in the `planner` agent; this session keeps its own model. Don't re-plan yourself.
1. If IDEAS.md has no runners-up (idea generation was off), ask the human for the new idea in plain text and skip to step 2. No pick in the input: give the `planner` phase `pivot-options`, show the human its reply, then STOP and ask them to reply `/hackathon-devin:pivot <pick>`. Never pick for them.
2. With a pick: give the `planner` phase `pivot`, the pick exactly as the human named it, and the `hk lessons` output. It rewrites PLAN.md's Plan section. Run the board commands it returns (`hk decide "PIVOT to <idea>: <why>"`, `hk release`, `hk add`), commit. Report in at most 5 lines.
