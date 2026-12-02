"""ElevenLabs: text to speech -> MP3 bytes. Standard library only: nothing to install.
Official SDK (agents, streaming): pip install elevenlabs"""
import json
import os
import urllib.error
import urllib.parse
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def speak(text: str, voice_id: str = "") -> bytes:
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        raise RuntimeError("ELEVENLABS_API_KEY is not set: export it or add it to .env (elevenlabs.io > Developers > API keys)")
    voice_id = voice_id or os.environ.get("ELEVENLABS_VOICE_ID", "JBFqnCBsd6RMkjVDRZzb")
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{urllib.parse.quote(voice_id)}?output_format=mp3_44100_128"
    body = {"text": text, "model_id": os.environ.get("ELEVENLABS_MODEL", "eleven_flash_v2_5")}
    req = urllib.request.Request(url, method="POST", data=json.dumps(body).encode(),
                                 headers={"xi-api-key": key, "content-type": "application/json", "accept": "audio/mpeg"})
    try:
        with demo_urlopen("elevenlabs", req, 30) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"ElevenLabs {e.code}: {e.read().decode(errors='replace')[:300]}") from None


if __name__ == "__main__":
    with open("hello.mp3", "wb") as f:
        f.write(speak("Hello from the hackathon."))
    print("wrote hello.mp3")
