"""Keenable: one web search. Standard library only: nothing to install. Official SDK: pip install keenable"""
import json
import os
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def keenable_search(query: str, max_results: int = 5) -> list:
    key = os.environ.get("KEENABLE_API_KEY")
    if not key:
        raise RuntimeError("KEENABLE_API_KEY is not set: export it or add it to .env (key: https://app.keenable.ai/console/api-keys)")
    req = urllib.request.Request("https://api.keenable.ai/v1/search", method="POST",
                                 data=json.dumps({"query": query, "max_results": max_results}).encode(),
                                 headers={"x-api-key": key, "content-type": "application/json"})
    try:
        with demo_urlopen("keenable", req, 15) as r:
            return json.load(r).get("results", [])
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Keenable {e.code}: {e.read().decode(errors='replace')[:300]}") from None


if __name__ == "__main__":
    for hit in keenable_search("hackathon winners 2026", 3):
        print(hit["title"], "-", hit["url"])
