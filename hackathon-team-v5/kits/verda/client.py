"""Verda Inference: one chat completion (OpenAI-compatible). Standard library only: nothing to install.
Prefer the OpenAI SDK? pip install openai, with base_url="https://inference.verda.com/v1"."""
import json
import os
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def ask_verda(prompt: str, max_tokens: int = 1024) -> str:
    key = os.environ.get("VERDA_INFERENCE_API_KEY")
    if not key:
        raise RuntimeError("VERDA_INFERENCE_API_KEY is not set: export it or add it to .env (console.verda.com > Credentials > Inference API Keys)")
    body = {"model": os.environ.get("VERDA_MODEL", "kimi-k3-1-pro"), "max_tokens": max_tokens,
            "reasoning_effort": "none", "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request("https://inference.verda.com/v1/chat/completions", method="POST",
                                 data=json.dumps(body).encode(),
                                 headers={"authorization": f"Bearer {key}", "content-type": "application/json"})
    try:
        with demo_urlopen("verda", req, 60) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Verda {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return data["choices"][0]["message"]["content"] or ""


if __name__ == "__main__":
    print(ask_verda("Say hello in five words."))
