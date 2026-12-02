---
name: intake
description: "Turn a partner challenge (pasted at the event) into .hackathon/INTAKE.md - judging criteria, load-bearing sponsor tech, 3 questions for the judges, the pitch template - which kickoff reads Input: <the partner challenge text, pasted>"
---
*Codex: this is the harness's `/hackathon:intake` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Challenge: $ARGUMENTS
1. If the challenge text is empty, ask the human in plain text to paste it (the partner's brief, as announced), and stop.
2. Run `hk intake template` and write `.hackathon/INTAKE.md` from it, from the challenge text alone (and `.hackathon/RESEARCH.md` or PLAN.md's Event section where they add facts). Under 60 lines, no filler:
   - Theme: the challenge's domain in one line of plain words (who, what, where). `hk ideas` matches the idea bank against it, so use the words an idea would use, not the partner's slogan.
   - Judging criteria: every criterion the challenge names, with its weight marked `(given)`. If it gives none, or no weights, guess them from the brief (the problem fit, use of the partner's tech, the demo, feasibility, the pitch) so they add up to 100, and mark each `(guess)`.
   - Load-bearing sponsor tech: each partner or sponsor API the challenge asks for, and what it must do that the product can't work without. Decoration (a logo, a hosting choice, one call nobody sees) doesn't count; say what would make it load-bearing.
   - Exactly 3 questions to ask the judges or mentors at the start, the ones whose answers most change what we build or how it is judged.
   - The one-sentence pitch template, filled in for this challenge: its user, pain, action and sponsor tech, as a first guess where the brief doesn't say (`hk intake check` refuses a pitch that is still the template; kickoff sharpens it).
3. Run `hk intake check` and fix every problem it names until it says `INTAKE OK`.
4. Commit it (`git add .hackathon/INTAKE.md && git commit -m "intake: <challenge>"`) and push if there's an upstream; with a team, `hk log "INTAKE <challenge>: .hackathon/INTAKE.md"` so everyone builds against the same criteria.
5. Report in at most 4 lines: the top two criteria with their weights (say which are guesses), the sponsor tech that must be load-bearing, and "ask these 3 questions now; then /hackathon:kickoff".
