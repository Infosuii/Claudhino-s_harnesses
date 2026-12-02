---
name: advise
description: "The Opus advisor - at a checkpoint, the 3 highest-leverage moves for the next hour, what to stop, one risk to the demo (a fresh advisor agent on Opus; it never edits code) Input: [a question to steer by, e.g. \"cut or keep the map?\"]"
---
*Codex: this is the harness's `/hackathon:advise` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Question: $ARGUMENTS
Report only: nothing here edits code or the plan. One run, about 20 lines back.
1. Run `hk brief --advisor` (the whole state in one screen, capped at about 12k tokens). Don't add files or logs to it.
2. Give the `advisor` agent that brief as it is, plus the question if there is one. It replies with MOVE 1-3, RISK and IDEA.
3. Show its reply as it is. Then `hk advise log "<MOVE 1, shortened to one line>"` (it logs `ADVISE +<minutes>m: ...` for the team and marks the checkpoint done).
4. If you orchestrate (`hk orch show`), turn the moves into the board now: `hk add` for new work, `hk assign <id> @name` for who takes it, `hk release` or a note for what stops. Otherwise say in one line who should (the orchestrator, or the human).
The harness raises a checkpoint by itself (an `ADVISOR: checkpoint due` line) after the skeleton ships, at the first DEMO GREEN, and 30 minutes before the feature stop; once each. `hk config set advisor=off` turns the checkpoints off.
