# Claudhino's harnesses

[![harness tests](https://github.com/CriticalRegion/Claudhino-s_harnesses/actions/workflows/harness-tests.yml/badge.svg)](https://github.com/CriticalRegion/Claudhino-s_harnesses/actions/workflows/harness-tests.yml)

Claude Code harnesses: drop-in project configs (rules, hooks, agents, slash commands, MCP servers) tuned for a specific kind of work. Each harness lives in its own folder and is self-contained.

## About

Claudhino is a hackathon harness for teams of 1-4 people, each running their own coding agent. It keeps every agent on the demo path, watches the clock, and coordinates the team through a board on its own git branch, so agents share **events, not conversation**. It plans with Opus and builds with Sonnet. Every UI comes from the team's design registry, and the project is checked against the judging criteria before the judges see it. It runs in Claude Code, Devin and Codex on the same board, and it can be paused or turned off per project, so Claude goes back to normal.

## The repos it's linked to

The harness draws on two of the team's private repos. `hk team-check` says whether your `gh` login can read them. Without access, the harness fails soft: it builds and ideates without them and never blocks.

### [Hack-Design](https://github.com/CriticalRegion/Hack-Design): the design registry

A shared design library that every UI is built from, cloned into a project at `.design/`.
- **Registry**: 139 copy-in React 19 + Tailwind v4 entries (components, page blocks, animations, backgrounds). They're harvested from the best open-source libraries and re-skinned onto one token system, so pieces from different sources look like one product. Token names match shadcn/ui.
- **Themes**: six themes (`ledger`, `signal`, `civic`, `atelier`, `studio`, `neutral`), each in light and dark and all WCAG AA. `npm run theme` generates a brand's own theme from one colour, adjusted until every contrast pair passes.
- **Command-line tools**: `find` ranks entries for a need, with use-when and avoid-when. `use` copies entries into a project with their dependencies and themes, or starts a new one with `--init`. `audit` checks a running page for console errors, overflow at 390px, accessibility, layout shift and motion under reduced motion, and saves screenshots.
- **Banks**:
  - `fonts`: 2,000+ open typefaces, 178 hand-picked for 26 occasions.
  - `fx`: 71 interaction touches such as cursor trails, easter eggs and interface sounds.
  - `mobile`: 30 mobile patterns with the iOS, Android and mobile-web convention for each, and 163 sources.
  - `3d`: a 3D guide with 20 specialised classes, the 15 causes of slop and 132 sources.
- **Beyond the registry**: `docs/REFERENCES.md` has about 60 real products and design systems to study, each with the screen or file to open (Salt, Primer, GOV.UK, Plane, Grafana, Midday and more). `docs/SOURCES.md` has about 30 libraries to harvest from, each with a may-copy licence verdict.
- **Taste checks**: `UNSLOP.md` and `MOTION.md` keep generated UI from looking generated. The repo also has a gallery (`npm run dev`) with live demos in every theme.

### [Hack-Ideas](https://github.com/CriticalRegion/Hack-Ideas): the idea bank

The team's idea research, which `/hackathon:kickoff` seeds from and `hk ideas` reads. It's cloned to `.hackathon/ref/` and kept out of git.
- **General idea bank** in five themes: money, health access, agents at work, civic and climate, and consumer and play. It was ranked over four rounds, with critiques of each idea and deep briefs for the 13 top ideas.
- **Past winners**: research on winning projects across US college, UK and European, AI-company, web3, fintech and retail, social-impact, online sponsor-challenge and other hackathons, plus the ones that became companies. `PATTERNS.md` lists what the winners have in common.
- **Event-specific sets**, such as the Lovable one-prompt ideas.
- **In the harness**: `hk ideas` prints the top 15 and the ideas that match the event's theme and sponsors from `INTAKE.md`. Kickoff uses them as starting candidates, and the Opus judge scores each one before you pick.

## Current: [`hackathon-team-v5`](hackathon-team-v5/) (Claude Code plugin, 5.11.0)

### What it does

**Before the event**
- **Setup interview** (`/hackathon:setup`): the event, deadline, judging criteria and weights, and the team. You pick a profile (**sprint**, **crunch**, **careful**, **max**, **comms**, **qualifier**) and any of ~25 toggles, shared by the whole team through the board.
- **Machine check** (`hk team-check`): one OK or FIX line per check, covering the plugin version against main, node, git, `gh` login, access to Hack-Design and Hack-Ideas, `.design/` installed, the model key and the deploy.
- **Research** (`/hackathon:research`): sponsors, judges, criteria, tracks and past winners go into `.hackathon/RESEARCH.md`. **Challenge intake** (`/hackathon:intake`) turns a pasted partner challenge into `INTAKE.md`.
- **Team lessons**: what past events taught ships with the harness (`playbook/LESSONS.md`, `hk lessons`), and every kickoff reads it.

**Choosing the idea**
- **Opus ideation, you pick** (`/hackathon:kickoff`, run by the Opus `planner` agent): 8-10 ideas from different angles, seeded from the team's idea bank (`hk ideas` reads Hack-Ideas and prints the top ideas plus the ones that match the theme and sponsors). Each idea is web-checked for "already exists" and scored by a strict Opus `judge` on the weighted criteria. You choose from the top 3, then get a lean plan and the first task. Already have an idea? `hk config set ideation=off`, and kickoff just plans yours. `/hackathon:pivot` switches to a runner-up later.
- **Pitch gate** (`hk pitch-check`): one user, one pain, one action, in one sentence. Kickoff adds no tasks until the pitch passes.
- **Preflight**: `hk preflight model` load-tests the project's model key (rate limit, billing, key and model). `hk preflight deploy` checks that the deploying machine has the host's CLI, is logged in and has the folder linked.

**Building**
- **Demo-first rules, switchable** to build-it-properly. A **deadline clock** moves agents into polish and then feature freeze, and the freeze is enforced: past `freeze_at`, `hk claim` takes only `fix-*` tasks while the last demo check is red. Rules are injected only while active, never into your CLAUDE.md.
- **Lean builds**: a fresh context only once a session is big, task cards and a generated code map instead of exploring, smoke checks, a flail guard that escalates after two identical failures, capped tool output, and usage per task on every DONE line.
- **Cheap to run**: the main session stays on Sonnet. Opus thinking runs in fresh-context agents (`planner`, `designer`, `judge`, `deep`), and unattended builds go to a fresh `builder` agent. `hk cost --why` says where a project's usage went, and `context_cap` has Claude Code compact by itself.

**Design**
- **Every UI is built from [Hack Design](https://github.com/CriticalRegion/Hack-Design)**, the team's private design registry, cloned to `.design/`. It has copy-in React + Tailwind components, six WCAG AA themes or one generated from the brand colour, a font bank, an interaction bank (one fun touch per page), platform conventions for phones, and 3D recipes with an anti-slop checklist. Each screen is checked by its browser audit. If the registry can't be cloned, it fails soft and nothing blocks.
- **The registry is the floor, not the ceiling**: `DESIGN.md` names two real products of the same shape to learn from. When a registry entry is only close, agents take the right piece from the vetted outside sources (within each source's licence) instead of settling.
- **Design lock** (`/hackathon:design`, the Opus `designer` agent): one `DESIGN.md` the whole team builds against. After the vertical slice, only the UI owner can revise it (`hk design-gate`, enforced on push). `/hackathon:design check` compares screenshots of the running app with the spec, and `unslop` cleans up AI-looking craft.

**The team**
- **Team board on its own git branch**: claims with one winner, dependencies and offline queueing. It never touches your code.
- **Live events**: a teammate's `DONE` on a task you depend on, an `ASK` to you or a contract change reaches your agent **mid-task**, or **wakes it when idle**, as one line. It has a loop guard, a collision guard, stale-claim takeover and contract alerts.
- **Team memory** (`hk remember`): what one agent learned reaches every agent on every machine.
- **Orchestrator mode** (`hk orch`): a human can give their agent the orchestrator role, so it assigns, answers, reviews and merges instead of building.

**Running without you**
- **Autonomous mode** and **solo mode**, switched on by humans, with a kill switch that works offline. The **`deep`** agent hands hard problems to Opus.
- **Night shift** (`/hackathon:night`, `hk night start --until 07:00 --budget 30`): agents build on branches, **critique each other's work** (a fresh `critic` agent, numbered MUST/SHOULD findings) and merge only what's approved. They run strict goal checks until the Done-when list passes or time or money runs out. `hk night report` gives the morning summary.
- **Fleet mode** (`hk fleet`, `/hackathon:fleet`): one person's agent runs several builders at once, each in its own git worktree and reviewed before it merges. The **max** profile drops every money-only cap and keeps the safety checks.

**Judging and shipping**
- **Judge-me** (`/hackathon:judge-me`): a fresh Opus judge scores the project as it stands, seeing only what a judge sees. You get the weighted score, the top 3 gaps with the cheapest fixes, and a yes or no on top 10%.
- **Sponsor check** (`hk sponsor-check`): whether each sponsor's tech is load-bearing, decorative or missing.
- **Demo check** (`/hackathon:demo-check`) walks the demo path in a real browser. `/hackathon:ship` is the final-hour checklist. `/hackathon:pitch` writes the tagline and submission text, and `/hackathon:security-scan` checks for committed secrets and hidden prompt-injection characters.
- **Postmortem** (`/hackathon:postmortem`) saves lessons that every future kickoff reads.

**Watching it**
- **Dashboard** (`hk ui`), which opens by itself when a session starts. It shows the time left, what needs you, the whole board with buttons, the team, each teammate's usage and the feed, live. You can also **prompt your agent** from it. A **Settings drawer** has every setting, grouped and searchable. It reads the harness's own files and runs `hk`, so it costs no tokens. `hk ui --app` opens it in its own window.
- **Safety**: guard, monitor, stop check, pre-push checks and config protection. Widening a safety setting needs a human. The rules, the board and a handoff note survive `/compact`.
- **Discord feed** (one forum post per hackathon), a **usage log** by model and teammate, and a status line with the time left and the usage left.

**Everywhere**
- **Three hosts, one board**: Claude Code (this plugin), [Devin](devin.v1/) and [Codex / ChatGPT](codex.v1/) run the same engine on the same branch. The board is also an MCP server (`hk mcp`) for any other agent.
- **Runs on** Linux, macOS and Windows (Git Bash), with over 1,300 end-to-end tests in CI on all three.

### Commands

`setup` · `research` · `intake` · `kickoff` · `pivot` · `design` · `sync` · `claim` · `slice` · `verify` · `build-fix` · `handoff` · `checkpoint` · `demo-check` · `judge-me` · `cut` · `cost` · `status` · `night` · `fleet` · `review` · `goal-check` · `pitch` · `security-scan` · `ship` · `postmortem` · `pause` · `resume` · `off`, each as `/hackathon:<name>`. Agents: `planner`, `designer`, `judge`, `deep`, `builder`, `critic`, `reviewer`, `build-fixer`, `scout`.

### Install

**Once per machine**, in Claude Code:
```
/plugin marketplace add CriticalRegion/Claudhino-s_harnesses
/plugin install hackathon@claudhino
/plugin install hackathon-panel@claudhino   # optional: the panel below
```
**Every hackathon**, in your project: `/hackathon:setup`, then `/hackathon:kickoff`. Teammates install the plugin and run `/hackathon:setup`, which only asks their name and Discord. `hk team-check` tells each person what to fix before the event.

**Devin teammates?** [`devin.v1`](devin.v1/) is the same harness packaged as a Devin plugin: `/hackathon-devin:setup` and the same commands as Devin skills. Devin and Claude Code sessions coordinate on the one `hackathon-state` branch.

**Codex (ChatGPT) teammates?** [`codex.v1`](codex.v1/): `codex plugin marketplace add CriticalRegion/Claudhino-s_harnesses`, install **Hackathon team harness**, trust its hooks (`/hooks`), then ask for the `setup` skill. Same board, same events. What differs is in its README.

**Rather click than type?** `hk ui` opens the dashboard in your browser (any host). [`hackathon-panel`](hackathon-panel/) adds a panel beside the chat with the time left, the modes, the board and feed, and buttons for the next step. `/hackathon-panel` opens it.

**Set up in one paste** (for a teammate's agent, or if you'd rather not type the commands):

````text
Set up the Claudhino hackathon harness (v5 plugin) for this project.
1. If the /hackathon:setup command isn't available, tell me to run these two commands myself in
   Claude Code and stop:  /plugin marketplace add CriticalRegion/Claudhino-s_harnesses
                          /plugin install hackathon@claudhino
2. Otherwise run /hackathon:setup and follow its interview with me. Ask me every question it asks;
   don't assume answers. Don't turn on autonomous or solo mode.
````

Short docs: [hackathon-team-v5/README.md](hackathon-team-v5/README.md). Full guide (every setting, tuning, troubleshooting, what was tested, and what each release added): [hackathon-team-v5/GUIDE.md](hackathon-team-v5/GUIDE.md).

## Previous: [`hackathon-team-v4`](hackathon-team-v4/) (4.7.1)

The last 4.x release, kept as it shipped and still tested in CI. `/plugin install hackathon@claudhino` installs v5, which reads a 4.x board as it is (a v4 project needs no migration), so there is nothing to keep v4 for unless you want to compare. What changed is in [the v5 guide, section 9c](hackathon-team-v5/GUIDE.md).

## Legacy: [`hackathon-team-v3`](hackathon-team-v3/)

The same harness as files copied into your repo (`install.sh`), at v3.1. It still works and is still tested in CI, but it's always on in a project (no pause/off), has no setup interview, and lacks the guard, monitor and stop check. A v3 project upgrades with `/hackathon:setup`, which offers to remove the copied files. Docs: [hackathon-team-v3/README.md](hackathon-team-v3/README.md).

## Licence
MIT, see [LICENSE](LICENSE). Parts of v4 and v5 are adapted from ECC (MIT); see [notices](hackathon-team-v5/THIRD_PARTY_NOTICES.md).

## Deprecated

Kept for reference only; they get no fixes. Use v5.

| Folder | Why it's deprecated |
|---|---|
| [`hackathon-team-v2`](hackathon-team-v2/) | Superseded by v3 and later (event notifications, macOS/Windows fixes, the plugin). A v2 board upgrades in place: `/hackathon:setup` in the project. |
| [`hackathon-team-v1`](hackathon-team-v1/) | Known bugs: board commands push unfinished code to main and report success when offline, and its `cp -r` install overwrites your README and `.gitignore` ([details](hackathon-team-v2/GUIDE.md#9-changes-from-v1)). |

## Conventions for adding a harness or a variant

- One folder per harness, named `<purpose>-<variant>-v<N>`, e.g. `hackathon-solo-v1`, `hackathon-team-v5`. Plugins are listed in `.claude-plugin/marketplace.json` (marketplace `claudhino`). Don't edit an old version in place when making a breaking change; add a new folder and move the old one to the Deprecated table.
- Each folder contains the files exactly as they should land in a user's repo (`CLAUDE.md`, `.claude/`, `.mcp.json`, ...), plus:
  - `README.md`: install in under 20 lines.
  - `GUIDE.md`: what every piece does, why, how to tune it, troubleshooting, and known limits.
  - `install.sh`: a non-destructive installer.
- State what was actually tested and how. Keep claims about token savings tied to a source.
- Tests for a harness live in its `tests/run.sh`; add it to `.github/workflows/harness-tests.yml` so it runs on Linux, macOS and Windows.
- Codex and Devin copies are generated: after changing `hackathon-team-v5`, run `node scripts/build-hosts.js` (CI runs it with `--check`).
- Update this README in the same commit.
