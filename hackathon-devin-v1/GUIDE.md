# hackathon-devin — guide

This variant shares its engine (`bin/hk`), rules, agent profiles, templates and playbook
with `hackathon-team-v4`. Read `hackathon-team-v4/GUIDE.md` for what every piece does, why,
and how to tune it; this file covers only the Devin deltas.

## Layout

```
hackathon-devin-v1/
├── .devin-plugin/plugin.json   # Devin plugin manifest (name: hackathon-devin)
├── AGENTS.md                   # always-on orientation rule
├── hooks.json                  # Devin-format lifecycle hooks
├── .mcp.json                   # context7 + playwright MCP servers
├── bin/
│   ├── hk                      # the shared engine (same file as v4, plus HK_HOOK_FORMAT=devin)
│   ├── hhw / hh.js             # guard, monitor, stop check (devin-aware output)
│   └── hkd                     # Devin hook adapter: wraps hk, translates output dialect
├── skills/<name>/SKILL.md      # the 25 commands, as Devin skills (/hackathon-devin:<name>)
├── rules/*.md                  # trigger: manual — injected only by `hk rules`
├── agents/*.md                 # helper-agent profiles (CLI/Desktop subagents)
├── templates/, playbook/, skills/frontend-design, skills/unslop
```

## How the adaptation works

- **Hook dialect**: `hkd` sets `HK_HOOK_FORMAT=devin`; `hk`/`hh.js` then emit Devin's JSON
  (`{"decision":"approve"|"block","reason":...}` and `additionalContext`) instead of
  Claude's `permissionDecision`/`decision.behavior`. Plain-text output (rules, clock, TEAM
  lines) is wrapped in `additionalContext` tagged with the event name.
- **Tool names**: Devin's `exec` maps to the engine's `Bash`; `edit`/`write`/`MultiEdit`/
  `notebook_edit`/`read` map to the file-tool checks. `.devin/` paths are exempt like
  `.claude/`.
- **Missing events**: Devin has no `PostToolUseFailure` (flail guard dropped),
  `PreCompact` (replaced by a `PostCompaction` hook that re-injects rules + pending
  events), `SessionEnd`, or async re-wake hooks (`hk watch`/`_cost` are not wired — no
  idle wake-ups, no transcript-based cost log; `hk cost` still reads the board's COST.md).
- **Plugin root**: hooks resolve the plugin dir from `$CLAUDE_PLUGIN_ROOT`/`$PLUGIN_ROOT`,
  falling back to `.hackathon/.plugin-root` (written by `hk install-project`), so hooks
  work even if neither variable is expanded.
- **Subagents**: `agents/` is verbatim v4. They load on Devin CLI/Desktop; in cloud
  sessions, skills tell the agent to spawn a child Devin session with the same profile.
- **`hk` on PATH**: the SessionStart hook symlinks `bin/hk` into `~/.local/bin`; the
  project launcher `.hackathon/bin/hk` (from `hk install-project`) also works.

## Testing what was actually tested

- `hk` hook commands (`pretool`, `permit`, `peek`, `rules`, `session-start`, `autostop`)
  run against a scratch git repo under `HK_HOOK_FORMAT=devin` and emit Devin-format JSON.
- `hooks.json`/`plugin.json` parse as JSON; every skill has `name` + `description`
  frontmatter; every `/hackathon:` reference became `/hackathon-devin:`.
- `tests/run.sh` (in this folder) runs the checks; add it to CI next to the v4 tests.

Known limits vs v4: no mid-idle wake-ups, no flail guard, no pre-compact handoff, guard
"ask" is advisory, plugin subagents are CLI/Desktop-only, and Devin hooks are best-effort
(fail open) per the Devin plugin docs.
