---
name: pulse
description: "Time-and-credits forecast - will our time and plan limits last to the deadline, which tasks are sinking, and exactly what to cut, reassign or switch to a cheaper model (runs hk pulse; proposes, never acts) Input: [--json] [--quiet]"
---
*Codex: this is the harness's `/hackathon:pulse` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Arguments: $ARGUMENTS
Read-only forecast from what the board already records. It proposes; the human or the orchestrator decides.
1. **Gate.** `hk config get pulse 2>/dev/null` = `off`, or `HK_OFF_pulse=1` in the environment: say "pulse is off (hk config set pulse=on)" and stop. If `hk pulse` is not installed, say "update the harness: hk pulse needs the extension" and stop.
2. **Run it.** `hk pulse $ARGUMENTS`. It prints PULSE OK|AT RISK|CRITICAL, then TIME, SINKS, CREDITS, LIMITS, TOP and at most 5 numbered decisions, and logs one FYI `PULSE` line to the board (at most every 20 minutes). A line that says what is missing (no board, no deadline, no usage yet) is the answer: pass it on and stop.
3. **OK:** print the first line and the DO line, nothing else (under 15 lines in total).
4. **AT RISK or CRITICAL:** turn each numbered decision into the exact commands, one block, for the human or orchestrator to approve:
   - cut a task: `hk release <id>` (the owner runs it), then `hk log "NOTE cut <id>: off the demo path"`.
   - reassign: the owner runs `hk release <id>`, the new owner `hk claim <id>` (`hk claim <id> --take` once the card shows stale).
   - resize or cap: `hk size <id> s`, `hk budget <id> <tokens>`.
   - hold claims or ask a person: `hk log "ASK @name: ..."`.
   - cheaper model: say which builder to switch and why (`hk config get route` shows the size routing); it is a choice for that person, not a command.
   Never weaken a gate (verify, demo-check, review, the feature stop) to buy time.
5. **Never** run a release, claim or reassignment yourself, never edit code or the board files, and never push. Say "approve and I will run these" and wait. Keep the whole reply under 15 lines.
