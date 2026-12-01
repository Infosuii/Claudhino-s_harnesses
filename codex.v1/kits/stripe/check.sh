#!/usr/bin/env bash
# Stripe: is the key good, and is it a test key? Reads the balance (free, changes nothing).
KIT=stripe; . "$(dirname "$0")/../_lib.sh"
need STRIPE_SECRET_KEY "dashboard.stripe.com/test/apikeys"
URLHOST=api.stripe.com
req GET https://api.stripe.com/v1/balance "Authorization: Bearer $KEY"
case $CODE:$KEY in 2??:sk_live_*|2??:rk_live_*) fix "the key works but it's a LIVE key: use your sk_test_ key for the demo (dashboard.stripe.com/test/apikeys)";; esac
verdict "key works (test mode)" "dashboard.stripe.com/test/apikeys"
