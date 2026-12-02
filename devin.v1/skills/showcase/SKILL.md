---
name: showcase
description: "The submission and proof pack in one go: architecture diagram with the sponsor tech on the live path, screenshots of the demo path, a judge-ready README and the submission form text (hk showcase)"
argument-hint: "[url]  (default: the Live URL in PLAN.md, else its local URL)"
---
Context: $ARGUMENTS
Judges score sponsor use and technical execution partly from what they see in 2 minutes: the README, a diagram, the screenshots. Run this right after the first DEMO GREEN, and again after the feature stop. It reuses PITCH.md (/hackathon-devin:pitch), `hk sponsor-check` and the backup video; it never commits.

1. Run `hk showcase $ARGUMENTS`. If it says nothing answers at the URL, start the app (the dev command in PLAN.md) and run it again; a missing browser prints its install line: show it to the human and carry on without screenshots. Each `note:` line names an input that's missing (PLAN.md, PITCH.md, sponsors): fix what you can (for sponsors written as a sentence, put one `- Name: what it does` line per sponsor under INTAKE.md's `## Load-bearing sponsor tech`) and run it again once.
2. LOOK at `.hackathon/showcase/architecture.svg` and two screenshots in `.hackathon/showcase/screens/` (the first page at 1280 and at 390). Hand them to a subagent if the session is long; keep only its findings. Check: every sponsor the demo needs is in the diagram and marked LOAD-BEARING; no screenshot shows an error, an empty state, a dev overlay or real personal data. A wrong screenshot is a bug for the screen's owner: say which page.
3. Edit `.hackathon/showcase/README.project.md` and `submission.md` (never the code, never PLAN.md):
   - Replace each `<fill in: ...>` with a specific fact from PLAN.md, PITCH.md, `.hackathon/state/LOG.md` or `git log --oneline`, or delete the line if there is none. Never invent a number, a user or a result.
   - Specific words, no buzzwords ("revolutionary", "seamless", "leverages", "cutting-edge", "AI-powered" on its own). Name the sponsor API and what it does on the demo path.
   - Honest: everything under "Mocked" stays; nothing marked `FAKE:` is described as real anywhere else. Keep README.project.md under 120 lines.
4. Show the human, in one message: the README's first 15 lines, the diagram path, the screenshot count, and the fields still to fill. Then: "Merge it into README.md? (`hk showcase --apply-readme` keeps the sections the old one has that this lacks; the old file is saved in .hackathon/showcase/README.before.md)". Run it only if they say yes. Don't commit: they review and commit.
