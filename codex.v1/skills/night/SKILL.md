---
name: night
description: "Plan a night shift - agents build, critique each other's work and merge toward a goal while the team is away Input: <the goal, e.g. \"build v5: offline mode and the leaderboard\">"
---
*Codex: this is the harness's `/hackathon:night` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Goal from the human: $ARGUMENTS
You plan the shift; the human starts it. Planning quality decides how the night goes, so the plan is drafted on Opus by the `planner` agent; this session keeps its own model (don't suggest /model opus: a switch writes the whole context to the cache again).
1. Read `.hackathon/PLAN.md`, the board (`hk board`), the last 30 LOG lines, and the repo layout (ask `scout` for anything you need from the code). If the goal is vague, ask the human at most 3 short questions; otherwise state your assumptions.
2. Give the `planner` agent: phase `night`, the goal, your assumptions and the human's answers, the `hk lessons` output, and the section spec below. It writes `.hackathon/NIGHT.md` with exactly these sections:
   - `## Goal`: 1-3 lines.
   - `## Done when`: 3-8 checkbox items (`- [ ] ...`), each verifiable by a command, a test, or a concrete demo step ("`npm test` passes", "POST /api/scores returns 201 and the leaderboard shows it", "works offline: reload with the network off shows cached scores"). This list is the contract: agents stop when it passes.
   - `## Out of scope`: what not to touch tonight.
   - `## Constraints`: stack decisions, files or contracts not to change, external services allowed (no new paid services or secrets unless the human set them up).
   - `## Tasks`: 4-12 lines `- <id>: <what, in which files> [after a,b]`, each small enough to build and review in one go (under ~300 changed lines), as independent as possible so 2-3 agents can work in parallel, ordered so contracts/schema come first. No owners: agents claim them.
3. Show the planner's plan to the human in under 25 lines and adjust what they ask for (small edits yourself; a rethink goes back to the `planner`). Commit `.hackathon/NIGHT.md` and push.
4. Tell them how to start it, in their own terminal (an agent can't start it):
   `.hackathon/bin/hk night start --until 07:00 --budget 30`
   - `--until`: a time or a duration (default 8h). `--budget`: US dollars for the whole team (from the status lines), optional.
   - Every teammate who wants their agent to join leaves Claude Code running in this project (plugged in, sleep off: `caffeinate -is claude` on macOS), or runs it in a container/VM. With nobody else up, one agent reviews its own work through a fresh critic agent.
   - In the morning: `hk night report`. Stop early: `hk night stop`.
