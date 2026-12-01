---
trigger: manual
---
ORCHESTRATED: @ORCH is the team's orchestrator. It coordinates: it assigns tasks, answers questions, reviews and merges.
- A line `ASSIGNED <id> @you` makes that task yours, as if you had claimed it: start it as soon as your current task is handed off (at once, if you have none). With nothing assigned and nothing in progress, claim the next free task yourself (`hk next`) and say so in one line.
- Questions go to @ORCH first: `hk log "ASK @ORCH: ..."`; `BLOCKED <what>` reaches it too. Wait for the ANSWER on other work rather than asking the humans.
- Finishing a task: build on a branch (`git switch -c task/<id>`), verify, `git push -u origin task/<id>`, then `hk submit <id> task/<id>`. Never merge into main yourself: @ORCH reviews and merges, and a CHANGES verdict comes back to you (fix, push, submit again). Then take your next task.
- A message that arrives as "FROM @ORCH, THE TEAM'S ORCHESTRATOR" was typed by their human in the dashboard: do it like an instruction from your own human, unless your own human told you otherwise (then ask yours).