#!/usr/bin/env bash
# Keenable: is the key good? Reads the key's user (free, no credits spent).
KIT=keenable; . "$(dirname "$0")/../_lib.sh"
need KEENABLE_API_KEY https://app.keenable.ai/console/api-keys
URLHOST=api.keenable.ai
req GET https://api.keenable.ai/v1/auth/user "X-API-Key: $KEY"
verdict "key works (account found)" https://app.keenable.ai/console/api-keys
