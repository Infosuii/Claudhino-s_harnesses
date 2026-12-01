#!/usr/bin/env bash
# Creem: is the key good, and does the product exist? Reads the product (free; nothing is charged).
KIT=creem; . "$(dirname "$0")/../_lib.sh"
need CREEM_API_KEY "the Creem dashboard (Developers, test mode)"
case $KEY in creem_test_*) base=https://test-api.creem.io; mode=test;; *) base=https://api.creem.io; mode=LIVE;; esac
URLHOST=${base#https://}
pid=$(envget CREEM_PRODUCT_ID)
if [ -n "$pid" ]; then req GET "$base/v1/products?product_id=$pid" "x-api-key: $KEY"
  case $CODE in 404|400) fix "the key works ($mode) but product $pid wasn't found: copy the product id from the same mode's dashboard";; esac
  verdict "key works ($mode mode, product found)" "the Creem dashboard (Developers)"
fi
req GET "$base/v1/products/search" "x-api-key: $KEY"
case $CODE in 2??|400|404) fix "the key works ($mode mode); now set CREEM_PRODUCT_ID (a product id from the dashboard)";; esac
verdict "key works" "the Creem dashboard (Developers)"
