"""Stripe: create a hosted Checkout Session with an inline price; returns its URL. Standard library only.
Webhooks and more: the official SDK, pip install stripe"""
import json
import os
import urllib.error
import urllib.parse
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def create_checkout(name: str, amount: int, success_url: str, currency: str = "gbp", cancel_url: str = "") -> dict:
    key = os.environ.get("STRIPE_SECRET_KEY")
    if not key:
        raise RuntimeError("STRIPE_SECRET_KEY is not set: export your sk_test_ key or add it to .env (dashboard > Developers > API keys)")
    form = urllib.parse.urlencode({
        "mode": "payment", "success_url": success_url, "cancel_url": cancel_url or success_url,
        "line_items[0][quantity]": "1",
        "line_items[0][price_data][currency]": currency,
        "line_items[0][price_data][unit_amount]": str(int(amount)),  # smallest unit: 1999 = 19.99
        "line_items[0][price_data][product_data][name]": name,
    }).encode()
    req = urllib.request.Request("https://api.stripe.com/v1/checkout/sessions", data=form, method="POST",
                                 headers={"authorization": f"Bearer {key}", "content-type": "application/x-www-form-urlencoded"})
    try:
        with demo_urlopen("stripe", req, 15) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Stripe {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return {"id": data["id"], "url": data["url"]}


if __name__ == "__main__":
    print(create_checkout("Demo plan", 999, "http://localhost:3000/?paid=1")["url"])
