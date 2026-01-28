#!/usr/bin/env bash
set -euo pipefail

NAME="SAM"
PUSH_KEY_FILE="$HOME/.pushbullet-api-key"

fetch_api_key() {
  if [[ -n "${PUSHBULLET_API_KEY:-}" ]]; then
    echo "$PUSHBULLET_API_KEY"
    return
  fi
  if [[ -f "$PUSH_KEY_FILE" ]]; then
    <"$PUSH_KEY_FILE"
    return
  fi
  echo "" && return 1
}

api_key="$(fetch_api_key || true)"
if [[ -z "$api_key" ]]; then
  echo "Pushbullet API key not found; set PUSHBULLET_API_KEY or create $PUSH_KEY_FILE" >&2
  exit 1
fi

devices_json=$(curl -sS -H "Access-Token: $api_key" https://api.pushbullet.com/v2/devices)
existing_iden=$(python3 - "$devices_json" "$NAME" <<'PY'
import json, sys
json_text, name = sys.argv[1], sys.argv[2].strip().lower()
data = json.loads(json_text)
for d in data.get('devices', []):
    nick = (d.get('nickname') or '').strip().lower()
    if nick == name and d.get('iden'):
        print(d['iden'])
        sys.exit(0)
print()
PY
)
existing_iden="$(printf '%s' "$existing_iden" | tr -d '\r\n')"

if [[ -n "$existing_iden" ]]; then
  echo "Device '$NAME' already exists (iden: $existing_iden)."
  exit 0
fi

response=$(curl -sS -H "Access-Token: $api_key" \
  -d nickname="$NAME" \
  -d type=chrome \
  https://api.pushbullet.com/v2/devices)
added_iden=$(python3 - <<'PY'
import json, sys
obj = json.load(sys.stdin)
print(obj.get('iden') or '')
PY
 <<<"$response")
added_iden="$(printf '%s' "$added_iden" | tr -d '\r\n')"
if [[ -z "$added_iden" ]]; then
  echo "Failed to register device; response: $response" >&2
  exit 1
fi

echo "Registered device '$NAME' (iden: $added_iden)."
