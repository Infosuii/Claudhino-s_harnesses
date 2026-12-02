#!/usr/bin/env bash
# Framer: connect with the key, read the project's name, disconnect (WebSocket, so it runs through framer-api in the project).
KIT=framer; . "$(dirname "$0")/../_lib.sh"
need FRAMER_API_KEY "Framer: Site Settings > General > API key"
proj=$(envget FRAMER_PROJECT_URL); [ -n "$proj" ] || fix "FRAMER_PROJECT_URL is not set: put the project URL (https://framer.com/projects/<id>) in .env.local"
root=${HK_ROOT:-.}
command -v node >/dev/null 2>&1 || fix "node is missing: brew install node"
[ -d "$root/node_modules/framer-api" ] || fix "framer-api isn't installed in the project: npm i framer-api (then rerun)"
out=$(cd "$root" && FRAMER_API_KEY=$KEY FRAMER_PROJECT_URL=$proj node --input-type=module -e '
setTimeout(() => { console.log("TIMEOUT"); process.exit(0); }, 8000);
try { const { connect } = await import("framer-api");
  const f = await connect(process.env.FRAMER_PROJECT_URL, process.env.FRAMER_API_KEY);
  const i = await f.getProjectInfo(); await f.disconnect(); console.log("NAME " + i.name); process.exit(0);
} catch (e) { console.log("ERR " + String(e && e.message || e).slice(0, 140)); process.exit(0); }' 2>&1 | tail -n 1)
case $out in
  NAME*) ok "key works (project: ${out#NAME })";;
  TIMEOUT) fix "no answer from Framer in 8 s: check the network, then retry";;
  *nauthori*|*401*|*403*|*nvalid*key*) fix "the key was refused: make a new one in Site Settings > General and check FRAMER_PROJECT_URL is the same project";;
  *) fix "${out#ERR }";;
esac
