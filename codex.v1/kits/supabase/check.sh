#!/usr/bin/env bash
# Supabase: is the project awake and the secret key good? Reads the REST API's schema (free).
KIT=supabase; . "$(dirname "$0")/../_lib.sh"
url=$(envget NEXT_PUBLIC_SUPABASE_URL); [ -n "$url" ] || url=$(envget SUPABASE_URL)
[ -n "$url" ] || fix "NEXT_PUBLIC_SUPABASE_URL is not set: copy the project URL from Project Settings > API into .env.local"
url=${url%/}; URLHOST=${url#https://}
need SUPABASE_SECRET_KEY "Project Settings > API Keys (secret)"
case $KEY in eyJ*) h="apikey: $KEY
Authorization: Bearer $KEY";; *) h="apikey: $KEY";; esac
req GET "$url/rest/v1/" "$h"
case $CODE in
  000) fix "couldn't reach $URLHOST (8 s limit): is the URL right, and is the project paused? (free projects pause after a week: dashboard > Restore)";;
  5??) fix "the project answered $CODE: it may be paused or restoring (dashboard > Restore), then retry";;
esac
verdict "project is up and the secret key works" "Project Settings > API Keys"
