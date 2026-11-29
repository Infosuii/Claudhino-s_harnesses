---
name: status
description: "The harness at a glance - clock, modes, settings, your tasks, team, usage"
---
*Codex: this is the harness's `/hackathon:status` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Run `hk status`, and `hk cost --team` if there's a team. Summarise in at most 6 lines: time left and phase, active modes (autonomous / solo / demo-first / paused), the profile and any non-default toggles, your tasks, what's blocked or stale, usage, and any `VERSION SKEW` line as it is. If usage is the worry, `hk cost --why` says where this project's usage went and what would cut it (no tokens). The human would rather look than read: `hk ui` opens the dashboard.
