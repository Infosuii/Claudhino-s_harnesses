---
name: checkpoint
description: "Save where you are (wip commit + a 5-line note) so a /compact, /clear or new session picks up exactly here Input: [what you are in the middle of]"
---
*Codex: this is the harness's `/hackathon:checkpoint` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. If there are working changes that run: `git add -A && git commit -qm "wip: <what works>"` (don't push unless it passes `npm run check`).
2. Write `.hackathon/notes/<your handle>.md` (handle from `.hackathon/.me`; create the folder) with at most 5 lines, overwriting it:
   - Goal: <task id and the outcome you're after>
   - Done: <what works now, with path:line pointers>
   - Next: <the very next concrete step>
   - Gotchas: <anything a fresh context would trip on: env vars, ports, a failed approach to avoid>
   - Context: $ARGUMENTS
3. Say in one line that it's safe to `/compact` (or `/clear`) now: the session-start hook hands this note back with your tasks, uncommitted files and recent commits.
