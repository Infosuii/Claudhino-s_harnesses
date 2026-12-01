# Claudhino's harnesses

[![harness tests](https://github.com/CriticalRegion/Claudhino-s_harnesses/actions/workflows/harness-tests.yml/badge.svg)](https://github.com/CriticalRegion/Claudhino-s_harnesses/actions/workflows/harness-tests.yml)

Claude Code harnesses: drop-in project configs (rules, hooks, agents, slash commands, MCP servers) tuned for a specific kind of work. Each harness lives in its own folder and is self-contained.

## Current: [`hackathon-team-v5`](hackathon-team-v5/) (Claude Code plugin)

A Claude Code plugin for hackathon teams of 1-4 people, each running their own agent. It keeps agents on the demo path, watches the clock, and coordinates the team through git, so agents share **events, not conversation**. It's **toggleable per project**: pause it instantly, or turn it off and Claude is normal again.

**What it does**
- **Setup interview per event** (`/hackathon:setup`): the event, deadline, judging criteria and weights, team; a profile (**sprint**, **crunch**, **careful**, **max**, **comms**) and any of ~25 toggles, shared by the whole team through the board.
- **Opus ideation, you pick** (`/hackathon:kickoff`, thought through by the Opus `planner` agent): 8-10 ideas from different angles, web-checked for "already exists", scored by a strict Opus `judge` on the weighted criteria; you choose from the top 3; then a lean plan and the first task. **Switchable**: already have an idea? `hk config set ideation=off` (setup asks) and kickoff just plans yours. `/hackathon:pivot` switches to a runner-up later.
- **Lean builds** (switchable): a fresh context only once a session is big, task cards and a generated code map instead of exploring, smoke checks instead of a browser walk per slice, a flail guard that escalates after two identical failures, capped tool output, and usage per task on every DONE line.
- **Demo-first rules, switchable** to build-it-properly; a **deadline clock** that moves agents into polish and feature freeze; rules injected only when active (never in your CLAUDE.md).
- **Team board on its own git branch**: claims with one winner, dependencies, offline queueing; it never touches your code.
- **Live events**: a teammate's `DONE` on a task you depend on, an `ASK` to you, or a contract change reaches your agent **mid-task** or **wakes it when idle**, as one line. Loop guard, collision guard, stale-claim takeover, contract alerts.
- **Autonomous mode** and **solo mode** (humans switch them on; a kill switch that works offline); a **`deep`** agent hands hard problems to Opus.
- **Night shift** (4.1): give the team's agents a goal and a Done-when checklist (`/hackathon:night`), start it before you sleep (`hk night start --until 07:00 --budget 30`), and they build on branches, **critique each other's work** (a fresh `critic` agent, numbered MUST/SHOULD findings, capped rounds), merge only what's approved, and run strict goal checks until the checklist passes, time or money runs out, or they've tried enough. A deterministic morning report (`hk night report`) says what got done, what's merged and what needs you.
- **Guard, monitor, stop check, handoff across `/compact`, status line, security scan**, from the team's hybrid-v1, each a setting (guard and stop check on in the careful profile).
- **Cheap to run** (4.4): the main session stays on Sonnet and never switches model; Opus thinking runs in fresh-context agents (`planner`, `designer`, `judge`, `deep`); unattended runs hand every build to a fresh `builder` agent so the orchestrator's context stays small; context warnings by size, batched idle wake-ups.
- **Unlimited usage** (4.6): a **max** profile drops every money-only cap and keeps safety and coordination; **fleet** mode lets each person's agent run several builders at once, each in its own git worktree, reviewed by a fresh critic before it merges (`hk fleet`, `/hackathon:fleet`); a **comms** profile keeps only the board and live events for teams with their own workflow; **team memory** (`hk remember`) shares what one agent learned with every agent on every machine.
- **Discord feed** (one forum post per hackathon, under each person's name), **usage log** by model and per teammate, **research** before and **postmortem lessons** after every event.
- **A dashboard** (5.0, `hk ui`), opened by itself when a session starts, where you can also **prompt your agent** and see its replies: a local page with the time left, what needs you, the whole board with buttons, the team and the feed, live; it reads the harness's own files and runs `hk`, so it costs no tokens. `hk ui --app` gives it a window of its own.
- **Usage, measured** (5.0): `hk cost --why` reads Claude Code's own logs and says where a project's usage went (in this team's past events, over 80% was re-reading one ever-growing session). `hk config set context_cap=200k` has Claude Code compact by itself, and past 150k tokens the person is told directly.
- **Three hosts, one board** (5.0): Claude Code (this plugin), [Devin](devin.v1/) and [Codex / ChatGPT](codex.v1/) run the same engine and coordinate on the same branch; the board is also an MCP server (`hk mcp`) for any other agent. Engine versions are shown beside each teammate, and skew is said.
- **Runs on** Linux, macOS and Windows (Git Bash). 1,340 end-to-end tests in CI on all three; setup, kickoff, pause/resume and a plugin-less session checked live in Claude Code.

**Install once per machine**, in Claude Code:
```
/plugin marketplace add CriticalRegion/Claudhino-s_harnesses
/plugin install hackathon@claudhino
/plugin install hackathon-panel@claudhino   # optional: the panel below
```
**Devin teammates?** [`devin.v1`](devin.v1/) is the same harness packaged as a Devin plugin: `/hackathon-devin:setup` and the same commands as Devin skills, the same board and events — Devin sessions and Claude Code sessions coordinate on the one `hackathon-state` branch, so a team mixing 4 Devins and 4 Claudes shares claims, DONE/ASK events, decisions and team memory.

**Codex (ChatGPT) teammates?** [`codex.v1`](codex.v1/): `codex plugin marketplace add CriticalRegion/Claudhino-s_harnesses`, install **Hackathon team harness**, trust its hooks (`/hooks`), then ask for the `setup` skill. Same board, same events; what differs is in its README (not yet run in a live Codex session).

**Rather click than type?** `hk ui` in your terminal opens the dashboard in your browser (any host). [`hackathon-panel`](hackathon-panel/) adds a panel beside the chat: time left and phase, modes, the whole team's board and feed, and buttons for the next step (kickoff, claim, build, hand off, demo check, ship). It reads the board every 5 seconds and costs no tokens; only its slash-command buttons start a model turn. `/hackathon-panel` opens it.
**Every hackathon**, in your project: `/hackathon:setup`, then `/hackathon:kickoff`. Teammates install the plugin and run `/hackathon:setup` (it only asks their name and Discord).

**Set up in one paste** (for a teammate's agent, or if you'd rather not type the commands):

````text
Set up the Claudhino hackathon harness (v4 plugin) for this project.
1. If the /hackathon:setup command isn't available, tell me to run these two commands myself in
   Claude Code and stop:  /plugin marketplace add CriticalRegion/Claudhino-s_harnesses
                          /plugin install hackathon@claudhino
2. Otherwise run /hackathon:setup and follow its interview with me. Ask me every question it asks;
   don't assume answers. Don't turn on autonomous or solo mode.
````

Short docs: [hackathon-team-v5/README.md](hackathon-team-v5/README.md). Full guide (every setting, tuning, troubleshooting, what was tested): [hackathon-team-v5/GUIDE.md](hackathon-team-v5/GUIDE.md).

## Previous: [`hackathon-team-v4`](hackathon-team-v4/) (4.7.1)

The last 4.x release, kept as it shipped and still tested in CI. `/plugin install hackathon@claudhino` installs v5, which reads a 4.x board as it is (a v4 project needs no migration), so there is nothing to keep v4 for unless you want to compare. What changed is in [the v5 guide, section 9c](hackathon-team-v5/GUIDE.md).

## Legacy: [`hackathon-team-v3`](hackathon-team-v3/)

The same harness as files copied into your repo (`install.sh`), at v3.1. Still works and is still tested in CI, but it's always on in a project (no pause/off), has no setup interview, and lacks the guard, monitor and stop check. A v3 project upgrades to v4 with `/hackathon:setup` (it offers to remove the copied files). Docs: [hackathon-team-v3/README.md](hackathon-team-v3/README.md).

## Licence
MIT, see [LICENSE](LICENSE). Parts of v4 and v5 are adapted from ECC (MIT); see [notices](hackathon-team-v5/THIRD_PARTY_NOTICES.md).

## Deprecated

Kept for reference only; they get no fixes. Use v5.

| Folder | Why it's deprecated |
|---|---|
| [`hackathon-team-v2`](hackathon-team-v2/) | Superseded by v3 and v4 (event notifications, macOS/Windows fixes, the plugin). A v2 board upgrades in place: `/hackathon:setup` in the project. |
| [`hackathon-team-v1`](hackathon-team-v1/) | Known bugs: board commands push unfinished code to main and report success when offline, and its `cp -r` install overwrites your README and `.gitignore` ([details](hackathon-team-v2/GUIDE.md#9-changes-from-v1)). |

## Conventions for adding a harness or a variant

- One folder per harness, named `<purpose>-<variant>-v<N>`, e.g. `hackathon-solo-v1`, `hackathon-team-v5`. Plugins are listed in `.claude-plugin/marketplace.json` (marketplace `claudhino`). Don't edit an old version in place when making a breaking change; add a new folder and move the old one to the Deprecated table.
- Each folder contains the files exactly as they should land in a user's repo (`CLAUDE.md`, `.claude/`, `.mcp.json`, ...), plus:
  - `README.md`: install in under 20 lines.
  - `GUIDE.md`: what every piece does, why, how to tune it, troubleshooting, and known limits.
  - `install.sh`: a non-destructive installer.
- State what was actually tested and how. Keep claims about token savings tied to a source.
- Tests for a harness live in its `tests/run.sh`; add it to `.github/workflows/harness-tests.yml` so it runs on Linux, macOS and Windows.
- Update this README in the same commit.
