---
name: ship
description: "Final hour checklist - verify, deploy, security scan, README, demo script, submission text"
---
*Codex: this is the harness's `/hackathon:ship` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

1. `/hackathon:verify full`, then `git status` clean, code pushed, production deploy succeeds, `/hackathon:demo-check` on the live URL. Fix only blockers.
2. `/hackathon:security-scan`: fix every FAIL (committed keys, secrets in code); tell the human to rotate any key that was ever pushed.
3. Write the project README.md from PLAN.md, MAP.md and `git log --oneline` (don't re-read the source): what and why (2 lines), screenshot, live URL, how to run, stack, honest list of `FAKE:` items (`grep -rn "FAKE:" --exclude-dir=node_modules .`).
4. Write `.hackathon/DEMO.md`: a 2-minute script (hook, problem, live demo steps, why it wins, ask) timed per step. Tell the human to record a 60-90 second screen capture of the demo path now, before the freeze line (commits after the deadline may not count), as the fallback if the live demo fails on stage (and for submissions that need a video).
5. Draft the submission form text (title, tagline, description, built-with, links) and a 60-second pitch.
6. Run the `judge` agent with the live URL, and `/hackathon:design check` if there's a UI; apply only fixes under 10 minutes. Commit and push.
7. Usage: `hk cost --team` in one line. Remind the human: after judging, `/hackathon:postmortem` so the next hackathon starts with this one's lessons; if the repo is public, they run `.hackathon/bin/hk archive --delete-remote` in their own terminal so the team's LOG isn't published.
