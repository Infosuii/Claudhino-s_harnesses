"""Anthropic (Claude): one message, server-side. Standard library only: nothing to install.
Need streaming or tools later? The official SDK: pip install anthropic"""
import json
import os
import urllib.error
import urllib.request

API_URL = "https://api.anthropic.com/v1/messages"


def ask_claude(prompt: str, max_tokens: int = 1024) -> str:
    key = os.environ.get("ANTHROPIC_API_KEY")
    if not key:
        raise RuntimeError("ANTHROPIC_API_KEY is not set: export it or add it to .env (key: https://console.anthropic.com/settings/keys)")
    body = {"model": os.environ.get("ANTHROPIC_MODEL", "claude-haiku-5-5"), "max_tokens": max_tokens,
            "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request(API_URL, data=json.dumps(body).encode(), method="POST", headers={
        "x-api-key": key, "anthropic-version": "2023-06-01", "content-type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Anthropic {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return "".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")


if __name__ == "__main__":
    print(ask_claude("Say hello in five words."))
