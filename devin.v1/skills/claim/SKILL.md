---
name: claim
description: "Claim a board task (acts as a lock)"
argument-hint: "<task-id> [--take]"
---
*Devin delegation: when this skill names a helper agent (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), run it as a fresh helper session — the agent profiles live in the plugin's `agents/` folder (find the plugin root via `cat .hackathon/.plugin-root`, or installed under your Devin plugins directory). On a cloud Devin session, spawn one with `devin_session_create` (or `run_subagent`) with that profile's text plus the brief below; on Devin CLI/Desktop the plugin subagents load directly.*

Run `hk claim $ARGUMENTS`.
- CLAIMED / ALREADY YOURS / TOOK-OVER: the row's ref is the task card (`files: ...; done: ...`). Read `.hackathon/MAP.md` and only the card's files (and its deps' cards), then start. Autonomous mode or a night shift, or an earlier `FRESH CONTEXT` notice told you to: don't build it yourself; give it to the `builder` agent (id, card, demo path, contracts) and do the handoff from its report; STUCK goes to `deep`. Stay in your owned directory; before touching a shared file (package.json, schema, env) run `hk log "CLAIM-FILE <path>"`.
- `ROUTE: <id> -> opus|sonnet|haiku: <why>`: routing by impact. Start the `builder` agent with that `model:`; for Opus add the quality bar to its brief (every state, the real copy, the edge cases a judge hits), for a lean brief give it only the card and its files. `hk route explain <id>` says why.
- ROUTE: / BUDGET: lines: the task's size (set with `hk add <id> --size s|m|h` or `hk size`) suggests the cheapest fit: s = a Haiku-class agent, m = the default, h = the `deep` agent. A budget (`hk budget <id> 200k`) caps output tokens for the task; you get a warning at the next prompt once you pass it, so cut scope (`/hackathon-devin:cut`) or ask the human to raise it.
- COLLISION: the card's files overlap a task someone else is doing; nothing was claimed. `hk next` finds a free task; or ask the owner (`hk log "ASK @owner: ..."`). With collision=warn it is only a warning.
- TAKEN / LOST RACE: `hk sync` and pick another open task whose contract you can code against; don't wait.
- TAKEN ... STALE: the owner has been inactive for a while. Ask the human before taking it over with `--take`.
- FEATURE STOP: the clock is past `freeze_at`; only `fix-*` tasks for a RED demo are claimed. Don't ask for a new feature. If the demo is RED and the failing step is on your side, `hk add fix-<what> "files: ...; do: fix <step>"` and claim that; otherwise polish, README, demo video, submission.
- OFFLINE: the claim was NOT made. Tell the human; don't start the task as if it were yours.
