---
name: review
description: "Night shift - review a teammate's task branch with a fresh critic and record the verdict Input: <task-id>"
---
*Codex: this is the harness's `/hackathon:review` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Task: $ARGUMENTS
1. `hk brief $ARGUMENTS`: task, branch, round, the builder's note, the previous review, the Done-when list.
2. Check out the branch next to your work without touching it: `git fetch -q origin`, then `git worktree add --detach .hackathon/rev/$ARGUMENTS origin/<branch>` (if it exists already: `git -C .hackathon/rev/$ARGUMENTS checkout -q --detach origin/<branch>`).
3. Give the `critic` agent the brief and the worktree path; wait for its verdict. Don't review it again yourself (that doubles the tokens); only sanity-check that each MUST has a path:line and a fix.
4. Write the critic's findings to `.hackathon/notes/review-$ARGUMENTS.md` (numbered MUST/SHOULD/NIT lines, then the Checks line).
5. `hk verdict $ARGUMENTS approve|changes|block .hackathon/notes/review-$ARGUMENTS.md` (approve only with no MUST). The builder's agent is notified.
6. `git worktree remove .hackathon/rev/$ARGUMENTS` and go back to your own work. Report in one line.
