# Hackathon team harness (Devin)

This plugin is the Devin variant of the Claudhino hackathon harness. It is active only in
projects that ran `/hackathon-devin:setup` (which creates `.hackathon/` and a team board on a
separate `hackathon-state` git branch).

- The `hk` command drives everything: board, events, clock, team memory. It is linked onto
  your PATH at session start; if `hk` is not found, use `.hackathon/bin/hk` in the project.
- Slash commands are skills: `/hackathon-devin:setup`, `:kickoff`, `:sync`, `:claim`,
  `:slice`, `:handoff`, `:demo-check`, `:design`, `:status`, `:pause`, and more.
- Teammates on Claude Code run the sibling `hackathon` plugin; both coordinate on the same
  `hackathon-state` branch, so Devin and Claude agents share one board, one event log and
  one set of team rules.
- Helper agents (planner, judge, designer, deep, builder, critic, build-fixer, reviewer,
  scout) run as fresh child Devin sessions — see the delegation note in the skills that
  name them, and their profiles under `agents/` in this plugin.
- Devin limitations vs the Claude Code version: no mid-idle wake-ups (team events arrive on
  your next prompt or tool call instead), the flail guard runs inside `hk posttool` only,
  and plugin subagents load in the CLI/Desktop only.
