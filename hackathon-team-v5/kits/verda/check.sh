#!/usr/bin/env bash
# Verda Inference: is the key good? Lists the models this project can call (free).
KIT=verda; . "$(dirname "$0")/../_lib.sh"
need VERDA_INFERENCE_API_KEY "console.verda.com (Credentials > Inference API Keys)"
URLHOST=inference.verda.com
req GET https://inference.verda.com/v1/models "Authorization: Bearer $KEY"
m=$(envget VERDA_MODEL); m=${m:-kimi-k3-1-pro}
case $CODE in 2??) case $RESP in *"$m"*|*'"data":[]'*) ;; *) ok "key works (models listed; check $m is enabled in Inference > Models)";; esac;; esac
verdict "key works ($m is enabled)" "console.verda.com (Credentials > Inference API Keys)"
