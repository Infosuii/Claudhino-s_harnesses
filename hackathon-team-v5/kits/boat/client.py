"""boat: run one shell command in a fresh cloud sandbox, then stop it. Standard library only: nothing to install.
Official SDK: pip install boat-sdk"""
import json
import os
import time
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen

BASE = "https://boat.dev/api/v1"


def _call(path: str, key: str, method: str = "GET", body=None, timeout: float = 15) -> dict:
    req = urllib.request.Request(BASE + path, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"authorization": f"Bearer {key}", "content-type": "application/json"})
    try:
        with demo_urlopen("boat", req, timeout) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"boat {e.code} on {path}: {e.read().decode(errors='replace')[:300]}") from None


def run_in_sandbox(command: str, timeout_seconds: int = 60) -> dict:
    key = os.environ.get("BOAT_API_KEY")
    if not key:
        raise RuntimeError("BOAT_API_KEY is not set: export it or add it to .env (boat api-key create my-app --preset ci)")
    sid = _call("/sandboxes", key, "POST", {"ttlSeconds": 600})["sandbox"]["id"]
    try:
        for _ in range(30):  # wait until it's ready (about 30 s at most)
            if _call(f"/sandboxes/{sid}", key)["sandbox"]["state"] in ("ready", "idle", "running"):
                break
            time.sleep(1)
        else:
            raise RuntimeError(f"boat: sandbox {sid} not ready after 30 s")
        out = _call(f"/sandboxes/{sid}/commands", key, "POST", {"command": command, "timeoutSeconds": timeout_seconds},
                    timeout=timeout_seconds + 15)
        return {"exitCode": out.get("exitCode", -1), "stdout": out.get("stdout", ""), "stderr": out.get("stderr", "")}
    finally:
        try:
            _call(f"/sandboxes/{sid}/stop", key, "POST", {})
        except Exception:
            pass


if __name__ == "__main__":
    print(run_in_sandbox("uname -a")["stdout"])
