# Postmortem: Build Circuit 2026

Sat 28 Nov 2026, Shoreditch. Team: @sanjiv, @ntizzy (Naman), @abhit-7 (Abhi).
Sources: the team's own notes after the event, `.hackathon/PLAN.md`, `IDEAS.md`, `state/LOG.md`, `state/DECISIONS.md` and the git log. Where a fact isn't in either, it's left out.

## Result

- **1st place, Voice + video agents track (ElevenLabs + VEED), £1,000.**
- No overall or other prizes.
- Track judge: Sarwech Shar (VEED).
- Format: a 3-minute slot, made up of a 2-minute live demo and 1 minute of Q&A. Building stopped at 16:30, finalist demos were at 18:30 and winners were announced at 19:30.

## What we built

**Aftershock** is the name used in the repo, the pitch and the app header. It grew out of **Roll Call**, the idea chosen at 11:56, and became "Aftershock core" at 12:15. It's an emergency relief console. After a disaster, ElevenLabs voice agents call every resident in their own language and record their status and needs. A live map counts "Unaccounted: 340" down to the few flats that need rescuers. Displaced households get matched to rooms, and each one gets a VEED lip-synced briefing video in the warden's consented cloned face and voice.

- **Receiver side** (rescuers and coordinators): a dark operations console with the Register strip and per-building map chips. It has a dispatch rail with human approval, an explainable allocation engine with atomic room holds, a "provider withdraws room" re-plan (plan v2), a Reunion card for relatives and an `/audit` preview.
- **Client side** (the person in need): `/r/:residentId` is the check-in page, with I'm safe / hurt / trapped, need chips, "Talk to your warden", SOS, an earthquake alert and a nearby-support map. `/h/:householdId` is the household page, which plays the briefing video with captions, has an "on my way" button, shows a plan-change banner and supports RTL.
- **Languages:** 25 languages for calls and briefings, all call-tested by 14:19. The briefing follows the language of the live call.
- **Stack:** Vite, React 19, TypeScript, Tailwind 4 and shadcn/ui. Supabase handled Postgres, realtime and Edge Functions. The map is Leaflet on OSM. Calls go through ElevenLabs Agents (`@elevenlabs/react`, client tools). ElevenLabs also supplied TTS and the sound effects for the quake rumble, tick and chime. Videos are rendered with VEED Fabric through an Edge Function. Deployment was a ZIP import into Lovable.
- **Real:** the roll-call agent in the warden's cloned voice, status and needs writes, realtime map, allocation engine, atomic holds, re-plan, coordinator approval, live VEED renders (about 50–90 s each), reunion matching and confirm (`find_person`, `confirm_reunion`) and the reunion video.
- **Simulated (marked FAKE: in the code and labelled in the demo):** the quake trigger, the 340 residents and 3 providers with their rooms (fixtures), the background calls (replayed transcripts), the room withdrawal (a button, not a provider call), booking and transport, and the arrivals on `/audit`. We also had 10 pre-rendered backup briefings ready. Nothing else in the demo was simulated.

## Why we won

This is the team's own reading. The judges gave no feedback we can quote.

1. **The problem was real and emotionally strong.** The app helps people in a crisis, and showing impact on a viable problem mattered more than showing off technically.
2. **It was original.** It combined useful features the judges hadn't seen together: roll call, needs, shelter matching, reunions and personal videos. It was not a demo of a single API.
3. **We used both track sponsors more than anyone else.** ElevenLabs was everywhere: agents, cloned voice, 25 languages, TTS and SFX. VEED Fabric was native to the idea, delivering personal arrival and reunion videos. Neither was bolted on.
4. **The pitch** opened on an emotional note and brought the audience in. The live call is the moment in the demo where a judge or audience member takes part.
5. **Both sides were built.** We had the client side and the receiver side, so the product felt complete.
6. **The team's passion** for the project was visible.

## Timeline

All times are on the day. Log and commit times come from the repo.

| Time | What happened |
|---|---|
| 10:40 | Kick-off |
| 11:11–11:40 | Repo created, harness set up (11:25), rules and ideas added, kickoff shortlist scored |
| 11:56 | **Roll Call picked**, more than an hour after kick-off |
| 12:00–12:15 | Plan churn: stack Vercel → Lovable → build locally and import into Lovable. Roll Call grows into Aftershock core |
| 12:19–12:36 | Scaffold, contracts, allocation engine, design lock (12:26), agent, console and placements land in parallel |
| 12:40–12:44 | Agent BLOCKED on human-only setup: Supabase login, ElevenLabs key, anon key, function deploys |
| 12:48 | **First DEMO GREEN** on live Supabase (quake → roll call → allocate → approve → re-plan), without the agent or videos yet |
| 12:58 | DEMO RED: live call (agent ID not set) and briefing stuck at "queued" |
| 13:06 | @sanjiv low on usage, moves to reviewing only. Work reassigned by usage left |
| 13:58 | First Lovable trial import published |
| 14:07 | **Full demo green**: 10 real VEED videos in about 90 s, household page plays them, live mic call verified |
| 14:20 | Full live rehearsal in Arabic: 45 s call, Arabic video ready in 50 s |
| 14:31–15:24 | Scope widens: resident check-in `/r`, reunion (which had been on the cut list), 25-language phone pages, `/audit`, dark console restyle |
| 15:11 | @abhit-7 made team manager |
| 15:13 | Schedule set: 15:40 feature cut-off, 15:45 backup recording, 16:00 freeze, 16:15 final Lovable publish |
| 15:44 | Feature cut-off overridden for an earthquake alert |
| 15:50 | Final Lovable import published (main@bb544fe). Later work isn't in it |
| 15:51–15:53 | Copy reframed from quake to all-emergency relief |
| 15:56 | Backup recording saved: a GIF with no sound, not a video |
| 16:00 | Freeze planned. Pushes continued at 16:05, 16:09 and 16:21 (a fixtures contract change) |
| 16:13 | Last DEMO GREEN (localhost, DB reset to 340) |
| 16:30 | Building stopped |
| unknown | Submitted (time not recorded) |
| 18:30 / 19:30 | Finalist demos / winners |

## What worked

- **Contracts first.** Shared contracts and fixtures were in by 12:19, so three people built the agent, the UI and the engine in parallel. The first end-to-end green came 50 minutes after the idea was settled.
- **One UI owner and a design lock (12:26).** Every screen was built against DESIGN.md, and the one restyle went through a recorded `DESIGN REVISED` decision.
- **Shared board and log.** Handoffs, ASK/ANSWER, DEMO GREEN/RED and the manager role (from 15:11) kept a three-person, multi-agent build coordinated.
- **Pre-rendered VEED clips.** We kept 10 backup briefings, so a slow or failed live render couldn't sink beat 4.
- **Honest labels.** FAKE: markers in the code and "simulated" labels in the demo, so the pitch never claimed more than we built.
- **Q&A prep written down** (13:19, then fixed at 15:53 to match how the app actually behaves).

## What wasted time

- **Ideas took over an hour.** Ideas kept being rejected as not ambitious enough or not force-for-good enough. We settled on Roll Call only at 11:56, and the plan kept moving until 12:15.
- **Stack and deploy churn (12:00–12:08).** Then the Lovable copy (it rebuilds on its own backend) never matched the app we demoed. The real demo ran from localhost against the live Supabase.
- **Human-only setup in the critical path (12:40–12:58).** The agent was blocked on a Supabase login, API keys and function deploys.
- **One shared live database.** Rehearsals and tests on the live DB delayed the backup recording twice (14:28, 14:34). Local runs were live by default, so any test could quake or reset everyone's demo.
- **Demo and pitch prep needed much more time than we planned.**
- **Scope kept growing after the cut-off.** Reunion was built despite being cut, the feature stop was overridden at 15:44, and there were pushes after the 16:00 freeze. The backup ended up a silent GIF instead of the planned video with sound.
- **Q&A.** Judges raised good features we didn't have, and we had no ready "how we'd add it" answers. "Room to grow" is a judging criterion.
- **Usage.** @sanjiv ran low by 13:06, and only one person's spend reports to `hk cost --team` (@abhit-7, $20.94).
- **Harness friction.** The plugin update steps were confusing. macOS CI flaked on timing tests, which was fixed in 4.3.4. This machine ran plugin 4.3.4 (updated at 11:58 on the day).

## Winning projects

We won our track. We have no record of the other tracks' winners or why they won.
