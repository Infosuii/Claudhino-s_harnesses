---
name: kickoff
description: "Ideas and a lean plan for this hackathon, thought through on Opus by the planner agent (or just the plan, when idea generation is off). You choose the idea; nothing gets built here. Input: [extra brief, or your pick from the shortlist]"
---
*Codex: this is the harness's `/hackathon:kickoff` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Input: $ARGUMENTS
The thinking runs on Opus in the `planner` and `judge` agents, each in a fresh context; this session keeps its own model (switching it would write the whole context to the cache again, and again on the way back). Don't generate ideas or write the plan yourself: pass the agents what they need and relay their results.
First run `hk config get ideation`, `hk lessons` and `hk playbook` (the shipped winning playbook).
- `off` (the team brings its own idea): skip Phase 1. The idea is the input, else the one-line pitch or brief in PLAN.md; if there's none, ask the human for it in plain text and stop. Then do Phase 2 with that idea (write it to IDEAS.md as the chosen idea).
- `on` (default): if `.hackathon/IDEAS.md` already has a scored shortlist and the input names one of those ideas (a number, a name, or a combination), skip to Phase 2. Otherwise do Phase 1.

Phase 1 - ideas (stop at the end):
1. Give the `planner` agent: phase `ideas`, the input as extra brief, and the `hk lessons` and `hk playbook` output. If it replies `NEED-INFO`, suggest `/hackathon:setup` or ask the human its questions (at most 3) in plain text, and stop.
2. Score: give its shortlist to the `judge` agent (weighted criteria, feasibility for this team in the hours left, go/no-go, demo moment).
3. Add the judge's scores to the shortlist in `.hackathon/IDEAS.md`. Show the top 3 in one compact table: one-line pitch, weighted score, demo moment, biggest risk, what you'd fake. Then STOP and ask the human, in plain text (not AskUserQuestion), to choose by replying `/hackathon:kickoff <number, name or combination>`. Never pick for them, even in autonomous mode.

Phase 2 - lean plan (the human has named the idea):
4. Give the `planner` agent: phase `plan`, the idea exactly as the human named it, the team (from the Event section) and the `hk lessons` and `hk playbook` output. It fills the "## Plan" section of `.hackathon/PLAN.md` (pitch, demo path, stack chosen once, Owners, the UI owner, contracts, scaffold command, mocks, dev command, milestones on the clock, Cut list) and marks the chosen idea in IDEAS.md.
5. Add the first board tasks, which run in parallel, with the scaffold command from PLAN.md: `hk add t0-scaffold "files: (generated); do: <scaffold command>, check + smoke scripts, deploy hello-world; done: demo-check green"`; with a team, `hk add t0-contracts "files: contracts/; do: the shared ids, schemas, API shapes and a fixture per demo step; done: committed and pushed before anyone builds against them"`; and if the demo has a UI, `hk add t1-design "do: /hackathon:design (UI owner); done: .hackathon/DESIGN.md LOCKED"`. Every later task goes `--after t0-contracts`, and every screen task also `--after t1-design`.
6. Commit (`git add .hackathon/PLAN.md .hackathon/IDEAS.md && git commit -m "plan: <idea>"`), push if there's an upstream. Report in at most 5 lines: the pitch, the demo path, and "next: hk claim t0-scaffold; UI owner: /hackathon:design; then /hackathon:slice".
