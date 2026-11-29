# Hackathon team harness for Codex (ChatGPT)

The [hackathon harness](../hackathon-team-v4/) as a Codex plugin. It runs the same engine (`bin/hk`, `bin/hh.js`) as the
Claude Code and Devin plugins, so a team mixing Codex, Claude Code and Devin shares one board, one event log and one set
of team rules on the `hackathon-state` branch.

**Status.** Checked against Codex CLI 0.172.0: it accepts this repository as a marketplace, installs the plugin, lists
its skills as `hackathon:<name>` and registers its MCP servers. The hooks are covered by `tests/run.sh`, which runs each
one the way `hooks/hooks.json` wires it, in the Codex hook dialect. What has not been done is a logged-in Codex session
with the hooks trusted; if something is off there, `tests/run.sh` is the place to pin it down.

## Install

```
codex plugin marketplace add CriticalRegion/Claudhino-s_harnesses
```

Then install **Hackathon team harness** from the "Claudhino's harnesses" source in the Plugins Directory (ChatGPT desktop
app or Codex) and restart. The plugin runs on your machine: it needs `git`, `bash` and Node.js 18+.

Two things Codex asks of you once:

1. **Trust the hooks.** Codex does not run a plugin's hooks until you have reviewed them: `/hooks` in the CLI, or
   Settings > Hooks in the desktop app. Until then the rules, the team events and the guard do not run (the skills and
   the board tools still work).
2. **Set the project up.** Ask for the `setup` skill ("set up the hackathon harness"). Teammates do the same; it only
   asks their name.

## What you get

- **Skills**, one per harness command: `setup`, `kickoff`, `sync`, `claim`, `slice`, `handoff`, `verify`, `demo-check`,
  `design`, `status`, `night`, `fleet`, `ship` and the rest. Where the harness's text says `/hackathon:claim`, that is
  the skill `claim`.
- **Hooks**: the rules and the team board at session start, team events with each prompt and after each tool call,
  the collision check and the safety guard before a tool runs, autonomous mode at Stop.
- **The board as MCP tools** (`board_status`, `board_claim`, `board_done`, `board_log`, ...), so the board works even
  where `hk` is not on your PATH.
- **The dashboard**: `bash .hackathon/bin/hk ui` opens a local page with the clock, the board, the team and the feed.

## Where Codex differs from Claude Code

| | Claude Code | Codex |
|---|---|---|
| Waking an idle agent on a team event | yes | no: events arrive at your next prompt or tool call |
| The guard's "ask the human" | a permission prompt | refused, with the reason (Codex ignores a hook's "ask") |
| File edits | Edit / Write | `apply_patch`: every file a patch names is checked |
| Helper agents (planner, critic, ...) | plugin subagents | a subagent you start with `hk role <name>` as its instructions |
| Usage and context warnings, cost per task | yes | no (they read Claude Code's transcripts) |
| Windows | Git Bash | not covered: the hook commands are POSIX shell |

## Develop

`bin/`, `rules/`, `agents/`, `templates/`, `playbook/` and `skills/` are generated from `hackathon-team-v4` by
`node scripts/build-hosts.js`; edit the source there. The manifests (`plugin.json`, `.codex-plugin/plugin.json`),
`mcp.json` and `hooks/hooks.json` are written by hand. `bash codex.v1/tests/run.sh` checks all of it.
