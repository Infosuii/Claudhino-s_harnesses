# Playbook: what won and what lost (read at every kickoff)

Shipped with the harness so every team gets it at kickoff. One line each: what to do and why. Dated team lessons: `hk lessons`. The full postmortems are in `playbook/postmortems/` (read them when a decision needs the detail).

## Won: Build Circuit 2026 (1st, voice + video agents track)

1. Choose the idea BEFORE the event. This team lost 76 minutes of build time to it, and the idea decided the result.
2. Pick a real problem people feel in one line (crisis, health, safety, justice). Judges ranked impact on a viable problem above technical skill.
3. Originality wins: combine several useful features into one product nobody has seen together, not one API call with a skin.
4. Make every sponsor API load-bearing. Best use of the track's tech (ElevenLabs deeply, VEED visibly) was part of the win.
5. Build both sides of the product when it is cheap (the person in need AND the responder). It made the demo feel like a real product.
6. Open the pitch on a human, emotional note and involve the audience. Show passion; judges notice when it is missing.
7. Budget real time for the demo and pitch (rehearse it, time it to the slot). It took far longer than planned.
8. Prepare a Q&A sheet: for every feature judges might ask about that you did not build, one line on how you would add it. Room to grow is judged.
9. Set a hard feature stop about 90 minutes before the deadline and hold it. Record a backup video WITH sound right after the first full green.
10. Get API keys, database and deploy access before kickoff, and give testers their own database so rehearsals do not corrupt the live demo.

## Lost: Oxford FinHack 2026 (not a finalist; strong prototype, weak story)

11. One user, one pain, one action, in one sentence a judge can say back. Winners were "more explainable and feasible"; our idea needed a paragraph (councils, rules per council, two doors, three exits). `hk pitch-check` gates it.
12. A strong prototype does not rescue an unclear problem. We had a live agent, 150 tests and a hosted demo green from 12:34, and still missed the final on Problem & Insight and Pitch.
13. When a mentor or judge says "I don't see how this helps anyone", that is a pitch problem: fix the story and the 5-minute script, never answer with new features (we added t8-t14 and coded until 15:55).
14. Lock the look once. After the vertical slice only the UI owner polishes; everyone else works on the story and the demo. Two revisions and restyles up to 15:45 were the biggest sink of the day (`hk design-gate`).
15. One demo flow, rehearsed. We ended with five or six surfaces (console, phone, dashboard, /check, Commons, a second resident app at 15:45) and no single flow rehearsed enough to tell simply.
16. The feature stop slipped for the second event running (planned 14:30, commits until 15:55). It is a board rule now: after `freeze_at` only `fix-*` tasks for a RED demo are claimed.
17. Write the commercial line early: who pays, and what it saves them, in numbers. Ours ("saves the council time, money, resources") was rewritten at 14:05-14:40 and the pitch rebuilt three times.
18. Free-tier model keys fail on demo day (Gemini: 15 requests a minute, then a 402). Put a paid key with billing on in the host before kickoff and load-test it: `hk preflight model`.
19. The person who deploys logs in to the host and links the project before kickoff; the deploy sat blocked 46 minutes on a machine without a Vercel login or team grant: `hk preflight deploy`.

## Lost: RetailHack 2026 (not a finalist) and Mistral Vibe 2026 (won the voice track, not the main)

20. A bundle of features is not an idea. RetailHack's Iris stacked photo intake, forecast, supplier search and orders; judges could not say what it was in one line. One cohesive idea, then build only what supports it.
21. A bad UI loses the room before the idea is heard. Build on Hack Design (`.design/`), pick a theme, lock the look once.
22. Originality is scored. GAMBIT (Mistral Vibe) was good and still lost the main track as "not an original idea"; the sponsor track rewarded how deeply we used Voxtral. Aim at the main track with a novel idea, and use the sponsor tech deeply to win the track too.
23. Choosing the idea ate the day at Build Circuit, Mistral and Oxford. Shortlist 2-3 per likely theme before the event (Hack-Ideas) and only confirm on the day.
24. Use the strongest model for hard work and let it delegate: Fable 5.2 on a Max plan carried the Mistral build.
