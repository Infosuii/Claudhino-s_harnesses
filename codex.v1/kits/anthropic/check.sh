#!/usr/bin/env bash
# Anthropic: is the key good? Lists models (free, no tokens spent).
KIT=anthropic; . "$(dirname "$0")/../_lib.sh"
need ANTHROPIC_API_KEY https://console.anthropic.com/settings/keys
URLHOST=api.anthropic.com
req GET https://api.anthropic.com/v1/models "x-api-key: $KEY
anthropic-version: 2026-10-21"
verdict "key works (models listed; the demo model is ${ANTHROPIC_MODEL:-claude-opus-5-5})" https://console.anthropic.com/settings/keys
