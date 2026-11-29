---
trigger: manual
---
Max usage (usage isn't the limit on this team; this replaces the lean rules and the Models and Tokens lines above):
- Models: run every agent on the strongest model. Start the main session on Opus, and pass `model: opus` when you start `builder`, `scout`, `build-fixer`, `reviewer` or `critic`. Never trade quality for tokens.
- Parallel: hand independent work to agents at the same time instead of one after another (fleet rules, when fleet is on). Two agents still never edit the same files.
- Verify fully: after every slice run `npm run check` and the smoke script, then walk the demo path with Playwright and look at the screenshots. Don't wait for /hackathon:demo-check.
- Look things up freely: context7 for every API you aren't sure of, `scout` or `deep` for any question about the repo or a library.
- Review everything: a fresh `reviewer` (or `critic`) reads every diff before it merges, not only near the deadline.
- Kept from lean because they make builds better, not cheaper: scaffold with generators and CLI adds (the starter in PLAN.md), never hand-written boilerplate; edit, don't rewrite whole files; orient from `.hackathon/MAP.md` and the task card's `files:`; two failed fixes of the same thing go to `build-fixer` or `deep`, never a third blind try; start the dev server as `npm run dev > .hackathon/dev.log 2>&1 & echo $! > .hackathon/dev.pid` and stop it with `kill $(cat .hackathon/dev.pid)`, never `pkill -f`.
- Context: a long session still loses track. At a milestone with a big context, /hackathon:checkpoint then /compact, for focus rather than cost.