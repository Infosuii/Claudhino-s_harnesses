---
name: kickoff
description: "Ideas and a lean plan for this hackathon, thought through on Opus by the planner agent (or just the plan, when idea generation is off). You choose the idea; nothing gets built here."
argument-hint: "[extra brief, or your pick from the shortlist]"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

Input: $ARGUMENTS
The thinking runs on Opus in the `planner` and `judge` agents, each in a fresh context; this session keeps its own model (switching it would write the whole context to the cache again, and again on the way back). Don't generate ideas or write the plan yourself: pass the agents what they need and relay their results.
First run `hk config get ideation`, `hk lessons` and `hk playbook` (the shipped winning playbook).
- `off` (the team brings its own idea): skip Phase 1. The idea is the input, else the one-line pitch or brief in PLAN.md; if there's none, ask the human for it in plain text and stop. Then do Phase 2 with that idea (write it to IDEAS.md as the chosen idea).
- `on` (default): if `.hackathon/IDEAS.md` already has a scored shortlist and the input names one of those ideas (a number, a name, or a combination), skip to Phase 2. Otherwise do Phase 1.

Phase 1 - ideas (stop at the end):
1. Give the `planner` agent: phase `ideas`, the input as extra brief, and the `hk lessons` and `hk playbook` output. If it replies `NEED-INFO`, suggest `/hackathon-devin:setup` or ask the human its questions (at most 3) in plain text, and stop.
2. Score: give its shortlist to the `judge` agent (weighted criteria, feasibility for this team in the hours left, go/no-go, demo moment).
3. Add the judge's scores to the shortlist in `.hackathon/IDEAS.md`. Show the top 3 in one compact table: one-line pitch, weighted score, demo moment, biggest risk, what you'd fake. Then STOP and ask the human, in plain text (not the interactive question (user_question) options), to choose by replying `/hackathon-devin:kickoff <number, name or combination>`. Never pick for them, even in autonomous mode.

Phase 2 - lean plan (the human has named the idea):
4. Give the `planner` agent: phase `plan`, the idea exactly as the human named it, the team (from the Event section) and the `hk lessons` and `hk playbook` output. It fills the "## Plan" section of `.hackathon/PLAN.md` (pitch, demo path, stack chosen once, Owners, the UI owner, contracts, scaffold command, mocks, dev command, milestones on the clock, Cut list) and marks the chosen idea in IDEAS.md.
5. Preflight, now and not at the first deploy (Oxford FinHack lost its live agent at the end to a free-tier key: 15 requests a minute, then a 402): run `hk preflight model`. It fires a burst of 20 one-token requests at the project's model key (environment, `.env.local`, `.env`; `--provider`/`--model` to match PLAN.md's Stack). `MODEL OK`, or `MODEL SKIP` when the demo calls no model: go on. Any other line (`RATE LIMIT`, `BILLING`, `KEY`, `NOT FOUND`): show it to the human as it is, `hk log "BLOCKED preflight: <the line>"` with a team, and make its fix the first item of your report; nobody builds the live model path on that key until `hk preflight model` says OK (scripted turns marked `FAKE:` are the fallback).
6. Add the first board tasks, which run in parallel, with the scaffold command from PLAN.md: `hk add t0-scaffold "files: (generated); do: <scaffold command>, check + smoke scripts, deploy hello-world; done: demo-check green"`; with a team, `hk add t0-contracts "files: contracts/; do: the shared ids, schemas, API shapes and a fixture per demo step; done: committed and pushed before anyone builds against them"`; and if the demo has a UI, `hk add t1-design "do: /hackathon-devin:design (UI owner); done: .hackathon/DESIGN.md LOCKED"`. Every later task goes `--after t0-contracts`, and every screen task also `--after t1-design`.
7. Commit (`git add .hackathon/PLAN.md .hackathon/IDEAS.md && git commit -m "plan: <idea>"`), push if there's an upstream. Report in at most 5 lines: the pitch, the demo path, and "next: hk claim t0-scaffold; UI owner: /hackathon-devin:design; then /hackathon-devin:slice".
