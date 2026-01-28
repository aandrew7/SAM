#!/usr/bin/env bash
set -euo pipefail

PUSH_KEY_FILE="/home/greatcreations/.pushbullet-api-key"

fetch_api_key() {
  if [[ -n "${PUSHBULLET_API_KEY:-}" ]]; then
    echo "$PUSHBULLET_API_KEY"
    return
  fi
  if [[ -f "$PUSH_KEY_FILE" ]]; then
    cat "$PUSH_KEY_FILE"
    return
  fi
  echo "" && return 1
}

api_key="$(fetch_api_key || true)"
if [[ -z "$api_key" ]]; then
  echo "Pushbullet API key not set; set PUSHBULLET_API_KEY or create $PUSH_KEY_FILE" >&2
  exit 1
fi

devices_json=$(curl -fsS -H "Access-Token: $api_key" https://api.pushbullet.com/v2/devices)
tmpfile=$(mktemp)
printf '%s' "$devices_json" > "$tmpfile"
python3 - "$tmpfile" <<'PY'
import json, sys
path = sys.argv[1]
with open(path) as fh:
    data = json.load(fh)
print('Active devices:')
for dev in data.get('devices', []):
    if not dev.get('active', False):
        continue
    print(f"- nickname: {dev.get('nickname') or '<unnamed>'}")
    print(f"  iden:     {dev.get('iden')}")
    if dev.get('model'):
        print(f"  model:    {dev['model']}")
    if dev.get('type'):
        print(f"  type:     {dev['type']}")
    if dev.get('manufacturer'):
        print(f"  vendor:   {dev['manufacturer']}")
    print()
PY
rm -f "$tmpfile"
