#!/usr/bin/env bash
set -euo pipefail
PUSH_KEY_FILE="$HOME/.pushbullet-api-key"
DEVICE_ID="ujvGrimnBTwsjzzQywMig8"
if [[ ! -f "$PUSH_KEY_FILE" ]]; then
  echo "Pushbullet API key file missing" >&2
  exit 1
fi
api_key=$(<"$PUSH_KEY_FILE")
if [[ -z "$api_key" ]]; then
  echo "Pushbullet API key is empty" >&2
  exit 1
fi
if [[ $# -eq 0 ]]; then
  echo "Usage: $0 <message>" >&2
  exit 1
fi
body="$(printf '%s ' "$@" | sed 's/ $//')"
response=$(curl -sS -H "Access-Token: $api_key" \
  -d type=note \
  -d device_iden="$DEVICE_ID" \
  --data-urlencode title="SAM" \
  --data-urlencode body="$body" \
  https://api.pushbullet.com/v2/pushes)
if [[ $? -ne 0 ]]; then
  echo "Pushbullet request failed" >&2
  exit 1
fi
echo "$response"
