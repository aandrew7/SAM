#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  cat <<'EOF'
Usage: pushbullet-add-friend.sh <friend-email>
EOF
  exit 1
fi
email="$1"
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
  echo "Pushbullet API key missing; set PUSHBULLET_API_KEY or create $PUSH_KEY_FILE" >&2
  exit 1
fi

response=$(curl -sS -H "Access-Token: $api_key" \
  -X POST https://api.pushbullet.com/v2/subscriptions \
  -d email="$email"
)
if grep -qi 'error' <<<"$response"; then
  echo "Failed to add '$email': $response" >&2
  exit 1
fi

echo "Friend invitation sent to $email."
