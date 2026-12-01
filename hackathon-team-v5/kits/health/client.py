"""Health checks (hk kit add health): each added sponsor's cheapest call, 5 s each, all at once.
run_health() -> {"ok": bool, "mode": "live"|"record"|"replay", "checks": [{"name", "ok", "ms", "detail"}]}
A sponsor that fails but has recorded responses in .demo-cache/ is "ok via replay" (start the app with DEMO_REPLAY=1).
Serve it as GET /api/health:
  FastAPI: @app.get("/api/health")  def health(): return run_health()
  Flask:   @app.get("/api/health")  def health(): return run_health()"""
import json
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

KITS: list = []  # hk kit add <sponsor> keeps this list


def _env(n: str) -> str:
    return os.environ.get(n, "")


def _bearer(n: str) -> dict:
    return {"authorization": f"Bearer {_env(n)}"}


def _probes() -> dict:  # name -> (needed env vars, url, headers, body): the cheapest call that proves the key works
    region, sb, ck = _env("AWS_REGION") or "us-east-1", _env("NEXT_PUBLIC_SUPABASE_URL") or _env("SUPABASE_URL"), _env("CREEM_API_KEY")
    model = urllib.parse.quote(_env("BEDROCK_MODEL_ID") or "global.anthropic.claude-haiku-5-5", safe="")
    one_token = {"max_tokens": 1, "messages": [{"role": "user", "content": "hi"}]}
    return {
        "anthropic": (["ANTHROPIC_API_KEY"], (_env("ANTHROPIC_BASE_URL") or "https://api.anthropic.com") + "/v1/models?limit=1",
                      {"x-api-key": _env("ANTHROPIC_API_KEY"), "anthropic-version": "2023-06-01"}, None),
        "aws-bedrock": (["AWS_BEARER_TOKEN_BEDROCK"], f"https://bedrock-runtime.{region}.amazonaws.com/model/{model}/converse",
                        {**_bearer("AWS_BEARER_TOKEN_BEDROCK"), "content-type": "application/json"},
                        {"messages": [{"role": "user", "content": [{"text": "hi"}]}], "inferenceConfig": {"maxTokens": 1}}),
        "boat": (["BOAT_API_KEY"], "https://boat.dev/api/v1/me", _bearer("BOAT_API_KEY"), None),
        "creem": (["CREEM_API_KEY"], f"https://{'test-api' if ck.startswith('creem_test_') else 'api'}.creem.io/v1/products/search", {"x-api-key": ck}, None),
        "elevenlabs": (["ELEVENLABS_API_KEY"], "https://api.elevenlabs.io/v1/models", {"xi-api-key": _env("ELEVENLABS_API_KEY")}, None),
        "keenable": (["KEENABLE_API_KEY"], "https://api.keenable.ai/v1/auth/user", {"x-api-key": _env("KEENABLE_API_KEY")}, None),
        "stripe": (["STRIPE_SECRET_KEY"], "https://api.stripe.com/v1/balance", _bearer("STRIPE_SECRET_KEY"), None),
        "supabase": (["SUPABASE_SECRET_KEY"], sb.rstrip("/") + "/rest/v1/" if sb else "",
                     {"apikey": _env("SUPABASE_SECRET_KEY"), **(_bearer("SUPABASE_SECRET_KEY") if _env("SUPABASE_SECRET_KEY").startswith("eyJ") else {})}, None),
        "vercel": (["AI_GATEWAY_API_KEY"], "https://ai-gateway.vercel.sh/v1/chat/completions",
                   {**_bearer("AI_GATEWAY_API_KEY"), "content-type": "application/json"},
                   {"model": _env("AI_GATEWAY_MODEL") or "anthropic/claude-haiku-5.5", **one_token}),
        "verda": (["VERDA_INFERENCE_API_KEY"], "https://inference.verda.com/v1/models", _bearer("VERDA_INFERENCE_API_KEY"), None),
    }


def _recorded(name: str) -> int:
    d = os.path.join(os.path.abspath(".demo-cache"), name)
    return len([f for f in os.listdir(d) if f.endswith(".json")]) if os.path.isdir(d) else 0


def _probe(name: str) -> dict:
    t0 = time.time()

    def done(ok: bool, detail: str) -> dict:
        return {"name": name, "ok": ok, "ms": int((time.time() - t0) * 1000), "detail": detail}

    p = _probes().get(name)
    if p is None:
        return done(True, "no check for this kit")
    need, url, headers, body = p
    missing = [n for n in need if not _env(n)]
    if missing or not url:
        return done(False, f"{', '.join(missing) or 'the project URL'} not set")
    req = urllib.request.Request(url, headers=headers, method="POST" if body else "GET", data=json.dumps(body).encode() if body else None)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return done(True, f"answered {r.status}")
    except urllib.error.HTTPError as e:
        return done(False, f"key refused ({e.code})" if e.code in (401, 403) else "rate limited (429)" if e.code == 429 else f"HTTP {e.code}")
    except Exception as e:  # timeout, DNS, no network
        return done(False, f"unreachable ({type(e).__name__})")


def run_health(kits: list = None) -> dict:
    kits = KITS if kits is None else kits
    mode = "replay" if _env("DEMO_REPLAY") == "1" else "record" if _env("DEMO_RECORD") == "1" else "live"

    def one(k: str) -> dict:
        n = _recorded(k)
        if mode == "replay":
            return {"name": k, "ok": n > 0, "ms": 0, "detail": f"replay ({n} recorded)" if n else "replay is on but nothing is recorded: run the demo once with DEMO_RECORD=1"}
        c = _probe(k)
        if not c["ok"] and n:
            c.update(ok=True, detail=f"ok via replay ({c['detail']}; {n} recorded: restart with DEMO_REPLAY=1)")
        return c

    with ThreadPoolExecutor(max_workers=max(1, len(kits))) as pool:
        checks = [{"name": "app", "ok": True, "ms": 0, "detail": f"up, mode {mode}"}] + list(pool.map(one, kits))
    return {"ok": all(c["ok"] for c in checks), "mode": mode, "checks": checks}


if __name__ == "__main__":
    print(json.dumps(run_health(), indent=2))
