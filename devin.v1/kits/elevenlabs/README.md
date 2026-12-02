# ElevenLabs

Voice AI: lifelike text to speech in 70+ languages, conversational voice agents, speech to text, voice cloning and sound effects.
Checked 2026-12-01 against the official docs (elevenlabs.io/docs).

## The 3 most demo-able things
1. **Voice agents that phone or talk to people** (Agents platform, `@elevenlabs/react`): a live call on stage is the moment judges remember. This won us Build Circuit.
2. **TTS in the user's language or a cloned voice**: the same message read out in Arabic, Spanish or in a known person's voice (with consent).
3. **Sound effects from text**: a rumble, an alarm or a chime generated for the moment it happens.

## Key
- `ELEVENLABS_API_KEY` (required): elevenlabs.io > Developers > API keys. Sent as the `xi-api-key` header.
- `ELEVENLABS_VOICE_ID` (optional): defaults to `JBFqnCBsd6RMkjVDRZzb` (a premade voice from the docs). Pick another in the Voices tab.
- `ELEVENLABS_MODEL` (optional): defaults to `eleven_flash_v2_5` (fast, half price). `eleven_v4` or `eleven_multilingual_v2` sound best.

## Free tier and limits (2026-12-01)
- Free: 10,000 characters a month on v4/v3/Multilingual v2, or 20,000 on Flash/Turbo. Library voices aren't available through the API on Free.
- Free concurrency: 2 requests at once (Multilingual), 4 (Flash). Starter is $6/month, Creator $22/month (275k characters).
- 44.1 kHz PCM/WAV needs Pro; 192 kbps MP3 needs Creator. The default `mp3_44100_128` works on Free.

## Quickest load-bearing use
Speak the product's key output, so the voice is how the user gets the result (a briefing, a check-in call, an instruction while their hands are busy): `speak(text)` > MP3 > play it in the UI. For the deepest track use, make the core flow a conversation with an ElevenLabs Agent whose client tools call your API.

## Add it
`hk kit add elevenlabs` copies `client.ts` (`speak(text)` > MP3 bytes) and, in a Next.js app, `app/api/elevenlabs/route.ts` (returns `audio/mpeg`; `new Audio('/api/elevenlabs?text=hi').play()`).
Smoke test the key: `hk kit check elevenlabs` (lists models: no characters used). The snippets use fetch and the standard library. The SDKs are `npm i @elevenlabs/elevenlabs-js` and `pip install elevenlabs`.
`hk demo-video --voice eleven` narrates the backup video with this key.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each ElevenLabs response is saved to `.demo-cache/elevenlabs/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. 10k free characters go in one rehearsal. Cache the audio for fixed lines (intro, prompts) and upgrade to Starter before the event.
2. Flash v2.5 doesn't normalise numbers and dates by default. Send `apply_text_normalization: "on"` or spell them out ("twelve fifteen").
3. A 401 can mean a missing permission on a restricted key, not a bad key. Enable Text to Speech (and Agents) on the key.

## Docs
- Text to speech: https://elevenlabs.io/docs/api-reference/text-to-speech/convert
- Authentication: https://elevenlabs.io/docs/api-reference/authentication
- Models and concurrency: https://elevenlabs.io/docs/models
- API pricing: https://elevenlabs.io/pricing/api
