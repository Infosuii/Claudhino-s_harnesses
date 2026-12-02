---
name: originality
description: "Check an idea is original before you commit to it - closest past winners and bank ideas, 3 web searches, a proceed / twist / drop call (read-only, about 3 minutes) Input: [the idea in 1-3 sentences, or several ideas one per line; default: PLAN.md's One-line pitch]"
---
*Codex: this is the harness's `/hackathon:originality` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Idea: $ARGUMENTS
Report only: nothing here edits files. Aim for under 3 minutes.
1. The idea is the argument above. If it is empty, use the "One-line pitch" in `.hackathon/PLAN.md`; if that is empty too, say "give me the idea in 1-3 sentences" and stop.
1b. SEVERAL ideas (one per line, or a kickoff shortlist): write them to a temp file as `name | idea`, run `hk originality --batch <file>` once (under 3 seconds), show its one-line verdicts as a table, then do steps 3-4 only for the one or two the human is leaning to (or the best DISTINCT one). For a single idea go on to step 2.
2. Run `hk originality "<the idea>"` (if `hk` is not on the path, use the plugin's `bin/hk`). If it prints that it is off or the bank is missing, say so in one line and carry on with step 3 alone. It is a keyword heuristic over about 1,200 sourced past winners and our 200 bank ideas, so treat the percentages as a prompt for judgement, not a verdict.
3. Run 3 web searches to check the idea does not already exist outside our list: (a) the product's mechanism + "app"; (b) the same + "hackathon winner"; (c) the user + the problem + "startup". Note only results that do roughly the same thing for the same person.
4. Report in at most 15 lines:
   - the verdict (DISTINCT / OVERLAPS / CLONE) and the single strongest overlap, with its link;
   - the 2-3 closest matches with links (past winners, bank ideas, web hits that are real products);
   - 3 concrete twists that make it clearly different: change who it serves, the mechanism, or the moment it happens (never cosmetics such as a new name, colour or UI);
   - the call: **proceed** (DISTINCT, or the overlap is a different user or mechanism), **twist** (OVERLAPS or a web hit that does the same: pick the best of the 3 twists and say it in one line), or **drop** (CLONE of a winner or a live product with the same user, mechanism and moment).
5. If the team board is on, log one line: `hk log "ORIGINALITY <DISTINCT|OVERLAPS|CLONE> <idea name>: <strongest overlap, under 80 characters>"` (skip when there is no board). Use the radar's verdict unless the web searches found a product that does the same thing; then use the stronger of the two.
