"""Demo insurance (hk kit). Off unless one of these is set when the app starts:
  DEMO_RECORD=1  each sponsor response is saved to .demo-cache/<sponsor>/<hash>.json (never a key or header)
  DEMO_REPLAY=1  the saved response comes back with its recorded delay; the network is never touched
No exact match (a different prompt)? The newest recording of the same call is used instead."""
import base64
import hashlib
import io
import json
import os
import re
import time
import urllib.parse
import urllib.request

SECRET = re.compile(r"key|token|secret|sig|auth|password", re.I)


def demo_mode() -> str:
    return "replay" if os.environ.get("DEMO_REPLAY") == "1" else "record" if os.environ.get("DEMO_RECORD") == "1" else "live"


def _dir() -> str:
    return os.path.abspath(".demo-cache")


def _call_id(method: str, url: str) -> str:  # the host is left out, so a base URL change still replays
    u = urllib.parse.urlsplit(url)
    q = urllib.parse.urlencode([(k, "x" if SECRET.search(k) else v) for k, v in urllib.parse.parse_qsl(u.query, keep_blank_values=True)])
    return f"{method.upper()} {u.path}{'?' + q if q else ''}"


class _Saved(io.BytesIO):  # looks enough like urlopen's response: read(), status, headers, with-block
    def __init__(self, body: bytes, status: int, ctype: str):
        super().__init__(body)
        self.status, self.headers = status, {"content-type": ctype}

    def getcode(self):
        return self.status


def _load(sponsor: str, call: str, h: str) -> dict:
    d = os.path.join(_dir(), sponsor)
    try:
        with open(os.path.join(d, h + ".json")) as f:
            return json.load(f)
    except (OSError, ValueError):
        pass
    best, best_t = None, -1.0
    for name in os.listdir(d) if os.path.isdir(d) else []:
        try:
            p = os.path.join(d, name)
            with open(p) as f:
                s = json.load(f)
            if name.endswith(".json") and s.get("call") == call and os.path.getmtime(p) > best_t:
                best, best_t = s, os.path.getmtime(p)
        except (OSError, ValueError):
            pass
    if best is None:
        raise RuntimeError(f"DEMO_REPLAY: nothing recorded for {sponsor} {call}: run the demo once with DEMO_RECORD=1")
    return best


def demo_urlopen(sponsor: str, req: urllib.request.Request, timeout: float):
    """urllib.request.urlopen(req, timeout), with record and replay. HTTP errors are raised as usual and never saved."""
    call = _call_id(req.get_method(), req.full_url)
    data = req.data if isinstance(req.data, bytes) else b""
    h = hashlib.sha256(call.encode() + b"\n" + data).hexdigest()[:16]
    mode = demo_mode()
    if mode == "replay":
        s = _load(sponsor, call, h)
        time.sleep(min(max(s.get("ms", 0), 150), 3000) / 1000)
        body = base64.b64decode(s["base64"]) if "base64" in s else s.get("body", "").encode()
        return _Saved(body, s.get("status", 200), s.get("type", "application/json"))
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=timeout) as r:
        body, status, ctype = r.read(), r.status, r.headers.get("content-type") or "application/json"
    if mode == "record":
        s = {"call": call, "status": status, "type": ctype, "ms": int((time.time() - t0) * 1000)}
        if re.search(r"json|text|xml|urlencoded", ctype):
            s["body"] = body.decode("utf-8", "replace")
        else:
            s["base64"] = base64.b64encode(body).decode()
        try:
            os.makedirs(os.path.join(_dir(), sponsor), exist_ok=True)
            with open(os.path.join(_dir(), ".gitignore"), "w") as f:
                f.write("# recorded sponsor responses stay out of git\n*\n")
            with open(os.path.join(_dir(), sponsor, h + ".json"), "w") as f:
                json.dump(s, f)
        except OSError:
            pass
    return _Saved(body, status, ctype)
