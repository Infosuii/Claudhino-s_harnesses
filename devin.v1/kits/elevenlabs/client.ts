// ElevenLabs: text to speech -> MP3 bytes. Uses fetch (Node 18+): nothing to install.
// Official SDK (agents, streaming): npm i @elevenlabs/elevenlabs-js
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function speak(text: string, voiceId = process.env.ELEVENLABS_VOICE_ID || "JBFqnCBsd6RMkjVDRZzb"): Promise<ArrayBuffer> {
  const key = process.env.ELEVENLABS_API_KEY;
  if (!key) throw new Error("ELEVENLABS_API_KEY is not set: add it to .env.local (elevenlabs.io > Developers > API keys)");
  const res = await demoFetch("elevenlabs", `https://api.elevenlabs.io/v1/text-to-speech/${encodeURIComponent(voiceId)}?output_format=mp3_44100_128`, {
    method: "POST",
    headers: { "xi-api-key": key, "content-type": "application/json", accept: "audio/mpeg" },
    body: JSON.stringify({ text, model_id: process.env.ELEVENLABS_MODEL || "eleven_flash_v2_5" }),
    signal: AbortSignal.timeout(30_000),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(`ElevenLabs ${res.status}: ${err?.detail?.message ?? JSON.stringify(err?.detail ?? res.statusText)}`);
  }
  return res.arrayBuffer();
}
