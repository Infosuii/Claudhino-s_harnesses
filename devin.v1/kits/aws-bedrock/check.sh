#!/usr/bin/env bash
# AWS Bedrock: is the API key good and the model reachable? One Converse call capped at 1 output token.
KIT=aws-bedrock; . "$(dirname "$0")/../_lib.sh"
need AWS_BEARER_TOKEN_BEDROCK "the Bedrock console (API keys > Generate)"
region=$(envget AWS_REGION); region=${region:-us-east-1}
model=$(envget BEDROCK_MODEL_ID); model=${model:-global.anthropic.claude-opus-5-5}
URLHOST=bedrock-runtime.$region.amazonaws.com
req POST "https://$URLHOST/model/$model/converse" "Authorization: Bearer $KEY
Content-Type: application/json" '{"messages":[{"role":"user","content":[{"text":"hi"}]}],"inferenceConfig":{"maxTokens":16}}'
case $CODE:$RESP in
  403:*arketplace*|403:*subscri*) fix "the key works but the model isn't subscribed yet: give the user aws-marketplace:Subscribe and retry (can take 15 min)";;
  400:*on-demand*|400:*inference\ profile*) fix "use an inference profile ID: BEDROCK_MODEL_ID=global.anthropic.claude-opus-5-5 (or us. / eu.)";;
  404:*|400:*model*) fix "model $model not found in $region: set BEDROCK_MODEL_ID / AWS_REGION (see the model card)";;
esac
verdict "key works ($model in $region answered)" "the Bedrock console (API keys)"
