# Hackathon Team Harness (v5, Claude Code plugin)
A Claude Code plugin for hackathon teams of 1-4 people, each with their own agent: a setup interview per event, Opus ideation (switchable: bring your own idea) and a lean plan, demo-first rules (switchable), a deadline clock, a git-based team board whose events reach agents mid-task or wake them, autonomous and solo modes, a **night shift** (agents build, critique each other's work and merge toward a goal while you sleep), a safety guard and stop check you can switch on, a Discord feed and a usage log. **Toggleable per project**: pause it instantly or turn it off and Claude is normal again. Details: [GUIDE.md](GUIDE.md).

## Install (once per machine; Claude Code >= 2.1.324, git, bash, Node.js; Windows: Git for Windows)
```
/plugin marketplace add CriticalRegion/Claudhino-s_harnesses
/plugin install hackathon@claudhino
```
## Every hackathon
1. In the project (a git repo with a remote): `/hackathon:setup` - the interview: event, deadline, judging criteria, team; profile (**sprint** / **crunch** / **careful**) and any toggles; Discord. It installs the project pieces, joins or creates the team board and commits.
2. On the day, from the partner challenge: `/hackathon:go <the challenge, pasted>` runs intake, ideas (one question to you), the plan, the design lock, a deployed skeleton (`/hackathon:scaffold`) and the ready checks in one go, and can be re-run (done phases are skipped). Or step by step: `/hackathon:research <event URL>` (optional), then `/hackathon:kickoff` - ideas on Opus (the `planner` agent), scored by the `judge`; **you pick**, then a lean plan and the first board tasks (scaffold, contracts, design).
3. UI owner: `/hackathon:design` - the `designer` agent (Opus, Anthropic's frontend-design skill and Damir Sokolovsky's unslop skill bundled) locks `.hackathon/DESIGN.md` (screens, copy, tokens, components) before anyone builds a screen. `/hackathon:design unslop [screen]` cleans up AI-looking craft inside the locked design; `/hackathon:design check` reviews the running app against it.
4. Build: `/hackathon:slice`, `/hackathon:sync`, `/hackathon:claim <id>`, `/hackathon:handoff <id> <path:line>`, `/hackathon:demo-check`, `/hackathon:judge-me` (a judge's score of the project as it stands).
5. Last hour: `/hackathon:ship`. Afterwards: `/hackathon:postmortem` (lessons every future kickoff reads).

Teammates: install the plugin, open the project, run `/hackathon:setup` (only asks their name and Discord).

Rather click than type: `/plugin install hackathon-panel@claudhino` adds a panel beside the chat with the clock, the team board and feed, and next-step buttons ([hackathon-panel](../hackathon-panel/)).

## Switches
| | |
|---|---|
| `/hackathon:pause` / `resume` | Instant, this clone only: no rules, hooks, wake-ups or git-hook checks |
| `/hackathon:off` | Disables the plugin for this project (then `/reload-plugins`); `/plugin enable hackathon@claudhino` brings it back |
| `hk config profile sprint\|crunch\|careful`, `hk config set k=v` | Team settings (all listed by `hk config show`) |
| `hk demo-first off` | Build it properly instead of demo-first |
| `hk config set lean=off` | Turn off the build-stage usage savings (size-aware /clear advice, task cards, smoke checks, flail guard, code map) |
| `hk config set lean_settings=on` | Opt in to lean also writing output caps, effort and the unnamed-subagent model to your gitignored `.claude/settings.local.json` (off by default) |
| `hk config set ideation=off` | Bring your own idea: kickoff skips idea generation and just plans it |
| `hk config profile max` | Unlimited usage: no usage caps or nudges, Opus everywhere, every diff reviewed, guard and stop check on, 3 builders each (fleet) |
| `hk fleet on 3` (humans) / `/hackathon:fleet` | Several builders per person at once, each in its own git worktree; `hk fleet start/verdict/merge/drop/status` |
| `hk remember "<one line>"` / `hk memory [word]` | Team memory on the board: what one agent learns, every agent on every machine gets with the rules |
| `hk config profile comms` | Comms only: the board and live events, no build rules or usage advice; `hk config profile sprint` brings them back |
| `.hackathon/bin/hk auto on 2h` / `solo @name` | Autonomous / solo mode: humans only, in your own terminal; `hk auto off` is the kill switch |
| `/hackathon:night <goal>` then `.hackathon/bin/hk night start --until 07:00 --budget 30` | Night shift: the agents build on branches, review each other (numbered MUST/SHOULD findings, capped rounds), merge what's approved and run goal checks until the Done-when list passes or time/budget runs out; `hk night report` in the morning, `hk night stop` any time |
| `hk discord <webhook> --global` | Post every event to a Discord forum, one post per hackathon |

## Unlimited usage (4.6)
On a plan where usage isn't the limit, `hk config profile max` turns off every money-only cap (the `MODEL:` notice, `CONTEXT OK`/`FRESH CONTEXT`, lean's savings rules and settings) and keeps what makes builds better and safer. It also turns on **fleet**: `hk fleet start <id>` gives each claimed task its own git worktree and branch, builders run side by side in the background, a fresh critic reviews each branch, and `hk fleet merge <id>` brings it in. Each worktree gets its own dev port and runs `.hackathon/fleet-setup.sh` if you have one; `hk fleet sweep` cleans up what earlier sessions left. Teams with their own workflow can use `hk config profile comms`: just the board and live events. Whatever profile, `hk remember` shares what one agent learned with every agent on every machine. Details: GUIDE section 9b.

## Usage (4.4)
- **Run your main session on Sonnet.** It mostly runs commands and briefs agents, and it re-reads its whole context every turn, so on Opus it is the most expensive part of the day. The Opus thinking already happens in fresh-context agents: `planner` (kickoff, pivot, night plans), `designer`, `judge`, `deep`. A session on Opus gets a one-line `MODEL:` notice (`HK_MODEL_OK=1` silences it). A model in `~/.claude/settings.json`, picked with `/model` or in the app's model menu overrides the project's `"model": "sonnet"`.
- **Unattended, the main session is a thin loop.** In autonomous mode and night shifts every build and fix goes to the `builder` agent: nobody can /clear or /compact an unattended session, so it only claims, briefs, hands off and merges.
- **No model switches mid-session**: kickoff, pivot, night and design no longer switch the session to Opus (a switch writes the whole context to the cache again, twice).
- Context warnings by size (100k / 150k tokens, `HK_CTX_WARN_TOK` / `HK_CTX_CRIT_TOK`), not % of the window; idle wake-ups batched (`wake_settle`, 30 s) and skipped for mode lines that give an idle agent nothing to do.

## Commands
`setup` `research` `kickoff` `pivot` `design` `fleet` `slice` `sync` `claim` `handoff` `verify` `build-fix` `checkpoint` `demo-check` `cut` `pitch` `ship` `security-scan` `cost` `status` `postmortem` `pause` `resume` `off` `night` `review` `goal-check` (all `/hackathon:<name>`). Agents: `scout` (Haiku), `planner` (Opus: kickoff, pivot, night plans), `judge` (Opus), `deep` (Opus escalation), `build-fixer`, `reviewer`, `critic` (night-shift reviews), `designer` (Opus: locks and checks the UI design).

## Test it
`bash hackathon-team-v5/tests/run.sh` - 1,340 end-to-end checks (the engine, events, races, offline, modes, the night shift, max, comms, fleet, team memory, guard, monitor, stop check, settings, pause/off, rules injection, usage log, v3 migration, the launcher), run in CI on Linux, macOS and Windows. Setup, kickoff, pause/resume and a plugin-less session were also checked live in Claude Code. Builds on v3.1 and hackathon-hybrid-v1 (see GUIDE section 12); parts adapted from [ECC](https://github.com/affaan-m/ECC) (MIT); Anthropic's frontend-design skill is bundled under Apache-2.0 ([notices](THIRD_PARTY_NOTICES.md)).
