# hackathon-panel

A panel beside the chat for the [hackathon harness](../hackathon-team-v4/) (the `hackathon` plugin), so you don't have to type every command.

- **Top**: time left and the phase (building, polish, feature freeze), your handle, the modes (AUTO, SOLO, NIGHT, full build, paused) and the last demo check.
- **Next**: the one or two things worth doing now, changing through the day: set up, kickoff, lock the design, build or hand off your task, claim the next ready one, cut scope, ship, pitch, postmortem.
- **Board**: the whole team's open tasks, each with its owner or what it waits on; Claim on ready tasks, Build and Hand off on yours, and Refresh (`hk sync`) to fetch teammates' changes now instead of within the harness's usual 15-20 seconds.
- **Team feed**: the last board events, the ones addressed to you highlighted.
- **Modes**: stop autonomous mode or the night shift, pause or resume the harness. Turning autonomous mode or the night shift **on** is for humans in their own terminal (`hk` refuses it inside Claude Code), so those buttons copy the command for you to paste.

It reads the board files (`.hackathon/state/`) every 5 seconds and runs `hk` for board actions, so it costs no tokens; only the slash-command buttons start a model turn. Open it with `/hackathon-panel`; it opens by itself in a project that uses the harness.

## Install
```
/plugin marketplace add CriticalRegion/Claudhino-s_harnesses
/plugin install hackathon@claudhino
/plugin install hackathon-panel@claudhino
```

## Develop
`claude plugin validate hackathon-panel` and `claude plugin test hackathon-panel` (5 tests: board parsing, the next step through the day, humans-only switches copied not run, the pane and its buttons on every surface, no project). `tsc -p hackathon-panel` once Claude Code has loaded it (it writes the API types to `.claude-plugin/types/`).
