# Postmortem: Oxford FinHack 26 (Sun 29 Nov 2026, Oxford Edge)

## Result
Not a finalist. Team: @abhi, @om, @tudor, @sanjiv.

Built: **Frontline**, an AI caseworker for councils. A missed council-tax payment opens a case; a live Gemini agent talks to the resident in en/es/ar, checks reviewed rule "skills" (Oxford CTR, single-person discount, payment arrangement, debt-advice and broadband signposts), drafts the paperwork, and a caseworker approves. Next.js + Vercel + Neon. Live: https://oxford-finhack-26.vercel.app

## Why we lost (judges' criteria: Problem & Insight 25, AI 20, Prototype 20, Commercial 20, Pitch 15)
- **Problem & Insight / Pitch:** winners "knew their stuff more and had a more explainable and feasible idea". Ours took a paragraph to explain (council revenues teams, CTR rules per council, three exits, two doors, Commons). A mentor at ~14:18 said "I do not see how this helps anyone"; we answered by adding features, not by sharpening the story.
- **Commercial:** the buyer (council revenues and benefits team) was credible on paper, but the value line ("saves the council time, money, resources") was only rewritten at 14:05-14:40 and the pitch was rebuilt three times (t8, t9, final script at 15:55).
- **Prototype:** strong (live agent, real queue writes, 150 tests, hosted demo green from 12:34), but by the end the product was five surfaces (console, phone assistant, dashboard, /check, Commons, plus /app glass resident app at 15:45), so no single flow was rehearsed enough to tell simply.

## What worked
- Idea chosen before 11:15 and a frozen `contracts/types.ts` by 11:39; four people built in parallel with almost no file collisions.
- Hosted vertical slice green at 12:34 (M2 target 12:45), live Gemini turns in three languages by 13:06.
- Board + team memory caught real gotchas once (Vercel deploy is manual, maplibre version, dev server reload loops, Gemini model availability).
- Honest labels and `FAKE:` markers held throughout; Devin wrote the Cambridge skill (PR #3) with evidence.

## What wasted time
1. **UI (the biggest sink, per the team).** Design locked 11:43, then Revision 1 at 12:25 (3D block map), Revision 2 at 13:17 ("look like a funded launch"), a Bloomberg-style console rebuild, dashboard restyles up to 15:45 (blue tint, rounder cards), and a second resident app (glass mockups, `/app/[caseId]`) wired in at 15:45. Hours of four people on look, not on the story judges score.
2. **Direction churn after the feature stop.** Planned hard stop 14:30; three re-plans (14:05, 14:20, 14:40), new tasks t8-t14, code commits until 15:55.
3. **Deploy access:** t2-deploy blocked 11:45-12:31 (no Vercel CLI login / team grant on the agent's machine).
4. **Model key:** Gemini free tier hit 15 req/min at 13:45, then a 402 prepayment error at ~14:47-15:03, so the hosted live agent fell back to scripted turns during final checks.
5. Cambridge/Devin step built then cut from the demo at 12:23.

## Winning projects
Specific winners not recorded. The team's read: they understood their domain better and pitched a problem and solution that was easy to explain and obviously feasible.

## Lessons saved (hk lesson)
See `hk lessons`; the lines added from this event are dated 2026-11-29.
