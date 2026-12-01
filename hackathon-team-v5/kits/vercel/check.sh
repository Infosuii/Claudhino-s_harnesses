#!/usr/bin/env bash
# Vercel AI Gateway: is the key good? One completion capped at 1 token (under a thousandth of a cent).
KIT=vercel; . "$(dirname "$0")/../_lib.sh"
need AI_GATEWAY_API_KEY "the Vercel dashboard (AI Gateway > API keys)"
m=$(envget AI_GATEWAY_MODEL); m=${m:-anthropic/claude-haiku-5.5}
URLHOST=ai-gateway.vercel.sh
req POST https://ai-gateway.vercel.sh/v1/chat/completions "Authorization: Bearer $KEY
Content-Type: application/json" "{\"model\":\"$m\",\"max_tokens\":1,\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}"
case $CODE in 400|404) fix "the key works but model '$m' was refused: set AI_GATEWAY_MODEL to a slug from vercel.com/ai-gateway/models";; esac
verdict "key works ($m answered)" "the Vercel dashboard (AI Gateway > API keys)"
