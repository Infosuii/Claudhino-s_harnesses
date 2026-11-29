---
name: cost
description: "Usage so far - this clone by model, and the team"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

Run `hk cost` and `hk cost --team` and report in at most 4 lines. If a budget is set (`hk config get budget_usd` is above 0), say how much is left. If usage looks high, suggest the cheapest fix: `context compaction` at the next milestone, `scout` for lookups, `a new session` between unrelated tasks.
