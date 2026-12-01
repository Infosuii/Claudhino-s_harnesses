#!/usr/bin/env bash
# boat: is the key good? Reads the current user (no sandbox is started, nothing billed).
KIT=boat; . "$(dirname "$0")/../_lib.sh"
need BOAT_API_KEY "the boat CLI: boat api-key create my-app --preset ci"
URLHOST=boat.dev
req GET https://boat.dev/api/v1/me "Authorization: Bearer $KEY"
case $CODE in 401) fix "the key was refused (401): keys expire after 30 days by default; make a new one: boat api-key create my-app --preset ci";; esac
verdict "key works (account found; no sandbox started)" "the boat CLI (boat api-key create) or dashboard"
