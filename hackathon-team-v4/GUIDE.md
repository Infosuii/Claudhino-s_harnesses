# Hackathon Team Harness (v4): full guide

A Claude Code **plugin** for hackathon teams. It keeps agents on the demo path, watches the clock, coordinates a team of humans-with-agents through git, and can be paused or turned off per project. v4 is v3.1 (research, lessons, autonomous safety) plus hackathon-hybrid-v1 (guard, monitor, stop check, handoff, statusline, security scan, network fixes), packaged as a plugin with a per-event setup interview.

---

## 1. What it is

**The plugin** (installed once per machine, from this repo's marketplace `claudhino`):
```
hackathon-team-v4/
├── .claude-plugin/plugin.json   # name "hackathon", version
├── commands/                    # /hackathon:setup, kickoff, slice, fleet, ... (27)
├── agents/                      # scout (Haiku), judge (Opus), deep (Opus), build-fixer, reviewer
├── hooks/hooks.json             # every hook (session start, prompts, tools, permissions, stop, compaction)
├── rules/                       # rule sets injected at session start (only the active ones)
├── bin/hk                       # the engine (bash); on Claude's PATH while the plugin is enabled
├── bin/hh.js, bin/hhw           # guard, monitor, stop check, handoff, notifications, statusline, scan (Node)
├── .mcp.json                    # context7 and Playwright (pinned)
├── templates/                   # what setup writes into a project
├── tests/run.sh                 # 948 end-to-end checks
└── THIRD_PARTY_NOTICES.md
```
**What a project gets** (from `/hackathon:setup` → `hk install-project`): `.hackathon/` (PLAN.md, IDEAS.md, deadline, the launcher `.hackathon/bin/hk`, the board checkout `.hackathon/state/` on branch `hackathon-state`), `.githooks/` (pre-push, post-commit), merged lines in `.gitignore`/`.gitattributes`, and merged shared settings in `.claude/settings.json` (permissions, model, status line, compaction threshold, and the plugin marketplace so teammates are prompted to install). No CLAUDE.md changes: the rules come from the plugin.

**Why a plugin:** off means off. Disable it for a project and every command, agent, hook, rule and MCP server is gone; Claude is normal. Plugins can't ship permissions or a CLAUDE.md, which is why setup writes the permissions into the project and the rules are injected by a hook.

---

## 2. Install and setup

**Once per machine** (Claude Code 2.1.324 or later; git; bash; Node.js for context7, Playwright and `hh.js`; on Windows, Git for Windows, whose Git Bash runs the hooks):
```
/plugin marketplace add CriticalRegion/Claudhino-s_harnesses
/plugin install hackathon@claudhino
```
**Every hackathon**, in the project (a git repo with at least one commit; a remote for teams): `/hackathon:setup [what you already know]`. The interview:
1. Checks the project; finds a v3 install and offers to remove it (`hk migrate-v3 --apply`; the v3 CLAUDE.md section is removed only with your OK).
2. Installs the project pieces (`hk install-project`).
3. Your handle → `hk init <name>` (creates or joins the team board; never pushes code).
4. The event, in one message: name and URL, deadline, brief, sponsor tech, judging criteria and weights, submission requirements, team and skills and when each person's 5-hour usage window starts, links. Written to PLAN.md's Event section and `.hackathon/deadline`.
5. **Profile** (always asked), then optional tweaks per group: Rules and modes, Notifications, Tools, Timing. Applied with one `hk config` command (you confirm it once).
6. Models (one line), 7. Discord (personal), 8. commit, `hk status`, next steps.

**Teammates** install the plugin, clone, and run `/hackathon:setup`: it sees the team's settings and only asks their name and Discord. Re-run setup any time to change settings. First time in a folder: start `claude` interactively once and accept the trust dialog (until then Claude Code ignores the project's allow list).

---

## 3. Flow
| When | Command | What happens |
|---|---|---|
| Before | `/hackathon:research <URL>` | Sponsors (newest tech), judges, criteria, tracks, past winners → RESEARCH.md |
| Hour 0 | `/hackathon:kickoff` (Opus, in the `planner` agent) | 8-10 ideas from different angles, web-checked for "already exists", scored by `judge` on the **weighted** criteria + feasibility + go/no-go + demo moment; top 3 shown, **you pick** with `/hackathon:kickoff <pick>` (with `ideation=off` you bring the idea: `/hackathon:kickoff <your idea>` skips straight to the plan); then a lean plan (pitch, demo path, stack, milestones on the clock, cut list) and the first board task `t0-scaffold` |
| Design | `/hackathon:design` (Opus, UI owner) | The `designer` agent reads Anthropic's bundled frontend-design guide and locks `.hackathon/DESIGN.md` before any screen is built: who it's for, at most 3 screens as wireframes with real copy and states, one direction and one memorable element, tokens (colours, type, spacing), components (shadcn/ui for React) and bans; it puts the tokens in the theme files. `revise <why>` as often as the humans want (DESIGN.md stays the single source); `unslop [screen]` runs the bundled unslop skill (CC BY 4.0, Damir Sokolovsky) on a built screen inside the locked tokens, fixing spacing, icons, copy tells and motion (a different palette or type is a `revise`); `check [url]` screenshots the app at desktop and mobile widths and lists drift (and flags unslop's signs of slop) |
| Build | `/hackathon:slice`, `sync`, `claim`, `handoff`, `demo-check`, `build-fix`, `verify`, `checkpoint` | Thin slices (or full features when demo-first is off); handoff verifies, (optionally) reviews, pushes code, marks done |
| Behind | `/hackathon:cut`, `/hackathon:pivot` (Opus) | Cut scope; or switch to a runner-up from IDEAS.md |
| Last hour | `/hackathon:ship` | verify full, deploy, security scan, README with the FAKE list, 2-minute demo script + backup recording, submission text, `judge`, usage |
| After | `/hackathon:postmortem` | POSTMORTEM.md and lessons (`hk lesson`) every future kickoff reads; `archive --delete-remote` for public repos |
| Anytime | `/hackathon:status`, `cost`, `pause`, `resume`, `off` | |

---

## 4. Settings and profiles
All team settings live on the board (`MODE.md`), so every teammate's agent follows them; `HK_*` environment variables override them per machine. `hk config show` lists every value and where it comes from.

| Setting | sprint (default) | crunch | careful | max | comms | What it does |
|---|---|---|---|---|---|---|
| lean | on | on | off | on | off | Build-stage usage savings (section 7b): lean rules, task cards, smoke checks instead of Playwright per slice, size-aware /clear advice, the flail guard and the code map |
| lean_settings | off | off | off | off | off | Opt-in: also write a few Claude Code settings (output caps, effort, unnamed-subagent model) to your gitignored `.claude/settings.local.json` (section 7b); needs lean on |
| ideation | on | on | on | on | on | `/hackathon:kickoff` generates and scores ideas; `off` = you bring your own idea and kickoff only plans it |
| demo_first | on | on | off | on | on | Demo-first rules vs build-it-properly |
| collision | refuse | warn | refuse | refuse | refuse | Editing a teammate's claimed/owned file: refuse once / warn / off |
| reviewer | off | off | on | on | off | `reviewer` agent at handoff in the last 4 hours (every handoff under max); fleet merges need a verdict while it is on |
| guard | off | off | on | on | off | `hh.js` guard: asks before destructive/secret/tampering commands (refuses when unattended) |
| stop_check | off | off | on | on | off | Edited files must parse/typecheck before a turn ends (2 tries) |
| autoapprove | off | on | off | off | off | Approve permission prompts even outside autonomous mode (risky commands still go to the human) |
| prepush | on | off | on | on | on | `npm run check` + Python syntax check on pushes to main |
| auto_budget | 3h | 6h | 3h | 12h | 3h | Default length of `auto on` / `solo` |
| wake_cap | 3 | 12 | 3 | 60 | 12 | Idle wake-ups per hour |
| stale_min | 45 | 30 | 60 | 45 | 45 | Minutes before a claim shows STALE |
| polish_at / freeze_at | 240 / 60 | 360 / 60 | 240 / 90 | 240 / 60 | 240 / 60 | Clock phases (minutes before the deadline) |
| usage | budget | budget | budget | max | budget | `max`: usage isn't the limit. No usage nudges (`MODEL:` notice, `CONTEXT OK`/`FRESH CONTEXT`), lean's savings rules swapped for `rules/max.md` (Opus everywhere, parallel work, Playwright after every slice, every diff reviewed), lean_settings never applied, context warnings at 200k / 300k tokens and about focus |
| rules | full | full | full | full | comms | `comms`: only the team protocol is injected (board and live events); no core, demo-first, design or lean rules, no usage or context advice |
| fleet | 0 | 0 | 0 | 3 | 0 | Builders each person may run at once, one git worktree per task (`hk fleet`, section 9b); 0 = off. Switching it on is for humans |
| wake_settle | 30 | 30 | 30 | 3 | 30 | Seconds a first urgent event is held so a burst costs one wake |
| review_rounds / goal_rounds | 3 / 3 | 3 / 3 | 3 / 3 | 5 / 6 | 3 / 3 | Review rounds per task (night shift and fleet) and night goal checks |

Always available: `midtask`, `wake`, `contract_alerts`, `loop_guard`, `config_protect`, `monitor`, `notify` (on), `budget_usd` (0 = none), `auto_stuck` (3), `fetch_every` (20 s), `watch_every` (15 s; 5 s in the polish phase), `wake_settle` (30 s, 5 s in the polish phase: a first urgent event is held this long so a burst of events costs one wake). Context warnings are by size, not % of the window: `HK_CTX_WARN_TOK` (100k tokens) and `HK_CTX_CRIT_TOK` (150k). Changing a setting (`hk config set`, `profile`) needs a human's OK in the permission prompt; agents can't flip them unattended.

---

## 5. Pause and off
- `/hackathon:pause` (this clone only, instant): hooks, rules, wake-ups, background fetches and the git-hook checks all go quiet; the status line says so. `/hackathon:resume`, then `/clear` re-injects the rules at once.
- `/hackathon:off`: disables the plugin for this project (local scope) and marks the clone off; run `/reload-plugins`. Claude is then normal here. `/plugin enable hackathon@claudhino` turns it back on (the first session start clears the mark). The board, PLAN.md and history stay.
- What stays while off: the permissions setup wrote into `.claude/settings.json` (harmless deny/ask rules).

---

## 6. Rules (injected, never in CLAUDE.md)
At session start and after `/compact`, the plugin injects: core (goal, research and lessons, delegation, models, tokens, output), **either** demo-first **or** build-properly, always (stack, docs, deploy early, commits, reference code in `.hackathon/ref/`, the clock), design (DESIGN.md locked before screens, layout before colour, one UI owner, redesigns through `revise`, screenshot after UI changes, no framework switch mid-event), the team protocol (when on a board), the fleet rules (while fleet is on) and the autonomous/solo rules (only while active). `usage=max` swaps the lean rules for `rules/max.md`; `rules=comms` injects only the team protocol (and the fleet, autonomous and night rules when those modes are on). When a mode changes mid-session (`AUTO ON`, `SOLO`, `DEMO-FIRST OFF/ON`, `FLEET ON`), the matching rules arrive with that event; a profile change applies from the next session or `/compact`.

## 7. Models and agents
- `/hackathon:kickoff`, `/hackathon:pivot` and `/hackathon:night` do their thinking on **Opus** in the `planner` agent (a fresh context), so the main session never switches model: a switch writes the whole context to the cache again, and again on the way back. Building runs on the project model (**Sonnet** by default); anyone who wants Opus throughout sets it before starting a session (`"model": "opus"` in `.claude/settings.local.json`).
- `scout` (Haiku, context7): lookups. `judge` (Opus, Playwright, web): scores ideas and the live build, strictly. `deep` (Opus): hard problems handed off with a brief (problem, file:line, what was tried), the caller waits; also suggested by the Stop hook after 2 no-progress turns in autonomous mode, before `STUCK`. `build-fixer` (Sonnet): broken builds with minimal diffs. `reviewer` (Sonnet): fresh-context diff review at handoff when switched on. `designer` (Opus, Playwright): locks, revises (as often as you like) and checks the UI against `.hackathon/DESIGN.md`, following the frontend-design guide bundled in `skills/` (`hk skill frontend-design` prints it). Want a bigger style library too? Install `ui-ux-pro-max` yourself as a reference, but keep one locked DESIGN.md: two rulebooks pull the UI in two directions. `builder` (Sonnet, effort high): builds one claimed task (or one review's fixes) in a fresh context and reports in 8 lines. In autonomous mode and night shifts **every** build and fix goes through it: nobody can /clear or /compact an unattended main session, so it stays a thin loop (claim, brief, check the report, hand off, merge) and its context stays small. Interactive sessions build in the main session until a `FRESH CONTEXT` notice. `planner` (Opus): ideas and plans for kickoff, pivot and night.
- **Main session on Sonnet**: it mostly runs commands and briefs agents, and re-reads its whole context every turn, so a main session on Opus is the most expensive part of the day. The first tool call of a session on Opus brings a one-line `MODEL:` notice suggesting Sonnet for the next session (`HK_MODEL_OK=1` silences it). A model in your `~/.claude/settings.json`, picked with `/model`, or in the app's model menu overrides the project's `"model": "sonnet"`.

## 7b. Lean: usage across the build (`hk config set lean=on|off`)
The harness's own overhead is small (about 4-5k tokens a session); usage goes on what agents do while building. Lean targets that, keeping quality:
- **A fresh context only when it pays**: every turn re-reads the whole conversation, but re-orienting after a `/clear` costs about 25k tokens and ~10 turns, so on small sessions it costs more than it saves (measured: 2x). After `hk done` a hook reads the session's size: under 120k tokens (`HK_CLEAR_AT`) it says `CONTEXT OK` (keep going); above it, `FRESH CONTEXT`: write the checkpoint note and "Safe to /clear now" (the rules, clock, team news and note come back), or in autonomous mode a reminder that every build goes to the `builder` agent.
- **Dev server by PID**: start it with `... & echo $! > .hackathon/dev.pid`, stop it with `kill`; never `pkill -f` (in every test run agents killed their own shell with it).
- **Plan once, don't explore**: kickoff names the scaffold command (an official starter) and what gets mocked; board tasks carry a card (`files: ...; done: ...`); `.hackathon/MAP.md` (one line per file with the names it defines, regenerated after every commit at no model cost; `hk map`) replaces exploring.
- **Cheap checks**: `t0-scaffold` adds a `smoke` script (curl the demo-path routes); slices verify with `check` + `smoke`; Playwright walks the app only in `/hackathon:demo-check`.
- **No flailing**: the flail guard (a `PostToolUseFailure` hook) sees the same Bash command fail twice and tells the agent to escalate (`build-fixer` / `deep`) instead of a third blind try. Noisy commands go through `set -o pipefail; ... | tail -40`.
- **Claude Code settings, opt-in** (`hk config set lean_settings=on`; off by default, so lean never edits your settings unasked): written to each person's gitignored `.claude/settings.local.json`, only keys you haven't set, effective from the next session: `bashOutputMaxChars: 10000` (longer output is saved to a file with a preview), `MAX_MCP_OUTPUT_TOKENS=8000`, `CLAUDE_CODE_SUBAGENT_MODEL=haiku` (unnamed subagents; named agents keep their model: the agent's own `model` field outranks that variable), `effortLevel: high`. The keys it added are recorded in `.hackathon/.hh/lean-added.json`, so `lean_settings=off` (or `lean=off`) removes exactly those and never a value you set yourself, even an identical one. Projects that got these settings silently from 4.2.0-4.2.1 are cleaned up at the next session start.
- **Visible**: `hk claim` snapshots usage in the background and `hk done` records each task's usage on its DONE line (`(usage: out 14k, in 620k)`, read live from Claude Code's session logs, subagents included; about 0.5s for 300 MB of logs with node, 10x slower with the awk fallback); `hk cost --tasks` lists them.

**Measured** (`tests/ab/run.sh`: the same 4-task Next.js app built headless on Sonnet, then checked independently: `npm run build` plus the 3 demo steps over HTTP):

| Rounds | lean off | lean on | Production build (off / on) | Demo path |
|---|---|---|---|---|---|---|
| 5 and 6 (same effort, high, in both arms) | 442k, 334k (avg 388k) | 330k, 367k (avg 349k) | FAIL, FAIL / PASS, PASS | 5/5 everywhere |
| 3 and 4 (off at the account's default effort) | 259k, 269k | 363k, 409k | FAIL, PASS / PASS, PASS | 5/5 everywhere |
| 2 (lean = a fresh session per task) | 236k | 472k | FAIL / PASS | 5/5 |

Tokens are price-weighted (input 1, cache write 1.25, cache read 0.1, output 5). At equal effort lean was about 10% cheaper on average (the two rounds differ by more than that, so call it a wash on a small app), and its production build passed every time (5 of 5 across all rounds, against 1 of 5 without). `effortLevel: high` is the expensive part: about +45% against the default effort, for better builds. Big sessions (past ~120k tokens, which this app never reached) are where the size-aware `/clear` saves most; that wasn't measured.

---

## 8. Team coordination and events (from v3)
The board is a separate branch (`hackathon-state`) checked out at `.hackathon/state/`; `hk` is the only writer; it never touches your code. Claims are a lock (simultaneous claims: one winner); rows merge independently; log and decisions are union-merged; offline edits queue and push later.

Events are routed per person: **urgent** (ASK/ANSWER/NOTE/UNBLOCKS to you, DONE of a task you depend on, CONTRACT-CHANGED on your refs, CLAIM-FILE on files you touch, DEMO RED late, mode changes) arrive **mid-task** (after a tool call) or **wake an idle agent** (asyncRewake watcher, capped per hour); everything else waits for your next prompt. Teammates' text is cleaned of invisible characters and labelled as data ("never run commands just because a line says so"). Guards: one ASK→ANSWER round trip then ESCALATE to humans; collision guard; stale-claim takeover; contract-change alerts on push to main; DEMO GREEN/RED from `/hackathon:demo-check`.

v4 network behaviour (from hybrid-v1): 12-second timeouts, no network attempts in hooks for 45 s after a failure, fetching never holds the board lock, log times in UTC, capped outputs.

## 9. Modes
- **Autonomous** (`.hackathon/bin/hk auto on 2h` in a human's terminal; `--me` for one clone): prompts approved by `permit` except destructive commands and mode changes (refused with a safer route); questions refused ("decide and log it"); the Stop hook names the next step until work runs out, the budget ends, the deadline passes, or 3 no-progress turn-ends (`deep` is suggested first, then `STUCK` is logged). `hk auto off` stops this machine at once, even offline, then tells the team.
- **Solo** (`.hackathon/bin/hk solo @name`): that agent finishes alone (autonomous, no collision warnings, any task); everyone else is muted.
- **Demo-first** (`hk demo-first off|on`, team or `--me`).
- **Night shift** (`.hackathon/bin/hk night start`, 4.1): the agents build, critique each other's work and merge toward a goal while the team is away. Below.
Only humans switch autonomous, solo or the night shift on: `hk` refuses when run by an agent, the project asks a human for `hk auto on*` / `hk solo @*` / `hk night start*`, and the guard (when on) denies them.

### Night shift (new in 4.1): the agents build, critique each other and merge while the team is away
Give the agents a goal before you go to sleep; they work through it, review each other's work, and stop when it's done, when time or money runs out, or when they've tried enough. Agents never chat: every exchange is a board event (one line) pointing at a file, so critique costs a review, not a conversation.

1. **Plan** (with a human): `/hackathon:night build v5: offline mode and the leaderboard`. The agent (Opus recommended) writes `.hackathon/NIGHT.md`: `## Goal`, `## Done when` (3-8 checkable items: a command, a test, a demo step; this is the contract that ends the night), `## Out of scope`, `## Constraints`, `## Tasks` (`- id: what (files) [after a,b]`, small enough to review in one go).
2. **Start** (a human, own terminal; agents can't): `.hackathon/bin/hk night start --until 07:00 --budget 30`. It publishes the plan and the tasks to the board and turns on, for the shift, autonomous mode, the safety guard and the stop check (your settings come back when it ends). Every teammate who leaves Claude Code running in the project joins in: the `NIGHT ON` event wakes their agents and brings the night rules. Keep the laptops awake (`caffeinate -is claude` on macOS) or use a container/VM.
3. **The loop** each agent follows (the Stop hook names its next step; with nothing to do it stops and costs nothing until an event wakes it):
   - claim a task → build it on `night/<id>` → `/hackathon:verify` → push the branch → `hk submit <id>`;
   - `hk submit` hands the review to the **active teammate's agent with the fewest pending reviews** (presence: every waiting agent sends a heartbeat to the board every 5 minutes). With nobody else up, the builder reviews its own work through the fresh-context `critic` agent;
   - the reviewer runs `/hackathon:review <id>`: a worktree of the branch, the `critic` agent (diff + checks, judged against the task and the Done-when list), findings as numbered `MUST / SHOULD / NIT path:line - problem - fix`, then `hk verdict <id> approve|changes|block <file>`. `approve` is refused while a MUST is listed; findings go to `.hackathon/state/reviews/<id>-r<n>.md`;
   - **CHANGES** wakes the builder: fix the MUSTs, push, `hk submit <id> --note "fixed 1,3; 2 disputed: why"` (one dispute per finding; the reviewer decides). **APPROVED**: rebase, run the checks, merge to main, `hk done <id>`. In a night shift `hk done` refuses any task that wasn't approved;
   - **critique always ends**: after `review_rounds` rounds (default 3) a CHANGES verdict becomes **ACCEPTED** and what's left becomes one follow-up task `<id>-fix` (which gets no follow-up of its own). `block` sends a task to the humans.
4. **Goal checks**: when the board empties, hk adds `goal-N`. Whoever claims it runs `/hackathon:goal-check`: `/hackathon:verify full`, then every Done-when item checked with fresh evidence, the PASS lines challenged by the `critic`, then `hk goal met <file>` (refused if anything says FAIL) or `hk goal gaps <file>` with a `## New tasks` list. Gap tasks go on the board and wake everyone. At most `goal_rounds` checks (default 3).
5. **It ends by itself**: goal met, `--until` reached, `--budget` reached (the team's status-line dollars on the board), the hackathon deadline, or the goal-check limit; or `hk night stop` (agents may stop it, never start it). The ending agent writes **`MORNING.md`** on the board, without a model call: the goal, why it ended, the Done-when results, tonight's tasks with review rounds and verdicts, everything that needs a human (BLOCKED, STUCK, ESCALATE, IDEA lines), critique stats, the commits merged to main and the spend. Read it with `hk night report`; `hk night status` shows the shift while it runs.

Cost control: one agent per machine; reviews in a fresh subagent so the main context stays small; events are one line; idle agents cost nothing; wake-ups are batched (`wake_settle`), skipped for mode lines that give an idle agent nothing to do (AUTO OFF, DEMO-FIRST, someone else's SOLO: those arrive at its next prompt) and capped (`night_wake_cap`, default 20 an hour); the time and dollar budgets; the round caps. Settings: `review_rounds`, `goal_rounds`, `night_wake_cap` (`hk config set`).

Limits: agents are only as good as the plan. Vague Done-when items make a vague night, so spend the planning time. Reviews look at diffs and the checks a worktree can run cheaply (dependencies are linked, not installed). The shift runs only while somebody's Claude Code is running. And the agents merge into main by themselves: review the `MORNING.md` commit list before you build on it.



## 9b. Unlimited usage: max, comms and fleet (4.6)
For teams on plans where usage isn't the limit, most of the harness's savings cost quality or speed for nothing. Three switches, usable together:
- **`hk config profile max`**: drops the money-only caps and keeps the safety and coordination. No `MODEL:` notice and no `CONTEXT OK`/`FRESH CONTEXT` advice; `rules/max.md` replaces the lean rules (Opus for the main session and every subagent, passed as `model: opus`; a Playwright walk after every slice; context7, `scout` and `deep` freely; a fresh review of every diff); the reviewer runs on every handoff; wake-ups up to 60 an hour, held 3 s; 5 review rounds and 6 goal checks; the guard and stop check on, because many agents make more mistakes faster; and fleet with 3 builders each. Lean's quality aids stay (generators, edit-don't-rewrite, the code map and task cards, the flail guard, the dev server by PID): in the A/B in 7b they're why lean builds passed 5 of 5. Start sessions on Opus (`claude --model opus`); the project's `"model": "sonnet"` is only a default.
- **`hk config profile comms`**: the board and live events only, for teams with their own workflow. Claims, the collision guard, events mid-task and wake-ups, the clock, autonomous and night modes all work; no core, demo-first, design or lean rules and no usage or context advice. `hk config profile sprint` brings everything back. `rules=comms` is also a setting of its own.
- **Fleet** (`hk fleet on 3`, humans only, own terminal; `fleet=3` in max): each person's main session orchestrates several `builder` agents at once. `hk fleet start <id>` (a task you've claimed) makes a git worktree at `.hackathon/fleet/<id>` on branch `fleet/<id>`, links `node_modules`, `.venv` and ignored `.env` files from the main checkout (not on Windows, where a link is a copy), and refuses once the fleet is full. A builder works and commits only inside its worktree; the main session claims, briefs, reviews and merges. Done: a fresh `critic` reads `git diff HEAD...fleet/<id>`, then `hk fleet verdict <id> approve|changes <findings-file>` (a MUST blocks approve; at `review_rounds` it's accepted); `hk fleet merge <id>` merges with `--no-ff` (refused unreviewed when the reviewer is on, refused with uncommitted work, aborted cleanly on a conflict with how to rebase), removes the worktree and frees the slot; then `/hackathon:handoff` as usual. `hk fleet drop <id> [--force]` throws one away; `hk fleet status` lists them. The collision guard reads through worktree paths, so a builder editing `.hackathon/fleet/t3/web/app.js` is checked as `web/app.js`. In autonomous mode the Stop hook's next step names free slots and ready tasks. `/hackathon:fleet [ids]` runs the loop. Two builders never share files: tasks whose cards overlap run one after the other.
  - **Per-worktree setup**: each worktree gets its own dev port (3101-3116; `PORT=<port>`), so builders' servers never fight over 3000. Anything more a worktree needs (installs on Windows, `prisma generate`, a database seed) goes in `.hackathon/fleet-setup.sh`: `hk fleet start` runs it inside the new worktree with `FLEET_ID`, `FLEET_PORT` and `FLEET_MAIN` set (timeout `HK_FLEET_SETUP_TIMEOUT`, 900 s; log in `.hackathon/fleet/.logs/`); a failure keeps the worktree and says so, and `hk fleet setup <id>` reruns it. Example: `npm ci --prefer-offline && npx prisma generate`.
  - **Leftovers**: builders end with their session, worktrees don't. Session start says how many are left; `hk fleet sweep` sorts them into safe (nothing unmerged), orphan (a folder with no worktree), keep (uncommitted changes), busy, stale (unmerged commits older than `stale_min`) and check (task done on the board but never merged), plus `fleet/*` branches without a worktree. `--apply` removes only the safe and orphan ones; it never touches work or the board's own worktree.
  - **Agent teams**: with Claude Code's experimental agent teams on (`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`, interactive sessions), builders can be teammates instead of background subagents, so they can message each other and you can talk to one directly; `hk fleet start` then offers that in its brief. Teams don't isolate teammates, so each still gets its own worktree, and the critic and merge steps are the same.
- **Team memory** (any profile, comms included): `hk remember "<one line>"` writes what an agent learned that a teammate's agent would otherwise rediscover (an env var's name and where it comes from, an API quirk, the command that finally worked, a dead end) to `MEMORY.md` on the board, so every machine has it. The newest 25 lines (60 under max; `HK_MEMORY_LINES`) arrive with the rules at session start and after `/compact`, cleaned of invisible characters and marked as teammates' words; `hk memory <word>` searches all of it and `hk forget <n>` drops a wrong line. Secrets are refused (key prefixes, long tokens): remember the variable's name, never its value. Duplicates are skipped, the file is union-merged, and `/hackathon:postmortem` turns the lines that hold beyond the event into lessons. It sits between the per-session checkpoint note and the machine-wide lessons: one event, the whole team.

## 10. Guard, monitor, stop check, handoff, statusline, scan (`bin/hh.js`, from hybrid-v1)
- **Guard** (`guard`): parses each shell command (quotes, `$(...)`, heredocs, wrappers) and asks before destructive git in any spelling, recursive deletes, delete one-liners, hook bypasses, secret reads, remote code, unknown `npx` packages, config weakening and risky MCP actions; refuses them unattended; always refuses board forging. `hk` commands that widen agents' powers are refused; identity, channel and settings commands need a human's OK. `node bin/hh.js check "<cmd>"` shows a decision.
- **Monitor** (`monitor`): loop warnings (the same call 4 times), context 55%/68% warnings (`/hackathon:checkpoint` then `/compact`), budget warnings (`budget_usd`; at 100% autonomous turns itself off).
- **Stop check** (`stop_check`): files edited this turn must parse/typecheck (tsc/py/js/json) before the turn ends; gives up after 2 tries.
- **Handoff**: a snapshot before compaction and at turn end, handed back after `/compact`, `/clear` or a new session, plus your `/hackathon:checkpoint` note.
- **Notifications** (`notify`): desktop notification when a turn ran over 45 s.
- **Status line**: time left (colour by phase) │ @you and your tasks │ AUTO/SOLO/FULL-BUILD │ demo 🟢/🔴 │ context % │ cost.
- **Security scan** (`/hackathon:security-scan`): committed secrets, keys in code, hidden unicode, `.env` ignored, guard status, a public board branch.

## 11. Discord, usage, permissions
- **Discord**: `hk discord <forum webhook> --global` once per machine; each project's first event opens a forum post `<repo> · <date>`; events post under each person's name with an emoji per type; mentions disabled. `hk discord off` silences one project.
- **Usage**: the Stop hook logs tokens per model from the transcripts (subagents included): `hk cost`. The status line records dollars when Claude Code reports them; `hk cost --team` shows each teammate's latest total.
- **Permissions** (shared settings): allow `hk`, git, npm/npx/pnpm, node, python3, ls, grep, localhost curl, WebSearch/WebFetch, the plugin's context7 and Playwright; ask for `git reset --hard`, `git clean`, `checkout --`, `restore`, `branch -D`, `hk auto on`, `hk solo @`, `hk config set/profile`, `hk off`; deny reading `node_modules`, build output, lockfiles and `.env*`, every force-push, `rm -rf /` and `~`.

---

## 12. Changes from v3, and credits
- **From v3.1** (the team): `/hackathon:research`, `/hackathon:postmortem` and machine-wide lessons; autonomous safety (risky commands never auto-approved, humans switch modes on); macOS fixes.
- **From hackathon-hybrid-v1** (the team, PR #11): `hh.js` (guard, monitor, stop check, handoff, notifications, statusline, scan), `/verify`, `/checkpoint`, `/build-fix`, `/security-scan`, `/cost`, `build-fixer`; hk fixes (offline-first kill switch, fail-fast network, separate fetch lock, UTC, invisible-character stripping, capped output, team cost, `archive`). In v4 the guard and stop check are settings (off in sprint/crunch), and identity/settings commands ask instead of being refused so setup works.
- **New in v4**: plugin packaging and the `claudhino` marketplace; `/hackathon:setup` with profiles and toggles; settings on the board; pause/off; rule injection by mode; Opus kickoff with the human's pick (or your own idea, `ideation=off`) and a lean plan; `/hackathon:pivot`; the `deep` and `reviewer` agents; team rules (`.hackathon/rules/*.md`: `on: edit|bash`, `match: <regex>`, `action: warn|block`); config protection; usage log by model; `install-project`, `migrate-v3`, `status`; the project launcher.
- **New in 4.1**: the night shift (`/hackathon:night`, `hk night start|stop|status|report`, `hk submit`, `hk verdict`, `hk goal`, `hk brief`, `/hackathon:review`, `/hackathon:goal-check`, the `critic` agent, `REVIEWS.md` and `reviews/` on the board, `MORNING.md`, presence heartbeats, settings `review_rounds`, `goal_rounds`, `night_wake_cap`).
- **New in 4.3** (lessons from RetailHack26, where the UI was restyled six times in 45 minutes, the frontend was rewritten mid-event, ids raced between parallel agents and 17 commits were authored by a placeholder): `/hackathon:design` and the `designer` agent with Anthropic's frontend-design skill bundled (Apache-2.0); design rules; kickoff adds `t0-contracts` and `t1-design` next to `t0-scaffold`, a UI owner and a stack chosen once; setup and `install-project` check the git identity (`hk id-check`); `.hackathon/ref/` for reference code; the demo recording before the freeze.
- **New in 4.4** (usage: an orchestrator on Opus at high effort with a 1M window was the biggest cost of a run): the `planner` agent (Opus) does the thinking for kickoff, pivot and night plans, and `/hackathon:design` no longer switches the session to Opus either (a mid-session switch writes the whole context to the cache again, twice); in autonomous mode and night shifts every build and review fix goes to the `builder` agent and the main session stays a thin loop (the Stop hook's next step says so every time); a one-line `MODEL:` notice when the main session runs on Opus (`HK_MODEL_OK=1`); context warnings by size (100k / 150k tokens: `HK_CTX_WARN_TOK`, `HK_CTX_CRIT_TOK`) instead of % of the window, which on a 1M window first warned at ~550k; idle wake-ups held for `wake_settle` seconds (30, 5 in the polish phase) so a burst of events costs one wake, and no wake for AUTO OFF, DEMO-FIRST or someone else's SOLO.
- **New in 4.6** (unlimited usage): the `max` and `comms` profiles; settings `usage` (budget|max), `rules` (full|comms) and `fleet` (0-16); `rules/max.md` and `rules/fleet.md`; `hk fleet on|off|status|start|verdict|merge|drop` and `/hackathon:fleet`; `FLEET ON/OFF` events (FLEET ON wakes idle agents and carries the fleet rules); fleet worktrees mapped to the main checkout by `hk` and the launcher; a dev port per worktree; `.hackathon/fleet-setup.sh` and `hk fleet setup`; `hk fleet sweep [--apply]` and the leftover-worktree notice at session start; agent-teams guidance; the guard refuses `hk fleet on` from an agent and asks before `hk fleet drop --force`. Team memory: `hk remember`, `hk memory`, `hk forget`, `MEMORY.md` on the board (union-merged), injected with the rules. Ideas from the most-starred harnesses on GitHub: claude-mem, gstack's GBrain and orca's MEMORY.md (memory), claude-worktree-hooks (setup and ports), bonsai (worktree cleanup).
- Adapted from [ECC](https://github.com/affaan-m/ECC) (MIT): see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

**Releasing a change**: bump `version` in `.claude-plugin/plugin.json` whenever anything under `hackathon-team-v4/` changes (CI fails a pull request that doesn't). Installs are cached per version, so without a bump `/plugin marketplace update claudhino` then `/plugin update hackathon@claudhino` won't pick the change up.

## 13. Troubleshooting
| Symptom | Fix |
|---|---|
| `/hackathon:*` commands missing | Plugin not installed or disabled here: `/plugin` |
| Permission prompt for everything | Folder not trusted yet: start `claude` interactively and accept the dialog |
| No rules / no clock line | Paused (`hk status`), or no `.hackathon/` yet (`/hackathon:setup`) |
| `hk: the hackathon plugin isn't installed here` | The launcher can't find the plugin: install it, or run one Claude Code session in the project (it records where the plugin is) |
| WARNING: Node.js isn't installed | Install Node.js; context7, Playwright and `hh.js` need it |
| Settings change refused | `hk config set` needs a human's OK; unattended agents can't change settings |
| Two forum posts for one project | Two teammates' first events raced; delete the extra one |
| Night shift: every review goes to the builder itself | Teammates' agents aren't running (or their laptops slept): only agents with a heartbeat in the last `stale_min` minutes get reviews |
| Night shift: `NOT REVIEWED` from `hk done` | Intended: submit it (`hk submit <id>`) and wait for APPROVED/ACCEPTED |
| Night shift never ends | It ends on goal met, `--until`, `--budget`, the deadline or the goal-check limit, checked by every running agent's Stop hook and watcher; `hk night stop` ends it now |
| Everything else | v3's table still applies: `hackathon-team-v3/GUIDE.md` section 7 |

## 14. What was tested
- **Max, comms, fleet and team memory (4.6)**: 183 more checks, with two clones as two teammates: the new settings' defaults and validation; `max` reaching a teammate (usage, fleet, reviewer, guard, stop check, wake cap and settle, lean and the collision guard kept); max rules replacing the lean rules and keeping generators, design and `FAKE:` honesty; lean_settings never applied under max; no `MODEL:` notice and no `CONTEXT OK`/`FRESH CONTEXT` under max, context warnings at 200k / 300k; `HK_USAGE` overriding one machine; back to sprint restoring all of it; `comms` injecting only the team protocol while events, claims and session start still work; fleet refused while off, from an agent's shell and by the guard; `FLEET ON` reaching a teammate mid-task with its rules; start needing your claim; worktree, branch and `node_modules` link; the main checkout staying clean; the slot limit; `hk` working from inside a worktree; the collision guard through worktree paths; merge refused with uncommitted work or without a review; verdicts (a MUST blocks approve, changes need a finding, the round limit accepts); merge removing the worktree and branch; a conflicting merge aborted cleanly with the worktree kept; drop with and without `--force`; a dev port per worktree, freed on merge; the setup script running inside the worktree with its id, port and the main checkout, a failing one reported with its output and the worktree kept, `hk fleet setup` rerunning it; sweep classifying keep, safe, stale, orphan, check and branch-only, removing nothing without `--apply` and only safe and orphan with it, never the board's worktree; the leftover notice at session start; the agent-teams brief; the autonomous next step naming free slots and skipping blocked tasks; fleet off. Team memory: remember, duplicates, secrets and long tokens refused, an empty line refused, union merge, a teammate's line reaching another machine, invisible characters stripped, search, forget, the cap (25, 60 under max, `HK_MEMORY_LINES`), back after `/compact`, from inside a fleet worktree, under comms. Run on macOS with the stock bash 3.2 and BSD awk. Not run live with real builder agents in parallel.
- **Usage (4.4)**: the token thresholds (including a 1M-context model and the env overrides), the once-a-session `MODEL:` notice (Opus only, silenced by `HK_MODEL_OK`), the wake settle window (two events, one wake carrying both), mode lines that don't wake an idle agent but still arrive at its next prompt, `wake_settle`'s default, kickoff/pivot/night/design without a model switch and delegating to `planner`, and the builder hand-off in autonomous next steps and every night-shift step.
- **Design (4.3)**: checks that `hk skill` prints the bundled guide from anywhere and refuses unknown names, the design rules are injected (and silent when paused), `install-project` and `hk id-check` flag placeholder identities and stay quiet for real ones, the new templates (PLAN.md lines, `.hackathon/ref/` ignored), and the new command and agent files. The `designer` agent itself was not run live before release.
- **Lean (4.2)**: 54 more checks: the setting and profiles, rules injection, the Claude Code settings merged into and removed from `settings.local.json` (yours kept, teammates follow), the flail guard (second identical failure, success resets, numbers normalised, silent when off or paused), the code map (exports, Python defs, binaries skipped, capped, refreshed after a commit, gitignored), per-task usage read live from transcripts with subagents, the size-aware `/clear` advice after `hk done`, the collision guard inside a subagent. Live: the A/B above, and the autonomous `builder` hand-off after a `FRESH CONTEXT` notice.
- **Night shift (4.1)**: 87 more checks, simulated with three clones as three teammates: the plan's validation; humans-only start (agent shell, guard, settings); tasks and dependencies from the plan; guard and stop check on for the shift and restored after; night rules and status line; presence at session start; reviewer assignment to an active teammate; `done` refused before approval; review requests and verdicts reaching the right agent mid-task; `approve` refused with a MUST; findings filed; round 2 to the same reviewer; the round limit (accepted + one follow-up, no follow-up of a follow-up); the goal check added when the board empties and waking idle agents; goal gaps adding tasks and waking others; goal met ending the shift; the shift ending on the time limit and on the budget; the morning report (goal, reason, Done-when results, tonight's tasks only, review rounds, ideas for the humans); working alone (self-review through the critic); an agent stopping the shift. Not yet run with real agents overnight.
- `tests/run.sh`: **538 checks** before 4.1 (v3.1's 255 and hybrid-v1's 150, adapted to the plugin layout, plus v4's: settings and profiles, rules injection and compaction, pause/resume/off including git hooks, clock thresholds, notification toggles, collision modes, config protection, team rules, auto-approve, the `deep` nudge, mode rules travelling with mode changes, the usage log, the guard following settings, v3 migration, the launcher finding the plugin), on Linux; CI runs it on Linux, macOS and Windows. shellcheck clean; `claude plugin validate` passes cleanly (MIT licence).
- **Live** (Claude Code 2.1.325, plugin loaded with `--plugin-dir`, a fresh project with a local remote): `/hackathon:setup` end to end (project pieces, board, event section, profile with the confirmation prompt, commit; the status line); `/hackathon:kickoff` phase 1 on Opus (web-checked ideas, `judge` scores, top 3, stopped for the pick) and phase 2 (lean plan, `t0-scaffold`, commit); pause (nothing injected, status line says paused) and resume (rules, clock and identity back); a session without the plugin (no rules, no commands). Found and fixed live: setup skipped the profile question (now mandatory), web tools prompted on every search (now allowed).
- Not tested live: installing from the GitHub marketplace (only `--plugin-dir`), `/hackathon:off` with a marketplace install, macOS/Windows sessions, a real multi-person event. When testing live on a machine with a machine-wide Discord webhook, set `XDG_CONFIG_HOME` to a scratch folder or `hk discord off` in the test project first: the harness posts its own events.
