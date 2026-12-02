"""Creem: create a hosted checkout and return its URL. Standard library only: nothing to install.
Test keys (creem_test_...) go to the test host automatically."""
import json
import os
import urllib.error
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def create_checkout(success_url: str, email: str = "", product_id: str = "") -> dict:
    key = os.environ.get("CREEM_API_KEY")
    if not key:
        raise RuntimeError("CREEM_API_KEY is not set: export it or add it to .env (Creem dashboard > Developers, test mode)")
    product_id = product_id or os.environ.get("CREEM_PRODUCT_ID", "")
    if not product_id:
        raise RuntimeError("CREEM_PRODUCT_ID is not set: create a product in the Creem dashboard and export its id")
    base = "https://test-api.creem.io" if key.startswith("creem_test_") else "https://api.creem.io"
    body = {"product_id": product_id, "success_url": success_url}
    if email:
        body["customer"] = {"email": email}
    req = urllib.request.Request(f"{base}/v1/checkouts", method="POST", data=json.dumps(body).encode(),
                                 headers={"x-api-key": key, "content-type": "application/json"})
    try:
        with demo_urlopen("creem", req, 15) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Creem {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return {"id": data["id"], "url": data["checkout_url"]}


if __name__ == "__main__":
    print(create_checkout("http://localhost:3000/?paid=1")["url"])
