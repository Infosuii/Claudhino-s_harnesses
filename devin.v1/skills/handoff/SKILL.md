---
name: handoff
description: "Finish a task: verify, push the code, mark it done, tell the team in one line"
argument-hint: "<task-id> <path:line of what to look at>"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

0. Run `hk orch`. If it names a teammate (not you), the team has an orchestrator: commit on your branch `task/<id>`, run `/hackathon-devin:verify`, `git push -u origin task/<id>`, then `hk submit $ARGUMENTS task/<id>` and stop here: the orchestrator reviews and merges, then marks it done. Otherwise:
1. Commit, then `/hackathon-devin:verify` (quick) and smoke-test the demo path. Verify records its verdict with `hk verify-mark pass|fail`; with `hk config get handoff_gate` = `on`, `hk done` refuses without a PASS for the current commit (any new commit or edit after the verify needs a fresh one).
2. Reviewer: if `hk config get reviewer` prints `on` and either `hk config get usage` prints `max` or `hk clock --minutes` is at most `hk config get polish_at`, give the `reviewer` agent the diff of this task (`git diff @{u}...HEAD`, or the task's commits) and fix every FAIL first. Skip it for a task that came in through `hk fleet merge`: its critic already reviewed it.
3. Publish the code: `git pull --rebase --autostash && git push`. If the pre-push check fails, fix it; don't bypass it. Teammates can't use unpushed work.
4. If the rebase or any fix moved HEAD, run `/hackathon-devin:verify` again so the PASS covers the pushed commit. Then `hk done $ARGUMENTS`. On `GATE:` fix what verify reported and re-verify; never add `--no-gate` unless the human says so (it logs GATE-SKIPPED). Teammates whose tasks depend on it are notified automatically. NOT PUSHED: tell the human (offline); `hk sync` retries later.
5. If someone else is unblocked: `hk log "UNBLOCKS @name: <what>"`. Need an answer: `hk log "ASK @name: <one question>"`. A settled design choice: `hk decide "<one line>"`. Something the next agent would trip over (a gotcha, an env var, a dead end): `hk remember "<one line>"`. Telegraphic, pointers (path:line), never code or logs.
6. If you deployed: `/hackathon-devin:demo-check`.
7. Context: if a `FRESH CONTEXT` notice arrived after `hk done`, do exactly what it says. Otherwise (`CONTEXT OK`, or no notice) carry on in this session; don't suggest a new session.
