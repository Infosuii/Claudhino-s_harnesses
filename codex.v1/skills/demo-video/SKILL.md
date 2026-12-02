---
name: demo-video
description: "Make the backup demo video in one go: write the steps from the demo path, record it headless with voice and captions, check it (hk demo-video) Input: [url to record]  (default: the Live URL in PLAN.md, else the local dev server)"
---
*Codex: this is the harness's `/hackathon:demo-video` command as a skill; wherever the harness writes `/hackathon:<name>`, use the skill of that name. `$ARGUMENTS` below is whatever the user wrote with the request. `hk` is `bash .hackathon/bin/hk` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is `bin/hk` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of `hk role <name>` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*

Context: $ARGUMENTS
A backup video WITH sound, made by a script: both past events ended with a silent GIF or none. Demo data only: never real personal data, real names, emails, phone numbers, keys or tokens in the steps or on screen.

1. Read `.hackathon/PLAN.md` (One-line pitch, Demo path, Live URL) and, if it exists, `.hackathon/PITCH.md`'s `## Backup video shots` section. The URL is $ARGUMENTS, else PLAN.md's Live URL, else the running dev server (check it answers: `curl -sI <url>`; if nothing answers, say so and stop).
2. Write `.hackathon/demo-steps.md`, one step per line (`#` lines are comments):
   `goto <url>` | `click <visible text or css>` | `type <selector> | <text>` | `press <key>` | `wait <seconds>` | `say "<caption and voiceover for what follows>"`
   - Aim for about 90 seconds (60-90): about 12-16 `say` lines of one or two short sentences each (macOS `say` reads about 3 words a second).
   - Open on a human line: who is hurting and why, before any UI talk. Then the demo path exactly as PLAN.md lists it, with `say` lines before each action describing what's about to happen. Give the one moment a judge remembers its own `say` and a `wait 2`. Close with the one-line pitch.
   - Click by the visible text a judge would read (`click Reserve a bed`); use CSS (`#id`, `[data-testid=...]`) only where text is ambiguous. Type only demo data (`12 Baker Street`, `maya@example.com`).
   - Start with `goto`. Use only steps that work on the live app today: nothing listed as `FAKE:` in PLAN.md is claimed as real in a `say` line.
3. Run `hk demo-video --check`. Fix any line it names (`line N: ...`) until it prints `steps OK`, and its estimate is 60-90 s.
4. Show the human the steps in ONE message (the file as it is, plus the estimate) and ask "Record it? (yes, or what to change)". Apply changes; don't re-ask for small wording fixes.
5. Network-proof: if `.demo-cache/` has recorded sponsor responses (from one run with `DEMO_RECORD=1`), `hk demo-video` records with `DEMO_REPLAY=1`: it starts the app that way when nothing is running at a localhost URL, and says so when an app is already running live. Run `hk demo-video` (add `--voice eleven` if ELEVENLABS_API_KEY is set and the team wants that voice). It takes about as long as the video. If it prints `FAIL line N`, fix that step and run it again; if it prints an install line (browser, ffmpeg), show it to the human and stop.
6. Report in at most 4 lines: the PASS/FAIL lines, where the file is (`.hackathon/demo/demo.mp4`, and `demo-720p.mp4` under 25 MB for upload forms), and its length. On PASS it has already run `hk demo recorded` and logged `DEMO-VIDEO` for the team. Remind them to watch it once, start to end, before relying on it.
