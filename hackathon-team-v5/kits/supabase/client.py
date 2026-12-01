"""Supabase: insert and list rows over the REST API, server-side (secret key). Standard library only: nothing to install.
Realtime or auth? The official SDK: pip install supabase"""
import json
import os
import urllib.error
import urllib.parse
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def _call(path: str, method: str = "GET", body=None, extra=None):
    url = os.environ.get("SUPABASE_URL") or os.environ.get("NEXT_PUBLIC_SUPABASE_URL")
    key = os.environ.get("SUPABASE_SECRET_KEY")
    if not url:
        raise RuntimeError("SUPABASE_URL is not set: export it or add it to .env (Project Settings > API)")
    if not key:
        raise RuntimeError("SUPABASE_SECRET_KEY is not set: export it or add it to .env (Project Settings > API Keys > secret)")
    headers = {"apikey": key, "content-type": "application/json", **(extra or {})}
    if key.startswith("eyJ"):  # legacy service_role JWT
        headers["authorization"] = f"Bearer {key}"
    req = urllib.request.Request(url.rstrip("/") + "/rest/v1" + path, method=method, headers=headers,
                                 data=json.dumps(body).encode() if body is not None else None)
    try:
        with demo_urlopen("supabase", req, 10) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Supabase {e.code}: {e.read().decode(errors='replace')[:300]}") from None


def insert_row(table: str, row: dict) -> dict:
    return _call("/" + urllib.parse.quote(table), "POST", row, {"prefer": "return=representation"})[0]


def list_rows(table: str, limit: int = 20) -> list:
    return _call(f"/{urllib.parse.quote(table)}?select=*&order=id.desc&limit={limit}")


if __name__ == "__main__":
    print(insert_row("items", {"title": "hello from python"}))
    print(list_rows("items", 3))
