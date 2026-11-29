---
name: security-scan
description: "Pre-submission security check - committed secrets, keys in code, hidden prompt-injection characters, guard status, public board branch"
---
*Codex: this is the harness's `/hackathon:security-scan` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. Run `hk hh scan` (deterministic; no network except one ls-remote).
2. For each FAIL, fix it now if it's in this repo: `git rm --cached <secret file>` and add it to .gitignore; move hardcoded keys to `.env` and read them from the environment; delete hidden unicode. Tell the human to ROTATE any key that was ever committed or pushed.
3. WARN items: explain each in one line and what the human should do (e.g. `.hackathon/bin/hk archive --delete-remote` in their own terminal after submitting, if the repo is public).
4. Report in at most 8 lines.
