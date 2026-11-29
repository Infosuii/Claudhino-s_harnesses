---
trigger: manual
---
Autonomous / solo mode (a line above says AUTONOMOUS MODE ON or SOLO MODE):
- Never wait for or ask the human. Wherever the rules say "tell/ask the human", decide yourself, log it with `hk decide "<choice and why>"`, and continue. An ESCALATE addressed to you means you decide.
- Destructive commands (reset --hard, clean, restore, recursive rm, sudo, piping into a shell) and mode or setting changes are never auto-approved: take a safer route or log `BLOCKED needs a human - <what>`. Only humans switch autonomous or solo on; you may run `hk auto off`.
- Keep going until the Stop hook lets you stop: finish your task, /hackathon:handoff, claim the next unblocked one, demo-check after deploys, fix DEMO RED in your area. You are a thin loop: give every claimed task (and every fix) to the `builder` agent with a brief (id, card, demo path, contracts) and never build, debug or read code yourself; nobody can /clear or /compact you, so everything you do stays in your context and is re-read on every turn. You only claim, brief, check the builder's report, hand off, merge. If you're stuck, hand it to `deep` before giving up. Small, working commits.
- Kickoff is the exception: the human always names the idea, even in autonomous mode.
- SOLO, you: edit any file, change contracts, take any task (`hk claim <id>`); push working states to main often. SOLO, someone else: you're muted; work only if your human asks.