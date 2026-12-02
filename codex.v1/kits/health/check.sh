#!/usr/bin/env bash
# health is a route template, not a sponsor: nothing to check with a key.
KIT=health; . "$(dirname "$0")/../_lib.sh"
ok "no key needed (GET /api/health checks the sponsors you added)"
