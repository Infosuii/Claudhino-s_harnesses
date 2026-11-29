# hackathon-devin (Devin plugin)

The hackathon team harness for **Devin** — the same engine, board and events as the Claude
Code `hackathon` plugin, packaged as a Devin plugin (skills, rules, hooks, MCP, subagents).
A team can mix Devin sessions and Claude Code sessions on the same repo: every agent
coordinates on the shared `hackathon-state` branch, so claims, DONE/ASK events, decisions
and team memory work identically on both sides.

## Install

In the Devin web app: Settings → Plugins → install from
`https://github.com/CriticalRegion/Claudhino-s_harnesses` (subfolder `hackathon-devin-v1`),
or ask Devin to install the plugin `CriticalRegion/Claudhino-s_harnesses` at path
`hackathon-devin-v1`.

In the Devin CLI:

```bash
devin plugins install CriticalRegion/Claudhino-s_harnesses#hackathon-devin-v1
```

## Per hackathon

In your project session: `/hackathon-devin:setup`, then `/hackathon-devin:kickoff`.
Teammates install the plugin and run `/hackathon-devin:setup` too — or the Claude Code
`hackathon` plugin (see the repo README) if they are on Claude; both join the same board.

## What's different from the Claude Code version

- Commands are Devin skills: `/hackathon-devin:<name>` (setup, kickoff, claim, slice,
  handoff, demo-check, design, night, fleet, ...).
- Helper agents (planner, judge, designer, deep, builder, critic, build-fixer, reviewer,
  scout) are plugin subagents in the CLI/Desktop; in a **cloud Devin session** run each as
  a child Devin session — the skills that use them say how.
- Team events arrive on your next prompt or tool call (Devin hooks can't wake an idle
  session mid-thought). Everything still lands; it's just delivered at the next beat.
- The flail guard and the pre-compact handoff are not wired (Devin has no
  `PostToolUseFailure`/`PreCompact` hook); the post-compact hook re-injects the rules.
- The guard's "ask" decisions are advisory context on Devin (it has no ask permission
  level); hard "deny" decisions still block.

Everything else — the setup interview, profiles and toggles, the deadline clock, claims
with one winner, stale-claim takeover, contract alerts, autonomous and solo modes, fleet
worktrees, the night shift, Discord, team memory, the lean/demo-first rules — is the same
`hk` engine the Claude Code plugin uses. Full guide: [GUIDE.md](GUIDE.md).
