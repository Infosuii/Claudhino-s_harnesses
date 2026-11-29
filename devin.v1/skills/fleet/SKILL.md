---
name: fleet
description: "Run several builders at once, each in its own git worktree (fleet mode, for teams whose usage isn't the limit)"
argument-hint: "[status | sweep | <task ids to start>]"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

Input: $ARGUMENTS
Fleet needs a human to switch it on first (`hk fleet on 3` in their own terminal, or `hk config profile max`). `hk fleet status` shows whether it's on and which worktrees run; if it's off, say how to turn it on and stop.
- **Empty or `status`**: show `hk fleet status` and the next step from the fleet rules in one line each.
- **`sweep`**: show `hk fleet sweep`; run `hk fleet sweep --apply` only if the human agrees.
- **Task ids** (or none given and slots are free): for each id, in order, until the slots run out:
  1. `hk claim <id>` if it isn't yours. Skip any task whose deps aren't done or whose card's `files:` overlap a task already running, and say why in one line.
  2. `hk fleet start <id>`.
  3. Start a `builder` agent in the background (pass `model: opus` when `hk config get usage` says max) with: the task id, its card, PLAN.md's demo path, the contracts it codes against, the worktree path and its dev port, and "edit, run checks and commit only inside that worktree, dev server on that port; don't push or run hk done".
- As each builder reports: DONE goes to a fresh `critic` on `git diff HEAD...fleet/<id>` (findings in `.hackathon/notes/review-<id>.md`), then `hk fleet verdict <id> approve|changes <file>`. Approved: `hk fleet merge <id>`, then /hackathon-devin:handoff <id> <path:line>. Changes: a builder goes back into the same worktree with the findings. STUCK: `deep` with the builder's brief, or `hk fleet drop <id>` and `hk release <id>`.
- A worktree that needs more than the linked `node_modules` (Windows, codegen, seeds): write `.hackathon/fleet-setup.sh`, commit it, then `hk fleet setup <id>`. Leftovers from an earlier session: `hk fleet sweep`, then `--apply` for the ones holding no work.
- Agent teams on (`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`): spawn each builder as a teammate named after its task instead of a background subagent, still one worktree each.
- Report in at most 6 lines: what's running where, what merged, what's waiting on a review or a human.
