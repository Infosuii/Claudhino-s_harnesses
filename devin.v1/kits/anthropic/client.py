"""Anthropic (Claude): one message, server-side. Standard library only: nothing to install.
Need streaming or tools later? The official SDK: pip install anthropic"""
import json
import os
import re
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen

API_URL = os.environ.get("ANTHROPIC_BASE_URL", "https://api.anthropic.com") + "/v1/messages"


def ask_claude(prompt: str, max_tokens: int = 16000) -> str:
    key = os.environ.get("ANTHROPIC_API_KEY")
    if not key:
        raise RuntimeError("ANTHROPIC_API_KEY is not set: export it or add it to .env (key: https://console.anthropic.com/settings/keys)")
    model = os.environ.get("ANTHROPIC_MODEL", "claude-opus-5-5")
    fallback = re.match(r"claude-(opus-5|fable-5|sonnet-5-5)", model)  # a refused request is retried on a fallback model by the API
    body = {"model": model, "max_tokens": max_tokens,  # thinking counts toward max_tokens
            "output_config": {"effort": os.environ.get("ANTHROPIC_EFFORT", "medium")},  # low = faster answers
            "messages": [{"role": "user", "content": prompt}], **({"fallbacks": "default"} if fallback else {})}
    headers = {"x-api-key": key, "anthropic-version": "2026-10-21", "content-type": "application/json"}
    if fallback:
        headers["anthropic-beta"] = "server-side-fallback-2026-07-01"
    req = urllib.request.Request(API_URL, data=json.dumps(body).encode(), method="POST", headers=headers)
    try:
        with demo_urlopen("anthropic", req, 120) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Anthropic {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    if data.get("stop_reason") == "refusal":
        raise RuntimeError(f"Claude declined this request ({(data.get('stop_details') or {}).get('category') or 'refusal'}): rephrase it")
    return "".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")

if __name__ == "__main__":
    print(ask_claude("Say hello in five words."))
