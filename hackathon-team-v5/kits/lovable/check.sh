#!/usr/bin/env bash
# Lovable: no API key to test (no-code kit). Checks the one thing that breaks on the day: is the repo synced?
KIT=lovable; . "$(dirname "$0")/../_lib.sh"
root=${HK_ROOT:-.}
if [ -f "$root/.env" ] && grep -q '^VITE_SUPABASE_URL=' "$root/.env" 2>/dev/null; then ok "the repo has Lovable's backend settings (.env): synced"; fi
ok "nothing to test with a key (no-code kit); sync the project to GitHub in Lovable > Settings > Git"
