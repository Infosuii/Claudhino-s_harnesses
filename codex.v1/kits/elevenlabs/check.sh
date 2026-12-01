#!/usr/bin/env bash
# ElevenLabs: is the key good? Lists models (no characters used).
KIT=elevenlabs; . "$(dirname "$0")/../_lib.sh"
need ELEVENLABS_API_KEY "elevenlabs.io (Developers > API keys)"
URLHOST=api.elevenlabs.io
req GET https://api.elevenlabs.io/v1/models "xi-api-key: $KEY"
case $CODE:$RESP in 401:*ermission*) fix "the key works but lacks a permission: edit the key in elevenlabs.io > Developers and enable Text to Speech (and Agents)";; esac
verdict "key works (models listed)" "elevenlabs.io (Developers > API keys)"
