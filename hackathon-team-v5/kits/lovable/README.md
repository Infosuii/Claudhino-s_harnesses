# Lovable

AI app builder: describe an app and get a hosted React (Vite, Tailwind, shadcn/ui) app with a backend, synced to GitHub.
Checked 2026-12-01 against the official docs.

**No-code kit: this kit has no API snippet.** Lovable has a REST API, but it only manages projects (list, publish, members) and its keys need a Business or Enterprise workspace. A hackathon team uses Lovable as the place it builds and hosts the front end, not as an API it calls.

## The 3 most demo-able things
1. **Prompt to a live URL in minutes**: a polished, hosted UI that judges can open on their phones.
2. **Build with URL**: a link that opens Lovable with your prompt, screenshots and a reference page pre-filled: `https://lovable.dev/#prompt=<urlencoded>&images=<png url>`.
3. **Two-way GitHub sync**: Lovable edits and your agents' commits meet in one repo (one branch at a time).

## Key / account
- Env vars: none. Sign up at lovable.dev. The built-in backend writes `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` into the synced repo's `.env`.
- Connect GitHub under Settings > Git (GitHub, GitLab or Bitbucket). Every plan, Free included.

## Free tier and limits (2026-12-01)
- Free: 5 build credits a day, 30 a month (reset 00:00 UTC, no rollover), plus a small monthly Cloud and AI grant.
- Pro from $25/month (100 credits), Business from $50/month. Hackathon sponsors often hand out Pro codes: redeem them before kickoff.

## Load-bearing in 60 seconds
**The one feature: the demo URL is the Lovable app.** Judges count Lovable as load-bearing when the screens they click were built and published in Lovable and call your real backend.
- 0-20 s: open the published Lovable URL (it is PLAN.md's Live URL).
- 20-45 s: the core flow calls your real routes (Supabase tables, the other sponsor kits), not mock data.
- 45-60 s: say "built in Lovable in N hours, synced to our repo", and show a screen changed live by a prompt if time allows.

How a team uses it on the day:
1. One person owns the Lovable project and syncs it to the team repo before kickoff.
2. Lock the look once (`/hackathon:design`) and paste DESIGN.md's tokens into the first Lovable prompt.
3. Agents work in the synced repo. Pull before each Lovable session and push after it, because sync is two-way on one branch.
4. Publish from Lovable (Share > Publish) and put that URL in PLAN.md as the Live URL.

## Gotchas
1. A git push does not republish the live site. Press Publish in Lovable after merging.
2. You can't import an existing repo into Lovable (export only). Start the project in Lovable, then sync.
3. Credits run out mid-event on Free. One owner prompts; everyone else edits the code in the repo.

## Docs
- Build with URL: https://docs.lovable.dev/integrations/build-with-url
- Git sync: https://docs.lovable.dev/integrations/git-sync-overview
- Plans and credits: https://docs.lovable.dev/introduction/subscription-plans
- Lovable API (Business): https://docs.lovable.dev/integrations/lovable-api
