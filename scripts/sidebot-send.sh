#!/usr/bin/env bash
set -euo pipefail

# Send a message to SideBot (agent:main:main on the Acer Gateway) via SSH tunnel.
# Token is read from the Acer each run (not stored locally).
#
# Convention for 3-way conversations:
#   - Use a clear prefix in the message body, e.g.:
#       "SAM→SideBot: ..."  (messages sent by this script)
#       "NINETENTWO→SideBot: ..." (messages you send directly)

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
LOCAL_PORT=${SIDEBOT_LOCAL_PORT:-18790}
SESSION_ID=${SIDEBOT_SESSION_ID:-"803e5e1f-4864-4faf-8371-b4868a38a11e"}
SESSION_KEY=${SIDEBOT_SESSION_KEY:-"agent:main:main"}
FROM_TAG=${SIDEBOT_FROM_TAG:-"SAM→SideBot"}

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 \"message to SideBot\"" >&2
  echo "Tip: set SIDEBOT_FROM_TAG=\"SAM→SideBot\" (default)" >&2
  exit 2
fi

RAW_MSG="$*"
MSG="$FROM_TAG: $RAW_MSG"

tunnel() {
  "$(dirname "$0")/sidebot-tunnel.sh" "$@" >/dev/null
}

read_token() {
  local line token
  line=$(ssh -o BatchMode=yes "$ACER_SSH_TARGET" \
    "cmd /c findstr /I CLAWDBOT_GATEWAY_TOKEN %USERPROFILE%\\.clawdbot\\gateway.cmd" \
    | tr -d "\r")
  token=${line#*=}
  token=$(echo -n "$token" | tr -d " \n")
  if [[ ${#token} -lt 20 ]]; then
    echo "Failed to read Acer gateway token (got len=${#token})." >&2
    return 1
  fi
  echo -n "$token"
}

health_ok() {
  local token="$1"
  clawdbot gateway health \
    --url "ws://127.0.0.1:${LOCAL_PORT}" \
    --token "$token" \
    --timeout 2000 \
    >/dev/null 2>&1
}

send_once() {
  local token="$1"
  local idemp params
  idemp="sidebot-$(date +%s%N)"
  params=$(jq -nc \
    --arg msg "$MSG" \
    --arg sid "$SESSION_ID" \
    --arg sk "$SESSION_KEY" \
    --arg idem "$idemp" \
    '{message:$msg, sessionId:$sid, sessionKey:$sk, channel:"webchat", deliver:false, timeout:600, idempotencyKey:$idem}'
  )

  clawdbot gateway call agent \
    --url "ws://127.0.0.1:${LOCAL_PORT}" \
    --token "$token" \
    --params "$params" \
    --expect-final \
    --timeout 120000 \
    --json \
  | jq -r '.result.payloads[]?.text? // empty'
}

# Ensure tunnel, then read token.
tunnel
TOKEN=$(read_token)

# If health check fails (stale tunnel / wrong listener), restart tunnel once and retry.
if ! health_ok "$TOKEN"; then
  tunnel --restart
  TOKEN=$(read_token)
  health_ok "$TOKEN" || {
    echo "SideBot gateway still unhealthy after tunnel restart." >&2
    exit 1
  }
fi

# Try send; on auth/tunnel failure, restart tunnel once and retry.
if ! send_once "$TOKEN"; then
  tunnel --restart
  TOKEN=$(read_token)
  health_ok "$TOKEN" || {
    echo "SideBot gateway unhealthy after send failure + tunnel restart." >&2
    exit 1
  }
  send_once "$TOKEN"
fi
