"""Vercel AI Gateway: one chat completion (OpenAI-compatible), any provider by slug. Standard library only.
Prefer the OpenAI SDK? pip install openai, with base_url="https://ai-gateway.vercel.sh/v1"."""
import json
import os
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def ask_gateway(prompt: str, model: str = "", max_tokens: int = 16000) -> str:
    key = os.environ.get("AI_GATEWAY_API_KEY")
    if not key:
        raise RuntimeError("AI_GATEWAY_API_KEY is not set: export it or add it to .env (Vercel dashboard > AI Gateway > API keys)")
    body = {"model": model or os.environ.get("AI_GATEWAY_MODEL", "anthropic/claude-opus-5.5"), "max_tokens": max_tokens,
            "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request("https://ai-gateway.vercel.sh/v1/chat/completions", method="POST",
                                 data=json.dumps(body).encode(),
                                 headers={"authorization": f"Bearer {key}", "content-type": "application/json"})
    try:
        with demo_urlopen("vercel", req, 120) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"AI Gateway {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return data["choices"][0]["message"]["content"] or ""


if __name__ == "__main__":
    print(ask_gateway("Say hello in five words."))
